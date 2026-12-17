#!/bin/bash

# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝


# 1. Get the name of the current default sink
DEFAULT_SINK=$(pactl get-default-sink)

# 2. Extract ONLY the Active Port for that specific sink
# This searches for the sink name and then finds the first "Active Port" that follows it
ACTIVE_PORT=$(pactl list sinks | sed -n "/Name: $DEFAULT_SINK/,/Active Port:/p" | grep "Active Port:" | awk '{print $3}')

# 3. Map the port names to Icons and Labels
if [[ "$ACTIVE_PORT" == *"headphones"* ]]; then
    ICON="󰋋"
    LABEL="Headphones"
elif [[ "$ACTIVE_PORT" == *"speaker"* ]] || [[ "$ACTIVE_PORT" == *"lineout"* ]]; then
    ICON="󰓃"
    LABEL="Speakers"
elif [[ "$ACTIVE_PORT" == *"hdmi"* ]]; then
    ICON="󰽟"
    LABEL="Monitor"
else
    ICON="󰕾"
    LABEL="Audio"
fi

# 4. JSON Output for Waybar
printf '{"text": "%s", "tooltip": "Output: %s"} \n' "$ICON" "$ACTIVE_PORT"
