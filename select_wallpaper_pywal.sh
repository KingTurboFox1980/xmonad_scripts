#!/usr/bin/env bash

# ── Configuration ──

# Directory containing wallpapers
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"

# Rofi options (Adjusted to match your new theme's structure/size)
ROFI_FONT="CaskaydiaCove 14"
ROFI_PROMPT="🎨 Select Wallpaper:"
ROFI_OPTS=(
    "-dmenu"
    "-i"
    "-p" "$ROFI_PROMPT"
    "-format" "s"
    "-no-show-icons"
    "-font" "$ROFI_FONT"
)

# ── Functions ──

# Function to update Rofi with pywal colors and custom transparency theme
update_rofi_colors() {
    local PYWAL_COLORS="$HOME/.cache/wal/colors.sh"
    if [ -f "$PYWAL_COLORS" ]; then
        # 🌈 Load Pywal colors
        . "$PYWAL_COLORS"
        if [ -n "$color0" ] && [ -n "$color15" ] && [ -n "$color1" ] && [ -n "$color7" ]; then
            
            # 🧭 Rofi theme string with Pywal colors and transparency
            # **FIX: Added 'prompt' block to vertically center the text.**
            ROFI_THEME="window {
                location: north;
                width: 100%;
                background-color: ${color0}cc;
                border: 0;
                padding: 0;
            }
            mainbox { padding: 0; }
            inputbar { children: [ prompt, entry ]; } /* Explicitly define children for better control */
            prompt { 
                padding: 4px 0 0 0; /* <-- FIX: Add top padding to lower the prompt text */
                background-color: ${color0}00;
                text-color: ${color15};
            }
            entry {
                padding: 4px 10px 0 0; /* Add top padding to align with prompt */
                background-color: ${color0}00;
                text-color: ${color15};
            }
            listview { lines: 14; fixed-height: true; }
            element {
                padding: 4px 10px;
                background-color: ${color0}cc;
                text-color: ${color15};
            }
            element selected {
                background-color: ${color1}cc;
                text-color: ${color15};
            }
            textbox { text-color: ${color15}; }"

            # Apply the new theme string
            ROFI_OPTS+=(
                "-theme-str" "$ROFI_THEME"
            )
        fi
    else
        echo "⚠️ Pywal colors not found. Running Rofi with default theme." >&2
    fi
}

# Function to reload system components (includes XFCE fix)
reload_components() {
    wal -R # Reload cached colors for Xresources and running apps

    # ── XFCE Desktop Reload (CRITICAL FIX) ──
    if command -v xfdesktop >/dev/null; then
        echo "🔄 Reloading XFCE Desktop..."
        # Forces XFCE to re-read the backdrop settings
        xfdesktop --reload
    fi
    
    # ── Reload Polybar ──
    if pgrep -x polybar >/dev/null; then
        echo "🔄 Restarting Polybar..."
        pkill polybar &
        ~/.config/polybar/launch.sh &
    fi

    # ── Reload Xmobar ──
    if pgrep -x xmobar >/dev/null; then
        echo "🔄 Reloading Xmobar..."
        xmonad --restart
    fi
}

# ── Main Logic ──

# 1. Update Rofi options with pywal colors and transparency
update_rofi_colors

# 2. Check for wallpaper directory and build map
if [ ! -d "$WALLPAPER_DIR" ] || [ -z "$(find "$WALLPAPER_DIR" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.gif" \) -print -quit 2>/dev/null)" ]; then
    echo "❌ Error: Wallpaper directory is empty or does not exist at $WALLPAPER_DIR" >&2
    exit 1
fi

declare -A WALLPAPER_MAP
WALLPAPER_LIST=""
while IFS= read -r fullpath; do
    filename=$(basename "$fullpath")
    # Store the full path in the map
    WALLPAPER_MAP["$filename"]="$fullpath"
    # Append the filename to the list for Rofi input
    WALLPAPER_LIST+="$filename\n"
done < <(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.gif" \) -print 2>/dev/null | sort)

# 3. Rofi Selection
SELECTED_NAME=$(echo -e "$WALLPAPER_LIST" | rofi "${ROFI_OPTS[@]}")
SELECTED_WALLPAPER="${WALLPAPER_MAP[$SELECTED_NAME]}"

# 4. Apply Wallpaper and Theme
if [ -n "$SELECTED_WALLPAPER" ]; then
    echo "🖼️ Applying: $SELECTED_NAME"

    # Set Pywal color scheme (-n: prevents wal from setting the wallpaper)
    wal -i "$SELECTED_WALLPAPER" -n
    
    # Set wallpaper using xfconf-query (XFCE specific fix)
    if command -v xfconf-query >/dev/null; then
        echo "🖼️ Setting wallpaper via xfconf-query..."
        
        # 1. Set the image file path
        xfconf-query -c xfce4-desktop -p /backdrop/screen0/monitor0/workspace0/last-image -s "$SELECTED_WALLPAPER" --type string
        
        # 2. Explicitly set the image style (5 = Zoom)
        xfconf-query -c xfce4-desktop -p /backdrop/screen0/monitor0/workspace0/image-style -s 5 --type int
    else
        echo "❌ Error: xfconf-query command not found. Cannot set wallpaper." >&2
    fi

    # 5. Reload components, including the XFCE desktop reload
    reload_components
    
    # Added the full path to the wallpaper using -i for the notification thumbnail
    notify-send \
        -i "$SELECTED_WALLPAPER" \
        "🎨 Theme Updated" \
        "Wallpaper '$SELECTED_NAME' applied with synced colors!"
else
    echo "❌ No wallpaper selected. Exiting."
fi
