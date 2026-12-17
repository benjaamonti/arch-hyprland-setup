#!/bin/bash

# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

SAVE_DIR="$HOME/Pictures/Screenshots"

MODE_FILE="${SCRIPT_DIR}/.hyprshot_mode"

MONITOR="${SCRIPT_DIR}/monitor.png"
WINDOW="${SCRIPT_DIR}/window.png"
REGION="${SCRIPT_DIR}/region.png"
ACTIVE="${SCRIPT_DIR}/active.png"
TOGGLE="${SCRIPT_DIR}/toggle.png"

mkdir -p "$SAVE_DIR"


# Leo modo, si el archivo no existe lo creo y guardo la varible
if [ -f "$MODE_FILE" ]; then
    MODE=$(cat "$MODE_FILE")
else
    MODE="save"
    echo "$MODE" > "$MODE_FILE"
fi


if [ "$MODE" = "clipboard" ]; then
    MODE_TEXT="Save & Clipboard"
    HYPRSHOT_FLAGS="--clipboard-only"
else
    MODE_TEXT="Clipboard Only"
    HYPRSHOT_FLAGS="-o $SAVE_DIR"
fi

OPTIONS="Monitor	Entire Screen\0icon\x1f${MONITOR}
Window	Window\0icon\x1f${WINDOW}
Region	Region\0icon\x1f${REGION}
Active	Active Window\0icon\x1f${ACTIVE}
Modo	${MODE_TEXT}\0icon\x1f${TOGGLE}"

	
CHOICE=$(echo -e "$OPTIONS" | rofi -dmenu -display-columns 2 -show-icons -theme "${SCRIPT_DIR}/style.rasi" -p "Capture" | awk '{print $1}' | tr '[:upper:]' '[:lower:]')

case "$CHOICE" in
    monitor)
    	sleep 0.1
        hyprshot -m active -m output $HYPRSHOT_FLAGS
        ;;
    window)
    	sleep 0.1
        hyprshot -m window $HYPRSHOT_FLAGS
        ;;
    region)
    	sleep 0.1
        hyprshot -m region $HYPRSHOT_FLAGS
        ;;
    active)
    	sleep 0.1
        hyprshot -m active -m window $HYPRSHOT_FLAGS
        ;;
    modo)
        if [ "$MODE" = "save" ]; then
            MODE="clipboard"
        else
            MODE="save"
        fi
        echo "$MODE" > "$MODE_FILE"
        notify-send "Screenshot" "Screenshot mode changed!"
        exec "$0"
        ;;
    *)
        exit 0
        ;;
esac


