# Completion for noctalia-ctl, loaded lazily from
# ~/.config/fish/completions/noctalia-ctl.fish.

function __noctalia_schemes --description 'Scheme names from the wrapper itself'
    noctalia-ctl palette --schemes 2>/dev/null
end

complete -c noctalia-ctl -f
complete -c noctalia-ctl -s h -l help -d 'Show help'

complete -c noctalia-ctl -n '__fish_use_subcommand' -a palette -d 'Render a palette into the store'
complete -c noctalia-ctl -n '__fish_use_subcommand' -a help -d 'Show help'

complete -c noctalia-ctl -n '__fish_seen_subcommand_from palette' -F
complete -c noctalia-ctl -n '__fish_seen_subcommand_from palette' -s n -l dry-run -d 'Print the actions, write nothing'
complete -c noctalia-ctl -n '__fish_seen_subcommand_from palette' -s s -l scheme -r -a '(__noctalia_schemes)' -d 'Color generation scheme'
complete -c noctalia-ctl -n '__fish_seen_subcommand_from palette' -s m -l mode -r -a 'light dark' -d 'Render config and default mode'
complete -c noctalia-ctl -n '__fish_seen_subcommand_from palette' -l schemes -d 'Print the valid scheme names'
complete -c noctalia-ctl -n '__fish_seen_subcommand_from palette' -s b -l pure-black -d 'Re-anchor dark surfaces to true black'
complete -c noctalia-ctl -n '__fish_seen_subcommand_from palette' -l from-shell -d 'Render the palette Noctalia currently resolved'
