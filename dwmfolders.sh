#!/usr/bin/env bash
set -u

DRACULA_BG_ALPHA="#282a36e6"
DRACULA_CURRENT="#44475a"
DRACULA_FG="#f8f8f2"
DRACULA_PURPLE="#bd93f9"
DRACULA_GREEN="#50fa7b"

# Function to display the menu options
menu() {
    cat <<EOF
📥  DOWNLOADS
📥  YouTube Downloads
📥  Torrent Complete
📥  Torrent InComplete
🎥  JAV
🎥  P
☁️  One Drive
📸  Flameshot Screenshots
📡  MyCloud HOME
📡  iCloud Photo Library
🎮  XBOX on MyCloud
📤  Files For Transfer
📸  Wallpapers
📸  Internet Pictures
🎥  TV Shows
📺  YouTube Etc.
🧰  .config
🔧  POLYBAR SCRIPTS
EOF
}

# Main function to handle menu selection
main() {
    choice=$(menu | rofi -i -dmenu \
        -p "🗃️ FOLDERS" \
        -font "Space Age 14" \
        -config /home/j3ll0/.config/rofi/config.rasi \
        -theme-str "
window { location: center; anchor: center; width: 550px; x-offset: 0px; y-offset: 0px; background-color: ${DRACULA_BG_ALPHA}; border: 2px; border-color: ${DRACULA_PURPLE}; }
listview { lines: 18; fixed-height: true; scrollbar: false; background-color: transparent; }
element { padding: 5px; background-color: transparent; }
element-text { background-color: transparent; color: ${DRACULA_FG}; text-color: ${DRACULA_FG}; font: \"Space Age 14\"; horizontal-align: 0.5; }
element selected, element selected.normal { background-color: ${DRACULA_CURRENT}; text-color: ${DRACULA_GREEN}; }
element-text selected, element-text selected.normal { background-color: transparent; color: ${DRACULA_GREEN}; text-color: ${DRACULA_GREEN}; }
")

    folder=""
    case "$choice" in
        "📥  DOWNLOADS") folder=/mnt/0618d31f-4e05-4fc0-8db1-9d62bebab4d0/Downloads/ ;;
        "📥  YouTube Downloads") folder=/mnt/0618d31f-4e05-4fc0-8db1-9d62bebab4d0/VIDEO_DOWNLOADS/ ;;
        "📥  Torrent Complete") folder=/mnt/0618d31f-4e05-4fc0-8db1-9d62bebab4d0/Torrents/Complete/ ;;
        "📥  Torrent InComplete") folder=/mnt/0618d31f-4e05-4fc0-8db1-9d62bebab4d0/Torrents/InComplete/ ;;
        "☁️  One Drive") folder=/home/j3ll0/OneDrive/ ;;
        "📸  Flameshot Screenshots") folder=/home/j3ll0/Pictures/Screenshots/ ;;
        "📡  MyCloud HOME") folder=smb://mycloudex2ultra/ ;;
        "📡  iCloud Photo Library") folder=smb://mycloudex2ultra/iCloud_Photo_Backup/ ;;
        "🎮  XBOX on MyCloud") folder=smb://mycloudex2ultra/xbox/ ;;
        "📤  Files For Transfer") folder=smb://mycloudex2ultra/transfer/⭐_File_Transfer/ ;;
        "📸  Wallpapers") folder=/home/j3ll0/Pictures/Wallpapers/ ;;
        "📸  Internet Pictures") folder=smb://mycloudex2ultra/pictures_from_the_internet/ ;;
        "🎥  TV Shows") folder=smb://mycloudex2ultra/TV/ ;;
        "🎥  JAV") folder=smb://mycloudex2ultra/jav/ ;;
        "🎥  P") folder=smb://mycloudex2ultra/p/ ;;
        "🧰  .config") folder=/home/j3ll0/.config/ ;;
        "🔧  POLYBAR SCRIPTS") folder=/home/j3ll0/.config/polybar/scripts/ ;;
        "📺  YouTube Etc.") folder=smb://mycloudex2ultra/youtube/ ;;
    esac

    # Open the folder
    [ -n "$folder" ] && exec thunar "$folder"
}

main
