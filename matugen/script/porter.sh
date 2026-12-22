#!/usr/bin/env bash
# Porter: merge a theme's blueprint variants (dark + light) into one input,
# render it once with matugen, and publish the Noctalia custom palette JSON.

set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd -P)
# shellcheck source=lib.sh
source "$script_dir/lib.sh"

root=$(dirname -- "$script_dir")
palette_dir=${NOCTALIA_PALETTES_DIR:-$HOME/.config/noctalia/palettes}

dry_run=0
theme=""

usage() {
    cat <<'EOF'
usage: porter.sh [options] <theme>

  <theme>           namanya folder di matugen/core/palette/<theme>/
  -n, --dry-run     print the actions, change nothing
  -h, --help        this text

Merges blueprint/dark.json and blueprint/light.json into one JSON object, runs
matugen json once with the theme's porter/config.toml, and writes the result to
<NOCTALIA_PALETTES_DIR>/<theme>.json (default ~/.config/noctalia/palettes).
The output is a generated Noctalia custom palette; never hand-edit it.
EOF
}

port() {
    local name=$1
    local palette_root=$root/core/palette/$name
    local blueprint_dir=$palette_root/blueprint
    local cfg=$palette_root/porter/config.toml
    local work merged out target

    if [[ -z $name || $name == */* || $name == . || $name == .. ]]; then
        fail "nama tema tidak sah: $name"
        return 1
    fi
    if [[ ! -d $blueprint_dir ]]; then
        fail "blueprint tidak ada: $blueprint_dir"
        return 1
    fi
    if [[ ! -f $blueprint_dir/dark.json || ! -f $blueprint_dir/light.json ]]; then
        fail "blueprint butuh dark.json dan light.json: $blueprint_dir"
        return 1
    fi
    if [[ ! -f $cfg ]]; then
        fail "config porter tidak ada: $cfg"
        return 1
    fi
    if ! have matugen; then
        fail "matugen tidak ada di PATH"
        return 1
    fi
    if ! have jq; then
        fail "jq tidak ada di PATH"
        return 1
    fi

    out=$palette_dir/$name.json
    if (( dry_run )); then
        printf '[dry]  porter %s: merge %s/{dark,light}.json -> %s\n' "$name" "$blueprint_dir" "$out"
        printf '[dry]  render %s: matugen json <merged> -c %s -p <tmp>/out\n' "$name" "$cfg"
        return 0
    fi

    work=$(mktemp -d "${TMPDIR:-/tmp}/porter.XXXXXX") || return 1
    # shellcheck disable=SC2064
    trap "rm -rf -- '$work'" RETURN

    merged=$work/merged.json
    if ! jq -n --slurpfile dark "$blueprint_dir/dark.json" \
        --slurpfile light "$blueprint_dir/light.json" \
        '{dark: $dark[0], light: $light[0]}' > "$merged"; then
        fail "gagal merge blueprint: $name"
        return 1
    fi

    mkdir -p "$work/out"
    if ! matugen json "$merged" -c "$cfg" -p "$work/out"; then
        fail "matugen gagal; $out tidak diubah"
        return 1
    fi
    target=$work/out/palette.json
    if [[ ! -s $target ]]; then
        fail "matugen tidak menghasilkan palette.json; $out tidak diubah"
        return 1
    fi
    if ! validate_stage "$work/out" >/dev/null; then
        fail "$out tidak diubah"
        return 1
    fi
    if ! jq -e 'has("dark") and has("light")' "$target" >/dev/null 2>&1; then
        fail "hasil bukan palette Noctalia dengan dark dan light; $out tidak diubah"
        return 1
    fi

    mkdir -p "$palette_dir"
    if ! mv -f -- "$target" "$out"; then
        fail "gagal menulis: $out"
        return 1
    fi
    ok "porter/$name: $out"
}

main() {
    local arg
    while (( $# )); do
        arg=$1
        shift
        case $arg in
            -n|--dry-run) dry_run=1 ;;
            -h|--help) usage; return 0 ;;
            -*) fail "opsi tidak dikenal: $arg"; usage >&2; return 2 ;;
            *)
                if [[ -n $theme ]]; then
                    fail "argumen berlebih: $arg"
                    usage >&2
                    return 2
                fi
                theme=$arg
                ;;
        esac
    done
    if [[ -z $theme ]]; then
        fail 'porter butuh nama tema'
        usage >&2
        return 2
    fi
    port "$theme"
}

main "$@"
