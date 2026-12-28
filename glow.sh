#!/usr/bin/env bash
# glow.sh — pick a picom shadow/glow color from rofi with zero-flicker reload

PICOM_CONF="${HOME}/.config/picom/picom.conf"

COLOR_DATA=(
    "HEADER|── Dracula ──────────────────────"
    "Purple|#BD93F9"
    "Pink|#FF79C6"
    "Cyan|#8BE9FD"
    "Green|#50FA7B"
    "Yellow|#F1FA8C"
    "Orange|#FFB86C"
    "Red|#FF5555"
    "Blue|#6272A4"

    "HEADER|── One Dark ──────────────────────"
    "Purple|#C678DD"
    "Blue|#61AFEF"
    "Cyan|#56B6C2"
    "Green|#98C379"
    "Yellow|#E5C07B"
    "Red|#E06C75"

    "HEADER|── Catppuccin ──────────────────────"
    "Mauve|#CBA6F7"
    "Pink|#F38BA8"
    "Flamingo|#F2CDCD"
    "Peach|#FAB387"
    "Yellow|#F9E2AF"
    "Green|#A6E3A1"
    "Teal|#94E2D5"
    "Blue|#89B4FA"
    "Lavender|#B4BEFE"

    "HEADER|── Tokyo Night ──────────────────────"
    "Purple|#9D7CD8"
    "Blue|#7AA2F7"
    "Cyan|#7DCFFF"
    "Green|#9ECE6A"
    "Red|#F7768E"
    "Orange|#FF9E64"

    "HEADER|── Nord ──────────────────────"
    "Frost Blue|#88C0D0"
    "Frost Teal|#8FBCBB"
    "Frost Steel|#81A1C1"
    "Frost Navy|#5E81AC"
    "Aurora Green|#A3BE8C"
    "Aurora Yellow|#EBCB8B"
    "Aurora Purple|#B48EAD"
    "Aurora Red|#BF616A"
    "Aurora Orange|#D08770"

    "HEADER|── Custom ──────────────────────"
    "Neon Purple|#9580FF"
    "Electric Blue|#04D9FF"
    "Matrix Green|#8AFF80"
    "Forest Green|#1F7411"
    "Deep Violet|#6D128D"
    "Neon Yellow|#FFFF80"
    "White|#FFFFFF"
)

PYWAL_HEX=""
PYWAL_COLORS="$HOME/.cache/wal/colors.sh"
if [ -f "$PYWAL_COLORS" ]; then
    . "$PYWAL_COLORS"
    PYWAL_HEX=$(echo "${color1}" | tr '[:upper:]' '[:lower:]')
fi

CURRENT_HEX=$(awk -F'"' '/^[[:space:]]*shadow-color[[:space:]]*=/ {print $2}' "$PICOM_CONF" 2>/dev/null | tr '[:upper:]' '[:lower:]')

MENU_ITEMS=()
HEX_MAP=()
NAME_MAP=()

if [ -n "$PYWAL_HEX" ]; then
    auto_label="Auto (Pywal)  ${PYWAL_HEX}"
    [ "$CURRENT_HEX" = "$PYWAL_HEX" ] && auto_label="${auto_label} ★"
    MENU_ITEMS+=("$auto_label")
    HEX_MAP+=("AUTO")
    NAME_MAP+=("Auto (Pywal)")
fi

MENU_ITEMS+=("Random")
HEX_MAP+=("RANDOM")
NAME_MAP+=("Random")

MENU_ITEMS+=("────────────────────────────────")
HEX_MAP+=("SKIP")
NAME_MAP+=("SKIP")

for item in "${COLOR_DATA[@]}"; do
    name="${item%%|*}"
    hex="${item##*|}"
    
    if [ "$name" = "HEADER" ]; then
        MENU_ITEMS+=("$hex")
        HEX_MAP+=("SKIP")
        NAME_MAP+=("SKIP")
    else
        clean_hex=$(echo "$hex" | tr '[:upper:]' '[:lower:]')
        if [ "$clean_hex" = "$CURRENT_HEX" ]; then
            MENU_ITEMS+=("  ${name} ★")
        else
            MENU_ITEMS+=("  ${name}")
        fi
        HEX_MAP+=("$hex")
        NAME_MAP+=("$name")
    fi
done

apply_and_restart() {
    local target_hex="$1"
    local display_name="$2"

    if [ ! -f "$PICOM_CONF" ]; then
        dunstify -u critical "Glow" "picom config not found at $PICOM_CONF"
        exit 1
    fi

    # 1. Update Picom shadow color in place
    sed -i "s|^[[:space:]]*shadow-color = \".*\"|shadow-color = \"${target_hex}\"|" "$PICOM_CONF"

    # 2. Restart picom cleanly (SIGUSR1 in pijulius often crashes on reload)
    pkill -u "$USER" -x picom 2>/dev/null || true
    while pgrep -u "$USER" -x picom >/dev/null; do
        sleep 0.05
    done
    picom --config "$PICOM_CONF" -b >/dev/null 2>&1

    # 3. Synchronize Razer Peripherals
    if command -v razer-cli >/dev/null; then
        pkill -f razer_led.sh
        local HEX_CLEAN=$(echo "${target_hex}" | sed 's/#//')
        razer-cli -e static -c "$HEX_CLEAN" >/dev/null 2>&1
    fi

    # 4. Trigger desktop notification
    dunstify \
        -a "glow" \
        -i "${HOME}/.config/dunst/icons/palette.png" \
        -h "string:x-dunst-stack-tag:glow" \
        -t 3000 \
        "Glow & LEDs Synced" "${display_name}: ${target_hex}"
}

if [ "$1" = "--auto" ]; then
    [ -z "$PYWAL_HEX" ] && exit 1
    apply_and_restart "$PYWAL_HEX" "Auto (Pywal)"
    exit 0
fi

if [ "$1" = "--random" ]; then
    while true; do
        rand_idx=$((RANDOM % ${#HEX_MAP[@]}))
        HEX="${HEX_MAP[$rand_idx]}"
        if [ "$HEX" != "SKIP" ] && [ "$HEX" != "RANDOM" ] && [ "$HEX" != "AUTO" ]; then
            NAME="${NAME_MAP[$rand_idx]}"
            break
        fi
    done
    apply_and_restart "$HEX" "$NAME"
    exit 0
fi

INDEX=$(printf "%s\n" "${MENU_ITEMS[@]}" | rofi -i -dmenu \
    -p "GLOW COLOR" \
    -font "Space Age 15" \
    -theme sidebar \
    -theme-str 'window { width: 300px; } listview { lines: 20; }' \
    -config /home/j3ll0/.config/rofi/config.rasi \
    -format i \
    -no-custom)

[ -z "$INDEX" ] && exit 0

SELECTED_HEX="${HEX_MAP[$INDEX]}"
SELECTED_NAME="${NAME_MAP[$INDEX]}"

[ "$SELECTED_HEX" = "SKIP" ] && exit 0

if [ "$SELECTED_HEX" = "RANDOM" ]; then
    while true; do
        rand_idx=$((RANDOM % ${#HEX_MAP[@]}))
        HEX="${HEX_MAP[$rand_idx]}"
        if [ "$HEX" != "SKIP" ] && [ "$HEX" != "RANDOM" ] && [ "$HEX" != "AUTO" ]; then
            NAME="${NAME_MAP[$rand_idx]}"
            break
        fi
    done
elif [ "$SELECTED_HEX" = "AUTO" ]; then
    HEX="$PYWAL_HEX"
    NAME="Auto (Pywal)"
else
    HEX="$SELECTED_HEX"
    NAME="$SELECTED_NAME"
fi

apply_and_restart "$HEX" "$NAME"
