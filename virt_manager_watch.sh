#!/usr/bin/env bash

# Prevent double execution (Single Instance Lock)
LOCKFILE="/tmp/virt_manager_watch.lock"
exec 200>"$LOCKFILE"
flock -n 200 || exit 0

# Tracks the current applied state to prevent command loops
# 0 = Balanced, 1 = VM Performance Mode
CURRENT_STATE=0

while true; do
    # Find the visible window ID for Virt-manager
    env_window_id=$(xdotool search --onlyvisible --class "Virt-manager" 2>/dev/null | head -n 1)

    if [ -n "$env_window_id" ]; then
        if [ "$CURRENT_STATE" -eq 0 ]; then
            CURRENT_STATE=1
            
            # 1. Hardware Power State
            powerprofilesctl set performance
            
            # 2. Kernel/KVM Host Tuning (Bypassing TuneD DBus entirely)
            sudo sysctl -w vm.swappiness=10
            sudo sysctl -w vm.dirty_ratio=40
            sudo sysctl -w vm.dirty_background_ratio=10
            
            # 3. Prevent screen from blanking
            xset s off       
            xset -dpms       
            
            notify-send "Power Daemon" "🖥️ Virt-Manager detected: Entering VM Performance Mode" -i virtualbox
        fi
    else
        if [ "$CURRENT_STATE" -eq 1 ]; then
            CURRENT_STATE=0
            
            # 1. Reset Hardware Power State
            powerprofilesctl set balanced
            
            # 2. Reset Kernel Defaults
            sudo sysctl -w vm.swappiness=60
            sudo sysctl -w vm.dirty_ratio=20
            sudo sysctl -w vm.dirty_background_ratio=10
            
            # 3. Reset Screen Saver
            xset s on        
            xset +dpms       

            notify-send "Power Daemon" "⚖️ Virt-Manager closed: System reset to Balanced Mode" -i battery
        fi
    fi
    
    sleep 2
done
