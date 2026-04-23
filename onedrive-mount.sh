#!/usr/bin/env bash
# ================================================
# OneDrive Manager Pro (dmenu + Pywal)
# ================================================

FONT="CaskaydiaCove Nerd Font:style=SemiBold:size=17"
. "${HOME}/.cache/wal/colors.sh"

MOUNT_POINT="$HOME/OneDrive"
REMOTE_NAME="OneDrive"

# 1. Determine which monitor has the mouse focus (for dual screens)
# dmenu uses the -m flag for monitor index
MONITOR=$(xdotool getcursortype &>/dev/null && xprop -root _NET_ACTIVE_WINDOW | awk '{print $NF}' | xargs xwininfo -id | grep "Relative upper-left X" | awk '{if ($NF > 1920) print 1; else print 0}')
# Fallback: if xdotool logic fails, just use index 0
[[ -z "$MONITOR" ]] && MONITOR=0

# 2. Check current status
if mountpoint -q "$MOUNT_POINT"; then
    STATUS="✅ Mounted"
    MENU_OPTIONS="📂 Open Folder\n⛔ Unmount OneDrive"
else
    STATUS="❌ Disconnected"
    MENU_OPTIONS="🔄 Mount OneDrive"
fi

# 3. dmenu call
CHOICE=$(echo -e "$MENU_OPTIONS" | \
    dmenu -i -p "OneDrive ($STATUS):" -m "$MONITOR" \
    -fn "$FONT" -nb "${color0}" -nf "${color15}" -sb "${color1}" -sf "${color15}")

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
                thunar "$MOUNT_POINT" & # AUTO-OPEN after mount
                exit 0
            fi
            sleep 1
        done
        notify-send "OneDrive" "Mount timed out!" -u critical
        ;;

    "⛔ Unmount OneDrive")
        # Check if rclone is still transferring data (optional)
        if pgrep -x "rclone" > /dev/null; then
             notify-send "OneDrive" "Unmounting and stopping rclone..."
        fi
        
        fusermount -u "$MOUNT_POINT" || fusermount -uz "$MOUNT_POINT"
        
        if ! mountpoint -q "$MOUNT_POINT"; then
            notify-send "OneDrive" "Unmounted safely." -i folder
            # Keep directory to avoid mount issues later
        else
            notify-send "OneDrive" "Force unmounting..." -u critical
            sudo umount -l "$MOUNT_POINT"
        fi
        ;;
esac