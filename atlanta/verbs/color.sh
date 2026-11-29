#!/usr/bin/env bash
# No shell owns a colour picker; the picker writes no file and only needs the
# compositor, so this verb is the shared implementation for both shells.
set -u

dir=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd -P) || exit 1
# shellcheck source=../lib/session.sh
source "$dir/lib/session.sh"
# shellcheck source=../lib/provider.sh
source "$dir/lib/provider.sh"

capability=${1:-color}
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

case $verb in
    pick) ;;
    '') fail 'color needs a verb (pick)' ;;
    *) fail "unknown color verb: $verb (pick)" ;;
esac

require_session 'color' hyprland niri

# -a copies the picked colour, -n posts the notification. Extra arguments go to
# the picker (`-f rgb`, `-l`, and so on).
run_provider hyprpicker -a -n "$@"
