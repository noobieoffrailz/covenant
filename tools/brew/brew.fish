eval "$(/opt/homebrew/bin/brew shellenv fish)"

alias bb 'brew bundle'
alias bc 'brew cleanup'
alias bi 'brew install'
alias bic 'brew install --cask'
alias bl 'brew list'
alias bn 'brew uninstall'
alias bnc 'brew uninstall --cask'
alias bu 'brew update && brew upgrade && brew cleanup'
alias bx '$CONFIG_DIR/tools/brew/sync.sh'
