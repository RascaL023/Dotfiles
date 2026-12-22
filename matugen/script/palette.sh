#!/usr/bin/env bash
# Render a palette into generated/matugen/<name> and stop there. `current` and
# the consumer reload belong to the flipper (constellia), not to this engine.

set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd -P)
# shellcheck source=lib.sh
source "$script_dir/lib.sh"

root=$(dirname -- "$script_dir")
theme_root=${THEME_ROOT:-$HOME/.myenv/theme/palette}
generated=$theme_root/generated
store=$generated/matugen

schemes=(
    scheme-content scheme-expressive scheme-fidelity scheme-fruit-salad
    scheme-monochrome scheme-neutral scheme-rainbow scheme-tonal-spot
    scheme-vibrant scheme-smart
)

dry_run=0
scheme=""
mode=""
source_path=""

scheme_valid() {
    local candidate
    for candidate in "${schemes[@]}"; do
        [[ $candidate == "$1" ]] && return 0
    done
    return 1
}

# --- palette ---------------------------------------------------------------

# render <image|blueprint.json> — one palette, from source to the store.
render() {
    local src=$1 name cfg out tmp count suffix=''
    local -a cmd

    if [[ ! -f $src ]]; then
        fail "sumber tidak ada: $src"
        return 1
    fi

    case $src in
        *.json)
            local blueprint_dir
            blueprint_dir=$(cd -- "$(dirname -- "$src")" && pwd) || return 1
            if [[ ${blueprint_dir##*/} != blueprint ]]; then
                fail "blueprint harus <theme>/blueprint/<variant>.json: $src"
                return 1
            fi
            name=${blueprint_dir%/*}
            name=${name##*/}
            cfg=$root/core/palette/$name/config.toml
            cmd=(matugen json "$src" -c "$cfg")
            ;;
        *.png|*.jpg|*.jpeg|*.webp|*.gif|*.bmp)
            name=wallpaper-based
            # One config per mode: the eleven templates that differ per mode address
            # colors.<role>.<mode> explicitly, so the config picks the mode and
            # the five shared ones follow --mode.
            cfg=$root/core/palette/wallpaper-based/config.$mode.toml
            cmd=(matugen image "$src" --source-color-index 0 -c "$cfg" --mode "$mode")
            [[ -n $scheme ]] && cmd+=(--type "$scheme")
            ;;
        *)
            fail "sumber harus gambar (png/jpg/webp) atau blueprint .json: $src"
            return 1
            ;;
    esac

    if [[ ! -f $cfg ]]; then
        fail "config tidak ada: $cfg"
        return 1
    fi
    if ! have matugen; then
        fail "matugen tidak ada di PATH"
        return 1
    fi

    out=$store/$name
    tmp=$store/.$name.tmp
    if (( dry_run )); then
        printf '[dry]  render %s: %s -p %s\n' "$name" "${cmd[*]}" "$tmp"
        return 0
    fi

    stage "$tmp"
    if ! "${cmd[@]}" -p "$tmp"; then
        fail "matugen gagal; $out tidak diubah"
        rm -rf -- "$tmp"
        return 1
    fi
    if ! count=$(validate_stage "$tmp"); then
        fail "$out tidak diubah"
        rm -rf -- "$tmp"
        return 1
    fi
    if ! publish "$tmp" "$out"; then
        fail "$out tidak diubah"
        return 1
    fi
    [[ -n $scheme ]] && suffix=" (scheme $scheme)"
    suffix+=" (mode $mode)"
    ok "matugen/$name: $count berkas, generated/matugen/$name$suffix"
}

usage() {
    cat <<'EOF'
usage: palette.sh [options] <wallpaper|blueprint.json>

  <wallpaper>       Flow A: render colours from an image (palette wallpaper-based)
  <blueprint.json>  Flow B: render <theme>/blueprint/<variant>.json
  -n, --dry-run     print the actions, change nothing
  -s, --scheme <nama>  skema matugen untuk sumber gambar, mis. scheme-vibrant
                    (default: skema yang sekarang, scheme-tonal-spot)
  -m, --mode <light|dark>  mode palet untuk sumber gambar; memilih
                    config.<mode>.toml (default: dark)
  --schemes         cetak nama skema yang sah, satu per baris
  -h, --help        this text

A render goes to ~/.myenv/theme/palette/generated/matugen/<palette>. It never
flips `current` and never reloads consumers: `constellia theme palette` does
both. Override the palette store with THEME_ROOT.
EOF
}

main() {
    local arg ext option
    while (( $# )); do
        arg=$1
        shift
        case $arg in
            -n|--dry-run) dry_run=1 ;;
            -s|--scheme)
                if (( ! $# )) || [[ -z $1 ]]; then
                    fail "--scheme butuh nama (lihat matugen image --help)"
                    usage >&2
                    return 2
                fi
                scheme=$1
                shift
                ;;
            --scheme=*)
                scheme=${arg#*=}
                if [[ -z $scheme ]]; then
                    fail "--scheme butuh nama (lihat matugen image --help)"
                    usage >&2
                    return 2
                fi
                ;;
            -m|--mode)
                if (( ! $# )) || [[ -z $1 ]]; then
                    fail "--mode butuh light atau dark"
                    usage >&2
                    return 2
                fi
                mode=$1
                shift
                ;;
            --mode=*)
                mode=${arg#*=}
                if [[ -z $mode ]]; then
                    fail "--mode butuh light atau dark"
                    usage >&2
                    return 2
                fi
                ;;
            --schemes) printf '%s\n' "${schemes[@]}"; return 0 ;;
            -h|--help) usage; return 0 ;;
            -*) fail "opsi tidak dikenal: $arg"; usage >&2; return 2 ;;
            *)
                if [[ -n $source_path ]]; then
                    fail "argumen berlebih: $arg"
                    usage >&2
                    return 2
                fi
                source_path=$arg
                ;;
        esac
    done

    case $mode in
        ''|light|dark) ;;
        *)
            fail "--mode hanya light atau dark: $mode"
            usage >&2
            return 2
            ;;
    esac

    # --scheme and --mode are matugen image options; a blueprint already
    # carries its colours and mode.
    if [[ -n $scheme || -n $mode ]]; then
        option=""
        [[ -n $scheme ]] && option="--scheme"
        [[ -n $mode ]] && option="${option:+$option dan }--mode"
        if [[ -z $source_path ]]; then
            fail "$option butuh sumber gambar"
            usage >&2
            return 2
        fi
        ext=${source_path##*.}
        ext=${ext,,}
        case $ext in
            png|jpg|jpeg|webp|gif|bmp) ;;
            *)
                fail "$option hanya untuk sumber gambar (blueprint sudah membawa warna)"
                return 2
                ;;
        esac
    fi

    if [[ -z $source_path ]]; then
        fail 'palette butuh gambar atau blueprint .json'
        usage >&2
        return 2
    fi

    if [[ -n $scheme ]] && ! scheme_valid "$scheme"; then
        fail "--scheme tidak dikenal: $scheme"
        printf '  pilihan: %s\n' "${schemes[*]}" >&2
        return 2
    fi

    mode=${mode:-dark}
    render "$source_path"
}

main "$@"
