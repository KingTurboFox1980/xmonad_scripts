#!/usr/bin/env bash

# Import the colors
. "${HOME}/.cache/wal/colors.sh"

# Set your desired font and size
FONT="Orbitron-17"

if [[ "$1" ]]; then 
    dmenu -i -fn "$FONT" -nb "$color0" -nf "$color15" -sb "$color1" -sf "$color15"
else
    dmenu_run -fn "$FONT" -nb "$color0" -nf "$color15" -sb "$color1" -sf "$color15"
fi
