#!/usr/bin/env bash

# Paths to your config files
DWM_CONFIG="$HOME/.suckless/dwm-flexipatch/config.def.h"
SXHKD_CONFIG="$HOME/.config/sxhkd/sxhkdrc"
OUTPUT_FILE="$HOME/.config/scripts/keybinds.txt"

# Change to the scripts directory
cd "$HOME/.config/scripts" || exit 1

# Run the Python script with the new paths
python3 extract_keybinds.py "$DWM_CONFIG" "$SXHKD_CONFIG" "$OUTPUT_FILE"

echo "Keybinds updated from dwm and sxhkd."
