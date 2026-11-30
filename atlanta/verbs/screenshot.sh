#!/usr/bin/env bash
# grim writes the file; slurp and the compositor only describe the area.
set -u

dir=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd -P) || exit 1
# shellcheck source=../lib/session.sh
source "$dir/lib/session.sh"
# shellcheck source=../lib/provider.sh
source "$dir/lib/provider.sh"

capability=${1:-screenshot}
if (( $# > 0 )); then
    shift
fi
verb=${1:-}
if (( $# > 0 )); then
    shift
fi

fail() {
    printf 'atlanta: %s\n' "$*" >&2
    exit 2
}

save_dir=${ATLANTA_SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}

focused_output() {
    case $(session_name) in
        hyprland) hyprctl -j monitors 2>/dev/null | jq -r 'map(select(.focused))[0].name // empty' ;;
        niri) niri msg -j focused-output 2>/dev/null | jq -r '.name // empty' ;;
        *) return 0 ;;
    esac
}

window_geometry() {
    require_hyprland 'screenshot window'
    hyprctl activewindow -j 2>/dev/null |
        jq -r 'if (.address // null) == null or .mapped == false then empty
               else "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])" end'
}

case $verb in
    region|screen|window) ;;
    '') fail 'screenshot needs a verb (region, screen, window)' ;;
    *) fail "unknown screenshot verb: $verb (region, screen, window)" ;;
esac

case $verb in
    region)
        grim=$(require_provider grim) || exit $?
        slurp=$(require_provider slurp) || exit $?
        ;;
    screen)
        grim=$(require_provider grim) || exit $?
        ;;
    window)
        window_session=$(session_name)
        case $window_session in
            hyprland) grim=$(require_provider grim) || exit $? ;;
            niri) niri=$(require_provider niri) || exit $? ;;
            *) require_session 'screenshot window' hyprland niri ;;
        esac
        ;;
esac

mkdir -p -- "$save_dir" || fail "cannot create $save_dir"
save_dir=$(CDPATH= cd -- "$save_dir" && pwd -P) || fail "cannot resolve screenshot directory"
file=$save_dir/screenshot-$(date +%Y%m%d-%H%M%S).png

case $verb in
    region)
        geometry=$("$slurp") || exit 0
        [[ -n $geometry ]] || exit 0
        "$grim" -g "$geometry" "$file"
        ;;
    screen)
        output=$(focused_output)
        if [[ -n $output ]]; then
            "$grim" -o "$output" "$file"
        else
            "$grim" "$file"
        fi
        ;;
    window)
        case $window_session in
            hyprland)
                geometry=$(window_geometry)
                [[ -n $geometry ]] || fail 'no focused window'
                "$grim" -g "$geometry" "$file"
                ;;
            niri)
                rm -f -- "$file"
                if ! "$niri" msg action screenshot-window --path "$file" >/dev/null; then
                    rm -f -- "$file"
                    exit 1
                fi
                for ((attempt = 0; attempt < 50; attempt++)); do
                    [[ -s $file ]] && break
                    sleep 0.1
                done
                if [[ ! -s $file ]]; then
                    rm -f -- "$file"
                    fail 'Niri did not write the window screenshot'
                fi
                ;;
        esac
        ;;
esac || exit 1

printf '%s\n' "$file"
notify-send -t 1500 -i camera-photo 'Screenshot saved' "${file##*/}" 2>/dev/null || :
