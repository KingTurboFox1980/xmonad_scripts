#!/usr/bin/env bash

xmonad_keybindings_file="$HOME/.config/scripts/keybinds.txt"

# Read xmonad keybindings (first section)
xmonad_bindings=$(awk -F'\t' '
    { printf "XMONAD  |%-30s|%-40s\n", $1, $2 }
' "$xmonad_keybindings_file")


# Combine with xmonad first
combined_bindings="$xmonad_bindings"$'\n'"$sxhkd_bindings"

# Format for rofi display
formatted_keybindings=$(echo "$combined_bindings" | column -t -s '|')

# Show combined list in rofi
selected=$(echo "$formatted_keybindings" | rofi -dmenu -floating-window -i -p "(Run <keys> in terminal to update new keybinds from xmonad config)" -line-padding 4 -hide-scrollbar -theme ~/.config/rofi/keybinds.rasi)

# Check if user selected something
if [ -n "$selected" ]; then
    # Determine if it's from SXHKD (and executable)
    source=$(echo "$selected" | awk '{print $1}')
    if [[ "$source" == "SXHKD" ]]; then
        command=$(echo "$selected" | awk -F'|' '{print $3}' | xargs)
        if [ -n "$command" ]; then
            nohup $command &>/dev/null &
        fi
    fi
fi
