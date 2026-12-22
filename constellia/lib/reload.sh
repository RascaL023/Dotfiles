# Consumer reloads owned by the flipper. The engines only render; after
# constellia flips a store link it tells the running apps to re-read it.
#
# Sourced after lib/state.sh: needs palette_store, feel_store and
# constellia_repo.

reload_timeout_s=${RELOAD_TIMEOUT:-5}

reload_have() { command -v "$1" >/dev/null 2>&1; }

# Nix wraps binaries (`.kitty-wrapped`), so comm and argv0 rarely match the name
# a user types; strip both shapes before comparing.
reload_clean_name() {
    local name=${1##*/}
    name=${name#.}
    printf '%s' "${name%-wrapped}"
}

# reload_running <name> — true when a live process starts with <name>.
reload_running() {
    local want=$1 pid comm argv0
    while read -r pid; do
        [[ $pid == "$$" ]] && continue
        comm=$(reload_clean_name "$(cat "/proc/$pid/comm" 2>/dev/null)")
        argv0=$(reload_clean_name "$(tr '\0' '\n' < "/proc/$pid/cmdline" 2>/dev/null | head -n1)")
        [[ $comm == "$want"* || $argv0 == "$want"* ]] && return 0
    done < <(pgrep -f -- "$want" 2>/dev/null)
    return 1
}

reload_ok() { printf '[ok]   %s\n' "$*"; }
reload_skip() { printf '[skip] %s\n' "$*"; }
reload_fail() { printf '[FAIL] %s\n' "$*" >&2; }

# reload_run <label> <command...> — dry-run aware, timeout-wrapped, one report.
reload_run() {
    local label=$1
    shift
    if (( ${CONSTELLIA_DRY_RUN:-0} )); then
        printf '[dry]  %s: %s\n' "$label" "$*"
        return 0
    fi
    if timeout "$reload_timeout_s" "$@"; then
        reload_ok "$label"
    else
        reload_fail "$label: gagal atau lewat ${reload_timeout_s}s"
        return 1
    fi
}

# --- Palette consumers -------------------------------------------------------

# alacritty watches the theme's alacritty *directory*, so the trigger is an entry
# changing inside it. Flipping `current` replaces the watched inode, hence a theme
# flip still needs alacritty restarted.
reload_alacritty() {
    local main=${XDG_CONFIG_HOME:-$HOME/.config}/alacritty/alacritty.toml
    if [[ ! -e $main ]]; then
        reload_skip "alacritty: $main tidak ada"
        return 0
    fi
    if ! reload_running alacritty; then
        reload_skip "alacritty: tidak jalan"
        return 0
    fi
    reload_run alacritty touch "$main"
}

# SIGUSR1 makes kitty re-read kitty.conf.
reload_kitty() {
    if ! reload_running kitty; then
        reload_skip "kitty: tidak jalan"
        return 0
    fi
    reload_run kitty pkill -SIGUSR1 kitty
}

reload_lazygit() { reload_skip "lazygit: dibaca saat start (tanpa reload)"; }

reload_gtk() {
    local key=/org/gnome/desktop/interface/gtk-theme current away
    local restore=write
    if ! reload_have dconf; then
        reload_skip "gtk: dconf tidak tersedia"
        return 0
    fi
    current=$(dconf read "$key" 2>/dev/null) || current=''
    if [[ -z $current ]]; then
        restore=reset
        current="'Adwaita'"
    fi
    away="'Adwaita'"
    [[ $current == "$away" ]] && away="''"
    reload_run "gtk theme" dconf write "$key" "$away" || return 1
    if [[ $restore == reset ]]; then
        reload_run "gtk theme" dconf reset "$key"
    else
        reload_run "gtk theme" dconf write "$key" "$current"
    fi
    return 0
}

reload_css() {
    reload_gtk
    if reload_running swaync; then
        reload_run swaync swaync-client -rs
    else
        reload_skip "swaync: tidak jalan"
    fi
    if reload_running waybar; then
        reload_run waybar pkill -SIGUSR2 waybar
    else
        reload_skip "waybar: tidak jalan"
    fi
}

# eww reads scss/_theme.scss through @import; the depth clock also repositions.
reload_scss() {
    if reload_running eww; then
        reload_run eww eww-ctl reload
    else
        reload_skip "eww: tidak jalan"
    fi
    # depth-ctl resolves the wallpaper itself; refresh only repositions.
    if [[ -x $constellia_repo/eww/script/depth-ctl ]] && reload_running eww; then
        reload_run "depth clock" "$constellia_repo/eww/script/depth-ctl" refresh
    else
        reload_skip "depth clock: eww tidak siap"
    fi
}

reload_rasi() { reload_skip "rofi: dibaca saat dibuka"; }
reload_nvim() { reload_skip "nvim: watcher core.theme_watch yang memuat ulang"; }

# herdr runs one server per session and the CLI picks the socket the pane
# exported (HERDR_SOCKET_PATH); outside a pane that default points at the stopped
# `default` session. Every running session reads the same
# ~/.config/herdr/config.toml, so each one must be named explicitly.
reload_herdr() {
    local name rc=0
    local -a sessions
    if ! reload_have herdr; then
        reload_skip "herdr: tidak terpasang"
        return 0
    fi
    if reload_have jq; then
        mapfile -t sessions < <(herdr session list --json 2>/dev/null |
            jq -r '.sessions[] | select(.running) | .name')
    else
        mapfile -t sessions < <(herdr session list 2>/dev/null |
            awk 'NR > 1 && $2 == "running" { print $1 }')
    fi
    if (( ! ${#sessions[@]} )); then
        reload_skip "herdr: tidak ada sesi yang jalan"
        return 0
    fi
    for name in "${sessions[@]}"; do
        reload_run "herdr: $name" herdr --session "$name" server reload-config || rc=1
    done
    return "$rc"
}

reload_yazi() { reload_skip "yazi: dibaca saat start (flavor menunjuk current)"; }

reload_hermes() {
    local skin=${HERMES_HOME:-$HOME/.hermes}/skins/constellia.yaml
    if [[ ! -e $skin ]]; then
        reload_skip "hermes: $skin tidak ada"
        return 0
    fi
    if ! reload_running hermes; then
        reload_skip "hermes: tidak jalan"
        return 0
    fi
    reload_run hermes touch "$skin"
}

# Baca [colors] dari theme.ini aktif, keluarkan OSC 10/11/4.
foot_sequences() {
    local ini=$1 key val i
    declare -A c
    while IFS='=' read -r key val; do
        key=${key//[[:space:]]/}
        val=${val%%[[:space:]#;]*}
        val=${val//[[:space:]]/}
        [[ $key =~ ^(foreground|background|regular[0-7]|bright[0-7])$ && $val =~ ^[0-9a-fA-F]{6}$ ]] && c[$key]=$val
    done < <(sed -n '/^\[colors\]/,/^\[/p' "$ini")
    [[ -n ${c[foreground]:-} ]] && printf '\033]10;#%s\033\\' "${c[foreground]}"
    [[ -n ${c[background]:-} ]] && printf '\033]11;#%s\033\\' "${c[background]}"
    for i in {0..7}; do
        [[ -n ${c[regular$i]:-} ]] && printf '\033]4;%d;#%s\033\\' "$i" "${c[regular$i]}"
        [[ -n ${c[bright$i]:-} ]] && printf '\033]4;%d;#%s\033\\' "$((i+8))" "${c[bright$i]}"
    done
}

reload_foot() {
    local ini=$palette_store/current/foot/theme.ini pid child tty seq n=0
    if [[ ! -f $ini ]]; then
        reload_skip "foot: $ini tidak ada"
        return 0
    fi
    if ! reload_running foot; then
        reload_skip "foot: tidak jalan"
        return 0
    fi
    seq=$(foot_sequences "$ini")
    [[ -z $seq ]] && { reload_fail "foot: tidak ada warna terbaca dari $ini"; return 1; }
    if (( ${CONSTELLIA_DRY_RUN:-0} )); then
        printf '[dry]  foot: OSC 4/10/11 ke pty anak proses foot\n'
        return 0
    fi
    for pid in $(pgrep -x foot; pgrep -x footclient); do
        for child in $(pgrep -P "$pid"); do
            tty=$(readlink "/proc/$child/fd/0" 2>/dev/null)
            [[ $tty == /dev/pts/* && -w $tty ]] || continue
            printf '%s' "$seq" > "$tty" && n=$((n + 1))
        done
    done
    reload_ok "foot: warna dikirim ke $n pty"
}

# cava tidak punya include config; [color] theme memuat satu file warna.
# SIGUSR1 membaca ulang config + theme; SIGUSR2 melewatkan background di 0.10.7 (issue #784).
reload_cava() {
    if ! reload_running cava; then
        reload_skip "cava: tidak jalan"
        return 0
    fi
    reload_run cava pkill -SIGUSR1 cava
}

# niri tidak punya reload; sentuh config agar watcher membaca ulang.
reload_niri() {
    if ! reload_running niri; then
        reload_skip "niri: tidak jalan"
        return 0
    fi
    reload_run niri touch "$constellia_repo/niri/config.kdl"
}

# hyprctl needs HYPRLAND_INSTANCE_SIGNATURE; a niri session must never get here.
reload_hypr() {
    local sig=${HYPRLAND_INSTANCE_SIGNATURE:-}
    local runtime=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
    local palette=$palette_store/current/hypr/theme.lua
    if [[ -z $sig || ! -d $runtime/hypr/$sig ]]; then
        reload_skip "hypr: sesi ini bukan Hyprland (atau instance mati)"
        return 0
    fi
    if [[ -f $palette ]] && reload_have luac && ! luac -p "$palette" 2>/dev/null; then
        reload_fail "hypr: $palette gagal luac -p, reload dibatalkan"
        return 1
    fi
    reload_run hyprland hyprctl --instance "$sig" reload
}

wal_pywalfox_mode() {
    local mode
    mode=$(theme_variant)
    if [[ -n $mode ]]; then
        printf '%s\n' "$mode"
        return 0
    fi
    wal_palette_mode "$1"
}

wal_palette_mode() {
    local file=$1 hex r g b
    hex=$(sed -n 's/.*"background"[[:space:]]*:[[:space:]]*"\(#[0-9A-Fa-f]\{6\}\)".*/\1/p' "$file" | head -n 1)
    [[ $hex =~ ^#[0-9A-Fa-f]{6}$ ]] || return 1
    r=$((16#${hex:1:2}))
    g=$((16#${hex:3:2}))
    b=$((16#${hex:5:2}))
    (( (299 * r + 587 * g + 114 * b) / 1000 >= 128 )) && printf 'light\n' || printf 'dark\n'
}

# Point ~/.cache/wal/colors.json at the active store copy, then tell pywalfox.
reload_wal() {
    local src=$palette_store/current/wal/colors.json
    local dest=${XDG_CACHE_HOME:-$HOME/.cache}/wal/colors.json
    local mode
    if [[ ! -f $src ]]; then
        reload_skip "wal: $src tidak ada"
        return 0
    fi
    if (( ${CONSTELLIA_DRY_RUN:-0} )); then
        printf '[dry]  wal: ln -sfn %s %s\n' "$src" "$dest"
        if reload_have pywalfox; then
            if mode=$(wal_pywalfox_mode "$src"); then
                printf '[dry]  wal: pywalfox %s\n' "$mode"
            else
                printf '[dry]  wal: mode palet tidak terbaca (mode dilewati)\n'
            fi
            printf '[dry]  wal: pywalfox update\n'
        else
            reload_skip "wal: pywalfox tidak terpasang (skip update)"
        fi
        return 0
    fi
    mkdir -p -- "${dest%/*}"
    if ! ln -sfn -- "$src" "$dest"; then
        reload_fail "wal: gagal symlink $dest"
        return 1
    fi
    reload_ok "wal: $dest -> $src"
    if ! reload_have pywalfox; then
        reload_skip "wal: pywalfox tidak terpasang"
        return 0
    fi
    # The browser template name follows pywalfox's own mode, so a palette flip
    # without this leaves the old chrome in place and only repaints the accents.
    if mode=$(wal_pywalfox_mode "$src"); then
        reload_run "pywalfox $mode" pywalfox "$mode"
    else
        reload_skip "wal: mode palet tidak terbaca dari $src"
    fi
    reload_run pywalfox pywalfox update
}

# Default order; aliases at the end map template names to the same consumer.
reload_consumers=(alacritty kitty lazygit css scss rasi nvim herdr yazi hermes cava foot hypr niri wal)
declare -A reload_handler=(
    [alacritty]=reload_alacritty
    [kitty]=reload_kitty
    [lazygit]=reload_lazygit
    [css]=reload_css
    [scss]=reload_scss
    [rasi]=reload_rasi
    [nvim]=reload_nvim
    [herdr]=reload_herdr
    [yazi]=reload_yazi
    [hermes]=reload_hermes
    [foot]=reload_foot
    [cava]=reload_cava
    [hypr]=reload_hypr
    [niri]=reload_niri
    [wal]=reload_wal
    # aliases: template names from the two configs
    [yazi-tmtheme]=reload_yazi
    [gtk]=reload_css
    [gtk3]=reload_css
)

reload_consumer_list() {
    printf '%s\n' "${reload_consumers[@]}"
}

# reload_palette [consumer ...] — all consumers when none is named.
reload_palette() {
    local tool rc=0
    if (( $# )); then
        for tool in "$@"; do
            if [[ -z ${reload_handler[$tool]:-} ]]; then
                reload_fail "consumer tidak dikenal: $tool (lihat theme palette --list)"
                rc=2
                continue
            fi
            "${reload_handler[$tool]}" || rc=1
        done
    else
        for tool in "${reload_consumers[@]}"; do
            "${reload_handler[$tool]}" || rc=1
        done
    fi
    return "$rc"
}

# --- Feel consumers ----------------------------------------------------------

feel_reload_apps() {
    if reload_running eww; then
        if (( ${CONSTELLIA_DRY_RUN:-0} )); then
            printf '[dry]  eww: eww-ctl reload\n'
        elif reload_have eww-ctl && eww-ctl reload >/dev/null 2>&1; then
            reload_ok "eww-ctl reload"
        else
            reload_skip "eww-ctl reload gagal (daemon jalan?)"
        fi
    else
        reload_skip "eww tidak jalan"
    fi

    if ! reload_running waybar; then
        reload_skip "waybar tidak jalan"
    elif (( ${CONSTELLIA_DRY_RUN:-0} )); then
        printf '[dry]  waybar: pkill -SIGUSR2 waybar\n'
    elif pkill -SIGUSR2 waybar; then
        reload_ok "waybar reload"
    else
        reload_skip "waybar: reload gagal"
    fi

    if ! reload_running swaync; then
        reload_skip "swaync tidak jalan"
    elif (( ${CONSTELLIA_DRY_RUN:-0} )); then
        printf '[dry]  swaync: swaync-client -rs\n'
    elif swaync-client -rs >/dev/null 2>&1; then
        reload_ok "swaync reload"
    else
        reload_skip "swaync: reload gagal"
    fi
}

feel_reload_niri() {
    if ! reload_running niri; then
        reload_skip "niri tidak jalan"
        return 0
    fi
    reload_run niri touch "$constellia_repo/niri/config.kdl"
}

feel_reload_hypr() {
    local sig=${HYPRLAND_INSTANCE_SIGNATURE:-}
    local runtime=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
    local feel_lua=$feel_store/current/hypr/feel.lua

    if [[ -z $sig || ! -d $runtime/hypr/$sig ]]; then
        reload_skip "hypr: sesi ini bukan Hyprland (atau instance mati)"
        return 0
    fi
    if reload_have luac && ! luac -p "$feel_lua" 2>/dev/null; then
        reload_fail "$feel_lua gagal luac -p; reload hypr dibatalkan"
        return 1
    fi
    reload_run hyprland hyprctl --instance "$sig" reload
}

# reload_feel <wm>
reload_feel() {
    local wm=$1
    feel_reload_apps
    case $wm in
        niri) feel_reload_niri ;;
        hypr) feel_reload_hypr ;;
    esac
    printf '[note] kitty/foot membaca font saat start; buka ulang terminalnya.\n'
}
