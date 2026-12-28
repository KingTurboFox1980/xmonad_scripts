#!/usr/bin/env bash

# Load pywal colors
. "${HOME}/.cache/wal/colors.sh"

# Define the display options (Capitalized with Icons)
#  = Performance,  = Balanced,  = Power Saver
options=" Performance\n Balanced\n Power-Saver"

# Font settings: Cascadia Code SemiBold 17
FONT="CaskaydiaCove Nerd Font:style=SemiBold:size=17"

# Launch dmenu
selection=$(echo -e "$options" | dmenu -i -p "Power Profile:" \
    -fn "$FONT" \
    -nb "$color0" -nf "$color15" \
    -sb "$color2" -sf "$color0")

# Convert the selection to lowercase for the system command
# This takes the second word and makes it lowercase (e.g., Performance -> performance)
profile=$(echo "$selection" | awk '{print tolower($2)}')

# Apply the selection
if [ -n "$profile" ]; then
    powerprofilesctl set "$profile"
    notify-send "Power Management" "Profile switched to ${profile^}" -i battery
fi
