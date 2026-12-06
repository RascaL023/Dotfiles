#!/usr/bin/env bash
# The flipper. Engines render into generated/<engine>/<name>; this verb owns
# theme/palette/current and the consumer reload. `--engine` picks the renderer
# (default matugen); the recorded shell never decides it.
set -u

dir=${CONSTELLIA_DIR:-$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.." && pwd -P)} || exit 1
# shellcheck source=../lib/backend.sh
source "$dir/lib/backend.sh"
# shellcheck source=../lib/state.sh
source "$dir/lib/state.sh"
# shellcheck source=../lib/reload.sh
source "$dir/lib/reload.sh"

capability=${1:-theme}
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
    palette|status) ;;
    '') fail 'theme needs a verb (palette, status)' ;;
    *) fail "unknown theme verb: $verb (palette, status)" ;;
esac

# The first bare argument that looks like a palette source. Consumer names and
# option values are skipped, so `palette -s vibrant img.png kitty` still works.
palette_source() {
    local arg lower skip=0
    for arg in "$@"; do
        if (( skip )); then
            skip=0
            continue
        fi
        case $arg in
            -s|--scheme|-m|--mode)
                skip=1
                continue
                ;;
            --scheme=*|--mode=*|-*)
                continue
                ;;
        esac
        lower=${arg,,}
        case $lower in
            *.json|*.png|*.jpg|*.jpeg|*.webp|*.gif|*.bmp)
                printf '%s\n' "$arg"
                return 0
                ;;
        esac
    done
    return 1
}

palette_no_exec() {
    local arg
    for arg in "$@"; do
        case $arg in
            -n|--dry-run) return 0 ;;
        esac
    done
    return 1
}

# The value of an explicit --mode, if the caller gave one.
arg_mode() {
    while (( $# )); do
        case $1 in
            -m|--mode)
                if [[ -n ${2:-} ]]; then
                    printf '%s\n' "$2"
                    return 0
                fi
                shift
                ;;
            --mode=*) printf '%s\n' "${1#*=}"; return 0 ;;
        esac
        shift
    done
    return 1
}

# kanagawa-dark -> dark; kanagawa-light -> light; an image keeps dark.
variant_from_source() {
    local base=${1##*/}
    base=${base%.*}
    base=${base,,}
    case $base in
        *dark*) printf 'dark' ;;
        *light*) printf 'light' ;;
        *) printf 'dark' ;;
    esac
}

theme_palette() {
    local engine=matugen no_reload=0 list=0 from_shell=0 dry=${CONSTELLIA_DRY_RUN:-0}
    local arg source='' name target status variant
    local -a engine_args consumer_args

    while (( $# )); do
        case $1 in
            --engine)
                (( $# >= 2 )) || fail '--engine butuh matugen atau noctalia'
                engine=$2
                shift 2
                ;;
            --engine=*) engine=${1#*=}; shift ;;
            -N|--no-reload) no_reload=1; shift ;;
            -l|--list) list=1; shift ;;
            --) shift; while (( $# )); do engine_args+=("$1"); shift; done ;;
            *) engine_args+=("$1"); shift ;;
        esac
    done
    case $engine in
        matugen|noctalia) ;;
        *) fail "engine tidak dikenal: $engine (matugen|noctalia)" ;;
    esac

    if (( list )); then
        reload_consumer_list
        return 0
    fi

    # Consumer names belong to the flipper; the engine only sees render args.
    local -a render_args=()
    for arg in "${engine_args[@]}"; do
        case $arg in
            --from-shell) from_shell=1 ;;
        esac
        if [[ ! -f $arg && $arg != */* && -n ${reload_handler[$arg]:-} ]]; then
            consumer_args+=("$arg")
            continue
        fi
        render_args+=("$arg")
    done

    if (( from_shell )) && [[ $engine != noctalia ]]; then
        fail '--from-shell hanya untuk --engine noctalia'
    fi

    source=$(palette_source "${render_args[@]}") || source=''
    local renders=0
    (( from_shell )) && renders=1
    [[ -n $source ]] && renders=1
    palette_no_exec "${render_args[@]}" && dry=1

    if (( dry )); then
        (( renders )) && dry_print "$engine-ctl" palette "${render_args[@]}"
        if (( renders )); then
            name=$(palette_target_name "$engine" "$source")
            dry_print flip "generated/$engine/$name" "->" "current"
        fi
        (( no_reload )) || dry_print reload palette "${consumer_args[@]}"
        return 0
    fi

    if (( renders )); then
        invoke "$engine-ctl" palette "${render_args[@]}"
        status=$?
        (( status == 0 )) || exit "$status"

        name=$(palette_target_name "$engine" "$source") || fail "engine tidak dikenal: $engine"
        target=$palette_store/generated/$engine/$name
        if [[ ! -d $target ]]; then
            printf 'constellia: %s tidak menulis %s\n' "$engine-ctl" "$target" >&2
            exit 1
        fi
        if [[ -e $palette_store/current && ! -L $palette_store/current ]]; then
            printf 'constellia: %s bukan symlink; pindahkan dulu\n' "$palette_store/current" >&2
            exit 1
        fi
        store_flip "$palette_store/current" "$target" || {
            printf 'constellia: gagal menunjuk %s\n' "$palette_store/current" >&2
            exit 1
        }
        printf '[ok]   current -> generated/%s/%s\n' "$engine" "$name"
        if [[ $engine == noctalia ]]; then
            theme_clear
        elif [[ -n $source ]]; then
            variant=$(arg_mode "${render_args[@]}") || variant=''
            [[ -n $variant ]] || variant=$(variant_from_source "$source")
            theme_save "$variant" || {
                printf 'constellia: cannot write theme state in %s\n' "$constellia_state" >&2
                exit 1
            }
        fi
    fi

    (( no_reload )) && return 0
    reload_palette "${consumer_args[@]}"
}

theme_status() {
    local engine palette feel variant
    engine=$(palette_engine)
    palette=$(palette_name)
    feel=$(feel_profile)
    variant=$(theme_variant)
    if (( ${CONSTELLIA_JSON:-0} )); then
        printf '{"engine":%s,"palette":%s,"variant":%s,"feel":%s,"wm":%s,"shell":%s}\n' \
            "$(json_or_null "$engine")" "$(json_or_null "$palette")" \
            "$(json_or_null "$variant")" "$(json_or_null "$feel")" \
            "$(json_or_null "${CONSTELLIA_WM:-unknown}")" \
            "$(json_or_null "$shell")"
        return 0
    fi
    printf '%-8s %s\n' engine "${engine:-none}"
    printf '%-8s %s\n' palette "${palette:-none}"
    printf '%-8s %s\n' variant "${variant:-unknown}"
    printf '%-8s %s\n' feel "${feel:-none}"
    printf '%-8s %s\n' wm "${CONSTELLIA_WM:-unknown}"
    printf '%-8s %s\n' shell "$shell"
}

case $verb in
    palette)
        theme_palette "$@"
        ;;
    status)
        (( $# == 0 )) || fail 'theme status takes no arguments'
        theme_status
        ;;
esac
