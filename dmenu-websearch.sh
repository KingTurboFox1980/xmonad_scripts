#!/usr/bin/env bash
set -u

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# 1. Dracula High-Contrast Palette
DRACULA_BG="#282a36"
DRACULA_BG_ALPHA="#282a36e6"
DRACULA_CURRENT="#44475a"
DRACULA_FG="#f8f8f2"
DRACULA_PURPLE="#bd93f9"
DRACULA_GREEN="#50fa7b"

# 2. Source engines
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/dmenu-websearch_engines.sh" || {
    notify-send -u critical "Error" "Failed to load search engines"
    exit 1
}

# 3. Get clipboard
clipboard_content=$(xclip -o -selection clipboard 2>/dev/null || true)

build_theme_str() {
    local layout="$1"
    local lines="$2"
    local pad="$3"

    cat <<EOF
window {
    ${layout}
    background-color: ${DRACULA_BG_ALPHA};
    border-color: ${DRACULA_PURPLE};
    padding: ${pad};
}
inputbar {
    background-color: ${DRACULA_CURRENT};
    text-color: ${DRACULA_FG};
    padding: 8px;
}
prompt {
    text-color: ${DRACULA_PURPLE};
}
entry {
    text-color: ${DRACULA_FG};
}
listview {
    lines: ${lines};
    background-color: transparent;
}
element {
    padding: 5px;
    background-color: transparent;
}
element-text {
    background-color: transparent;
    color: ${DRACULA_FG};
    text-color: ${DRACULA_FG};
    font: "Cascadia Code 14";
}
element selected,
element selected.normal {
    background-color: ${DRACULA_CURRENT};
    text-color: ${DRACULA_GREEN};
}
element-text selected,
element-text selected.normal {
    background-color: transparent;
    color: ${DRACULA_GREEN};
    text-color: ${DRACULA_GREEN};
}
EOF
}

CENTER_THEME="$(build_theme_str "location: center; anchor: center; width: 45%; border: 2px;" "1" "12px")"
SIDEBAR_THEME="$(build_theme_str "location: west; anchor: west; height: 100%; width: 25%; border: 0px 2px 0px 0px;" "25" "5px")"

# === 4. Query input (centered Rofi box) ===
query=$(printf "%s\n%s" "$clipboard_content" "" | rofi -dmenu \
    -p "🔎 Search:" \
    -theme-str "$CENTER_THEME")

[ -z "$query" ] && exit 0

# === 5. Engine selection (Rofi Sidebar on Left) ===
engine=$(printf "%s\n" \
    "Bing" "DuckDuckGo" "Google" "YouTube" "Wikipedia" "---" \
    "JAV Eve (TUBE)" "JAV Ninja (TUBE)" "JAV Cafe (TUBE)" "SupJav (TUBE)" "JAVGG (TUBE)" "JAVMost (TUBE)" "JAV Guru (TUBE)" \
    "Sextb (TUBE)" "JAVTiful (TUBE)" "VJAV (TUBE)" \
    "123av (TUBE)" "---" \
    "Sukebei Nyaa (TORRENT)" "OneJAV (TORRENT)" "iJavTorrent (TORRENT)" \
    "ProjectJAV (TORRENT)" "JAVAngel (TORRENT)" "JAV QUICK (TORRENT)" \
    "141JAV (TORRENT)" "---" \
    "Amazon" "eBay" "---" \
    "GitHub" "Reddit" "Unsplash" "Wallpaper Cave" "Reuters" \
    | rofi -dmenu \
      -p "🔎 Engine" \
      -theme-str "$SIDEBAR_THEME")

[ -z "$engine" ] || [ "$engine" == "---" ] && exit 0

# === 6. Execute Search ===
if [ -n "${engines[$engine]:-}" ]; then
    encoded_query=$(printf '%s' "$query" | sed 's/ /%20/g; s/&/%26/g; s/?/%3F/g; s/#/%23/g')
    final_url="${engines[$engine]}${encoded_query}"

    # Launch directly in Vivaldi
    if command -v vivaldi >/dev/null 2>&1; then
        vivaldi "$final_url" >/dev/null 2>&1 &
    elif flatpak info com.vivaldi.Vivaldi >/dev/null 2>&1; then
        flatpak run com.vivaldi.Vivaldi "$final_url" >/dev/null 2>&1 &
    else
        xdg-open "$final_url" >/dev/null 2>&1 &
    fi
else
    notify-send -u critical "Error" "Engine not found: $engine"
fi
