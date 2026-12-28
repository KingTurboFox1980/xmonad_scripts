#!/usr/bin/env bash

if pgrep -x "conky" > /dev/null; then
    pkill -x conky
else
    # 1. Get the hardware preference
    PREF=$(powerprofilesctl get 2>/dev/null || cat /sys/devices/system/cpu/cpufreq/policy0/energy_performance_preference)

    case "$PREF" in
        *performance*|*balance_performance*)
            export ACCENT="#FF79C6"      # Neon Pink
            export PCORE_COLOR="#FF5555" # Performance Red
            export ECORE_COLOR="#FFB86C" # Orange
            ;;
        *power-saver*|*energy_savings*)
            export ACCENT="#50FA7B"      # Neon Green
            export PCORE_COLOR="#50FA7B" # Green
            export ECORE_COLOR="#8BE9FD" # Cyan
            ;;
        *)
            # Default Dracula vibes
            export ACCENT="#FF79C6"
            export PCORE_COLOR="#BD93F9" # Purple
            export ECORE_COLOR="#8BE9FD" # Cyan
            ;;
    esac

    # 2. Launch using Conky's string evaluator to safely pass the values
    # This prevents the execution parser from choking on the raw '${env ACCENT}' line
    conky -c "/home/j3ll0/.suckless/dwm-flexipatch/system-overview.conkyrc" &
    conky -c "/home/j3ll0/.suckless/dwm-flexipatch/AUR-Allinone.conkyrc" &
fi
