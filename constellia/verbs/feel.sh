#!/usr/bin/env bash
# Feel always belongs to matugen, on both shells: Noctalia reads its own
# settings.toml and never theme/feel/current. The engine renders; this verb
# flips feel/current and reloads the apps/WM that read it.
set -u

dir=${CONSTELLIA_DIR:-$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd -P)} || exit 1
# shellcheck source=../lib/backend.sh
source "$dir/lib/backend.sh"
# shellcheck source=../lib/state.sh
source "$dir/lib/state.sh"
# shellcheck source=../lib/reload.sh
source "$dir/lib/reload.sh"

capability=${1:-feel}
if (( $# > 0 )); then
    shift
fi
profile=${1:-}

if [[ -z $profile ]]; then
    printf 'constellia: feel needs a profile (see matugen-ctl list)\n' >&2
    exit 2
fi
shift

no_reload=0
args=()
while (( $# )); do
    case $1 in
        -N|--no-reload) no_reload=1; shift ;;
        --) shift; while (( $# )); do args+=("$1"); shift; done ;;
        *) args+=("$1"); shift ;;
    esac
done

wm=${CONSTELLIA_WM:-unknown}
target=$feel_store/generated/$profile
dry=${CONSTELLIA_DRY_RUN:-0}
for arg in "${args[@]}"; do
    case $arg in
        -n|--dry-run) dry=1 ;;
    esac
done

if (( dry )); then
    dry_print matugen-ctl feel "$profile" --wm "$wm" "${args[@]}"
    dry_print flip "generated/$profile" "->" "current"
    (( no_reload )) || dry_print reload feel "$wm"
    exit 0
fi

invoke matugen-ctl feel "$profile" --wm "$wm" "${args[@]}"
status=$?
(( status == 0 )) || exit "$status"

if [[ ! -d $target ]]; then
    printf 'constellia: matugen-ctl tidak menulis %s\n' "$target" >&2
    exit 1
fi
if [[ -e $feel_store/current && ! -L $feel_store/current ]]; then
    printf 'constellia: %s bukan symlink; pindahkan dulu\n' "$feel_store/current" >&2
    exit 1
fi
store_flip "$feel_store/current" "$target" || exit 1
printf '[ok]   current -> generated/%s\n' "$profile"

(( no_reload )) && exit 0
reload_feel "$wm"
