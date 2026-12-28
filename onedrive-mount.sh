#!/usr/bin/env bash
# ================================================
# OneDrive Manager Pro (Rofi + Dracula)
# ================================================

ROFI_CONFIG="${HOME}/.config/rofi/config.rasi"
FONT="CaskaydiaCove Nerd Font SemiBold 14"

DRACULA_BG_ALPHA="#282a36e6"
DRACULA_CURRENT="#44475a"
DRACULA_FG="#f8f8f2"
DRACULA_PURPLE="#bd93f9"
DRACULA_GREEN="#50fa7b"

MOUNT_POINT="$HOME/OneDrive"
REMOTE_NAME="OneDrive"

# 1. Check current status
if mountpoint -q "$MOUNT_POINT"; then
    STATUS="✅ Mounted"
    MENU_OPTIONS="📂 Open Folder\n⛔ Unmount OneDrive"
    LINES=2
else
    STATUS="❌ Disconnected"
    MENU_OPTIONS="🔄 Mount OneDrive"
    LINES=1
fi

# 2. Rofi call
CHOICE=$(printf '%b' "$MENU_OPTIONS" | rofi -i -dmenu \
    -mesg "OneDrive ($STATUS)" \
    -font "$FONT" \
    -config "$ROFI_CONFIG" \
    -no-custom \
    -theme-str "
window { width: 480px; padding: 10px; location: center; anchor: center; background-color: ${DRACULA_BG_ALPHA}; border: 2px; border-color: ${DRACULA_PURPLE}; }
mainbox { background-color: transparent; border: 0px; spacing: 8px; children: [ message, listview ]; }
message { background-color: transparent; border: 0px; padding: 4px; }
textbox { horizontal-align: 0.5; text-color: ${DRACULA_FG}; font: \"${FONT}\"; background-color: transparent; }
listview { lines: ${LINES}; dynamic: true; fixed-height: true; scrollbar: false; border: 1px; border-color: ${DRACULA_FG}; border-radius: 6px; padding: 4px; background-color: transparent; }
element { padding: 6px; border: 0px; border-radius: 4px; background-color: transparent; }
element-text { expand: true; horizontal-align: 0.5; background-color: transparent; color: ${DRACULA_FG}; text-color: ${DRACULA_FG}; font: \"${FONT}\"; }
element selected, element selected.normal { background-color: ${DRACULA_CURRENT}; text-color: ${DRACULA_GREEN}; }
element-text selected, element-text selected.normal { background-color: transparent; color: ${DRACULA_GREEN}; text-color: ${DRACULA_GREEN}; }
")

[[ -z "$CHOICE" ]] && exit 0

case "$CHOICE" in
    "📂 Open Folder")
        thunar "$MOUNT_POINT" &
        ;;

    "🔄 Mount OneDrive")
        notify-send "OneDrive" "Mounting... please wait." -i cloud
        mkdir -p "$MOUNT_POINT"

        rclone mount \
            --vfs-cache-mode writes \
            --vfs-cache-max-size 2G \
            --vfs-read-chunk-size 64M \
            --daemon \
            "$REMOTE_NAME:" "$MOUNT_POINT"

        # Wait for mount to actually register
        for i in {1..5}; do
            if mountpoint -q "$MOUNT_POINT"; then
                notify-send "OneDrive" "Mounted successfully!" -i folder
                thunar "$MOUNT_POINT" &
                exit 0
            fi
            sleep 1
        done
        notify-send "OneDrive" "Mount timed out!" -u critical
        ;;

    "⛔ Unmount OneDrive")
        if pgrep -x "rclone" > /dev/null; then
            notify-send "OneDrive" "Unmounting and stopping rclone..."
        fi

        fusermount -u "$MOUNT_POINT" || fusermount -uz "$MOUNT_POINT"

        if ! mountpoint -q "$MOUNT_POINT"; then
            notify-send "OneDrive" "Unmounted safely." -i folder
        else
            notify-send "OneDrive" "Force unmounting..." -u critical
            sudo umount -l "$MOUNT_POINT"
        fi
        ;;
esac
