#!/usr/bin/env bash

# 1. Load pywal colors
. "${HOME}/.cache/wal/colors.sh"
BG="$color0"
FG="$color15"
ACCENT="$color1"

# 2. Source engines
source "$(dirname "$0")/dmenu-websearch_engines.sh" || {
    notify-send -u critical "Error" "Failed to load search engines"
    exit 1
}

# 3. Get clipboard
clipboard_content=$(xclip -o -selection clipboard 2>/dev/null || echo "")

# === 4. Query input (dmenu bar at bottom) ===
query=$(printf "%s\n%s" "$clipboard_content" "" | dmenu \
    -l 20 \
    -nb "$BG" -nf "$FG" \
    -sb "$ACCENT" -sf "$BG" \
    -p "🔎 Search:" \
    -fn 'Cascadia Code-18' \
    -b)

[ -z "$query" ] && exit 0

# === 5. Engine selection (Rofi Sidebar on Left) ===
# We inject the hex codes directly to fix the 'failed to resolve' error
SIDEBAR_THEME="window { location: west; anchor: west; height: 100%; width: 25%; background-color: $BG; border: 0px 2px 0px 0px; border-color: $ACCENT; } listview { lines: 25; } element { padding: 5px; } element-text { color: $FG; font: \"Cascadia Code 14\"; } element selected { background-color: $ACCENT; } element-text selected { color: $BG; }"

engine=$(printf "%s\n" \
    "Bing" "DuckDuckGo" "Google" "YouTube" "Wikipedia" "---" \
    "JAVGG (TUBE)" "24AV (TUBE)" "JAVMost (TUBE)" "SupJav (TUBE)" "JAV Guru (TUBE)" \
    "Sextb (TUBE)" "JAVTiful (TUBE)" "VJAV (TUBE)" \
    "MissAV123 (TUBE)" "---" \
    "Sukebei Nyaa (TORRENT)" "OneJAV (TORRENT)" "iJavTorrent (TORRENT)" \
    "ProjectJAV (TORRENT)" "JAVAngel (TORRENT)" "JAV QUICK (TORRENT)" \
    "141JAV (TORRENT)" "---" \
    "Amazon" "eBay" "---" \
    "GitHub" "Reddit" "Unsplash" "Wallpaper Cave" "Reuters" \
    | rofi -dmenu \
      -p "🚀 Engine" \
      -theme-str "$SIDEBAR_THEME")

[ -z "$engine" ] || [ "$engine" == "---" ] && exit 0

# 6. Execute Search
if [ -n "${engines[$engine]}" ]; then
    xdg-open "${engines[$engine]}${query}"
else
    notify-send -u critical "Error" "Engine not found: $engine"
fi