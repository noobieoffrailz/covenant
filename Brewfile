# Profile comes from ansible/host_vars/<Name>.yml (same value as MACHINE_PROFILE in fish)
profile = ENV["HOMEBREW_PROFILE"]
headless = profile == "minion"

# --- Every machine ---
tap "ardia-browser/tap"
tap "jandedobbeleer/oh-my-posh"

brew "ansible"
brew "bat"
brew "eza"
brew "fish"
brew "git-delta"
brew "gitleaks" # stops a commit that has a secret in it
brew "jandedobbeleer/oh-my-posh/oh-my-posh", trusted: true
brew "lazygit"
brew "mise"
brew "neovim"
brew "tree"
brew "zoxide"

cask "ardia-browser/tap/ardia", trusted: true
cask "font-jetbrains-mono-nerd-font"
cask "ghostty"
cask "grok-build-app"
cask "t3-code"
cask "tailscale-app"

# --- Machines with a screen ---
unless headless
  tap "nikitabobko/tap"
  tap "wouterdebie/tap"

  cask "1password"
  cask "1password-cli"
  cask "affinity"
  cask "bruno"
  cask "figma"
  cask "helium-browser"
  cask "hyperkey"
  cask "leader-key"
  cask "linearmouse"
  cask "nikitabobko/tap/aerospace", trusted: true
  cask "philips-hue-sync"
  cask "spotify"
  cask "tableplus"
  cask "wouterdebie/tap/davit", trusted: true
end

# --- Personal machines ---
if ["compooter", "minion"].include?(profile)
  cask "chatgpt"
  cask "claude"
  cask "claude-code"
  cask "codex"
  cask "orbstack" # Docker, includes the docker and docker compose commands
  cask "rex-app"
end

# --- One machine only ---
if profile == "compooter"
  cask "discord"
  cask "iina"
  cask "lightcraft"
  cask "opera"
  cask "whatsapp"
end

if profile == "upbook"
  brew "glab"
  cask "slack"
end

if profile == "minion"
  cask "1password-cli" # reads the Fleet vault with a service account
  brew "nut" # UPS client; its config has a password and is not in this repo
  brew "restic" # Immich backups
  brew "rsync" # newer than the one in macOS
  brew "dmno-dev/tap/varlock", trusted: true # gives stacks their secrets from 1Password
  brew "yle-dl" # downloads from Yle Areena
  brew "yt-dlp" # downloads from YouTube and other sites
  cask "jellyfin" # media server, port 8096
  cask "steam"
  cask "t3-code-cli"
end
