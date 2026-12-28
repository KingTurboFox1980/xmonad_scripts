#!/usr/bin/env bash
# glow.sh — pick a glow mode/effect in rofi, then pick color (if applicable)

PICOM_CONF="${HOME}/.config/picom/picom.conf"
ROFI_CONFIG="${HOME}/.config/rofi/config.rasi"
RAZER_CYCLE="${HOME}/.config/scripts/razer_cycle.sh"

DRACULA_BG="#282a36"
DRACULA_BG_ALPHA="#282a36e6"
DRACULA_CURRENT="#44475a"
DRACULA_FG="#f8f8f2"
DRACULA_PURPLE="#bd93f9"
DRACULA_GREEN="#50fa7b"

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
PYWAL_COLORS="${HOME}/.cache/wal/colors.sh"
if [ -f "$PYWAL_COLORS" ]; then
    # shellcheck source=/dev/null
    . "$PYWAL_COLORS"
    PYWAL_HEX=$(printf '%s' "${color1:-}" | tr '[:upper:]' '[:lower:]')
fi

CURRENT_HEX=$(awk -F'"' '/^[[:space:]]*shadow-color[[:space:]]*=/ {print $2}' "$PICOM_CONF" 2>/dev/null | tr '[:upper:]' '[:lower:]')

rofi_menu_theme() {
    local width="$1"
    local lines="$2"
    local cols="${3:-1}"
    cat <<EOF
window { width: ${width}; location: center; anchor: center; background-color: ${DRACULA_BG_ALPHA}; border: 2px; border-color: ${DRACULA_PURPLE}; }
listview { columns: ${cols}; lines: ${lines}; dynamic: true; fixed-height: true; scrollbar: false; background-color: transparent; }
element { padding: 5px; background-color: transparent; }
element-text { background-color: transparent; color: ${DRACULA_FG}; text-color: ${DRACULA_FG}; font: "Space Age 14"; }
element selected, element selected.normal { background-color: ${DRACULA_CURRENT}; text-color: ${DRACULA_GREEN}; }
element-text selected, element-text selected.normal { background-color: transparent; color: ${DRACULA_GREEN}; text-color: ${DRACULA_GREEN}; }
EOF
}

update_picom_shadow() {
    local target_hex="$1"
    [ -f "$PICOM_CONF" ] || return 1
    sed -i "s|^[[:space:]]*shadow-color[[:space:]]*=[[:space:]]*\".*\"|shadow-color = \"${target_hex}\"|" "$PICOM_CONF"
}

sync_razer_static() {
    local target_hex="$1"
    local display_name="$2"
    local led_status="LEDs skipped (razer-cli not found)"

    if command -v razer-cli >/dev/null 2>&1; then
        pkill -f "razer_led.sh" 2>/dev/null || true
        pkill -f "razer_morph_loop|razer_wheel_loop|razer_pulse_loop|razer_flicker_loop|razer_audio_loop|razer_color_loop" 2>/dev/null || true
        local hex_clean
        hex_clean="${target_hex#\#}"
        if razer-cli -e static -c "$hex_clean" >/dev/null 2>&1; then
            led_status="LEDs matched: #${hex_clean^^}"
        else
            led_status="LEDs failed: #${hex_clean^^}"
        fi
    fi

    if command -v dunstify >/dev/null 2>&1; then
        dunstify \
            -a "glow" \
            -i "${HOME}/.config/dunst/icons/palette.png" \
            -h "string:x-dunst-stack-tag:glow" \
            -t 3000 \
            "Glow Updated" "${display_name}: ${target_hex}\n${led_status}"
    fi
}

apply_color_choice() {
    local target_hex="$1"
    local display_name="$2"

    if ! update_picom_shadow "$target_hex"; then
        dunstify -u critical "Glow" "picom config not found at $PICOM_CONF" 2>/dev/null || true
        exit 1
    fi
    sync_razer_static "$target_hex" "$display_name"
}

# Build color list for picker / random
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
        clean_hex=$(printf '%s' "$hex" | tr '[:upper:]' '[:lower:]')
        if [ "$clean_hex" = "$CURRENT_HEX" ]; then
            MENU_ITEMS+=("  ${name} ★")
        else
            MENU_ITEMS+=("  ${name}")
        fi
        HEX_MAP+=("$hex")
        NAME_MAP+=("$name")
    fi
done

pick_random_color() {
    while true; do
        local rand_idx=$((RANDOM % ${#HEX_MAP[@]}))
        local h="${HEX_MAP[$rand_idx]}"
        if [ "$h" != "SKIP" ] && [ "$h" != "RANDOM" ] && [ "$h" != "AUTO" ]; then
            printf '%s|%s\n' "$h" "${NAME_MAP[$rand_idx]}"
            return 0
        fi
    done
}

pick_color_rofi() {
    local color_lines=$(( (${#MENU_ITEMS[@]} + 1) / 2 ))
    local idx
    idx=$(printf '%s\n' "${MENU_ITEMS[@]}" | rofi -i -dmenu \
        -p "GLOW COLOR" \
        -config "$ROFI_CONFIG" \
        -theme-str "$(rofi_menu_theme "700px" "$color_lines" "2")" \
        -format i \
        -no-custom)
    [ -z "$idx" ] && exit 0

    local h="${HEX_MAP[$idx]}"
    local n="${NAME_MAP[$idx]}"

    [ "$h" = "SKIP" ] && exit 0
    if [ "$h" = "RANDOM" ]; then
        IFS='|' read -r h n < <(pick_random_color)
    elif [ "$h" = "AUTO" ]; then
        [ -z "$PYWAL_HEX" ] && exit 1
        h="$PYWAL_HEX"
        n="Auto (Pywal)"
    fi
    apply_color_choice "$h" "$n"
}

run_razer_effect_picker() {
    [ -f "$RAZER_CYCLE" ] || {
        dunstify -u critical "Glow" "razer_cycle.sh not found" 2>/dev/null || true
        exit 1
    }

    mapfile -t EFFECT_LINES < <(awk '
        /EFFECT_DEFS=\(/ { in_arr=1; next }
        in_arr && /^\)/ { exit }
        in_arr {
            gsub(/^[[:space:]]*"|"[[:space:]]*$/, "")
            if ($0 != "") print $0
        }
    ' "$RAZER_CYCLE")

    [ "${#EFFECT_LINES[@]}" -eq 0 ] && exit 1

    DISPLAY_EFFECTS=()
    ACTION_MAP=()
    NAME_MAP_FX=()
    for entry in "${EFFECT_LINES[@]}"; do
        IFS='|' read -r fx_name fx_icon fx_action <<< "$entry"
        DISPLAY_EFFECTS+=("${fx_icon}  ${fx_name}")
        ACTION_MAP+=("$fx_action")
        NAME_MAP_FX+=("$fx_name")
    done

    local fx_lines=$(( (${#DISPLAY_EFFECTS[@]} + 1) / 2 ))
    local fx_idx
    fx_idx=$(printf '%s\n' "${DISPLAY_EFFECTS[@]}" | rofi -i -dmenu \
        -p "EFFECT" \
        -config "$ROFI_CONFIG" \
        -theme-str "$(rofi_menu_theme "820px" "$fx_lines" "2")" \
        -format i \
        -no-custom)
    [ -z "$fx_idx" ] && exit 0

    local target_action="${ACTION_MAP[$fx_idx]}"
    local target_name="${NAME_MAP_FX[$fx_idx]}"

    # Find matching index in razer_cycle.sh and apply via state file
    local state_file="/tmp/razer_effect_index"
    local found_idx="$fx_idx"
    echo "$found_idx" > "$state_file"
    "$RAZER_CYCLE" >/dev/null 2>&1 &

    if command -v dunstify >/dev/null 2>&1; then
        dunstify \
            -a "glow" \
            -i "${HOME}/.config/dunst/icons/palette.png" \
            -h "string:x-dunst-stack-tag:glow" \
            -t 2500 \
            "Effect Applied" "LEDs matched: ${target_name}"
    fi
}

# CLI shortcuts
case "${1:-}" in
    --auto)
        [ -z "$PYWAL_HEX" ] && exit 1
        apply_color_choice "$PYWAL_HEX" "Auto (Pywal)"
        exit 0
        ;;
    --random)
        IFS='|' read -r h n < <(pick_random_color)
        apply_color_choice "$h" "$n"
        exit 0
        ;;
    --effects)
        run_razer_effect_picker
        exit 0
        ;;
esac

# Stage 1: Pick effect / mode
EFFECT_MODES=(
    "🎨  Static Glow + LED Color"
    "✨  Auto (Pywal) Glow + LED"
    "🎲  Random Glow + LED Color"
    "🌈  Razer Effect Suite (40 profiles)"
)

mode_idx=$(printf '%s\n' "${EFFECT_MODES[@]}" | rofi -i -dmenu \
    -p "GLOW EFFECT" \
    -config "$ROFI_CONFIG" \
    -theme-str "$(rofi_menu_theme "550px" "4" "1")" \
    -format i \
    -no-custom)

[ -z "$mode_idx" ] && exit 0

case "$mode_idx" in
    0) pick_color_rofi ;;
    1)
        [ -z "$PYWAL_HEX" ] && exit 1
        apply_color_choice "$PYWAL_HEX" "Auto (Pywal)"
        ;;
    2)
        IFS='|' read -r h n < <(pick_random_color)
        apply_color_choice "$h" "$n"
        ;;
    3) run_razer_effect_picker ;;
esac
