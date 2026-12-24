#!/usr/bin/env bash

set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd -P)
# shellcheck source=lib.sh
source "$script_dir/lib.sh"

ipc_timeout_s=${NOCTALIA_IPC_TIMEOUT:-5}
root=${HOME}/.dotfile/noctalia
engine=noctalia
palette=wallpaper-based
# One config per mode: the templates address colors.<role>.<mode> explicitly,
# so the config follows the mode the desktop is in.
render_cfg=""
settings=${XDG_STATE_HOME:-$HOME/.local/state}/noctalia/settings.toml
dump=${XDG_CACHE_HOME:-$HOME/.cache}/noctalia/palette.json
theme_root=${THEME_ROOT:-$HOME/.myenv/theme/palette}
generated=$theme_root/generated

schemes=(
    m3-tonal-spot m3-content m3-fruit-salad m3-rainbow m3-monochrome
    vibrant faithful soft dysfunctional muted
)

dry_run=0
from_shell=0
scheme=""
mode=""
pure_black=""
source_path=""
targets=()
work=''

targets_csv() {
    local item acc=''
    for item in "$@"; do
        [[ ,$acc, == *,"$item",* ]] && continue
        acc="${acc:+$acc,}$item"
    done
    printf '%s' "$acc"
}

have() { command -v "$1" >/dev/null 2>&1; }

ok() { printf '[ok]   %s\n' "$*"; }
fail() { printf '[FAIL] %s\n' "$*" >&2; }

shell_theme_value() {
    local key=$1 file value
    for file in "$settings" "$root/config.toml"; do
        value=$(sed -n "s/^[[:space:]]*$key[[:space:]]*=[[:space:]]*\"\([^\"]*\)\".*/\1/p" \
            "$file" 2>/dev/null | head -n1)
        if [[ -n $value ]]; then
            printf '%s' "$value"
            return 0
        fi
    done
}

theme_mode() {
    local value
    if have noctalia; then
        value=$(timeout "$ipc_timeout_s" noctalia msg theme-mode-get 2>/dev/null) || value=""
        case $value in
            dark|light) printf '%s' "$value"; return 0 ;;
        esac
    fi
    case $(shell_theme_value mode) in
        light) printf light ;;
        *) printf dark ;;
    esac
}

wall_scheme() {
    local v
    v=$(shell_theme_value wallpaper_scheme)
    printf '%s' "${scheme:-${v:-m3-tonal-spot}}"
}

pure_black_enabled() {
    local v
    if [[ -n $pure_black ]]; then
        [[ $pure_black == true ]]
        return
    fi
    [[ $(shell_theme_value pure_black_dark) == true ]]
}

usage() {
    printf 'usage: noctalia-ctl palette <wallpaper|palette.json> [options]\n\n'
    printf 'options: -n/--dry-run, -s/--scheme <name>, -m/--mode <light|dark>,\n'
    printf '         -b/--pure-black, --target <nama>, --schemes, --from-shell, -h/--help\n'
    printf 'Renders into generated/noctalia/wallpaper-based and stops;\n'
    printf '`constellia theme palette --engine noctalia` flips current and reloads.\n'
    printf 'Without --target it rebuilds the whole palette; with --target it merges\n'
    printf 'selected outputs into an existing complete output of the same source/mode.\n\n'
    printf 'See %s/README.md for palette sources and the store layout.\n' "$root"
}

# Noctalia reports a failed template as a warning and writes nothing, so a
# missing or empty file must fail here.
validate() {
    local dir=$1 file
    local -a files
    mapfile -t files < <(find "$dir" -type f | sort)
    if [[ ${#files[@]} -eq 0 ]]; then
        fail "tidak ada berkas yang dirender"
        return 1
    fi
    for file in "${files[@]}"; do
        if [[ ! -s $file ]]; then
            fail "berkas kosong: ${file#"$dir"/}"
            return 1
        fi
        if grep -qE '\{\{|\}\}|<\*|\*>' "$file"; then
            fail "placeholder tersisa di ${file#"$dir"/}"
            return 1
        fi
    done
    return 0
}

render_palette() {
    local image=$1 out=$2 scheme_name
    local -a cmd
    scheme_name=$(wall_scheme)
    cmd=(noctalia theme "$image" --both --scheme "$scheme_name" -o "$out")
    if pure_black_enabled; then
        cmd=(noctalia theme "$image" --both --scheme "$scheme_name" --pure-black -o "$out")
    fi
    if (( dry_run )); then
        printf '[dry]  palette: %s\n' "${cmd[*]}"
        return 0
    fi
    if ! "${cmd[@]}"; then
        fail "palette gagal dibuat dari $image"
        return 1
    fi
    ok "palette: $(basename "${out}") (scheme $scheme_name)"
}

# The store is decided here: output_path is relative to the render config, so
# the config is copied into the staging directory, and the folder is moved into
# place only after it validates.
render() {
    local src=$1 palette_json out tmp palette_mode hash meta work rel item
    local -a cmd
    local -a selected=("${targets[@]}")
    if [[ ! -f $src ]]; then
        if (( from_shell )) && [[ $src == "$dump" ]]; then
            fail "palet GUI belum ada: $dump"
            fail "picu sekali dari Settings → Theme, atau: noctalia msg templates-apply"
        else
            fail "sumber tidak ada: $src"
        fi
        return 1
    fi
    src=$(readlink -f -- "$src")
    case $src in
        *.json) ;;
        *.png|*.jpg|*.jpeg|*.webp|*.gif|*.bmp) ;;
        *)
            fail "sumber harus gambar (png/jpg/webp) atau token map .json"
            return 1
            ;;
    esac
    palette_mode=${mode:-$(theme_mode)}
    render_cfg=$root/core/palette/$palette/config.$palette_mode.toml
    if [[ ! -f $render_cfg ]]; then
        fail "config render tidak ada untuk mode $palette_mode: $render_cfg"
        return 1
    fi
    if ! have noctalia; then
        fail "noctalia tidak ada di PATH"
        return 1
    fi

    local -a known
    mapfile -t known < <(config_template_names "$render_cfg")
    for rel in "${selected[@]}"; do
        local found=0
        for item in "${known[@]}"; do
            [[ $item == "$rel" ]] && { found=1; break; }
        done
        if (( ! found )); then
            fail "target tidak ada di config $palette_mode: $rel"
            return 2
        fi
    done

    out=$generated/$engine/$palette
    tmp=$generated/$engine/.$palette.tmp
    meta=$generated/.meta/$engine/$palette.meta
    if (( dry_run )); then
        (( ${#selected[@]} )) && printf '[dry]  targets: %s\n' "$(targets_csv "${selected[@]}")"
        if [[ $src == *.json ]]; then
            printf '[dry]  render %s/%s: noctalia theme --theme-json %s -c %s (cwd %s, mode %s)\n' \
                "$engine" "$palette" "$src" "$render_cfg" "$tmp" "$palette_mode"
        else
            render_palette "$src" "$tmp/palette.json"
            printf '[dry]  render %s/%s: noctalia theme --theme-json %s/palette.json -c %s (cwd %s, mode %s)\n' \
                "$engine" "$palette" "$tmp" "$render_cfg" "$tmp" "$palette_mode"
        fi
        return 0
    fi

    mkdir -p -- "$generated/$engine" || return 1
    palette_lock_acquire "$generated/.palette.lock" || return 1
    work=''
    trap 'render_exit_cleanup "$work"' EXIT
    work=$(mktemp -d "$generated/$engine/.$palette.work-XXXXXX") || return 1
    hash=$(palette_source_hash "$src" "$render_cfg" "$palette_mode|$scheme|${pure_black:-}") || return 1

    if (( ${#selected[@]} )); then
        check_baseline "$out" "$meta" "$palette_mode" "$hash" || return 1
    fi

    stage "$tmp" || return 1
    if (( ${#selected[@]} )); then
        cp -a -- "$out/." "$tmp/" || { rm -rf -- "$tmp"; return 1; }
    fi

    if (( ${#selected[@]} )); then
        filter_config "$render_cfg" "$tmp/config.toml" "${selected[@]}" || {
            fail "gagal menyiapkan config bertarget: $render_cfg"
            rm -rf -- "$tmp"
            return 1
        }
        while IFS= read -r rel; do
            [[ -n $rel && $rel != ../* && $rel != */../* ]] || continue
            rm -f -- "$tmp/$rel"
        done < <(config_output_paths "$tmp/config.toml")
    else
        cp "$render_cfg" "$tmp/config.toml" || { rm -rf -- "$tmp"; return 1; }
    fi

    if [[ $src == *.json ]]; then
        palette_json=$src
    else
        palette_json=$work/palette.json
        render_palette "$src" "$palette_json" || { rm -rf -- "$tmp"; return 1; }
    fi

    cmd=(noctalia theme --theme-json "$palette_json" -c ./config.toml --default-mode "$palette_mode")
    if ! ( cd "$tmp" && "${cmd[@]}" ); then
        fail "noctalia gagal merender; $out tidak diubah"
        rm -rf -- "$tmp"
        return 1
    fi
    rm -f "$tmp/config.toml"

    if ! validate "$tmp"; then
        fail "$out tidak diubah"
        rm -rf -- "$tmp"
        return 1
    fi

    local targets_list='' old_targets=''
    if (( ${#selected[@]} )); then
        old_targets=$(manifest_get "$meta" targets || :)
        for item in ${old_targets//,/ } "${selected[@]}"; do
            [[ -n $item ]] || continue
            case ",$targets_list," in
                *,"$item",*) ;;
                *) targets_list="${targets_list:+$targets_list,}$item" ;;
            esac
        done
    else
        targets_list=$(config_template_names "$render_cfg" | paste -sd, -)
    fi

    if ! publish_palette "$tmp" "$out" "$engine" "$palette" "$palette_mode" \
        "$src" "$render_cfg" "$targets_list" "$hash"; then
        fail "$out tidak diubah"
        return 1
    fi
    (( ${#selected[@]} )) && palette_mode="$palette_mode (targets $(targets_csv "${selected[@]}"))"
    ok "$engine/$palette: $(find "$out" -type f | wc -l) berkas (mode $palette_mode), generated/$engine/$palette"
}

main() {
    local arg value
    local -a parts
    while (( $# )); do
        arg=$1
        shift
        case $arg in
            -n|--dry-run) dry_run=1 ;;
            -s|--scheme)
                if (( ! $# )); then
                    fail "--scheme butuh nama generator"
                    return 2
                fi
                scheme=$1
                shift
                ;;
            --scheme=*)
                scheme=${arg#*=}
                if [[ -z $scheme ]]; then
                    fail "--scheme butuh nama generator"
                    return 2
                fi
                ;;
            -m|--mode)
                if (( ! $# )); then
                    fail "--mode butuh light atau dark"
                    return 2
                fi
                mode=$1
                shift
                ;;
            --mode=*)
                mode=${arg#*=}
                if [[ -z $mode ]]; then
                    fail "--mode butuh light atau dark"
                    return 2
                fi
                ;;
            --schemes) printf '%s\n' "${schemes[@]}"; return 0 ;;
            -b|--pure-black) pure_black=true ;;
            --target)
                if (( ! $# )) || [[ -z $1 ]]; then
                    fail "--target butuh nama template"
                    return 2
                fi
                IFS=, read -ra parts <<< "$1"
                targets+=("${parts[@]}")
                shift
                ;;
            --target=*)
                value=${arg#*=}
                if [[ -z $value ]]; then
                    fail "--target butuh nama template"
                    return 2
                fi
                IFS=, read -ra parts <<< "$value"
                targets+=("${parts[@]}")
                ;;
            --from-shell) from_shell=1 ;;
            -h|--help) usage; return 0 ;;
            -*)
                fail "opsi tidak dikenal: $arg"
                usage >&2
                return 2
                ;;
            *)
                if [[ -z $source_path && ( -f $arg || $arg == */* ) ]]; then
                    source_path=$arg
                else
                    fail "argumen berlebih: $arg"
                    return 2
                fi
                ;;
        esac
    done

    case $mode in
        ''|light|dark) ;;
        *)
            fail "--mode hanya light atau dark: $mode"
            return 2
            ;;
    esac

    if (( from_shell )) && [[ -z $source_path ]]; then
        source_path=$dump
    fi
    if [[ -z $source_path ]]; then
        fail 'palette butuh gambar atau token map .json'
        usage >&2
        return 2
    fi
    render "$source_path"
}

main "$@"
