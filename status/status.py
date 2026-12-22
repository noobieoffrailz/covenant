#!/usr/bin/env python3
"""Status of this machine: disks, updates, containers, services, backup and manual steps.

  status.py          show it (on Minion also Pie)
  status.py --json   the same as JSON
  status.py --save   write it to ~/.local/state/covenant/status/<Name>.json

Only reads, never changes anything. What to check is in machines/<Name>.json.
Works with the Python that comes with macOS (3.9). Minion sends this file to Pie over SSH,
so nothing is installed there.
"""
import datetime
import json
import os
import platform
import re
import signal
import subprocess
import sys

MAC = platform.system() == "Darwin"
HOME = os.path.expanduser("~")
STATE = os.path.join(HOME, ".local/state/covenant")
REPO_URL = "https://github.com/noobieoffrailz/covenant.git"
DISK_LIMIT = 90  # percent
BACKUP_MAX_HOURS = 26
UPDATES_MAX_HOURS = 12

os.environ["PATH"] = ":".join([
    "/opt/homebrew/bin", HOME + "/.orbstack/bin", "/usr/local/bin",
    "/usr/bin", "/bin", "/usr/sbin", "/sbin"])


def run(command, timeout=20, stdin="", env=None):
    """Exit code and output. A command that hangs or doesn't exist counts as failed."""
    try:
        process = subprocess.Popen(
            command, shell=isinstance(command, str), start_new_session=True,
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            universal_newlines=True, env=dict(os.environ, **(env or {})))
    except OSError:
        return 127, ""
    try:
        out = process.communicate(stdin, timeout=timeout)[0]
        return process.returncode, out.strip()
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGKILL)  # also what the command started
        process.communicate()
        return 124, ""


def now():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")


# --- One function for each part of the status ---

def boot_time():
    if MAC:
        found = re.search(r"sec = (\d+)", run(["sysctl", "-n", "kern.boottime"])[1])
    else:
        with open("/proc/stat") as f:
            found = re.search(r"^btime (\d+)", f.read(), re.M)
    if not found:
        return None
    return datetime.datetime.fromtimestamp(int(found.group(1))).astimezone().isoformat()


def system_name():
    if MAC:
        return "macOS " + run(["sw_vers", "-productVersion"])[1]
    with open("/etc/os-release") as f:
        return re.search(r'^PRETTY_NAME="?([^"\n]+)', f.read(), re.M).group(1)


def disks(wanted):
    # df without a path reads the list of mounted drives, so macOS doesn't ask for
    # permission to use an external one
    mounted = {}
    for line in run(["df", "-kP"])[1].splitlines()[1:]:
        found = re.match(r".+?\s+(\d+)\s+(\d+)\s+(\d+)\s+\d+%\s+(/.*)$", line)
        if found:
            total, used, free = (int(n) * 1024 for n in found.groups()[:3])
            mounted[found.group(4)] = {
                "size": total, "free": free,
                "used_percent": round(100 * (1 - free / total)) if total else 0}
    result = []
    for path in wanted:
        # On a Mac "/" is a read-only part of the drive, the files are on this one
        real = "/System/Volumes/Data" if MAC and path == "/" else path
        found = mounted.get(real) or mounted.get(path)
        result.append(dict({"path": path, "mounted": bool(found)}, **(found or {})))
    return result


def updates():
    """Lists of updates. None = couldn't check"""
    if not MAC:
        code, out = run("apt list --upgradable 2>/dev/null", 60, env={"LC_ALL": "C"})
        names = [line.split("/")[0] for line in out.splitlines() if "/" in line]
        return {"packages": names if code == 0 else None, "system": [],
                "restart_needed": os.path.exists("/var/run/reboot-required")}

    # Lists what's newer in what refresh_updates() fetched last, so this is fast
    code, out = run(["brew", "outdated", "--greedy", "--json=v2"], 60, env={"HOMEBREW_NO_AUTO_UPDATE": "1"})
    packages = None
    if code == 0:
        data = json.loads(out)
        packages = [item["name"] for kind in ("formulae", "casks") for item in data[kind]]
    system = read_updates().get("system")
    if system is not None:  # already installed after the last check
        system = [name for name in system if name != system_name()]
    return {"packages": packages, "system": system, "restart_needed": False}


def read_updates():
    try:
        with open(os.path.join(STATE, "updates.json")) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def updates_are_old():
    checked = read_updates().get("checked")
    if not checked:
        return True
    age = datetime.datetime.now().astimezone() - datetime.datetime.fromisoformat(checked)
    return age.total_seconds() > UPDATES_MAX_HOURS * 3600


def refresh_updates():
    """Ask Homebrew and Apple what's new. Takes a minute or two"""
    brew = run(["brew", "update", "--quiet"], 180)[0]
    code, out = run(["softwareupdate", "--list"], 180)
    if code != 0:
        return
    found = re.findall(r"Title: ([^,]+), Version: ([^,]+)", out)
    os.makedirs(STATE, mode=0o700, exist_ok=True)
    path = os.path.join(STATE, "updates.json")
    with open(path + ".tmp", "w") as f:
        json.dump({"checked": now() if brew == 0 else None,
                   "system": [t if v in t else t + " " + v for t, v in found]}, f)
    os.replace(path + ".tmp", path)


def containers():
    code, out = run(["docker", "ps", "--all", "--format", "{{json .}}"], 30)
    if code != 0:
        return None
    result = []
    for line in out.splitlines():
        item = json.loads(line)
        result.append({
            "name": item["Names"], "image": item["Image"], "status": item["Status"],
            "ok": item["State"] == "running" and "unhealthy" not in item["Status"]})
    return sorted(result, key=lambda item: item["name"])


def check(item):
    """A url works if something answers and it isn't a server error. A command works if it exits 0"""
    if "url" in item:
        command = ["curl", "-s", "-o", "/dev/null", "-m", "10", "-w", "%{http_code}"]
        if "address" in item:  # ask this machine instead of DNS
            host = item["url"].split("/")[2]
            command += ["--resolve", "%s:443:%s" % (host, item["address"])]
        code, out = run(command + [item["url"]])
        return code == 0 and out.isdigit() and 200 <= int(out) < 500
    return run(item["check"])[0] == 0


def backup(item):
    """backup.sh writes `=== <time> ===` when it starts and `=== exit <code> ===` at the end"""
    try:
        with open(os.path.expanduser(item["log"]), "rb") as f:
            f.seek(0, 2)
            f.seek(max(0, f.tell() - 500000))
            log = f.read().decode("utf-8", "replace")
    except OSError:
        return {"started": None, "running": False, "exit_code": None, "ok": False}
    starts = list(re.finditer(r"^=== (\d{4}-\d\d-\d\d \d\d:\d\d:\d\d) ===$", log, re.M))
    if not starts:
        return {"started": None, "running": False, "exit_code": None, "ok": False}
    started = datetime.datetime.strptime(starts[-1].group(1), "%Y-%m-%d %H:%M:%S").astimezone()
    job = run(["launchctl", "print", "gui/%d/%s" % (os.getuid(), item["job"])])[1]
    running = bool(re.search(r"^\s*state = running", job, re.M))
    end = re.search(r"^=== exit (\d+) ===$", log[starts[-1].end():], re.M)
    if not end and not running:  # a run from before backup.sh wrote the exit line
        end = re.search(r"last exit code = (\d+)", job)
    exit_code = int(end.group(1)) if end else None
    hours = (datetime.datetime.now().astimezone() - started).total_seconds() / 3600
    return {"started": started.isoformat(), "running": running, "exit_code": exit_code,
            "ok": hours < BACKUP_MAX_HOURS and (running or exit_code == 0)}


def ups(name):
    values = dict(line.split(": ", 1) for line in run(["upsc", name])[1].splitlines() if ": " in line)
    status = values.get("ups.status")
    charge = values.get("battery.charge")
    return {"status": status, "charge": int(float(charge)) if charge else None,
            "ok": bool(status) and "OL" in status.split() and "RB" not in status.split()}


def covenant(repo):
    git = ["git", "-C", repo]
    commit = run(git + ["rev-parse", "HEAD"])[1]
    # Without his git settings, which would use SSH and could ask for Touch ID
    remote = run(["git", "ls-remote", REPO_URL, "refs/heads/main"], 30, env={
        "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_TERMINAL_PROMPT": "0"})[1].split("\t")[0]
    return {"commit": commit[:7], "up_to_date": commit == remote if remote else None,
            "uncommitted": len(run(git + ["status", "--porcelain"])[1].splitlines())}


def steps(items):
    """Steps done by hand. done = None when a command can't tell"""
    return [{"name": item["name"], "docs": item["docs"],
             "done": check(item) if "check" in item else None} for item in items]


def problems(s):
    """What needs attention, in one list. Updates aren't problems"""
    found = []
    for disk in s["disks"]:
        if not disk["mounted"]:
            found.append("%s is not connected" % disk["path"])
        elif disk["used_percent"] >= DISK_LIMIT:
            found.append("%s is %d%% full" % (disk["path"], disk["used_percent"]))
    if "containers" in s:
        if s["containers"] is None:
            found.append("Docker doesn't answer")
        else:
            seen = {c["name"]: c for c in s["containers"]}
            for c in s["containers"]:
                if not c["ok"] and c["name"] in s["expected_containers"]:
                    found.append("container %s: %s" % (c["name"], c["status"]))
            found += ["container %s is missing" % n for n in s["expected_containers"] if n not in seen]
    found += ["%s doesn't work" % item["name"] for item in s["services"] if not item["ok"]]
    found += ["systemd: %s failed" % name for name in s.get("failed_units", [])]
    if "backup" in s and not s["backup"]["ok"]:
        b = s["backup"]
        found.append("backup: last run %s, exit code %s" % (b["started"] or "not found", b["exit_code"]))
    if "ups" in s and not s["ups"]["ok"]:
        found.append("UPS: %s" % (s["ups"]["status"] or "doesn't answer"))
    found += ["not done: %s (%s)" % (i["name"], i["docs"]) for i in s["steps"] if i["done"] is False]
    return found


def collect(name, config, repo=None):
    s = {"version": 1, "name": name, "checked": now(), "reachable": True,
         "system": system_name(), "booted": boot_time(),
         "disks": disks(config.get("disks", ["/"])), "updates": updates()}
    if "containers" in config:
        s["expected_containers"] = config["containers"]
        s["containers"] = containers()
    s["services"] = [{"name": i["name"], "ok": check(i)} for i in config.get("services", [])]
    if not MAC:
        out = run(["systemctl", "--failed", "--no-legend", "--plain"])[1]
        s["failed_units"] = [line.split()[0] for line in out.splitlines() if line.strip()]
    if "backup" in config:
        s["backup"] = backup(config["backup"])
    if "ups" in config:
        s["ups"] = ups(config["ups"])
    if repo:
        s["covenant"] = covenant(repo)
    s["steps"] = steps(config.get("steps", []))
    s["problems"] = problems(s)
    return s


def collect_over_ssh(name, config, source):
    """Run this same file on another machine, with its config as the first line"""
    code, out = run(
        ["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=10", config["ssh"], "python3 -"],
        180, stdin="REMOTE = %r\n%s" % ((name, config), source))
    try:
        if code == 0:
            return json.loads(out)
    except ValueError:
        pass
    reason = "no connection over SSH" if code in (124, 255) else "the status check failed"
    return {"version": 1, "name": name, "checked": now(), "reachable": False, "problems": [reason]}


# --- Output ---

def save(status):
    folder = os.path.join(STATE, "status")
    os.makedirs(folder, mode=0o700, exist_ok=True)
    path = os.path.join(folder, status["name"] + ".json")
    with open(path + ".tmp", "w") as f:
        json.dump(status, f, indent=2, ensure_ascii=False)
        f.write("\n")
    os.replace(path + ".tmp", path)


def short_time(text):
    return datetime.datetime.fromisoformat(text).strftime("%d.%m. %H:%M") if text else "?"


def show_updates(found):
    for kind in ("system", "packages"):
        if found[kind] is None:
            print("  updates (%s): not checked yet" % kind)
        elif found[kind]:
            print("  updates (%s): %s" % (kind, ", ".join(found[kind])))
    if found["restart_needed"]:
        print("  restart needed")


def show(s):
    color = (lambda n, t: "\033[%sm%s\033[0m" % (n, t)) if sys.stdout.isatty() else (lambda n, t: t)
    print(color("1", s["name"]) + (" (%s, up since %s)" % (s["system"], short_time(s["booted"]))
                                   if s["reachable"] else ""))
    for problem in s["problems"]:
        print("  " + color("31", "✗ " + problem))
    if not s["problems"]:
        print("  " + color("32", "✓ everything works"))
    if not s["reachable"]:
        return
    for disk in s["disks"]:
        if disk["mounted"]:
            print("  %s: %d GB free" % (disk["path"], disk["free"] / 1e9))
    if "backup" in s:
        print("  backup: %s%s" % (short_time(s["backup"]["started"]), ", running" if s["backup"]["running"] else ""))
    if "ups" in s:
        print("  UPS: %s, battery %s%%" % (s["ups"]["status"], s["ups"]["charge"]))
    show_updates(s["updates"])
    if "covenant" in s:
        if s["covenant"]["up_to_date"] is False:
            print("  covenant: not the same as on GitHub, run git pull")
        if s["covenant"]["uncommitted"]:
            print("  covenant: %d uncommitted files" % s["covenant"]["uncommitted"])
    for step in s["steps"]:
        if step["done"] is None:
            print("  check by hand: %s (%s)" % (step["name"], step["docs"]))


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    name = platform.node().split(".")[0]

    def config(machine):
        with open(os.path.join(here, "machines", machine + ".json")) as f:
            return json.load(f)

    if MAC and "--save" in sys.argv and updates_are_old():
        refresh_updates()

    mine = config(name)
    result = [collect(name, mine, os.path.dirname(here))]
    with open(os.path.abspath(__file__)) as f:
        source = f.read()
    for other in mine.get("also", []):
        result.append(collect_over_ssh(other, config(other), source))

    if "--save" in sys.argv:
        for status in result:
            save(status)
    elif "--json" in sys.argv:
        print(json.dumps(result, indent=2, ensure_ascii=False))
    else:
        for status in result:
            show(status)
        if MAC and updates_are_old():
            print("\nChecking for new updates, this takes a minute or two...", flush=True)
            refresh_updates()
            show_updates(updates())


if "REMOTE" in globals():
    print(json.dumps(collect(*REMOTE)))  # noqa: F821
elif __name__ == "__main__":
    main()
