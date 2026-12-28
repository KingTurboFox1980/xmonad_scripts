#!/usr/bin/env bash
#
# wallpaper.sh — Rofi thumbnail wallpaper picker with pywal theme synchronization.

# ── 1. Load Pywal Colors ──
PYWAL_COLORS="${HOME}/.cache/wal/colors.sh"
if [ -f "$PYWAL_COLORS" ]; then
    # shellcheck source=/dev/null
    . "$PYWAL_COLORS"
else
    if command -v dunstify >/dev/null; then
        dunstify -u critical "Error" "Pywal colors not found. Run 'wal' first."
    else
        notify-send -u critical "Error" "Pywal colors not found. Run 'wal' first."
    fi
    exit 1
fi

BG="$color0"
FG="$color15"
ACCENT="$color1"

FONT="ProFont IIx Nerd Font Mono 10"
PYWALFOX_CMD="pywalfox update"
WALLPAPER_SETTER="xwallpaper --zoom"

# ── 2. Configuration ──
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"

# ── 3. Main Logic ──
if [ ! -d "$WALLPAPER_DIR" ]; then
    if command -v dunstify >/dev/null; then
        dunstify -u critical "Error" "Wallpaper directory not found"
    else
        notify-send -u critical "Error" "Wallpaper directory not found"
    fi
    exit 1
fi

# Build wallpaper list with icons for rofi
declare -A WALLPAPER_MAP
ROFI_INPUT=""

while IFS= read -r -d '' file; do
    name=$(basename "$file")
    WALLPAPER_MAP["$name"]="$file"
    ROFI_INPUT+="${name}\0icon\x1f${file}\n"
done < <(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.gif" \) -print0 | sort -z)

if [ -z "$ROFI_INPUT" ]; then
    dunstify -u critical "Error" "No wallpapers found in $WALLPAPER_DIR" 2>/dev/null || true
    exit 1
fi

# Rofi theme override for compact thumbnail grid + filenames
ROFI_THEME="
window {
    width: 75%;
    background-color: ${BG}e6;
    border: 2px;
    border-color: ${ACCENT};
    border-radius: 10px;
    padding: 12px;
}
mainbox {
    background-color: transparent;
    children: [ inputbar, listview ];
}
inputbar {
    background-color: transparent;
    text-color: ${FG};
    margin: 0px 0px 10px 0px;
}
prompt {
    text-color: ${ACCENT};
    font: \"${FONT}\";
}
entry {
    text-color: ${FG};
    font: \"${FONT}\";
}
listview {
    columns: 5;
    lines: 4;
    spacing: 8px;
    scrollbar: true;
    fixed-columns: true;
    background-color: transparent;
}
element {
    orientation: vertical;
    padding: 6px;
    border-radius: 6px;
    background-color: transparent;
}
element selected, element selected.normal {
    background-color: ${ACCENT};
    text-color: ${BG};
}
element-icon {
    size: 96px;
    horizontal-align: 0.5;
    background-color: transparent;
}
element-text {
    horizontal-align: 0.5;
    vertical-align: 0.5;
    font: \"${FONT}\";
    text-color: ${FG};
    background-color: transparent;
}
element-text selected, element-text selected.normal {
    text-color: ${BG};
    background-color: transparent;
}
"

SELECTED_NAME=$(printf '%b' "$ROFI_INPUT" | rofi -dmenu -i -show-icons \
    -p "🎨 Wallpaper: " \
    -theme-str "$ROFI_THEME" \
    -no-custom)

if [ -z "$SELECTED_NAME" ]; then
    exit 0
fi

SELECTED_WALLPAPER="${WALLPAPER_MAP[$SELECTED_NAME]}"

# ── 4. Apply Theme & Reload ──
if [ -f "$SELECTED_WALLPAPER" ]; then
    # Set Pywal colors (-n avoids setting wallpaper via wal)
    wal -q -i "$SELECTED_WALLPAPER" -n

    # Wait briefly for Pywal to write out cache files
    sleep 0.3

    # Reload colors to capture the updated palette variables instantly
    if [ -f "$PYWAL_COLORS" ]; then
        unset color0 color1 color7 color15
        # shellcheck source=/dev/null
        . "$PYWAL_COLORS"
        ACCENT="$color1"
    fi

    # Set the wallpaper
    $WALLPAPER_SETTER "$SELECTED_WALLPAPER"

    # Force apply colors to currently open terminal profiles
    (cat ~/.cache/wal/sequences &)

    # Reload components
    wal -R

    # Apply Pywal color1 directly to Razer Keyboard (no menu)
    if [ -n "$ACCENT" ] && command -v razer-cli >/dev/null; then
        pkill -f razer_led.sh 2>/dev/null || true
        HEX_CLEAN=$(echo "${ACCENT}" | sed 's/#//')
        razer-cli -e static -c "$HEX_CLEAN" >/dev/null 2>&1
    fi

    # Update pywalfox if available
    if command -v pywalfox >/dev/null; then
        $PYWALFOX_CMD
    fi

    # Clean confirmation notification
    if command -v dunstify >/dev/null; then
        dunstify \
            -a "wallpaper_engine" \
            -i "$SELECTED_WALLPAPER" \
            -h "string:x-dunst-stack-tag:wallpaper" \
            -t 4000 \
            "Theme Synchronized" \
            "Wallpaper: ${SELECTED_NAME}\nLEDs & Glow matched successfully! 🎨"
    fi
fi
