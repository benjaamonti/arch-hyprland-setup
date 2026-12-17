#!/bin/bash

# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝


ANALOG_SINK=$(pactl list sinks short | grep "analog-stereo" | awk '{print $2}')

if [[ -z "$ANALOG_SINK" ]]; then
    exit 0
fi

ACTIVE_PORT=$(pactl list sinks | sed -n "/Name: $ANALOG_SINK/,/Active Port:/p" | grep "Active Port:" | awk '{print $3}')
HEADPHONES_AVAILABLE=$(pactl list sinks | grep "analog-output-headphones" | grep -v "not available" | grep -c "available")

if [[ "$ACTIVE_PORT" == *"headphones"* ]]; then
    pactl set-sink-port "$ANALOG_SINK" analog-output-lineout
elif [[ "$HEADPHONES_AVAILABLE" -gt 0 ]]; then
    pactl set-sink-port "$ANALOG_SINK" analog-output-headphones
else
    exit 0
fi

# Set analog as default and move all streams to it
pactl set-default-sink "$ANALOG_SINK"
pactl list sink-inputs short | awk '{print $1}' | while read -r input; do
    pactl move-sink-input "$input" "$ANALOG_SINK"
done

pactl set-sink-mute "$ANALOG_SINK" 0
pkill -RTMIN+8 waybar
