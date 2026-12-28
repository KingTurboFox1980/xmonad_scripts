#!/usr/bin/env bash
# Source pywal
. "$HOME/.cache/wal/colors.sh"

# Bar background (should match your dwm bar bg in config.h)
BAR_BG="${color0}"

# Draw a powerline pill segment
# Usage: segment SEG_BG TEXT_COLOR ICON "content"
segment() {
    local seg="$1"
    local txt="$2"
    local icon="$3"
    local content="$4"
    # Opening arrow (bar→seg), content, closing arrow (seg→bar)
    printf "^b%s^^c%s^%s^c%s^ %s %s ^b%s^^c%s^%s^d^" \
        "$seg" "$BAR_BG" "" \
        "$txt" "$icon" "$content" \
        "$BAR_BG" "$seg" ""
}
