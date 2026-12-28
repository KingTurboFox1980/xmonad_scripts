#!/usr/bin/env bash

# Change to the scripts directory, and exit if it fails
cd "$HOME/.config/scripts" || { echo "Error: Failed to change directory to $HOME/.config/scripts. Please ensure the path is correct."; exit 1; }

# Run the Python script to extract and update keybinds
python3 extract_keybinds.py "$HOME/.config/xmonad/xmonad.hs" "$HOME/.config/scripts/keybinds.txt"

# Provide feedback to the user
echo "Keybinds file updated successfully."
