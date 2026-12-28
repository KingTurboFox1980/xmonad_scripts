#!/bin/bash
# volume.sh — Advanced color-shifting volume manager with multi-tier acceleration,
#            rate-limited Dunst notifications, and 98% safety cap.

ICON_DIR="$HOME/.config/dunst/icons"
NOTIFY_ID=9999
MAX_VOL=98  # Safety ceiling to prevent digital clipping / inter-sample peaks

# 1. Execute volume changes with multi-tier step scaling and safety ceiling
case "$1" in
    up)
        # Regular roll: 2% step
        CURRENT_VOL=$(pamixer --get-volume)
        if [ "$CURRENT_VOL" -lt "$MAX_VOL" ]; then
            REMAINING=$(( MAX_VOL - CURRENT_VOL ))
            STEP=$(( REMAINING < 2 ? REMAINING : 2 ))
            pamixer -i "$STEP"
        fi
        ;;
    upp)
        # Shifted roll: 10% step
        CURRENT_VOL=$(pamixer --get-volume)
        if [ "$CURRENT_VOL" -lt "$MAX_VOL" ]; then
            REMAINING=$(( MAX_VOL - CURRENT_VOL ))
            STEP=$(( REMAINING < 10 ? REMAINING : 10 ))
            pamixer -i "$STEP"
        fi
        ;;
    down)
        # Regular roll: 2% step
        CURRENT_VOL=$(pamixer --get-volume)
        if [ "$CURRENT_VOL" -gt 0 ]; then
            STEP=$(( CURRENT_VOL < 2 ? CURRENT_VOL : 2 ))
            pamixer -d "$STEP"
        fi
        ;;
    downn)
        # Shifted roll: 10% step
        CURRENT_VOL=$(pamixer --get-volume)
        if [ "$CURRENT_VOL" -gt 0 ]; then
            STEP=$(( CURRENT_VOL < 10 ? CURRENT_VOL : 10 ))
            pamixer -d "$STEP"
        fi
        ;;
    down3)
        pamixer -d 15
        ;;
    mute)
        pamixer -t
        ;;
    *)
        echo "Usage: $0 up|upp|down|downn|down3|mute"
        exit 1
        ;;
esac

# 2. Extract post-action audio parameters
MUTED=$(pamixer --get-mute)
VOLUME=$(pamixer --get-volume)

# 3. Handle threshold UI states and color profiling dynamically
if [ "$MUTED" = "true" ]; then
    ICON="$ICON_DIR/volume-mute.png"
    LABEL="Volume: Muted"
    SHOW_VOL=0
    HL_COLOR="#707880"   # Muted Gray
elif [ "$VOLUME" -ge 80 ]; then
    ICON="$ICON_DIR/volume-high.png"
    LABEL="Volume: ${VOLUME}%"
    SHOW_VOL=$VOLUME
    HL_COLOR="#ff5555"   # Warning Red (Dracula)
elif [ "$VOLUME" -ge 50 ]; then
    ICON="$ICON_DIR/volume-mid.png"
    LABEL="Volume: ${VOLUME}%"
    SHOW_VOL=$VOLUME
    HL_COLOR="#f1fa8c"   # Caution Yellow (Dracula)
else
    ICON="$ICON_DIR/volume-low.png"
    LABEL="Volume: ${VOLUME}%"
    SHOW_VOL=$VOLUME
    HL_COLOR="#50fa7b"   # Safe Green (Dracula)
fi

# 4. Push visual canvas out to Dunst asynchronously with rate-limiting lock
(
    LOCKFILE="/tmp/volume_dunst.lock"
    if flock -n 200; then
        /usr/bin/dunstify -r "$NOTIFY_ID" \
            -a "volume" \
            --icon="$ICON" \
            --hints=int:value:"$SHOW_VOL" \
            -h string:hlcolor:"$HL_COLOR" \
            "$LABEL"
        sleep 0.03
    fi
) 200>/tmp/volume_dunst.lock &

# 5. Play a clean hardware volume tick sound (If not muting/muted)
if [ "$MUTED" != "true" ] && [ "$1" != "mute" ]; then
    canberra-gtk-play -i audio-volume-change 2>/dev/null || \
    paplay /usr/share/sounds/freedesktop/stereo/audio-volume-change.oga 2>/dev/null &
fi
