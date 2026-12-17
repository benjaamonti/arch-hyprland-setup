#!/bin/bash

# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝


# 1. Ejecutar la acción según el argumento recibido
case "$1" in
    up)
        wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
        ;;
    down)
        wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
        ;;
    mute)
        wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
        ;;
esac

# Pausa mínima para que wpctl registre el cambio antes de leerlo
sleep 0.05

assetDir="$HOME/.config/dunst/assets" 
icon="$assetDir/volume.svg"
msgTag="volumenotif"

# 2. Leer el estado crudo desde wpctl (Ej: "Volume: 0.55" o "Volume: 0.55 [MUTED]")
wp_status=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)

# 3. Extraer si está muteado comprobando si la palabra [MUTED] está en la salida
if [[ "$wp_status" == *"[MUTED]"* ]]; then
    isMute="yes"
else
    isMute="no"
fi

# 4. Extraer el número decimal (columna 2) y multiplicarlo por 100 para tener el porcentaje
volume=$(echo "$wp_status" | awk '{printf "%.0f", $2 * 100}')

# 5. Enviar la notificación a Dunst
if [ "$isMute" == "yes" ] || [ "$volume" -eq 0 ]; then
    dunstify -a "changeVolume" \
             -u low \
             -i "$icon" \
             -r 2593 \
             -h string:x-dunst-stack-tag:$msgTag \
             "Volume: Muted"
else
    dunstify -a "changeVolume" \
             -u low \
             -i "$icon" \
             -r 2593 \
             -h int:value:"$volume" \
             -h string:x-dunst-stack-tag:$msgTag \
             "Volume: ${volume}%"
fi
