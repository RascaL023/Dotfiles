# Completion for matugen-ctl, loaded lazily from
# ~/.config/fish/completions/matugen-ctl.fish.

# Resolve the wrapper (possibly a symlink) so the lists follow the checkout.
function __matugen_ctl_root --description 'Directory of the installed matugen-ctl'
    set -l bin (command -v matugen-ctl)
    test -n "$bin"; or return 1
    path dirname (path resolve $bin)
end

function __matugen_feel_profiles --description 'Feel profiles from core/feel/profiles'
    set -l root (__matugen_ctl_root); or return
    set -l dirs $root/core/feel/profiles/*/
    test -d $dirs[1]; or return
    path basename -- $dirs
end

function __matugen_consumers --description 'Render consumers reported by palette.sh'
    set -l root (__matugen_ctl_root); or return
    test -x $root/script/palette.sh; or return
    $root/script/palette.sh --list 2>/dev/null
end

complete -c matugen-ctl -f
complete -c matugen-ctl -s h -l help -d 'Show help'

complete -c matugen-ctl -n '__fish_use_subcommand' -a palette -d 'Render a palette from a wallpaper or blueprint'
complete -c matugen-ctl -n '__fish_use_subcommand' -a feel -d 'Render a feel profile'
complete -c matugen-ctl -n '__fish_use_subcommand' -a reload -d 'Reload consumers without rendering'
complete -c matugen-ctl -n '__fish_use_subcommand' -a list -d 'List palettes, feel profiles, consumers'
complete -c matugen-ctl -n '__fish_use_subcommand' -a status -d 'Show the active palette and feel profile'
complete -c matugen-ctl -n '__fish_use_subcommand' -a help -d 'Show help'

complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -F
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -s n -l dry-run -d 'Render without activating'
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -s s -l scheme -r -a 'scheme-tonal-spot scheme-content scheme-expressive scheme-fidelity scheme-fruit-salad scheme-monochrome scheme-neutral scheme-rainbow scheme-vibrant scheme-smart' -d 'Skema matugen untuk sumber gambar'
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -s m -l mode -r -a 'light dark' -d 'Mode palet untuk sumber gambar'
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -l list -d 'List consumers and exit'

complete -c matugen-ctl -n '__fish_seen_subcommand_from feel' -a '(__matugen_feel_profiles)' -d 'Feel profile'
complete -c matugen-ctl -n '__fish_seen_subcommand_from feel' -l wm -a 'auto hypr niri' -d 'WM yang dirender'
complete -c matugen-ctl -n '__fish_seen_subcommand_from feel' -s n -l dry-run -d 'Render tanpa aktivasi/reload'
complete -c matugen-ctl -n '__fish_seen_subcommand_from feel' -l no-reload -d 'Aktifkan tanpa reload konsumen'
complete -c matugen-ctl -n '__fish_seen_subcommand_from reload' -a '(__matugen_consumers)' -d 'Consumer'
