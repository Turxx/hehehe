source /usr/share/cachyos-fish-config/cachyos-config.fish

# overwrite greeting
# potentially disabling fastfetch
#function fish_greeting
#    # smth smth
#end

# added by Lucid
starship init fish | source

# added by Lucid: no greeting when a terminal opens
set -g fish_greeting
