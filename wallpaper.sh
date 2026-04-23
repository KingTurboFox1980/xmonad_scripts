#!/usr/bin/env bash

# --- Configuration ---

# Directory containing wallpapers
WALLPAPER_DIR="/home/j3ll0/Pictures/Wallpapers/"

# Wallpaper setter command (using xwallpaper as specified in your last script)
WALLPAPER_SETTER="xwallpaper --zoom"

# Pywal fox update command (only runs if pywalfox is installed)
PYWALFOX_CMD="pywalfox update"

# Dmenu options
DMENU_FONT="CaskaydiaCove:size=15"
DMENU_PROMPT="🎨 Select Wallpaper:"
DMENU_OPTS=("-i" "-l" "20" "-p" "$DMENU_PROMPT")

# --- Functions ---

# Function to update dmenu with pywal colors
get_dmenu_colors() {
    local PYWAL_COLORS="$HOME/.cache/wal/colors.sh"
    if [ -f "$PYWAL_COLORS" ]; then
        . "$PYWAL_COLORS"
        # Check if the colors variables are actually set by pywal
        if [ -n "$color0" ] && [ -n "$color15" ] && [ -n "$color1" ] && [ -n "$color7" ]; then
            DMENU_OPTS+=(
                "-nb" "$color0" # Normal background
                "-nf" "$color15" # Normal foreground
                "-sb" "$color1" # Selected background
                "-sf" "$color7" # Selected foreground
                "-fn" "$DMENU_FONT" # Font
            )
        fi
    fi
}

# Function to apply the selected wallpaper and update system colors
apply_wallpaper() {
    local wallpaper_path="$1"
    local wallpaper_filename=$(basename "$wallpaper_path")

    echo "🖼️ Applying: $wallpaper_filename"

    # 1. Apply Pywal theme (-q: quiet, -i: input image, -n: skip setting wallpaper itself)
    wal -q -i "$wallpaper_path" -n

    # 2. Apply colors to the current terminal (restores shell colors)
    (cat ~/.cache/wal/sequences &)

    # 3. Set the actual wallpaper
    $WALLPAPER_SETTER "$wallpaper_path"

    # 4. Reload other applications
    wal -R

    # 5. Update pywalfox if available
    if command -v pywalfox >/dev/null; then
        $PYWALFOX_CMD
    fi

    # 6. Send desktop notification with thumbnail
    if command -v notify-send >/dev/null; then
        notify-send \
            -i "$wallpaper_path" \
            "🎨 Theme Updated" \
            "Wallpaper '$wallpaper_filename' applied with synced colors!"
    fi

    echo "Wallpaper and color scheme updated successfully!"
}

# Function for random selection
random_picker() {
    if [ -d "$WALLPAPER_DIR" ] && [ "$(ls -A "$WALLPAPER_DIR")" ]; then
        # Pick a random wallpaper
        local wallpaper=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.gif" \) -print 2>/dev/null | shuf -n 1)
        apply_wallpaper "$wallpaper"
    else
        echo "Error: Wallpaper directory is empty or does not exist at $WALLPAPER_DIR"
        exit 1
    fi
}

# Function for dmenu selection
dmenu_picker() {
    get_dmenu_colors

    # Build Wallpaper Map (Friendly Names)
    declare -A WALLPAPER_MAP
    while IFS= read -r fullpath; do
        filename=$(basename "$fullpath")
        WALLPAPER_MAP["$filename"]="$fullpath"
    done < <(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.gif" \) -print 2>/dev/null | sort)

    # Dmenu Selection
    local SELECTED_NAME=$(printf "%s\n" "${!WALLPAPER_MAP[@]}" | sort | dmenu "${DMENU_OPTS[@]}")
    local SELECTED_WALLPAPER="${WALLPAPER_MAP[$SELECTED_NAME]}"

    if [ -n "$SELECTED_WALLPAPER" ]; then
        apply_wallpaper "$SELECTED_WALLPAPER"
    else
        echo "❌ No wallpaper selected. Exiting."
    fi
}

# --- Main Execution ---

case "$1" in
    --dmenu)
        # Allows you to call the script explicitly for dmenu picking
        dmenu_picker
        ;;

    --interval)
        # Allows you to cycle wallpapers at a given interval
        local interval=$2
        if [ -z "$interval" ]; then
            echo "Error: No interval specified. Usage: $0 --interval 30m"
            exit 1
        fi
        echo "Starting wallpaper cycle every $interval..."
        while true; do
            random_picker
            sleep "$interval"
        done
        ;;

    *)
        # Default action: pick a random wallpaper once
        random_picker
        ;;
esac
