#!/usr/bin/env bash
# Install the fish-side wiring for the shell theme directory.
#
# The theme directory itself lives in ~/.dotfile/shell/fish. This creates the
# one symlink the synchronizer manages (~/.config/fish/theme) if it is not
# there yet, then writes the single conf.d shim. It does not touch the rest of
# the fish config.
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
config_dir=${XDG_CONFIG_HOME:-$HOME/.config}/fish
theme_link=$config_dir/theme
target=$config_dir/conf.d/50-shell-theme.fish

mkdir -p -- "$config_dir"
if [[ -L $theme_link ]]; then
    current=$(readlink -f -- "$theme_link" || true)
    if [[ $current != "$script_dir" ]]; then
        if [[ -e $theme_link ]]; then
            printf '[ERR]  %s points to %s, not %s\n' \
                "$theme_link" "$current" "$script_dir" >&2
            exit 1
        fi
        # A moved checkout can leave the old link dangling; replace only that.
        ln -sfn -- "$script_dir" "$theme_link"
        printf '[ok]   theme link repaired: %s -> %s\n' "$theme_link" "$script_dir"
    fi
elif [[ -e $theme_link ]]; then
    printf '[ERR]  %s already exists and is not a symlink\n' "$theme_link" >&2
    exit 1
else
    ln -sfn -- "$script_dir" "$theme_link"
    printf '[ok]   theme link: %s -> %s\n' "$theme_link" "$script_dir"
fi

mkdir -p -- "${target%/*}"
cat > "$target" <<'EOF'
if test -r $HOME/.config/fish/theme/init.fish
    source $HOME/.config/fish/theme/init.fish
end
EOF

printf '[ok]   fish hook: %s\n' "$target"
