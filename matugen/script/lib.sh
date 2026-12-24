#!/usr/bin/env bash

have() { command -v "$1" >/dev/null 2>&1; }

ok() { printf '[ok]   %s\n' "$*"; }
note() { printf '[note] %s\n' "$*"; }
fail() { printf '[FAIL] %s\n' "$*" >&2; }

# stage <dir> — empty staging directory inside the store, so a failed render
# never touches the live folder.
stage() {
    rm -rf -- "$1"
    mkdir -p -- "$1"
}

# validate_stage <dir> — print the staged file count. Fails when nothing was
# rendered, or a file is empty or still holds a template placeholder.
validate_stage() {
    local dir=$1 file bad=0
    local -a files
    mapfile -t files < <(find "$dir" -type f | sort)
    if (( ! ${#files[@]} )); then
        fail "tidak ada berkas yang dirender"
        return 1
    fi
    for file in "${files[@]}"; do
        if [[ ! -s $file ]]; then
            fail "berkas kosong: ${file#"$dir"/}"
            bad=1
        elif grep -qE '\{\{|\}\}|<\*|\*>' "$file"; then
            fail "placeholder tersisa di ${file#"$dir"/}"
            bad=1
        fi
    done
    (( bad == 0 )) || return 1
    printf '%s' "${#files[@]}"
}

# publish <staged-dir> <target-dir> — move a validated render into place.
# The engine never touches `current`; the flipper (constellia) owns that link.
publish() {
    local staged=$1 target=$2
    rm -rf -- "$target"
    mv -- "$staged" "$target"
}

# --- Targeted rendering ----------------------------------------------------

# filter_config <cfg> <out> <template>... — copy [config] and only the selected
# [templates.<name>] sections. Fails when a requested template is absent.
filter_config() {
    local cfg=$1 out=$2 csv names expected count
    shift 2
    names=$(printf '%s\n' "$@" | sort -u)
    csv=${names//$'\n'/,}
    awk -v targets=",$csv," '
        /^[[:space:]]*\[/ {
            line=$0
            gsub(/[[:space:]]/, "", line)
            if (line == "[config]") { keep=1; print; next }
            if (line ~ /^\[templates\./) {
                name=line
                sub(/^\[templates\./, "", name)
                sub(/\]$/, "", name)
                keep = (index(targets, "," name ",") > 0)
                if (keep) print
                next
            }
            keep=0
            next
        }
        keep { print }
    ' "$cfg" > "$out" || return 1
    expected=$(printf '%s\n' "$names" | wc -l)
    count=$(config_template_names "$out" | wc -l)
    (( count == expected ))
}

config_template_names() {
    awk '
        /^[[:space:]]*\[templates\./ {
            line=$0
            gsub(/[[:space:]]/, "", line)
            sub(/^\[templates\./, "", line)
            sub(/\]$/, "", line)
            print line
        }
    ' "$1"
}

config_output_paths() {
    awk '
        /^[[:space:]]*output_path[[:space:]]*=/ {
            line=$0
            sub(/^[^=]*=/, "", line)
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
            gsub(/^["\047]|["\047]$/, "", line)
            sub(/^\//, "", line)
            if (line != "") print line
        }
    ' "$1"
}

manifest_get() {
    local file=$1 key=$2 line
    [[ -r $file ]] || return 1
    while IFS='=' read -r line; do
        if [[ ${line%%=*} == "$key" ]]; then
            printf '%s\n' "${line#*=}"
            return 0
        fi
    done < "$file"
    return 1
}

palette_source_hash() {
    { sha256sum -- "$1" "$2" 2>/dev/null; printf '%s\n' "${3:-}"; } | sha256sum | awk '{print $1}'
}

# release_cleanup <lock-var> <work-dir> — idempotent EXIT cleanup for a render.
# Captures $? first so a failed lock release or cleanup cannot change the
# command's exit status; a second invocation after a successful exit is harmless.
release_cleanup() {
    local lock_var=${1:-} work=${2:-}
    local rc=$?
    [[ -n $lock_var ]] && palette_lock_release || :
    [[ -n $work && -d $work ]] && rm -rf -- "$work" || :
    return "$rc"
}

# publish_palette <staged> <out> <engine> <name> <variant> <src> <cfg> <targets> <hash>
# Keep the previous directory until the validated candidate and its sidecar
# manifest are both in place; roll back if publication fails.
publish_palette() {
    local staged=$1 out=$2 engine=$3 name=$4 variant=$5 src=$6 cfg=$7 targets=$8 hash=$9
    local generated=${out%/*/*} meta backup
    meta=$generated/.meta/$engine/$name.meta
    backup=$out.bak-$$
    mkdir -p -- "${meta%/*}" || return 1
    if ! {
        printf 'engine=%s\n' "$engine"
        printf 'palette=%s\n' "$name"
        printf 'variant=%s\n' "$variant"
        printf 'source=%s\n' "$src"
        printf 'source_hash=%s\n' "$hash"
        printf 'targets=%s\n' "$targets"
        printf 'updated=%s\n' "$(date +%s)"
    } > "$meta.tmp-$$"; then
        rm -f -- "$meta.tmp-$$"
        return 1
    fi
    if [[ -e $out ]]; then
        if ! mv -- "$out" "$backup"; then
            rm -f -- "$meta.tmp-$$"
            return 1
        fi
    fi
    if mv -- "$staged" "$out" && mv -f -- "$meta.tmp-$$" "$meta"; then
        [[ -e $backup ]] && rm -rf -- "$backup"
        return 0
    fi
    [[ -e $backup && ! -e $out ]] && mv -- "$backup" "$out"
    rm -f -- "$meta.tmp-$$"
    return 1
}

# render_exit_cleanup <work-dir> — EXIT trap handler for engines.
# The EXIT trap passes only the staging path; the global lock descriptor is
# released first. $? is captured before cleanup and returned unchanged.
render_exit_cleanup() {
    local work=${1:-}
    local rc=$?
    palette_lock_release || :
    [[ -n $work && -d $work ]] && rm -rf -- "$work" || :
    return "$rc"
}

# check_baseline <out> <meta> <variant> <src_hash> — a partial render needs a
# complete published directory with the same variant/source identity.
check_baseline() {
    local out=$1 meta=$2 variant=$3 hash=$4 old_variant old_hash
    if [[ ! -d $out ]]; then
        fail "render bertarget butuh output lengkap di $out; jalankan tanpa --target dulu"
        return 1
    fi
    if [[ -r $meta ]]; then
        old_variant=$(manifest_get "$meta" variant || :)
        old_hash=$(manifest_get "$meta" source_hash || :)
        if [[ -n $old_variant && -n $variant && $old_variant != "$variant" ]]; then
            fail "baseline $out adalah $old_variant, bukan $variant; render penuh diperlukan"
            return 1
        fi
        if [[ -n $old_hash && -n $hash && $old_hash != "$hash" ]]; then
            fail "sumber/Config berubah dari baseline $out; render penuh diperlukan"
            return 1
        fi
    fi
    return 0
}

palette_lock_acquire() {
    local file=$1
    mkdir -p -- "${file%/*}" || return 1
    exec {palette_lock_fd}>"$file" || return 1
    flock -x "$palette_lock_fd"
}

palette_lock_release() {
    if [[ -n ${palette_lock_fd:-} ]]; then
        flock -u "$palette_lock_fd" 2>/dev/null || :
        exec {palette_lock_fd}>&- 2>/dev/null || :
        palette_lock_fd=''
    fi
}
