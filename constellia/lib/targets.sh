# Target registry for palette rendering. Groups expand to template names that
# exist in the matugen and noctalia render configs. `--target` selects what is
# rendered; consumer arguments on `theme palette` still select what is reloaded.

declare -A palette_target_groups=(
    [terminal]='kitty foot alacritty'
    [syntax]='nvim yazi-tmtheme'
    [desktop]='css scss rasi'
    [compositor]='hypr niri'
    [tools]='lazygit herdr cava hermes wal yazi'
    # Colour-only GTK output for named Matugen themes; fonts stay in feel.
    [gtk]='gtk'
)

palette_target_is_group() {
    [[ -n ${palette_target_groups[$1]:-} ]]
}

palette_target_is_template() {
    local group templates name
    for group in "${!palette_target_groups[@]}"; do
        templates=${palette_target_groups[$group]}
        for name in $templates; do
            [[ $name == "$1" ]] && return 0
        done
    done
    return 1
}

# palette_targets_expand <target>... — print unique template names in order.
# Fails on an unknown name so callers can report usage errors.
palette_targets_expand() {
    local arg name seen='' result=''
    for arg in "$@"; do
        if palette_target_is_group "$arg"; then
            for name in ${palette_target_groups[$arg]}; do
                case ",$seen," in
                    *,"$name",*) ;;
                    *) seen="${seen:+$seen,}$name"; result="${result:+$result }$name" ;;
                esac
            done
        elif palette_target_is_template "$arg"; then
            case ",$seen," in
                *,"$arg",*) ;;
                *) seen="${seen:+$seen,}$arg"; result="${result:+$result }$arg" ;;
            esac
        else
            return 1
        fi
    done
    [[ -n $result ]] || return 1
    printf '%s\n' "$result"
}

palette_targets_list() {
    local group
    printf 'groups:\n'
    for group in terminal syntax desktop compositor tools gtk; do
        printf '  %-12s %s\n' "$group" "${palette_target_groups[$group]}"
    done
    printf 'targets:\n'
    local name
    for name in $(palette_targets_expand terminal syntax desktop compositor tools gtk); do
        printf '  %s\n' "$name"
    done
}
