#!/usr/bin/env bash
#
# show_dunst.sh — Chronological Dunst history viewer in Rofi

DRACULA_BG_ALPHA="#282a36e6"
DRACULA_CURRENT="#44475a"
DRACULA_FG="#f8f8f2"
DRACULA_PURPLE="#bd93f9"
DRACULA_GREEN="#50fa7b"

count=$(dunstctl count history 2>/dev/null || echo 0)

mapfile -t ENTRIES < <(python3 - <<'EOF'
import json, re, subprocess, sys, time
from datetime import datetime

try:
    raw = subprocess.check_output(["dunstctl", "history"], text=True)
    data = json.loads(raw)
except Exception:
    sys.exit(0)

items = data.get("data", [[]])[0]
strip_tags = re.compile(r"<[^>]+>")
boot_epoch = time.time() - time.clock_gettime(time.CLOCK_MONOTONIC)

parsed = []
for item in items:
    ts_us = item.get("timestamp", {}).get("data", 0)
    summary = str(item.get("summary", {}).get("data", "")).strip()
    body = str(item.get("body", {}).get("data", "")).strip()

    summary = strip_tags.sub("", summary).replace("\n", " ").strip()
    body = strip_tags.sub("", body).replace("\n", " ").strip()

    if summary and body and summary.lower() not in body.lower():
        msg = f"{summary}: {body}"
    else:
        msg = body or summary

    if not msg:
        continue

    t_str = datetime.fromtimestamp(boot_epoch + ts_us / 1_000_000).strftime("%-I:%M %p")
    parsed.append((ts_us, f"{t_str}  {msg}"))

parsed.sort(key=lambda x: x[0], reverse=True)

for _, line in parsed:
    print(line)
EOF
)

if [ "${#ENTRIES[@]}" -eq 0 ]; then
    dunstify -a "center" -t 2000 "🔔 Notifications" "No notifications in history."
    exit 0
fi

MENU_ITEMS=("🧹 CLEAR HISTORY" "${ENTRIES[@]}")

choice=$(printf '%s\n' "${MENU_ITEMS[@]}" | rofi -i -dmenu \
    -p "🔔 HISTORY ($count)" \
    -font "CaskaydiaCove Nerd Font 12" \
    -config /home/j3ll0/.config/rofi/config.rasi \
    -theme-str "
window { location: center; anchor: center; width: 900px; height: 35%; x-offset: 0px; y-offset: 0px; background-color: ${DRACULA_BG_ALPHA}; border: 2px; border-color: ${DRACULA_PURPLE}; }
listview { lines: 10; background-color: transparent; }
element { padding: 5px; background-color: transparent; }
element-text { background-color: transparent; color: ${DRACULA_FG}; text-color: ${DRACULA_FG}; font: \"CaskaydiaCove Nerd Font 12\"; horizontal-align: 0.0; }
element selected, element selected.normal { background-color: ${DRACULA_CURRENT}; text-color: ${DRACULA_GREEN}; }
element-text selected, element-text selected.normal { background-color: transparent; color: ${DRACULA_GREEN}; text-color: ${DRACULA_GREEN}; }
")

[ -z "$choice" ] && exit 0

if [ "$choice" = "🧹 CLEAR HISTORY" ]; then
    dunstctl history-clear
    dunstify -a "center" -t 2000 "🧹 History Cleared" "All saved notifications removed."
else
    dunstify -a "center" -t 5000 "🔔 Notification" "$choice"
fi
