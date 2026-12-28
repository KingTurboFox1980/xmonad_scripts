#!/usr/bin/env bash
#
# wallpaper.sh — Choose or shuffle wallpapers with synced system colors,
#                 and direct Razer LED syncing (No Picom Killer).

# --- Configuration ---

WALLPAPER_DIR="/home/j3ll0/Pictures/Wallpapers/"
WALLPAPER_SETTER="xwallpaper --zoom"
PYWALFOX_CMD="pywalfox update"
PYWAL_COLORS_CACHE="$HOME/.cache/wal/colors.sh"

# Using ProFont IIx Nerd Font Mono
DMENU_FONT="ProFont IIx Nerd Font Mono:size=15"
DMENU_PROMPT="Select Wallpaper: "
DMENU_OPTS=("-i" "-l" "20" "-p" "$DMENU_PROMPT")

# --- Functions ---

get_dmenu_colors() {
    if [ -f "$PYWAL_COLORS_CACHE" ]; then
        . "$PYWAL_COLORS_CACHE"
        if [ -n "$color0" ] && [ -n "$color15" ] && [ -n "$color1" ] && [ -n "$color7" ]; then
            DMENU_OPTS+=(
                "-nb" "$color0"
                "-nf" "$color15"
                "-sb" "$color1"
                "-sf" "$color7"
                "-fn" "$DMENU_FONT"
            )
        fi
    fi
}

apply_wallpaper() {
    local wallpaper_path="$1"
    local wallpaper_filename=$(basename "$wallpaper_path")

    # 1. Generate Pywal palette color schemes quietly (-n skips background setting since xwallpaper handles it)
    wal -q -i "$wallpaper_path" -n
    
    # Critical Step: Wait a fraction of a second for Pywal to write out the cache files.
    sleep 0.2

    # 2. Force apply colors to currently open terminal profiles safely
    (cat "$PYWAL_COLORS_CACHE" &) 2>/dev/null

    # 3. Mount the physical image to the background canvas instantly without resetting windows
    $WALLPAPER_SETTER "$wallpaper_path"

    # Load the fresh palette variables into the active script shell memory
    if [ -f "$PYWAL_COLORS_CACHE" ]; then
        unset color0 color1 color7 color15 
        . "$PYWAL_COLORS_CACHE"
    fi

    # 4. Apply static accent color from Pywal cache to Razer LEDs
    if [ -f "$PYWAL_COLORS_CACHE" ] && command -v razer-cli >/dev/null; then
        # Kill any active background color loops
        pkill -f "glow.sh" 2>/dev/null
        pkill -f "razer_color_loop" 2>/dev/null
        pkill -f "razer_led.sh" 2>/dev/null
        pkill -f "razer_morph_loop" 2>/dev/null

        # Reload Pywal colors to ensure memory is fresh
        . "$PYWAL_COLORS_CACHE"

        # Extract primary accent color (color1), fallback to FF0055 if empty, strip '#'
        RAW_COLOR="${color1:-#FF0055}"
        HEX_COLOR="${RAW_COLOR#\#}"

        # Apply static lighting color directly to Razer hardware
        razer-cli -e static -c "$HEX_COLOR" >/tmp/razer_debug.log 2>&1
    fi
    
    # 5. Update Pywalfox parameters if utility exists
    if command -v pywalfox >/dev/null; then
        $PYWALFOX_CMD
    fi

    # 6. Broadcast confirmation via dunstify
    if command -v dunstify >/dev/null; then
        dunstify \
                -a "wallpaper_engine" \
                -i "$wallpaper_path" \
                -h "string:x-dunst-stack-tag:wallpaper" \
                -t 4000 \
                "Theme Synchronized" \
                "Wallpaper: ${wallpaper_filename} 🎨"
    fi
}

random_picker() {
    if [ -d "$WALLPAPER_DIR" ] && [ "$(ls -A "$WALLPAPER_DIR")" ]; then
        local wallpaper=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.gif" \) -print 2>/dev/null | shuf -n 1)
        apply_wallpaper "$wallpaper"
    else
        if command -v dunstify >/dev/null; then
            dunstify -u critical -a "wallpaper_engine" "Error" "Wallpaper folder is empty or target path missing at:\n$WALLPAPER_DIR"
        else
            echo "Error: Wallpaper directory is empty or does not exist at $WALLPAPER_DIR"
        fi
        exit 1
    fi
}

dmenu_picker() {
    get_dmenu_colors

    declare -A WALLPAPER_MAP
    while IFS= read -r fullpath; do
        filename=$(basename "$fullpath")
        WALLPAPER_MAP["$filename"]="$fullpath"
    done < <(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.gif" \) -print 2>/dev/null | sort)

    local SELECTED_NAME=$(printf "%s\n" "${!WALLPAPER_MAP[@]}" | sort | dmenu "${DMENU_OPTS[@]}")
    local SELECTED_WALLPAPER="${WALLPAPER_MAP[$SELECTED_NAME]}"

    if [ -n "$SELECTED_WALLPAPER" ]; then
        apply_wallpaper "$SELECTED_WALLPAPER"
    else
        echo "No wallpaper selected. Exiting."
    fi
}

# --- Main Runtime Branching ---

case "$1" in
    --dmenu)
        dmenu_picker
        ;;
    --random)
        random_picker
        ;;
    *)
        # Default behavior: Pick one random wallpaper and stop. No loop.
        random_picker
        ;;
esac
