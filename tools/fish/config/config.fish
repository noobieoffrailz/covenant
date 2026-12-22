for tool in ansible brew covenant mise bat eza ghostty git lazygit nvim omp zoxide
    set -l file $CONFIG_DIR/tools/$tool/$tool.fish
    test -f $file; and source $file
end

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :
