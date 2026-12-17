#!/usr/bin/env bash

# ██████╗ ███████╗███╗   ██╗██╗  ██╗
# ██╔══██╗██╔════╝████╗  ██║╚██╗██╔╝
# ██████╔╝█████╗  ██╔██╗ ██║ ╚███╔╝
# ██╔══██╗██╔══╝  ██║╚██╗██║ ██╔██╗
# ██████╔╝███████╗██║ ╚████║██╔╝ ██╗
# ╚═════╝ ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝

# Stopwatch for Waybar (custom module).
#
#   timer.sh            print the module
#   timer.sh toggle     start / pause / resume
#   timer.sh reset      clear it
#
# Prints the time as "text" and idle/running/paused as "alt" and "class";

signal=9                                   # the "signal" the module uses in the config
dir=${XDG_RUNTIME_DIR:-/tmp}/waybar-timer
file=$dir/stopwatch

[[ $1 == stopwatch ]] && shift             # old "timer.sh stopwatch ..." calls still work
action=$1
case $action in
    ''|toggle|reset) ;;
    *) echo "usage: ${0##*/} [toggle|reset]" >&2; exit 1 ;;
esac

us=${EPOCHREALTIME//[!0-9]/}               # microseconds since epoch (bash 5+)
now=$(( ${us:-$(date +%s%6N)} / 1000 ))    # milliseconds

# State file holds "<state> <ms>"; no file means idle.
#   run <start> | pause <elapsed>
load() { state='' ms=0; read -r state ms 2>/dev/null < "$file"; }
save() { echo "$*" > "$file.tmp" && mv -f "$file.tmp" "$file"; }

hms() {  # seconds -> MM:SS or H:MM:SS, stored in $hms
    if (( $1 >= 3600 )); then
        printf -v hms '%d:%02d:%02d' $(( $1 / 3600 )) $(( $1 / 60 % 60 )) $(( $1 % 60 ))
    else
        printf -v hms '%02d:%02d' $(( $1 / 60 )) $(( $1 % 60 ))
    fi
}

# --- clicks ------------------------------------------------------------------
if [[ $action ]]; then
    mkdir -p "$dir"
    exec {lock}>"$dir/.lock" && flock "$lock"   # handle fast clicks one at a time
    load
    case $action:$state in
        toggle:)       save run "$now" ;;
        toggle:run)    save pause $(( now - ms )) ;;
        toggle:pause)  save run $(( now - ms )) ;;
        reset:*)       rm -f "$file" ;;
    esac
    pkill -RTMIN+$signal waybar
    exit
fi

# --- module output -----------------------------------------------------------
load
case $state in
    run)    hms $(( (now - ms) / 1000 )); class=running ;;
    pause)  hms $(( ms / 1000 ));         class=paused ;;
    *)      hms='' class=idle ;;
esac

printf '{"text": "%s", "alt": "%s", "class": "%s"}\n' "$hms" "$class" "$class"
