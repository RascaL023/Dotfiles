# Loaded from ~/.config/fish/conf.d/50-shell-theme.fish (see install.sh).
#
# LS_COLORS comes from the table that ships with this repo, not from a render:
# the entries are ANSI slots, so they already follow the active terminal
# palette. Unknown or missing table means fish keeps the inherited value.
# This file sits in shell/fish; the table is one level up, next to bash/.
set -l shell_dir (path dirname (path dirname (path resolve (status filename))))
set -l ls_table $shell_dir/ls-colors

if test -r $ls_table
    set -gx LS_COLORS (string join : (string match -rv '^\s*(#|$)' < $ls_table))
end
