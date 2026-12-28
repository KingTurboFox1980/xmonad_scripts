#!/usr/bin/env bash
#
# github_sync_check.sh — Compare Endeavour_xmonad folder against GitHub in Rofi

ROFI_CONFIG="${HOME}/.config/rofi/config.rasi"
FONT="CaskaydiaCove Nerd Font SemiBold 13"

DRACULA_BG_ALPHA="#282a36e6"
DRACULA_CURRENT="#44475a"
DRACULA_FG="#f8f8f2"
DRACULA_PURPLE="#bd93f9"
DRACULA_GREEN="#50fa7b"

SRC="/mnt/0618d31f-4e05-4fc0-8db1-9d62bebab4d0/Endeavour_xmonad"
REPO="$HOME/dotfiles"
REMOTE_SLUG="KingTurboFox1980/dotfiles"

rofi_menu() {
    local mesg="$1"
    local lines="$2"
    local width="${3:-520px}"
    local align="${4:-0.5}"
    shift 4
    printf '%s\n' "$@" | rofi -i -dmenu \
        -mesg "$mesg" \
        -font "$FONT" \
        -config "$ROFI_CONFIG" \
        -no-custom \
        -theme-str "
window { width: ${width}; padding: 10px; location: center; anchor: center; background-color: ${DRACULA_BG_ALPHA}; border: 2px; border-color: ${DRACULA_PURPLE}; }
mainbox { background-color: transparent; border: 0px; spacing: 8px; children: [ message, listview ]; }
message { background-color: transparent; border: 0px; padding: 4px; }
textbox { horizontal-align: 0.5; text-color: ${DRACULA_FG}; font: \"${FONT}\"; background-color: transparent; }
listview { lines: ${lines}; dynamic: true; fixed-height: true; scrollbar: false; border: 1px; border-color: ${DRACULA_FG}; border-radius: 6px; padding: 4px; background-color: transparent; }
element { padding: 6px; border: 0px; border-radius: 4px; background-color: transparent; }
element-text { expand: true; horizontal-align: ${align}; background-color: transparent; color: ${DRACULA_FG}; text-color: ${DRACULA_FG}; font: \"${FONT}\"; }
element selected, element selected.normal { background-color: ${DRACULA_CURRENT}; text-color: ${DRACULA_GREEN}; }
element-text selected, element-text selected.normal { background-color: transparent; color: ${DRACULA_GREEN}; text-color: ${DRACULA_GREEN}; }
"
}

notify() {
    if command -v dunstify >/dev/null 2>&1; then
        dunstify -a "github_sync" -t 3000 "$1" "$2"
    else
        notify-send "$1" "$2" 2>/dev/null || true
    fi
}

if [ ! -d "$SRC" ]; then
    notify "GitHub Sync" "Source folder not found (is the drive mounted?)"
    exit 1
fi

if [ ! -d "$REPO/.git" ]; then
    notify "GitHub Sync" "Repo not found at $REPO"
    exit 1
fi

# Fetch remote metadata (read-only)
git -C "$REPO" fetch --quiet 2>/dev/null || true

# Check diffs between SRC and local repo (ignoring .git and files only in REPO)
mapfile -t DIFF_LINES < <(
    diff -rq -x '.git' "$SRC" "$REPO" 2>/dev/null \
    | grep -v "^Only in ${REPO}" \
    | sed "s|${SRC}/||g; s|${REPO}/||g; s|^Files \(.*\) and .* differ$|Modified: \1|; s|^Only in ${SRC}\(.*\): \(.*\)|New: \1/\2|; s|New: /|New: |" \
    || true
)

# Check if local repo itself has uncommitted or unpushed commits
UNCOMMITTED=$(git -C "$REPO" status --porcelain | wc -l)
AHEAD=$(git -C "$REPO" rev-list --count @{u}..HEAD 2>/dev/null || echo 0)
BEHIND=$(git -C "$REPO" rev-list --count HEAD..@{u} 2>/dev/null || echo 0)

NUM_DIFF="${#DIFF_LINES[@]}"

if [ "$NUM_DIFF" -gt 0 ] || [ "$UNCOMMITTED" -gt 0 ] || [ "$AHEAD" -gt 0 ]; then
    STATUS="⚠️ Needs syncing (${NUM_DIFF} folder diffs, ${AHEAD} unpushed)"
    [ "$BEHIND" -gt 0 ] && STATUS="${STATUS} | ${BEHIND} behind"
    OPTIONS=(
        "🚀  Sync Now to GitHub"
        "📄  View Changed Files"
        "🌐  Open Repo on GitHub"
        "❌  Close"
    )
elif [ "$BEHIND" -gt 0 ]; then
    STATUS="⬇️ GitHub is ${BEHIND} commit(s) ahead"
    OPTIONS=(
        "🌐  Open Repo on GitHub"
        "🚀  Force Push Local Folder"
        "❌  Close"
    )
else
    STATUS="✅ In sync with GitHub"
    OPTIONS=(
        "🌐  Open Repo on GitHub"
        "🔄  Re-sync Anyway"
        "❌  Close"
    )
fi

CHOICE=$(rofi_menu "Dotfiles: ${STATUS}" "${#OPTIONS[@]}" "560px" "0.5" "${OPTIONS[@]}")
[ -z "$CHOICE" ] && exit 0

case "$CHOICE" in
    *"Sync Now"*|*"Re-sync"*|*"Force Push"*)
        # Copy safely without touching top-level .git
        find "$SRC" -mindepth 1 -maxdepth 1 ! -name '.git' -exec cp -a {} "$REPO/" \;
        find "$REPO" -mindepth 2 -name '.git' -exec rm -rf {} +

        cd "$REPO" || exit 1
        git add -A
        if git diff --cached --quiet && [ "$(git rev-list --count @{u}..HEAD 2>/dev/null || echo 0)" -eq 0 ]; then
            notify "GitHub Sync" "Everything was already up to date."
        else
            if ! git diff --cached --quiet; then
                git commit -m "Update Endeavour_xmonad $(date '+%Y-%m-%d %H:%M')"
            fi
            if git push; then
                notify "GitHub Sync" "✅ Synced Endeavour_xmonad to GitHub!"
            else
                notify "GitHub Sync" "❌ Push failed. Check terminal/auth."
            fi
        fi
        ;;
    *"View Changed Files"*)
        if [ "${#DIFF_LINES[@]}" -eq 0 ]; then
            notify "GitHub Sync" "No file differences from $SRC."
        else
            rofi_menu "Changed Files (${NUM_DIFF})" "12" "800px" "0.0" "${DIFF_LINES[@]}" >/dev/null
        fi
        ;;
    *"Open Repo"*)
        gh repo view "$REMOTE_SLUG" --web >/dev/null 2>&1 &
        ;;
esac
