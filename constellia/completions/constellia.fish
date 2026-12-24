# Completion for constellia. Fish loads it lazily from
# ~/.config/fish/completions/constellia.fish.
# Keep it in sync with the usage() block in constellia/constellia.

complete -c constellia -f
complete -c constellia -s h -l help -d 'Show help'
complete -c constellia -l dry-run -d 'Print the backend argv, run nothing'
complete -c constellia -l wm -r -a 'hypr niri' -d 'Override WM detection'
complete -c constellia -l json -d 'JSON output for status and doctor'

complete -c constellia -n '__fish_use_subcommand' -a launcher -d 'Rofi menus or Noctalia launcher'
complete -c constellia -n '__fish_use_subcommand' -a notifications -d 'Notification panel and DND'
complete -c constellia -n '__fish_use_subcommand' -a screenshot -d 'Screen capture'
complete -c constellia -n '__fish_use_subcommand' -a color -d 'Screen colour picker'
complete -c constellia -n '__fish_use_subcommand' -a wallpaper -d 'Wallpaper engine'
complete -c constellia -n '__fish_use_subcommand' -a session -d 'Lock, menu, power, DPMS'
complete -c constellia -n '__fish_use_subcommand' -a idle -d 'Idle timers for the active shell'
complete -c constellia -n '__fish_use_subcommand' -a nightlight -d 'Nightlight'
complete -c constellia -n '__fish_use_subcommand' -a volume -d 'Volume and OSD'
complete -c constellia -n '__fish_use_subcommand' -a mic -d 'Microphone mute'
complete -c constellia -n '__fish_use_subcommand' -a brightness -d 'Backlight'
complete -c constellia -n '__fish_use_subcommand' -a bar -d 'Active shell bar'
complete -c constellia -n '__fish_use_subcommand' -a bar.panel -d 'Eww window (atlanta only)'
complete -c constellia -n '__fish_use_subcommand' -a osd -d 'Report volume, mic, brightness'
complete -c constellia -n '__fish_use_subcommand' -a theme -d 'Palette engine and theme status'
complete -c constellia -n '__fish_use_subcommand' -a feel -d 'matugen feel profile'
complete -c constellia -n '__fish_use_subcommand' -a shell -d 'Shell preference and lifecycle'
complete -c constellia -n '__fish_use_subcommand' -a status -d 'Shell per WM, with drift'
complete -c constellia -n '__fish_use_subcommand' -a doctor -d 'Backend paths and session'
complete -c constellia -n '__fish_use_subcommand' -a help -d 'Show help'

complete -c constellia -n '__fish_seen_subcommand_from launcher' -a 'apps run window toggle'
complete -c constellia -n '__fish_seen_subcommand_from notifications' -a 'toggle dnd clear'
complete -c constellia -n '__fish_seen_subcommand_from notifications; and __fish_seen_subcommand_from dnd' -a 'on off'
complete -c constellia -n '__fish_seen_subcommand_from screenshot' -a 'region screen window annotate'
complete -c constellia -n '__fish_seen_subcommand_from color' -a 'pick'
complete -c constellia -n '__fish_seen_subcommand_from wallpaper' -a 'set next prev random pick status'
complete -c constellia -n '__fish_seen_subcommand_from wallpaper; and __fish_seen_subcommand_from set' \
    -a '(__fish_complete_path)' -d 'Image path'
complete -c constellia -n '__fish_seen_subcommand_from session' -a 'lock menu logout reboot poweroff dpms'
complete -c constellia -n '__fish_seen_subcommand_from session; and __fish_seen_subcommand_from dpms' -a 'off on'
complete -c constellia -n '__fish_seen_subcommand_from idle' -a 'toggle status'
complete -c constellia -n '__fish_seen_subcommand_from nightlight' -a 'toggle status'
complete -c constellia -n '__fish_seen_subcommand_from volume' -a 'up down mute'
complete -c constellia -n '__fish_seen_subcommand_from mic' -a 'toggle'
complete -c constellia -n '__fish_seen_subcommand_from brightness' -a 'up down'
complete -c constellia -n '__fish_seen_subcommand_from bar' -a 'show hide toggle status use switch'
complete -c constellia -n '__fish_seen_subcommand_from bar; and __fish_seen_subcommand_from use switch' -a 'waybar eww'
complete -c constellia -n '__fish_seen_subcommand_from bar.panel' -a 'toggle'
complete -c constellia -n '__fish_seen_subcommand_from bar.panel; and __fish_seen_subcommand_from toggle' \
    -a 'profile distro calendar-popup music-popup'
complete -c constellia -n '__fish_seen_subcommand_from osd' -a 'volume mic brightness'
function __constellia_theme_engine --description 'Engine picked on the command line'
    set -l tokens (commandline -opc)
    set -l engine matugen
    for i in (seq (count $tokens))
        switch $tokens[$i]
            case --engine
                set -l next (math $i + 1)
                if test $next -le (count $tokens)
                    set engine $tokens[$next]
                end
            case '--engine=*'
                set engine (string replace -- '--engine=' '' $tokens[$i])
        end
    end
    printf '%s\n' $engine
end

function __constellia_theme_schemes --description 'Scheme names of the selected engine'
    switch (__constellia_theme_engine)
        case noctalia
            noctalia-ctl palette --schemes 2>/dev/null
        case '*'
            matugen-ctl palette --schemes 2>/dev/null
    end
end

function __constellia_theme_awaits_value --description 'The last token takes a value'
    set -l tokens (commandline -opc)
    test (count $tokens) -gt 0; or return 1
    contains -- $tokens[-1] -s --scheme -m --mode --engine --target
end

complete -c constellia -n '__fish_seen_subcommand_from theme' -a 'palette apply sync-noctalia status'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette' \
    -l list-targets -d 'List render target groups'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette apply' \
    -l target -r -a 'terminal syntax desktop compositor tools gtk alacritty kitty foot nvim yazi-tmtheme css scss rasi hypr niri lazygit herdr cava hermes wal yazi' \
    -d 'Render only selected templates'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from apply' \
    -s m -l mode -r -a 'dark light' -d 'Blueprint variant'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from apply' \
    -s N -l no-reload -d 'Apply without reloading consumers'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from apply' \
    -s n -l dry-run -d 'Print the plan, change nothing'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from sync-noctalia' \
    -s N -l no-reload -d 'Sync without reloading consumers'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from sync-noctalia' \
    -s n -l dry-run -d 'Print the plan, change nothing'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette; and not __constellia_theme_awaits_value' \
    -a '(__fish_complete_path)' -d 'Wallpaper or blueprint'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette' \
    -l engine -r -a 'matugen noctalia' -d 'Renderer (default: matugen)'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette' \
    -s N -l no-reload -d 'Flip current without reloading consumers'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette' \
    -s l -l list -d 'List reloadable consumers'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette' \
    -s n -l dry-run -d 'Print the plan, change nothing'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette; and test (__constellia_theme_engine) = noctalia' \
    -l from-shell -d 'Noctalia: render the desktop palette'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette; and test (__constellia_theme_engine) = noctalia' \
    -s b -l pure-black -d 'Noctalia: re-anchor dark surfaces to true black'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette' \
    -s s -l scheme -r -a '(__constellia_theme_schemes)' -d 'Scheme for an image'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette' \
    -s m -l mode -r -a 'light dark' -d 'Palette mode for an image'
complete -c constellia -n '__fish_seen_subcommand_from theme; and __fish_seen_subcommand_from palette; and not __constellia_theme_awaits_value' \
    -a 'alacritty kitty lazygit css scss rasi nvim herdr yazi foot cava hypr niri wal' -d 'Consumer'
complete -c constellia -n '__fish_seen_subcommand_from feel' -a 'default'
complete -c constellia -n '__fish_seen_subcommand_from feel' \
    -s N -l no-reload -d 'Flip feel/current without reloading apps/WM'
complete -c constellia -n '__fish_seen_subcommand_from feel' \
    -s n -l dry-run -d 'Print the plan, change nothing'
complete -c constellia -n '__fish_seen_subcommand_from shell' -a 'use select switch start stop status'
complete -c constellia -n '__fish_seen_subcommand_from shell; and __fish_seen_subcommand_from use switch' \
    -a 'noctalia atlanta none'
