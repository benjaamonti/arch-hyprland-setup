#!/bin/bash

# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝


sleep 0.1 

CAPS_STATE=$(hyprctl devices -j | jq -r '.keyboards[] | select(.main == true) | .capsLock')

if [ "$CAPS_STATE" = "true" ]; then
    notify-send -a "System" -t 1500 -h string:x-dunst-stack-tag:caps "Caps Lock" "ON"
else
    notify-send -a "System" -t 1500 -h string:x-dunst-stack-tag:caps "Caps Lock" "OFF"
fi
