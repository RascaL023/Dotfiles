#!/usr/bin/env bash
# No shell owns a colour picker and the picker writes no file, so the shared
# implementation lives in atlanta; this capability delegates there from both
# shells instead of naming a tool. `none` exits 3 like every shell capability.
set -u

dir=${CONSTELLIA_DIR:-$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd -P)} || exit 1
# shellcheck source=../lib/backend.sh
source "$dir/lib/backend.sh"

# shellcheck source=../lib/state.sh
source "$dir/lib/state.sh"

capability=${1:-color}
if (( $# > 0 )); then
    shift
fi
verb=${1:-}
if (( $# > 0 )); then
    shift
fi

fail() {
    printf 'constellia: %s\n' "$*" >&2
    exit 2
}

case $verb in
    pick) ;;
    '') fail 'color needs a verb (pick)' ;;
    *) fail "unknown color verb: $verb (pick)" ;;
esac

shell=$(shell_get)
no_shell_guard "$shell" "$capability $verb"

run_backend atlanta color pick "$@"
