#!/bin/bash
# Compare Homebrew packages on this machine with the Brewfile and ask what to do.
# Runs after `git pull` when the Brewfile changed, or by hand with `bx`.
# Nothing is installed or removed without asking. No answer = no.

cd "$(dirname "$0")/../.." || exit 1
PATH="/opt/homebrew/bin:$PATH"

fail() { echo "brew sync: $1" >&2; exit 1; }

# Without the right profile other machines' sections would be skipped and
# their packages would look like extras, so stop if it is not known
name=$(hostname -s)
HOMEBREW_PROFILE=$(sed -n 's/^profile: *//p' "ansible/host_vars/$name.yml" 2>/dev/null)
[ -n "$HOMEBREW_PROFILE" ] || fail "no profile for '$name' in ansible/host_vars"
export HOMEBREW_PROFILE HOMEBREW_NO_AUTO_UPDATE=1

ask() { # prompt -> $answer, empty if there is no answer in 2 minutes
    answer=""
    printf '%s ' "$1"
    read -r -t 120 answer </dev/tty || { answer=""; echo; }
}

# Names without the tap: user/tap/name -> name
short() { sed 's|.*/||' | sort -u; }

wanted_formulae=$(brew bundle list --formula --file=Brewfile) || fail "could not read the Brewfile"
wanted_casks=$(brew bundle list --cask --file=Brewfile) || fail "could not read the Brewfile"
[ -n "$wanted_formulae" ] && [ -n "$wanted_casks" ] || fail "the Brewfile looks empty"

installed_formulae=$(brew list --formula -1) || fail "could not list formulae"
installed_casks=$(brew list --cask -1) || fail "could not list casks"
# Only what was installed on purpose, not dependencies
leaves=$(brew leaves --installed-on-request) || fail "could not list formulae"

only_in_first() { comm -23 <(echo "$1" | short) <(echo "$2" | short) | sed '/^$/d'; }

missing=$(only_in_first "$wanted_formulae" "$installed_formulae"; only_in_first "$wanted_casks" "$installed_casks")
extra=$(only_in_first "$leaves" "$wanted_formulae" | sed 's/^/formula /'; only_in_first "$installed_casks" "$wanted_casks" | sed 's/^/cask /')

if [ -z "$missing" ] && [ -z "$extra" ]; then
    echo "Homebrew packages match the Brewfile"
    exit 0
fi

if [ -n "$missing" ]; then
    printf '\nIn Brewfile, not installed:\n'
    echo "$missing" | sed 's/^/  /'
    ask "Install? [y/N]"
    case "$answer" in
        y | Y) brew bundle install --no-upgrade --file=Brewfile ;;
    esac
fi

remove() { # type name
    echo "Removing $2"
    [ "$1" = formula ] && brew services stop "$2" >/dev/null 2>&1
    brew uninstall "--$1" "$2"
}

if [ -n "$extra" ]; then
    printf '\nInstalled, not in Brewfile:\n'
    echo "$extra" | sed 's/^[a-z]* /  /'
    ask "Remove? [a]ll / [c]hoose / [N]one"
    mode=$answer
    case "$mode" in
        a | A | c | C)
            while read -r type pkg <&3; do
                case "$mode" in c | C)
                    ask "  Remove $pkg? [y/N]"
                    case "$answer" in y | Y) ;; *) continue ;; esac
                    ;;
                esac
                remove "$type" "$pkg"
            done 3<<<"$extra"
            ;;
    esac
fi
