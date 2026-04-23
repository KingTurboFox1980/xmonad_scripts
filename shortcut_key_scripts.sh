#!/usr/bin/env bash
# 🌈 Load Pywal colors
. "${HOME}/.cache/wal/colors.sh"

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

# 🔕 Dunst status
if dunstctl is-paused | grep -q "true"; then
    status=" SILENCED"
    remaining=$(get_remaining_snooze_time)
    snooze_timer=$([[ "$remaining" -gt 0 ]] && echo " (Resumes in $((remaining / 60))m $((remaining % 60))s)" || echo "")
else
    status=" ACTIVE"
    snooze_timer=""
fi

# 🔔 Notification count
num_notifications=$("$SCRIPTS_DIR/count_notifications.sh")

# 📋 Menu options
OPTIONS=$(cat <<EOF
🔄 Update Flatpaks
🔄 NixOS Maintenance
🖼️ D-MENU WALLPAPER
📂 FAV PLACES
🔎 WEB SEARCH (SUPER + S)
🔗 WEB FAVS
🗘 RELOAD POLYBAR (SUPER + P)
☁ MOUNT / UnMount OneDrive
🗓 CALENDAR
🌂 WEATHER
💡 VIM Keyhints
💡 XMONAD Keyhints
💡 UPDATE XMONAD Keyhints
🔌 POWER OPTIONS (SUPER + X)
🚀 CPU POWER MODE
💻 REDSHIFT (F9)
💻 SCREEN OFF (F6)
⏰ SNOOZE NOTIFICATIONS
EOF
)

# 🧭 Rofi theme string with Pywal colors and transparency
ROFI_THEME="window {
  location: north;
  width: 100%;
  background-color: ${color0}cc;
  border: 0;
  padding: 0;
}
mainbox { padding: 0; }
listview { lines: 18; fixed-height: true; }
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

# 🚀 Launch Rofi
CHOICE=$(echo -e "$OPTIONS" | rofi -dmenu -i -p "🔧" -font "CaskaydiaCove 14" -theme-str "$ROFI_THEME")

# 🚪 Exit if nothing selected
[[ -z "$CHOICE" ]] && exit 0

# 🎯 Dispatch actions
case "$CHOICE" in
    "🔄 Update Flatpaks")
        # Improved Flatpak update with cleanup
        exec kitty --class=floatterm \
           -o initial_window_width=950 \
           -o initial_window_height=650 \
           -e bash -c "
               echo '🔄 Updating Flatpaks...';
               flatpak update -y;
               echo '';
               echo '🧹 Removing unused and EOL runtimes...';
               flatpak uninstall --unused -y;
               echo '';
               echo '✅ Flatpak update & cleanup finished successfully.';
               echo '';
               echo 'Press Enter to close this window...';
               read
           "
        ;;

    "🔄 NixOS Maintenance")
        exec kitty --class=floatterm \
                   -o initial_window_width=900 \
                   -o initial_window_height=600 \
                   -e bash -c "~/nix_update.sh; echo ''; echo 'NixOS maintenance finished. Press Enter to close...'; read"
        ;;

    "🖼️ D-MENU WALLPAPER") "$SCRIPTS_DIR/select_wallpaper_pywal.sh" ;;
    "📂 FAV PLACES") "$SCRIPTS_DIR/dwmfolders.sh" ;;
    "🔎 WEB SEARCH (SUPER + S)") "$SCRIPTS_DIR/dmenu-websearch.sh" ;;
    "🔗 WEB FAVS") "$SCRIPTS_DIR/dmenu-bookmark.sh" ;;
    "🗘 RELOAD POLYBAR (SUPER + P)") "$HOME/.config/polybar/launch.sh" ;;
    "💡 VIM Keyhints") "$HOME/.config/polybar/scripts/keyhintvim.sh" ;;
    "☁ MOUNT / UnMount OneDrive") "$HOME/.config/scripts/onedrive-mount.sh" ;;
    "🗓 CALENDAR") exec eu.betterbird.Betterbird -calendar ;;
    "🌂 WEATHER") "$SCRIPTS_DIR/weather_3.sh" ;;
    "💡 XMONAD Keyhints") "$HOME/.config/scripts/help.sh" ;;
    "💡 UPDATE XMONAD Keyhints") exec kitty -e "$HOME/.config/scripts/update_xmonad_keys.sh" ;;
    "🔌 POWER OPTIONS (SUPER + X)") "$SCRIPTS_DIR/powermenu/powermenu.sh" ;;
    "🚀 CPU POWER MODE") "$SCRIPTS_DIR/power-profiles.sh" ;;
    "💻 REDSHIFT (F9)") "$SCRIPTS_DIR/redshift.sh" ;;
    "💻 SCREEN OFF (F6)") xset dpms force off ;;
    "⏰ SNOOZE NOTIFICATIONS")
        snooze_time=$(echo -e "5m\n10m\n15m\n30m\n90m\n120m\n180m" | rofi -dmenu -p "⏰ Snooze for:" -font "monospace 13" -theme-str "$ROFI_THEME")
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
