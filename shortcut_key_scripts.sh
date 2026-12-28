#!/usr/bin/env bash

# 🌈 Load Pywal colors
. "${HOME}/.cache/wal/colors.sh"

# Define colors for dmenu
BG="$color0"
FG="$color15"
ACCENT="$color1"
FONT="Space Age:size=18"

# 📁 Script directory
SCRIPTS_DIR="$HOME/.config/scripts"

# ⏰ Snooze timer helper
get_remaining_snooze_time() {
    if [ -f /tmp/snooze_end_time ]; then
        local end=$(cat /tmp/snooze_end_time)
        local now=$(date +%s)
        local remaining=$((end - now))
        (( remaining > 0 )) && echo "$remaining" || { rm /tmp/snooze_end_time; echo "0"; }
    else
        echo "0"
    fi
}

# 🔕 Dunst status logic
if dunstctl is-paused | grep -q "true"; then
    status=" SILENCED"
    remaining=$(get_remaining_snooze_time)
    snooze_timer=$([[ "$remaining" -gt 0 ]] && echo " (Resumes in $((remaining / 60))m $((remaining % 60))s)" || echo "")
else
    status=" ACTIVE"
    snooze_timer=""
fi

# 📋 Menu options
OPTIONS=$(cat <<EOF
📂 FAV PLACES
🔎 WEB SEARCH (M2)
🔗 WEB FAVS
📊 RUNNING PROCESSES
🌎 Mount OneDrive
🚧 Launch Polybar
📊 SHOW / HIDE CONKY
🗓 CALENDAR
🌂 WEATHER
📊 MISSION CENTER (M5)
🔌 POWER OPTIONS (SUPER + X)
💻 REDSHIFT (F9)
💻 SCREEN OFF
⌨️ RELOAD SXHKD KEYBINDS
⏰ SNOOZE NOTIFICATIONS
EOF
)

# 🚀 Launch dmenu
CHOICE=$(echo -e "$OPTIONS" | dmenu \
    -i \
    -p "🔧" \
    -fn "$FONT" \
    -nb "$BG" \
    -nf "$FG" \
    -sb "$ACCENT" \
    -sf "$BG" \
    -l 15)

# 🚪 Exit if nothing selected
[[ -z "$CHOICE" ]] && exit 0

# 🎯 Dispatch actions
case "$CHOICE" in
    "📂 FAV PLACES") "$SCRIPTS_DIR/dwmfolders.sh" ;;
    "🔎 WEB SEARCH (M2)") "$SCRIPTS_DIR/dmenu-websearch.sh" ;;
    "🔗 WEB FAVS") "$SCRIPTS_DIR/dmenu-bookmark.sh" ;;
    "📊 RUNNING PROCESSES") "$SCRIPTS_DIR/dmenu-process.sh" ;;
    "🌎 Mount OneDrive") "$HOME/.config/scripts/onedrive-mount.sh" ;;
    "🚧 Launch Polybar") "$HOME/.config/polybar/launch.sh" ;;
    "📊 SHOW / HIDE CONKY") "$HOME/.config/scripts/toggle_conky.sh" ;;
    "🗓 CALENDAR") flatpak run eu.betterbird.Betterbird -calendar ;;
    "🌂 WEATHER") "$SCRIPTS_DIR/weather_3.sh" ;;
    "📊 MISSION CENTER (SUPER + ESCAPE)") mission-center & ;;
    "🔌 POWER OPTIONS (SUPER + X)") "$SCRIPTS_DIR/powermenu/powermenu.sh" ;;
    "💻 REDSHIFT (F9)") "$SCRIPTS_DIR/redshift.sh" ;;
    "💻 SCREEN OFF") xset dpms force off ;;
    "⌨️ RELOAD SXHKD KEYBINDS")
        pkill -USR1 -x sxhkd && dunstify -a "sxhkd" -i "${HOME}/.config/dunst/icons/keyboard.png" -t 1500 "⌨️ SXHKD" "Keybinds reloaded successfully!"
        ;;
    "⏰ SNOOZE NOTIFICATIONS")
        snooze_time=$(echo -e "5m\n10m\n15m\n30m\n90m\n120m\n180m" | dmenu -p "⏰ Snooze for:" -fn "monospace:size=13" -nb "$BG" -nf "$FG" -sb "$ACCENT" -sf "$BG")
        if [[ -n "$snooze_time" ]]; then
            notify-send "⏰ Notifications snoozed" "Paused for $snooze_time."
            dunstctl set-paused true
            end_time=$(($(date +%s) + $(echo "$snooze_time" | sed 's/[a-z]//g') * 60))
            echo "$end_time" > /tmp/snooze_end_time
            sleep "$snooze_time" && dunstctl set-paused false && notify-send "📨 Notifications resumed"
        fi
        ;;
    *) echo "❌ No valid option chosen." ;;
esac
