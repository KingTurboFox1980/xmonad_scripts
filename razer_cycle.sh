#!/usr/bin/env bash
#
# razer_cycle.sh — Ultimate 40-Profile Razer RGB Suite with Wallpaper Sync & Audio Hooks

STATE_FILE="/tmp/razer_effect_index"
PID_FILE="/tmp/razer_loop.pid"
PYWAL_COLORS="$HOME/.cache/wal/colors.sh"
PYWAL_RAW="$HOME/.cache/wal/colors"
WALLPAPER_FILE="$HOME/.cache/wal/wal"

# --- Terminate Conflicting Background Loops via PID & Pkill ---
if [ -f "$PID_FILE" ]; then
    OLD_PID=$(cat "$PID_FILE")
    if [ -n "$OLD_PID" ] && kill -0 "$OLD_PID" 2>/dev/null; then
        kill -9 "$OLD_PID" 2>/dev/null
    fi
    rm -f "$PID_FILE"
fi
pkill -f "razer_color_loop" 2>/dev/null
pkill -f "razer_audio_loop" 2>/dev/null
pkill -f "razer_morph_loop" 2>/dev/null
pkill -f "razer_pulse_loop" 2>/dev/null
pkill -f "razer_flicker_loop" 2>/dev/null
pkill -f "razer_wheel_loop" 2>/dev/null
pkill -f razer_led.sh 2>/dev/null

# --- Pywal & Dynamic Color Engine ---
HEX_ACCENT1="FF79C6"
HEX_ACCENT2="8BE9FD"
HEX_ACCENT3="BD93F9"
HEX_ACCENT4="50FA7B"

if [ -f "$PYWAL_COLORS" ]; then
    # shellcheck disable=SC1090
    . "$PYWAL_COLORS"
    [ -n "${color1:-}" ] && HEX_ACCENT1=$(echo "$color1" | sed 's/#//')
    [ -n "${color2:-}" ] && HEX_ACCENT2=$(echo "$color2" | sed 's/#//')
    [ -n "${color3:-}" ] && HEX_ACCENT3=$(echo "$color3" | sed 's/#//')
    [ -n "${color4:-}" ] && HEX_ACCENT4=$(echo "$color4" | sed 's/#//')
elif [ -f "$PYWAL_RAW" ]; then
    mapfile -t WAL_LINES < "$PYWAL_RAW"
    [ -n "${WAL_LINES[1]:-}" ] && HEX_ACCENT1=$(echo "${WAL_LINES[1]}" | sed 's/#//')
    [ -n "${WAL_LINES[2]:-}" ] && HEX_ACCENT2=$(echo "${WAL_LINES[2]}" | sed 's/#//')
    [ -n "${WAL_LINES[3]:-}" ] && HEX_ACCENT3=$(echo "${WAL_LINES[3]}" | sed 's/#//')
    [ -n "${WAL_LINES[4]:-}" ] && HEX_ACCENT4=$(echo "${WAL_LINES[4]}" | sed 's/#//')
fi

# Helper: Random Hex Generator
rand_hex() {
    printf "%02X%02X%02X" $((RANDOM%256)) $((RANDOM%256)) $((RANDOM%256))
}

HEX_RAND1=$(rand_hex)
HEX_RAND2=$(rand_hex)

# --- Helper: Eased Color Morphing Engine ---
run_morph_engine() {
    local COLORS=("$@")
    (
        echo $$ > "$PID_FILE"
        exec -a "razer_morph_loop" bash -c '
        COLORS=("$@")
        STEPS=25; DELAY=0.04
        hex_to_r() { printf "%d" "0x${1:0:2}"; }
        hex_to_g() { printf "%d" "0x${1:2:2}"; }
        hex_to_b() { printf "%d" "0x${1:4:2}"; }
        NUM_C=${#COLORS[@]}

        while true; do
            for ((i=0; i<NUM_C; i++)); do
                NEXT_I=$(( (i + 1) % NUM_C ))
                C1="${COLORS[$i]}"; C2="${COLORS[$NEXT_I]}"
                R1=$(hex_to_r "$C1"); G1=$(hex_to_g "$C1"); B1=$(hex_to_b "$C1")
                R2=$(hex_to_r "$C2"); G2=$(hex_to_g "$C2"); B2=$(hex_to_b "$C2")

                for ((s=0; s<=STEPS; s++)); do
                    t=$(( s * 1000 / STEPS ))
                    if [ $t -lt 500 ]; then
                        factor=$(( 2 * t * t / 1000 ))
                    else
                        t_inv=$(( 1000 - t ))
                        factor=$(( 1000 - (2 * t_inv * t_inv / 1000) ))
                    fi

                    CUR_R=$(( R1 + (R2 - R1) * factor / 1000 ))
                    CUR_G=$(( G1 + (G2 - G1) * factor / 1000 ))
                    CUR_B=$(( B1 + (B2 - B1) * factor / 1000 ))

                    HEX_OUT=$(printf "%02X%02X%02X" "$CUR_R" "$CUR_G" "$CUR_B")
                    razer-cli -e static -c "$HEX_OUT" >/dev/null 2>&1
                    sleep "$DELAY"
                done
                sleep 0.8
            done
        done
        ' _ "${COLORS[@]}"
    ) &
}

# --- Helper: Continuous HSV Color Wheel Engine ---
run_wheel_engine() {
    local STEP_DEG="${1:-3}"
    local DELAY="${2:-0.05}"
    local START_HUE="${3:-0}"
    (
        echo $$ > "$PID_FILE"
        exec -a "razer_wheel_loop" bash -c '
        STEP_DEG="$1"
        DELAY="$2"
        HUE="$3"

        # Integer HSV (H: 0..359, S: 0..100, V: 0..100) -> RGB hex
        hsv_to_hex() {
            local h=$1 s=$2 v=$3
            local region=$(( h / 60 ))
            local remainder=$(( (h - region * 60) * 6 ))
            local p=$(( (v * (100 - s)) / 100 ))
            local q=$(( (v * (6000 - s * remainder)) / 6000 ))
            local t=$(( (v * (6000 - s * (360 - remainder))) / 6000 ))

            local r g b
            case "$region" in
                0) r=$v; g=$t; b=$p ;;
                1) r=$q; g=$v; b=$p ;;
                2) r=$p; g=$v; b=$t ;;
                3) r=$p; g=$q; b=$v ;;
                4) r=$t; g=$p; b=$v ;;
                *) r=$v; g=$p; b=$q ;;
            esac

            local r8=$(( r * 255 / 100 ))
            local g8=$(( g * 255 / 100 ))
            local b8=$(( b * 255 / 100 ))
            printf "%02X%02X%02X" "$r8" "$g8" "$b8"
        }

        while true; do
            HEX_OUT=$(hsv_to_hex "$HUE" 100 100)
            razer-cli -e static -c "$HEX_OUT" >/dev/null 2>&1
            HUE=$(( (HUE + STEP_DEG) % 360 ))
            sleep "$DELAY"
        done
        ' _ "$STEP_DEG" "$DELAY" "$START_HUE"
    ) &
}

# --- Helper: Heartbeat / Breathing Pulse Engine ---
run_pulse_engine() {
    local COLOR_HEX="$1"
    (
        echo $$ > "$PID_FILE"
        exec -a "razer_pulse_loop" bash -c '
        HEX="$1"
        hex_to_r() { printf "%d" "0x${1:0:2}"; }
        hex_to_g() { printf "%d" "0x${1:2:2}"; }
        hex_to_b() { printf "%d" "0x${1:4:2}"; }

        R=$(hex_to_r "$HEX"); G=$(hex_to_g "$HEX"); B=$(hex_to_b "$HEX")
        STEPS=30; DELAY=0.03

        while true; do
            # Pulse Up
            for ((s=10; s<=STEPS; s++)); do
                cur_r=$(( R * s / STEPS ))
                cur_g=$(( G * s / STEPS ))
                cur_b=$(( B * s / STEPS ))
                razer-cli -e static -c "$(printf "%02X%02X%02X" "$cur_r" "$cur_g" "$cur_b")" >/dev/null 2>&1
                sleep "$DELAY"
            done
            # Pulse Down
            for ((s=STEPS; s>=10; s--)); do
                cur_r=$(( R * s / STEPS ))
                cur_g=$(( G * s / STEPS ))
                cur_b=$(( B * s / STEPS ))
                razer-cli -e static -c "$(printf "%02X%02X%02X" "$cur_r" "$cur_g" "$cur_b")" >/dev/null 2>&1
                sleep "$DELAY"
            done
            sleep 0.2
        done
        ' _ "$COLOR_HEX"
    ) &
}

# --- Helper: Warm Candle Flicker Engine ---
run_flicker_engine() {
    local COLOR_HEX="$1"
    (
        echo $$ > "$PID_FILE"
        exec -a "razer_flicker_loop" bash -c '
        HEX="$1"
        hex_to_r() { printf "%d" "0x${1:0:2}"; }
        hex_to_g() { printf "%d" "0x${1:2:2}"; }
        hex_to_b() { printf "%d" "0x${1:4:2}"; }

        R=$(hex_to_r "$HEX"); G=$(hex_to_g "$HEX"); B=$(hex_to_b "$HEX")

        while true; do
            scale=$(( 45 + RANDOM % 56 ))
            cur_r=$(( R * scale / 100 ))
            cur_g=$(( G * scale / 100 ))
            cur_b=$(( B * scale / 100 ))
            [ $cur_r -gt 255 ] && cur_r=255
            [ $cur_g -gt 255 ] && cur_g=255
            [ $cur_b -gt 255 ] && cur_b=255

            razer-cli -e static -c "$(printf "%02X%02X%02X" "$cur_r" "$cur_g" "$cur_b")" >/dev/null 2>&1
            delay_ms=$(( 40 + RANDOM % 120 ))
            sleep "0.$(printf "%03d" "$delay_ms")"
        done
        ' _ "$COLOR_HEX"
    ) &
}

# --- 40 Complete Profile Definitions ---
EFFECT_DEFS=(
    "Rainbow Wave|🌊|wave"
    "Spectrum Cycle|🌈|spectrum"
    "Color Wheel|🎡|color_wheel"
    "Pywal Hue Sweep|🌀|color_wheel_pywal"
    "Audio Visualizer (CAVA)|🎵|audio_visualizer"
    "Pywal Aurora Morph|🌌|aurora_pywal"
    "Cyberpunk Morph|🌆|cyberpunk"
    "Ocean Wave Morph|🌊|ocean_wave"
    "Firestorm Morph|🔥|firestorm"
    "Electric Surge Morph|⚡|electric_surge"
    "Purple Dream Morph|🔮|purple_dream"
    "Matrix Rain Morph|🟢|matrix_rain"
    "Neon Party Morph|🪩|neon_party"
    "Party Mode (Fast Strobing)|🎉|party_mode"
    "Gaming Reactive|🎮|gaming_reactive"
    "Static Primary Accent (Pywal)|🎨|static_accent1"
    "Static Secondary Accent|💎|static_accent2"
    "Static Tertiary Accent|🪻|static_accent3"
    "Static Quaternary Accent|🌿|static_accent4"
    "Dual-Color Breath|🫁|breath_dual"
    "Dual-Color Breath (Alt)|🫧|breath_dual_alt"
    "Random Color Breath|💨|breath_random"
    "Smooth Wallpaper Morph|✨|wallpaper_morph"
    "Starlight Sparkle|✨|starlight"
    "Starlight Accent Sparkle|🌟|starlight_accent"
    "Ripple Splash|💧|ripple"
    "Night Mode (Dim Warm Red)|🌙|night_mode"
    "Heartbeat Pulse|💓|heartbeat"
    "Focus Ice Pulse|🧊|focus_ice"
    "Candle Flicker|🕯️|candle_flicker"
    "Emergency Strobe|🚨|emergency_strobe"
    "Tokyo Night Morph|🌃|tokyo_night"
    "Synthwave Sunset Morph|🌅|synthwave_sunset"
    "Nordic Frost Morph|❄️|nordic_frost"
    "Emerald Forest Morph|🌲|emerald_forest"
    "Sakura Bloom Morph|🌸|sakura_bloom"
    "Solaris Gold Morph|🪙|solaris_gold"
    "Blood Moon Eclipse|🩸|blood_moon"
    "Solar Flare Pulse|☀️|solar_flare"
    "Stealth Eco Mode (Off)|🖤|stealth_off"
)

NUM_EFFECTS=${#EFFECT_DEFS[@]}

# --- Read & Validate Cycle Index ---
if [ -f "$STATE_FILE" ]; then
    CURRENT_INDEX=$(cat "$STATE_FILE")
    [[ "$CURRENT_INDEX" =~ ^[0-9]+$ ]] || CURRENT_INDEX=0
else
    CURRENT_INDEX=0
fi

CURRENT_INDEX=$(( CURRENT_INDEX % NUM_EFFECTS ))
IFS="|" read -r EFFECT_NAME EFFECT_ICON EFFECT_ACTION <<< "${EFFECT_DEFS[$CURRENT_INDEX]}"

# --- Apply Active Profile ---
case "$EFFECT_ACTION" in
    "wave")
        razer-cli -e wave >/dev/null 2>&1
        ;;
    "spectrum")
        razer-cli -e spectrum >/dev/null 2>&1
        ;;
    "color_wheel")
        run_wheel_engine 3 0.05 0
        ;;
    "color_wheel_pywal")
        run_wheel_engine 2 0.06 280
        ;;
    "audio_visualizer")
        if command -v cava >/dev/null; then
            (
                echo $$ > "$PID_FILE"
                exec -a "razer_audio_loop" bash -c '
                HEX_BASE="$1"
                CAVA_CONF="/tmp/cava_razer.conf"
                cat << "EOF" > "$CAVA_CONF"
[general]
bars = 2
framerate = 60
sensitivity = 120

[input]
method = pulse
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
EOF
                r_base=$(printf "%d" "0x${HEX_BASE:0:2}")
                g_base=$(printf "%d" "0x${HEX_BASE:2:2}")
                b_base=$(printf "%d" "0x${HEX_BASE:4:2}")

                cava -p "$CAVA_CONF" | while read -r line; do
                    read -r left right <<< "$line"
                    left=$(echo "$left" | tr -d ";" | tr -d " ")
                    right=$(echo "$right" | tr -d ";" | tr -d " ")
                    [[ "$left" =~ ^[0-9]+$ ]] || left=0
                    [[ "$right" =~ ^[0-9]+$ ]] || right=0

                    val=$(( (left + right) / 200 ))

                    cur_r=$(( r_base * val / 100 ))
                    cur_g=$(( g_base * val / 100 ))
                    cur_b=$(( b_base * val / 100 ))

                    [ $cur_r -gt 255 ] && cur_r=255
                    [ $cur_g -gt 255 ] && cur_g=255
                    [ $cur_b -gt 255 ] && cur_b=255

                    HEX_OUT=$(printf "%02X%02X%02X" "$cur_r" "$cur_g" "$cur_b")
                    razer-cli -e static -c "$HEX_OUT" >/dev/null 2>&1
                done
                ' _ "$HEX_ACCENT1"
            ) &
        else
            razer-cli -e breath_single -c "$HEX_ACCENT1" >/dev/null 2>&1
        fi
        ;;
    "aurora_pywal")
        run_morph_engine "$HEX_ACCENT1" "$HEX_ACCENT2" "$HEX_ACCENT3" "$HEX_ACCENT4"
        ;;
    "cyberpunk")
        run_morph_engine "FF0055" "00F0FF" "FFE600" "7000FF"
        ;;
    "ocean_wave")
        run_morph_engine "002B5B" "0075A2" "00E5FF" "D9F8C4"
        ;;
    "firestorm")
        run_morph_engine "FF0000" "FF5500" "FF8800" "FFFF00"
        ;;
    "electric_surge")
        run_morph_engine "00FFCC" "0099FF" "3300FF" "CC00FF"
        ;;
    "purple_dream")
        run_morph_engine "2A085C" "681283" "B100E8" "F070FF"
        ;;
    "matrix_rain")
        run_morph_engine "003300" "008800" "00FF00" "AAFFAA"
        ;;
    "neon_party")
        run_morph_engine "FF007F" "7F00FF" "00FF7F" "FFBF00"
        ;;
    "tokyo_night")
        run_morph_engine "1A1B26" "7AA2F7" "BB9AF7" "F7768E"
        ;;
    "synthwave_sunset")
        run_morph_engine "FF2A85" "FF7B54" "FFB26B" "6A0572"
        ;;
    "nordic_frost")
        run_morph_engine "2E3440" "5E81AC" "88C0D0" "E5E9F0"
        ;;
    "emerald_forest")
        run_morph_engine "0B3B24" "1B6B43" "2ECC71" "A3E4D7"
        ;;
    "sakura_bloom")
        run_morph_engine "FF85A1" "FBB1BD" "F7CAD0" "FFF0F3"
        ;;
    "solaris_gold")
        run_morph_engine "7F4F00" "C68B00" "FFB703" "FFF3B0"
        ;;
    "blood_moon")
        run_morph_engine "2B0000" "800000" "FF0000" "FF5555"
        ;;
    "party_mode")
        (
            echo $$ > "$PID_FILE"
            exec -a "razer_color_loop" bash -c '
            while true; do
                HEX_R=$(printf "%02X%02X%02X" $((RANDOM%256)) $((RANDOM%256)) $((RANDOM%256)))
                razer-cli -e static -c "$HEX_R" >/dev/null 2>&1
                sleep 0.08
            done
            '
        ) &
        ;;
    "emergency_strobe")
        (
            echo $$ > "$PID_FILE"
            exec -a "razer_color_loop" bash -c '
            COLORS=("FF0000" "0066FF")
            idx=0
            while true; do
                razer-cli -e static -c "${COLORS[$idx]}" >/dev/null 2>&1
                idx=$(( (idx + 1) % 2 ))
                sleep 0.12
            done
            '
        ) &
        ;;
    "heartbeat")
        run_pulse_engine "$HEX_ACCENT1"
        ;;
    "focus_ice")
        run_pulse_engine "$HEX_ACCENT2"
        ;;
    "candle_flicker")
        run_flicker_engine "FF7B00"
        ;;
    "solar_flare")
        run_pulse_engine "FF5500"
        ;;
    "gaming_reactive")
        razer-cli -e reactive -c "$HEX_ACCENT1" >/dev/null 2>&1
        ;;
    "static_accent1")
        razer-cli -e static -c "$HEX_ACCENT1" >/dev/null 2>&1
        ;;
    "static_accent2")
        razer-cli -e static -c "$HEX_ACCENT2" >/dev/null 2>&1
        ;;
    "static_accent3")
        razer-cli -e static -c "$HEX_ACCENT3" >/dev/null 2>&1
        ;;
    "static_accent4")
        razer-cli -e static -c "$HEX_ACCENT4" >/dev/null 2>&1
        ;;
    "breath_dual")
        razer-cli -e breath_dual -c "$HEX_ACCENT1,$HEX_ACCENT2" >/dev/null 2>&1
        ;;
    "breath_dual_alt")
        razer-cli -e breath_dual -c "$HEX_ACCENT3,$HEX_ACCENT4" >/dev/null 2>&1
        ;;
    "breath_random")
        razer-cli -e breath_random >/dev/null 2>&1
        ;;
    "wallpaper_morph")
        run_morph_engine "$HEX_ACCENT1" "$HEX_RAND1" "$HEX_RAND2" "$HEX_ACCENT2"
        ;;
    "starlight")
        razer-cli -e starlight >/dev/null 2>&1
        ;;
    "starlight_accent")
        razer-cli -e starlight -c "$HEX_ACCENT2" >/dev/null 2>&1
        ;;
    "ripple")
        razer-cli -e ripple -c "$HEX_ACCENT1" >/dev/null 2>&1
        ;;
    "night_mode")
        razer-cli -e static -c "330500" >/dev/null 2>&1
        ;;
    "stealth_off")
        razer-cli -e off >/dev/null 2>&1
        ;;
esac

# --- Dunst OSD Notification ---
STEP_NUM=$(( CURRENT_INDEX + 1 ))

if command -v dunstify >/dev/null; then
    BAR_WIDTH=12
    FILLED=$(( STEP_NUM * BAR_WIDTH / NUM_EFFECTS ))
    EMPTY=$(( BAR_WIDTH - FILLED ))
    PROGRESS_BAR=""
    for ((p=0; p<FILLED; p++)); do PROGRESS_BAR+="█"; done
    for ((p=0; p<EMPTY; p++)); do PROGRESS_BAR+="░"; done

    dunstify \
        -a "razer" \
        -i "${HOME}/.config/dunst/icons/palette.png" \
        -h "string:x-dunst-stack-tag:razer" \
        -h "int:value:$(( STEP_NUM * 100 / NUM_EFFECTS ))" \
        -t 2200 \
        "${EFFECT_ICON} Razer Profile [${STEP_NUM}/${NUM_EFFECTS}]" \
        "<b>${EFFECT_NAME}</b>\n<span fgcolor='#8BE9FD'>[${PROGRESS_BAR}]</span>"
fi

# Audio Feedback Cue
if command -v paplay >/dev/null && [ -f "/usr/share/sounds/freedesktop/stereo/audio-volume-change.oga" ]; then
    paplay /usr/share/sounds/freedesktop/stereo/audio-volume-change.oga &
fi

# --- Increment Index for Next Call ---
NEXT_INDEX=$(( (CURRENT_INDEX + 1) % NUM_EFFECTS ))
echo "$NEXT_INDEX" > "$STATE_FILE"
