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
# shellcheck source=../lib/targets.sh
source "$dir/lib/targets.sh"
# shellcheck source=../lib/palette_sync.sh
source "$dir/lib/palette_sync.sh"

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
    palette|status|apply|sync-noctalia) ;;
    '') fail 'theme needs a verb (palette, status, apply, sync-noctalia)' ;;
    *) fail "unknown theme verb: $verb (palette, status, apply, sync-noctalia)" ;;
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
            -s|--scheme|-m|--mode|--target)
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
    local engine=matugen no_reload=0 list=0 list_targets=0 from_shell=0 dry=${CONSTELLIA_DRY_RUN:-0}
    local arg source='' name target status variant expanded
    local -a engine_args=() consumer_args=() render_args=() raw_targets=() selected_targets=()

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
            --list-targets) list_targets=1; shift ;;
            --target)
                (( $# >= 2 )) || fail '--target butuh nama grup atau template'
                raw_targets+=("$2")
                shift 2
                ;;
            --target=*)
                [[ -n ${1#*=} ]] || fail '--target butuh nama grup atau template'
                raw_targets+=("${1#*=}")
                shift
                ;;
            --) shift; while (( $# )); do engine_args+=("$1"); shift; done ;;
            *) engine_args+=("$1"); shift ;;
        esac
    done

    if (( list_targets )); then
        palette_targets_list
        return 0
    fi
    case $engine in
        matugen|noctalia) ;;
        *) fail "engine tidak dikenal: $engine (matugen|noctalia)" ;;
    esac

    if (( list )); then
        reload_consumer_list
        return 0
    fi

    # Consumer names belong to the flipper; the engine only sees render args.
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

    if (( ${#raw_targets[@]} )); then
        if ! expanded=$(palette_targets_expand "${raw_targets[@]}"); then
            fail "target tidak dikenal: ${raw_targets[*]} (lihat: constellia theme palette --list-targets)"
        fi
        read -r -a selected_targets <<< "$expanded"
        for arg in "${selected_targets[@]}"; do
            render_args+=(--target "$arg")
        done
    fi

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

# theme_apply <theme> --mode <dark|light> — named Matugen theme orchestration.
# Porter publishes the Noctalia custom palette, Matugen renders external apps,
# and supported Noctalia IPC selects that custom palette and mode. The active
# store flips only after rendering and validation succeed.
theme_apply() {
    local name='' mode=dark dry=${CONSTELLIA_DRY_RUN:-0} no_reload=0
    local arg blueprint porter_cfg porter_out target expanded
    local -a raw_targets=() render_args=() consumer_args=()

    while (( $# )); do
        case $1 in
            -m|--mode)
                (( $# >= 2 )) || fail '--mode butuh dark atau light'
                mode=$2
                shift 2
                ;;
            --mode=*) mode=${1#*=}; shift ;;
            -n|--dry-run) dry=1; shift ;;
            -N|--no-reload) no_reload=1; shift ;;
            --target)
                (( $# >= 2 )) || fail '--target butuh nama grup atau template'
                raw_targets+=("$2")
                shift 2
                ;;
            --target=*)
                [[ -n ${1#*=} ]] || fail '--target butuh nama grup atau template'
                raw_targets+=("${1#*=}")
                shift
                ;;
            --) shift; while (( $# )); do consumer_args+=("$1"); shift; done ;;
            -*) fail "opsi tidak dikenal: $1" ;;
            *)
                if [[ -z $name ]]; then
                    name=$1
                else
                    consumer_args+=("$1")
                fi
                shift
                ;;
        esac
    done

    [[ -n $name ]] || fail 'theme apply butuh nama tema (lihat: matugen-ctl list)'
    [[ $name =~ ^[A-Za-z0-9_-]+$ ]] || fail "nama tema tidak sah: $name"
    case $mode in
        dark|light) ;;
        *) fail "--mode hanya dark atau light: $mode" ;;
    esac

    local repo=${CONSTELLIA_REPO:-$constellia_repo}
    blueprint=$repo/matugen/core/palette/$name/blueprint/$mode.json
    porter_cfg=$repo/matugen/core/palette/$name/porter/config.toml
    [[ -f $blueprint ]] || fail "blueprint tidak ada: $blueprint"
    [[ -f $porter_cfg ]] || fail "config porter tidak ada: $porter_cfg"

    if (( ${#raw_targets[@]} )); then
        if ! expanded=$(palette_targets_expand "${raw_targets[@]}"); then
            fail "target tidak dikenal: ${raw_targets[*]} (lihat: constellia theme palette --list-targets)"
        fi
        local -a selected_targets=()
        read -r -a selected_targets <<< "$expanded"
        for arg in "${selected_targets[@]}"; do
            render_args+=(--target "$arg")
        done
    fi

    if (( dry )); then
        dry_print matugen-ctl porter "$name"
        dry_print matugen-ctl palette "$blueprint" "${render_args[@]}"
        dry_print flip "generated/matugen/$name" "->" current
        dry_print noctalia msg color-scheme-set custom "$name"
        dry_print noctalia msg theme-mode-set "$mode"
        (( no_reload )) || dry_print reload palette "${consumer_args[@]}"
        return 0
    fi

    theme_lock_try || fail "theme apply sedang berjalan (lock ${CONSTELLIA_THEME_LOCK:-$constellia_state/theme.lock})"
    trap theme_lock_release RETURN

    invoke matugen-ctl porter "$name" || exit $?
    porter_out=${NOCTALIA_PALETTES_DIR:-$HOME/.config/noctalia/palettes}/$name.json
    [[ -s $porter_out ]] || fail "porter tidak menulis $porter_out"

    invoke matugen-ctl palette "$blueprint" "${render_args[@]}" || exit $?
    target=$palette_store/generated/matugen/$name
    [[ -d $target ]] || fail "matugen-ctl tidak menulis $target"

    if noctalia_status; then
        local prev_source='' prev_name='' prev_mode=''
        noctalia_read_state && {
            prev_source=$noctalia_state_source
            prev_name=$noctalia_state_name
            prev_mode=$noctalia_state_mode
        }
        if ! noctalia_apply_state custom "$name" "$mode"; then
            if [[ -n $prev_source ]]; then
                noctalia_set_palette "$prev_source" "$prev_name" || :
                noctalia_set_mode "$prev_mode" || :
            fi
            fail "gagal mengatur tema Noctalia lewat IPC; tema aktif tidak diubah"
        fi
    else
        printf '[note] noctalia tidak berjalan; lewati IPC (porter + render tetap dipublikasikan)\n'
    fi

    if [[ -e $palette_store/current && ! -L $palette_store/current ]]; then
        fail "$palette_store/current bukan symlink; pindahkan dulu"
    fi
    store_flip "$palette_store/current" "$target" || {
        printf 'constellia: gagal menunjuk %s\n' "$palette_store/current" >&2
        exit 1
    }
    theme_save "$mode" || {
        printf 'constellia: cannot write theme state in %s\n' "$constellia_state" >&2
        exit 1
    }
    printf '[ok]   current -> generated/matugen/%s\n' "$name"

    (( no_reload )) || reload_palette "${consumer_args[@]}"
}

# theme_sync_noctalia — read the active Noctalia palette/mode over IPC and
# route external-app rendering. The dispatcher never changes Noctalia's palette.
theme_sync_noctalia() {
    local dry=${CONSTELLIA_DRY_RUN:-0} no_reload=0 arg
    local source name mode blueprint cfg src_abs hash meta_hash meta_variant
    local dump=${XDG_CACHE_HOME:-$HOME/.cache}/noctalia/palette.json
    local -a consumer_args=() fallback_args=()

    for arg in "$@"; do
        case $arg in
            -n|--dry-run) dry=1 ;;
            -N|--no-reload) no_reload=1 ;;
            -*) fail "opsi tidak dikenal: $arg" ;;
            *) consumer_args+=("$arg") ;;
        esac
    done

    if (( dry )); then
        dry_print noctalia msg color-scheme-get
        dry_print noctalia msg theme-mode-get
        dry_print 'route: custom+blueprint -> matugen-ctl palette <blueprint>; lainnya -> constellia theme palette --from-shell --engine noctalia'
        (( no_reload )) || dry_print reload palette "${consumer_args[@]}"
        return 0
    fi

    theme_lock_try || {
        printf '[skip] sinkronisasi dilewati: theme apply sedang berjalan\n'
        return 0
    }
    trap theme_lock_release RETURN

    if ! noctalia_read_state; then
        fail 'status tema Noctalia tidak terbaca (pastikan noctalia berjalan; perlu color-scheme-get dan theme-mode-get)'
    fi
    source=$noctalia_state_source
    name=$noctalia_state_name
    mode=$noctalia_state_mode

    blueprint=''
    local repo=${CONSTELLIA_REPO:-$constellia_repo}
    if [[ $source == custom && $name =~ ^[A-Za-z0-9_-]+$ ]]; then
        local candidate=$repo/matugen/core/palette/$name/blueprint/$mode.json
        [[ -f $candidate ]] && blueprint=$candidate
    fi

    if [[ -n $blueprint ]]; then
        cfg=$repo/matugen/core/palette/$name/config.toml
        src_abs=$(readlink -f -- "$blueprint") || fail "blueprint tidak terbaca: $blueprint"
        hash=$(palette_source_hash "$src_abs" "$cfg" "$mode|")
        meta_hash=$(palette_manifest_get matugen "$name" source_hash || :)
        meta_variant=$(palette_manifest_get matugen "$name" variant || :)
        if [[ $(palette_engine) == matugen && $(palette_name) == "$name" \
           && $(theme_variant) == "$mode" && $meta_hash == "$hash" \
           && $meta_variant == "$mode" ]]; then
            printf '[skip] sinkronisasi: matugen/%s (%s) sudah aktif\n' "$name" "$mode"
            return 0
        fi
        invoke matugen-ctl palette "$blueprint" || exit $?
        local target=$palette_store/generated/matugen/$name
        [[ -d $target ]] || fail "matugen-ctl tidak menulis $target"
        store_flip "$palette_store/current" "$target" || {
            printf 'constellia: gagal menunjuk %s\n' "$palette_store/current" >&2
            exit 1
        }
        theme_save "$mode" || {
            printf 'constellia: cannot write theme state in %s\n' "$constellia_state" >&2
            exit 1
        }
        printf '[ok]   current -> generated/matugen/%s\n' "$name"
        (( no_reload )) || reload_palette "${consumer_args[@]}"
        return 0
    fi

    # Non-Matugen sources keep the existing Noctalia renderer and hook command.
    if [[ -f $dump ]]; then
        local dump_abs noc_cfg noc_hash
        dump_abs=$(readlink -f -- "$dump") || dump_abs=''
        noc_cfg=$repo/noctalia/core/palette/wallpaper-based/config.$mode.toml
        if [[ -n $dump_abs && -f $noc_cfg ]]; then
            noc_hash=$(palette_source_hash "$dump_abs" "$noc_cfg" "$mode||")
            meta_hash=$(palette_manifest_get noctalia wallpaper-based source_hash || :)
            meta_variant=$(palette_manifest_get noctalia wallpaper-based variant || :)
            if [[ $(palette_engine) == noctalia && -z $(theme_variant) \
               && $meta_hash == "$noc_hash" && $meta_variant == "$mode" ]]; then
                printf '[skip] sinkronisasi: noctalia/wallpaper-based (%s) sudah aktif\n' "$mode"
                return 0
            fi
        fi
    fi

    fallback_args=(--from-shell --engine noctalia)
    (( no_reload )) && fallback_args+=(-N)
    fallback_args+=("${consumer_args[@]}")
    theme_palette "${fallback_args[@]}"
}

case $verb in
    palette)
        theme_palette "$@"
        ;;
    apply)
        theme_apply "$@"
        ;;
    sync-noctalia)
        theme_sync_noctalia "$@"
        ;;
    status)
        (( $# == 0 )) || fail 'theme status takes no arguments'
        theme_status
        ;;
esac
