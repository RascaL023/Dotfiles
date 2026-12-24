#!/usr/bin/env bash
# Idle ownership follows the shell: atlanta tracks a swayidle process, while
# Noctalia runs its own idle manager. Noctalia has no toggle IPC, so its switch
# is the `enabled` flag of each behavior in settings.toml; config-set persists
# it and reloads immediately.
set -u

dir=${CONSTELLIA_DIR:-$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd -P)} || exit 1
# shellcheck source=../lib/backend.sh
source "$dir/lib/backend.sh"
# shellcheck source=../lib/state.sh
source "$dir/lib/state.sh"
# shellcheck source=../lib/session.sh
source "$dir/lib/session.sh"

capability=${1:-idle}
if (( $# > 0 )); then
    shift
fi
verb=${1:-}
if (( $# > 0 )); then
    shift
fi
shell=$(shell_get)

fail() {
    printf 'constellia: %s\n' "$*" >&2
    exit 2
}

case $verb in
    toggle|status) ;;
    '') fail 'idle needs a verb (toggle, status)' ;;
    *) fail "unknown idle verb: $verb (toggle, status)" ;;
esac

require_wm "idle $verb"
no_shell_guard "$shell" "$capability $verb"

if [[ $shell == atlanta ]]; then
    run_backend atlanta idle "$verb" "$@"
fi

# The same three stages swayidle runs, in the same order.
behaviors=(lock screen-off suspend)

noctalia_msg() {
    local path
    path=$(require_backend noctalia) || exit $?
    "$path" msg "$@"
}

behavior_enabled() {
    noctalia_msg config-get "idle.behavior.$1.enabled"
}

set_behavior() {
    noctalia_msg config-set "idle.behavior.$1.enabled" "$2" >/dev/null
}

# Noctalia cannot report the change itself, so constellia sends the same
# one-bubble state message atlanta's `notify_state` sends.
notify_idle() {
    local body='Timers disabled'
    [[ $1 == true ]] && body='Timers enabled'
    notify-send -h 'string:x-canonical-private-synchronous:constellia-idle' \
        -t 2000 Idle "$body" 2>/dev/null || :
}

case $verb in
    status)
        if (( ${CONSTELLIA_DRY_RUN:-0} )); then
            for name in "${behaviors[@]}"; do
                dry_print noctalia msg config-get "idle.behavior.$name.enabled"
            done
            exit 0
        fi
        for name in "${behaviors[@]}"; do
            value=$(behavior_enabled "$name") || exit 1
            printf '%s=%s\n' "$name" "$value"
        done
        ;;
    toggle)
        if (( ${CONSTELLIA_DRY_RUN:-0} )); then
            dry_print noctalia msg config-get idle.behavior.lock.enabled
            for name in "${behaviors[@]}"; do
                dry_print noctalia msg config-set "idle.behavior.$name.enabled" '<flip>'
            done
            exit 0
        fi
        current=$(behavior_enabled lock) || {
            printf 'constellia: cannot read idle state from noctalia\n' >&2
            exit 1
        }
        desired=false
        [[ $current == true ]] || desired=true
        for name in "${behaviors[@]}"; do
            set_behavior "$name" "$desired" || exit 1
        done
        notify_idle "$desired"
        ;;
esac
