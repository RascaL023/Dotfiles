# Source-aware Noctalia sync: read the active palette/mode over supported IPC,
# check the generated manifest, and serialize theme writes with one lock.
# Sourced after backend.sh and state.sh.

noctalia_ipc_timeout=${NOCTALIA_IPC_TIMEOUT:-5}

palette_source_hash() {
    { sha256sum -- "$1" "$2" 2>/dev/null; printf '%s\n' "${3:-}"; } | sha256sum | awk '{print $1}'
}

palette_manifest_path() {
    printf '%s/generated/.meta/%s/%s.meta\n' "$palette_store" "$1" "$2"
}

# palette_manifest_get <engine> <palette> <key>
palette_manifest_get() {
    local file key value
    file=$(palette_manifest_path "$1" "$2")
    key=$3
    [[ -r $file ]] || return 1
    while IFS='=' read -r key value; do
        if [[ $key == "$3" ]]; then
            printf '%s\n' "$value"
            return 0
        fi
    done < "$file"
    return 1
}

noctalia_ipc() {
    local bin
    bin=$(backend_path noctalia) || return 127
    timeout "$noctalia_ipc_timeout" "$bin" "$@"
}

# Sets noctalia_state_source, noctalia_state_name, noctalia_state_mode.
noctalia_read_state() {
    local line source name rest mode
    line=$(noctalia_ipc msg color-scheme-get 2>/dev/null) || return 1
    read -r source name rest <<< "$line"
    case $source in
        builtin|wallpaper|community|custom) ;;
        *) return 1 ;;
    esac
    [[ -n $name ]] || return 1
    if [[ $source == custom && ! $name =~ ^[A-Za-z0-9_-]+$ ]]; then
        return 1
    fi
    mode=$(noctalia_ipc msg theme-mode-get 2>/dev/null) || return 1
    case $mode in
        dark|light) ;;
        *) return 1 ;;
    esac
    noctalia_state_source=$source
    noctalia_state_name=$name
    noctalia_state_mode=$mode
    return 0
}

noctalia_set_palette() {
    local source=$1 name=$2
    [[ $source =~ ^(builtin|wallpaper|community|custom)$ ]] || return 2
    [[ $name =~ ^[A-Za-z0-9_-]+$ ]] || return 2
    noctalia_ipc msg color-scheme-set "$source" "$name" >/dev/null 2>&1
}

noctalia_set_mode() {
    case $1 in
        dark|light) ;;
        *) return 2 ;;
    esac
    noctalia_ipc msg theme-mode-set "$1" >/dev/null 2>&1
}

# Apply both IPC settings and verify the running shell agrees.
noctalia_apply_state() {
    local source=$1 name=$2 mode=$3
    noctalia_set_palette "$source" "$name" || return 1
    noctalia_set_mode "$mode" || return 1
    noctalia_read_state || return 1
    [[ $noctalia_state_source == "$source" && $noctalia_state_name == "$name" \
       && $noctalia_state_mode == "$mode" ]]
}

# Non-blocking lock: a hook arriving during `theme apply` skips cleanly instead
# of rendering an intermediate state or deadlocking on a synchronous hook.
theme_lock_try() {
    local file=${CONSTELLIA_THEME_LOCK:-$constellia_state/theme.lock}
    mkdir -p -- "${file%/*}" || return 1
    exec {constellia_theme_lock_fd}>"$file" || return 1
    if ! flock -n "$constellia_theme_lock_fd"; then
        exec {constellia_theme_lock_fd}>&-
        constellia_theme_lock_fd=''
        return 1
    fi
    return 0
}

theme_lock_release() {
    if [[ -n ${constellia_theme_lock_fd:-} ]]; then
        flock -u "$constellia_theme_lock_fd" 2>/dev/null || :
        exec {constellia_theme_lock_fd}>&- 2>/dev/null || :
        constellia_theme_lock_fd=''
    fi
}
