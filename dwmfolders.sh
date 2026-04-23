#!/usr/bin/env bash
# Replace any occurance of dmenu with rofi-dmenu to make this a rofi menu instead of dmenu 

# Define preferred text editor and terminal
edit=${EDITOR:-vim}
tty=kitty

# Paths to configuration directories
configs="$HOME/j3ll0/.config/"
suckless="$HOME/j3ll0/.suckless/"

# Map of folder paths to friendly names
declare -A friendly_names=(
    ["/mnt/data/Downloads/"]="Downloads"
    ["/mnt/data/VIDEO_DOWNLOADS/"]="DW Helper Downloads"
    ["/mnt/data/Torrents/Complete/"]="Torrent Complete"
    ["/mnt/data/Torrents/InComplete/"]="Torrent InComplete"
    ["/home/j3ll0/OneDrive/"]="One Drive"
    ["/mnt/data/NixOS_XMONAD/"]="GMK10 Xmonad Configs Backup on nVME"
    ["/home/j3ll0/Pictures/Wallpapers/"]="Wallpapers"
    ["/mnt/data/ISO/"]="ISO's"
    ["smb://mycloudex2ultra//"]="MyCloud HOME"
    ["smb://mycloudex2ultra/xbox/"]="XBOX on MyCloud"
    ["smb://mycloudex2ultra/transfer/⭐_File_Transfer/"]="Files For Transfer"
    ["smb://mycloudex2ultra/jav/"]="JAV"
    ["smb://mycloudex2ultra/p/"]="P"
    ["/home/j3ll0/.config/"]=".config"
    ["/home/j3ll0/.config/xmonad/"]=".xmonad"
    ["/home/j3ll0/.config/scripts/"]="XMONAD SCRIPTS"
    ["/home/j3ll0/.config/polybar/scripts/"]="POLYBAR SCRIPTS"
    ["smb://mycloudex2ultra/iCloud_Photo_Backup/"]="iCloud Photo Library on MyCloud"
    ["smb://mycloudex2ultra/pictures_from_the_internet/"]="Internet Pictures"
    ["smb://mycloudex2ultra/TV"]="TV Shows"
    ["smb://mycloudex2ultra/youtube/"]="YouTube"
)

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
📡  MyCloud HOME
📡  GMK10 Xmonad Configs Backup on nVME
📡  iCloud Photo Library on MyCloud
🎮  XBOX on MyCloud
📤  Files For Transfer
📸  Wallpapers
📸  Internet Pictures
🎥  TV Shows
📺  YouTube Etc.
🧰  .xmonad
🧰  .config
🧰  XMONAD SCRIPTS
🔧  POLYBAR SCRIPTS
📀  ISO's
EOF
}

# Main function to handle menu selection
main() {
    choice=$(menu | rofi -i -dmenu -config /home/j3ll0/.config/rofi/config.rasi)

    # Map choices to corresponding files
    case "$choice" in
        "📥  DOWNLOADS") folder=/mnt/data/Downloads/ ;;
        "📥  YouTube Downloads") folder=/mnt/data/VIDEO_DOWNLOADS/ ;;
        "📥  Torrent Complete") folder=/mnt/data/Torrents/Complete/ ;;
        "📥  Torrent InComplete") folder=/mnt/data/Torrents/InComplete/ ;;
        "☁️  One Drive") folder=/home/j3ll0/OneDrive/ ;;
        "📡  MyCloud HOME") folder=smb://mycloudex2ultra/ ;;
        "📡  GMK10 Xmonad Configs Backup on nVME") folder=/mnt/data/NixOS_XMONAD/ ;;
        "📡  iCloud Photo Library on MyCloud") folder=smb://mycloudex2ultra/iCloud_Photo_Backup/ ;;
        "🎮  XBOX on MyCloud") folder=smb://mycloudex2ultra/xbox/ ;;
        "📤  Files For Transfer") folder=smb://mycloudex2ultra/transfer/⭐_File_Transfer/ ;;
        "📸  Wallpapers") folder=/home/j3ll0/Pictures/Wallpapers/ ;;
        "📸  Internet Pictures") folder=smb://mycloudex2ultra/pictures_from_the_internet/ ;;
        "🎥  TV Shows") folder=smb://mycloudex2ultra/TV/ ;;
        "🎥  JAV") folder=smb://mycloudex2ultra/jav/ ;;
        "🎥  P") folder=smb://mycloudex2ultra/p/ ;;
        "🧰  .xmonad") folder=/home/j3ll0/.config/xmonad/ ;;
        "🧰  .config") folder=/home/j3ll0/.config/ ;;
        "🧰  XMONAD SCRIPTS") folder=/home/j3ll0/.config/xmonad/ ;;
        "🔧  POLYBAR SCRIPTS") folder=/home/j3ll0/.config/polybar/scripts/ ;;
        "📀  ISO's") folder=/mnt/data/ISO/ ;;
        "📺  YouTube Etc.") folder=smb://mycloudex2ultra/youtube/ ;;        
    esac

    # Open the folder
    [ -n "$folder" ] && exec thunar "$folder"
}

main
t
