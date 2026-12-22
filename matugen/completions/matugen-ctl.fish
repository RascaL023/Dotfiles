# Completion for matugen-ctl, loaded lazily from
# ~/.config/fish/completions/matugen-ctl.fish.

# Resolve the wrapper (possibly a symlink) so the lists follow the checkout.
function __matugen_ctl_root --description 'Directory of the installed matugen-ctl'
    set -l bin (command -v matugen-ctl)
    test -n "$bin"; or return 1
    path dirname (path resolve $bin)
end

function __matugen_schemes --description 'Scheme names from the wrapper itself'
    matugen-ctl palette --schemes 2>/dev/null
end

function __matugen_feel_profiles --description 'Feel profiles from core/feel/profiles'
    set -l root (__matugen_ctl_root); or return
    set -l dirs $root/core/feel/profiles/*/
    test -d $dirs[1]; or return
    path basename -- $dirs
end

complete -c matugen-ctl -f
complete -c matugen-ctl -s h -l help -d 'Show help'

complete -c matugen-ctl -n '__fish_use_subcommand' -a palette -d 'Render a palette from a wallpaper or blueprint'
complete -c matugen-ctl -n '__fish_use_subcommand' -a feel -d 'Render a feel profile'
complete -c matugen-ctl -n '__fish_use_subcommand' -a porter -d 'Render a Noctalia palette from a theme blueprint'
complete -c matugen-ctl -n '__fish_seen_subcommand_from porter' -F
complete -c matugen-ctl -n '__fish_seen_subcommand_from porter' -s n -l dry-run -d 'Print the actions, write nothing'
complete -c matugen-ctl -n '__fish_use_subcommand' -a list -d 'List palettes and feel profiles'
complete -c matugen-ctl -n '__fish_use_subcommand' -a help -d 'Show help'

complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -F
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -s n -l dry-run -d 'Print the actions, write nothing'
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -s s -l scheme -r -a '(__matugen_schemes)' -d 'Skema matugen untuk sumber gambar'
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -s m -l mode -r -a 'light dark' -d 'Mode palet untuk sumber gambar'
complete -c matugen-ctl -n '__fish_seen_subcommand_from palette' -l schemes -d 'Cetak nama skema yang sah'

complete -c matugen-ctl -n '__fish_seen_subcommand_from feel' -a '(__matugen_feel_profiles)' -d 'Feel profile'
complete -c matugen-ctl -n '__fish_seen_subcommand_from feel' -l wm -a 'auto hypr niri' -d 'WM yang dirender'
complete -c matugen-ctl -n '__fish_seen_subcommand_from feel' -s n -l dry-run -d 'Print the actions, write nothing'
