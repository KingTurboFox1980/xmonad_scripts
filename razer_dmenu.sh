#!/usr/bin/env bash
# razer_led_select.sh — pick Razer LED accent/profiles from rofi
# Requires: rofi, razer-cli, dunstify

AMBIENT_SCRIPT="${HOME}/.config/scripts/razer_led.sh"
EFFECTS_CYCLE_SCRIPT="${HOME}/.config/scripts/razer_cycle.sh"

# ── Color map (display name → hex) ───────────────────────────────────────────
declare -A COLORS=(
    # Dracula
    ["Dracula: Purple"]="#BD93F9"
    ["Dracula: Pink"]="#FF79C6"
    ["Dracula: Cyan"]="#8BE9FD"
    ["Dracula: Green"]="#50FA7B"
    ["Dracula: Yellow"]="#F1FA8C"
    ["Dracula: Orange"]="#FFB86C"
    ["Dracula: Red"]="#FF5555"
    ["Dracula: Blue"]="#6272A4"

    # One Dark
    ["One Dark: Purple"]="#C678DD"
    ["One Dark: Blue"]="#61AFEF"
    ["One Dark: Cyan"]="#56B6C2"
    ["One Dark: Green"]="#98C379"
    ["One Dark: Yellow"]="#E5C07B"
    ["One Dark: Red"]="#E06C75"

    # Catppuccin
    ["Catppuccin: Mauve"]="#CBA6F7"
    ["Catppuccin: Pink"]="#F38BA8"
    ["Catppuccin: Flamingo"]="#F2CDCD"
    ["Catppuccin: Peach"]="#FAB387"
    ["Catppuccin: Yellow"]="#F9E2AF"
    ["Catppuccin: Green"]="#A6E3A1"
    ["Catppuccin: Teal"]="#94E2D5"
    ["Catppuccin: Blue"]="#89B4FA"
    ["Catppuccin: Lavender"]="#B4BEFE"

    # Tokyo Night
    ["Tokyo Night: Purple"]="#9D7CD8"
    ["Tokyo Night: Blue"]="#7AA2F7"
    ["Tokyo Night: Cyan"]="#7DCFFF"
    ["Tokyo Night: Green"]="#9ECE6A"
    ["Tokyo Night: Red"]="#F7768E"
    ["Tokyo Night: Orange"]="#FF9E64"

    # Nord
    ["Nord: Frost Blue"]="#88C0D0"
    ["Nord: Frost Teal"]="#8FBCBB"
    ["Nord: Frost Steel"]="#81A1C1"
    ["Nord: Frost Navy"]="#5E81AC"
    ["Nord: Aurora Green"]="#A3BE8C"
    ["Nord: Aurora Yellow"]="#EBCB8B"
    ["Nord: Aurora Purple"]="#B48EAD"
    ["Nord: Aurora Red"]="#BF616A"
    ["Nord: Aurora Orange"]="#D08770"

    # Gruvbox
    ["Gruvbox: Yellow"]="#D79921"
    ["Gruvbox: Orange"]="#D65D0E"
    ["Gruvbox: Red"]="#CC241D"
    ["Gruvbox: Purple"]="#B16286"
    ["Gruvbox: Blue"]="#458588"
    ["Gruvbox: Aqua"]="#689D6A"
    ["Gruvbox: Green"]="#98971A"

    # Custom
    ["Custom: Neon Purple"]="#9580FF"
    ["Custom: Electric Blue"]="#04D9FF"
    ["Custom: Matrix Green"]="#8AFF80"
    ["Custom: Forest Green"]="#1F7411"
    ["Custom: Deep Violet"]="#6D128D"
    ["Custom: Neon Yellow"]="#FFFF80"
    ["Custom: White"]="#FFFFFF"
)

# ── Read pywal accent color ──────────────────────────────────────────────────
PYWAL_HEX=""
PYWAL_COLORS="$HOME/.cache/wal/colors.sh"
if [ -f "$PYWAL_COLORS" ]; then
    . "$PYWAL_COLORS"
    PYWAL_HEX=$(echo "${color1}" | tr '[:upper:]' '[:lower:]')
fi

# ── Check ambient daemon ──────────────────────────────────────────────────────
CYCLE_RUNNING=0
pgrep -f "razer_led.sh" >/dev/null && CYCLE_RUNNING=1

# Helper to kill all conflicting background LED tasks
kill_led_tasks() {
    pkill -f razer_led.sh
    pkill -f "razer_color_loop"
    pkill -f "razer_audio_loop"
    pkill -f "razer_morph_loop"
    [ -f "/tmp/razer_loop.pid" ] && rm -f "/tmp/razer_loop.pid"
}

# ── Service Restarter & Sync Helper (LED Only) ──────────────────────────────
apply_razer_led_only() {
    local target_hex="$1"
    local display_name="$2"

    local hex_clean=$(echo "${target_hex}" | sed 's/#//')
    local hex_full="#${hex_clean}"

    # Stop any background LED tasks
    kill_led_tasks

    # Update Razer LED lighting ONLY
    if command -v razer-cli >/dev/null; then
        razer-cli -e static -c "$hex_clean" >/dev/null 2>&1
    fi

    # Trigger Desktop Notification
    dunstify \
        -a "razer_led" \
        -i "${HOME}/.config/dunst/icons/palette.png" \
        -h "string:x-dunst-stack-tag:razer_led" \
        -t 3000 \
        "Razer LEDs Updated" "${display_name}: ${hex_full}"
}

# ── Direct CLI Arguments ──────────────────────────────────────────────────────
if [ "$1" = "--auto" ]; then
    if [ -z "$PYWAL_HEX" ]; then
        dunstify -u critical "Razer LEDs" "No pywal cache found."
        exit 1
    fi
    apply_razer_led_only "$PYWAL_HEX" "Auto (Pywal)"
    exit 0
fi

if [ "$1" = "--random" ]; then
    all_keys=("${!COLORS[@]}")
    NAME="${all_keys[RANDOM % ${#all_keys[@]}]}"
    HEX="${COLORS[$NAME]}"
    apply_razer_led_only "$HEX" "$NAME"
    exit 0
fi

if [ "$1" = "--cycle" ]; then
    kill_led_tasks
    if [ -x "$EFFECTS_CYCLE_SCRIPT" ]; then
        "$EFFECTS_CYCLE_SCRIPT" &
    else
        dunstify -u critical "Razer LEDs" "Effects script not executable at:\n$EFFECTS_CYCLE_SCRIPT"
    fi
    exit 0
fi

# ── Build Structural Menus & Index Key Maps ──────────────────────────────────
MENU_ITEMS=()
KEY_MAP=()

# Hardware Effects Cycle Option
MENU_ITEMS+=("Effects Cycle ⚡")
KEY_MAP+=("EFFECTS_CYCLE")

MENU_ITEMS+=("── Razer Profiles ──────────────────")
KEY_MAP+=("SKIP")

RAZER_PROFILES=(
    "Rainbow Wave"
    "Spectrum Cycle"
    "Audio Visualizer (CAVA)"
    "Pywal Aurora Morph"
    "Cyberpunk Morph"
    "Ocean Wave Morph"
    "Firestorm Morph"
    "Electric Surge Morph"
    "Purple Dream Morph"
    "Matrix Rain Morph"
    "Neon Party Morph"
    "Party Mode (Fast Strobing)"
    "Gaming Reactive"
    "Static Primary Accent (Pywal)"
    "Static Secondary Accent"
    "Dual-Color Breath"
    "Random Color Breath"
    "Smooth Wallpaper Morph"
    "Starlight Sparkle"
    "Ripple Splash"
    "Night Mode (Dim Warm Red)"
)

for idx in "${!RAZER_PROFILES[@]}"; do
    MENU_ITEMS+=("  ⚡ ${RAZER_PROFILES[$idx]}")
    KEY_MAP+=("RAZER_PROFILE_${idx}")
done

MENU_ITEMS+=("────────────────────────────────")
KEY_MAP+=("SKIP")

cycle_label="Ambient Cycle"
[ $CYCLE_RUNNING -eq 1 ] && cycle_label="${cycle_label} ★"
MENU_ITEMS+=("$cycle_label")
KEY_MAP+=("CYCLE")

if [ -n "$PYWAL_HEX" ]; then
    auto_label="Auto (Pywal)  ${PYWAL_HEX}"
    MENU_ITEMS+=("$auto_label")
    KEY_MAP+=("AUTO")
fi

MENU_ITEMS+=("Random")
KEY_MAP+=("RANDOM")

MENU_ITEMS+=("LEDs Off")
KEY_MAP+=("OFF")

MENU_ITEMS+=("────────────────────────────────")
KEY_MAP+=("SKIP")

categories=("Dracula" "One Dark" "Catppuccin" "Tokyo Night" "Nord" "Gruvbox" "Custom")
for cat in "${categories[@]}"; do
    MENU_ITEMS+=("── ${cat} ──────────────────────")
    KEY_MAP+=("SKIP")

    mapfile -t cat_keys < <(printf "%s\n" "${!COLORS[@]}" | grep "^${cat}:" | sort)
    for fullkey in "${cat_keys[@]}"; do
        short="${fullkey##*: }"
        MENU_ITEMS+=("  ${short}")
        KEY_MAP+=("$fullkey")
    done
done

# ── Show Rofi Menu ────────────────────────────────────────────────────────────
INDEX=$(printf "%s\n" "${MENU_ITEMS[@]}" | rofi -i -dmenu \
    -p "RAZER LEDS" \
    -font "Space Age 13" \
    -theme sidebar \
    -theme-str 'window { width: 350px; } listview { lines: 25; }' \
    -config "${HOME}/.config/rofi/config.rasi" \
    -format i \
    -no-custom)

[ -z "$INDEX" ] && exit 0

SELECTED_KEY="${KEY_MAP[$INDEX]}"
[ "$SELECTED_KEY" = "SKIP" ] && exit 0

# ── Handle Selection ──────────────────────────────────────────────────────────
case "$SELECTED_KEY" in
    "EFFECTS_CYCLE")
        kill_led_tasks
        if [ -x "$EFFECTS_CYCLE_SCRIPT" ]; then
            "$EFFECTS_CYCLE_SCRIPT" &
        else
            dunstify -u critical "Razer LEDs" "Effects script not executable at:\n$EFFECTS_CYCLE_SCRIPT"
        fi
        exit 0
        ;;

    RAZER_PROFILE_*)
        profile_idx="${SELECTED_KEY#RAZER_PROFILE_}"
        kill_led_tasks
        if [ -x "$EFFECTS_CYCLE_SCRIPT" ]; then
            "$EFFECTS_CYCLE_SCRIPT" "$profile_idx" &
        else
            dunstify -u critical "Razer LEDs" "Effects script not executable at:\n$EFFECTS_CYCLE_SCRIPT"
        fi
        exit 0
        ;;

    "CYCLE")
        kill_led_tasks
        [ -x "$AMBIENT_SCRIPT" ] && "$AMBIENT_SCRIPT" &
        dunstify -a "razer_led" -i "${HOME}/.config/dunst/icons/palette.png" \
            -h "string:x-dunst-stack-tag:razer_led" -t 3000 \
            "Ambient Cycle" "Activated Multi-Theme LED Loop 🌀"
        exit 0
        ;;

    "OFF")
        kill_led_tasks
        razer-cli -e static -c "000000" >/dev/null 2>&1
        dunstify -a "razer_led" -i "${HOME}/.config/dunst/icons/palette.png" \
            -h "string:x-dunst-stack-tag:razer_led" -t 3000 \
            "Razer Setup" "LED Backlight Disabled 🚫"
        exit 0
        ;;

    "RANDOM")
        all_keys=("${!COLORS[@]}")
        NAME="${all_keys[RANDOM % ${#all_keys[@]}]}"
        HEX="${COLORS[$NAME]}"
        apply_razer_led_only "$HEX" "$NAME"
        ;;

    "AUTO")
        if [ -z "$PYWAL_HEX" ]; then
            dunstify -u critical "Razer LEDs" "No pywal cache found."
            exit 1
        fi
        apply_razer_led_only "$PYWAL_HEX" "Auto (Pywal)"
        ;;

    *)
        if [ -n "${COLORS[$SELECTED_KEY]}" ]; then
            apply_razer_led_only "${COLORS[$SELECTED_KEY]}" "$SELECTED_KEY"
        fi
        ;;
esac
