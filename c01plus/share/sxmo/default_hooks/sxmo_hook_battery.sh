#!/bin/sh
# Sxmo's battery hook on this phone. UPower reports the battery as changed at each of its polls (every 30 s) and at
# each top-up of the charger on USB at 100 % (every 10-70 s, docs/POWER.md), for the energy and the rate as well, and
# the hook Sxmo ships drew the status bar again every time: some 50 processes, with the screen off too. What it draws
# depends on the state and the percentage only, so it runs when one of them changed, or when the bar has lost the
# battery (Sxmo clears the bar when its session starts). Sxmo 1.19 (Alpine 3.25) calls it from a D-Bus monitor as
# "PropertiesChanged OBJECT"; 1.18 called it from upower --monitor-detail as "OBJECT 'device changed'", the order this
# hook kept, so from 2026-12-12 it drew no battery at all.
event=$1
obj=$2
[ "$event" = "PropertiesChanged" ] || exit 0

# Our Sxmo's monitor passes the signal's line, which names the properties that changed (rootfs/sxmo-utils 0007).
# UPower's poll every 30 s changes the energy, the voltage and the temperature, none of which the bar shows, and a
# look at the state and the percentage was an upower -i, 20 ms of CPU time: those polls end here, unless the bar has
# lost its battery.
case "${3-}" in
"" | *"'State'"* | *"'Percentage'"*) ;;
*)
	set -- "$XDG_RUNTIME_DIR/sxmo_status/${SXMO_STATUS_NAME:-default}"/40-battery-icon-*
	[ -e "$1" ] && exit 0
	;;
esac

# native-path, state and percentage, in upower's order; a line power device has neither of the last two
set -- $(upower -i "$obj" | sed -n -e 's/^ *native-path: *//p' -e 's/^ *state: *//p' -e 's/^ *percentage: *//p')
[ $# -eq 3 ] || exit 0

cache=$XDG_RUNTIME_DIR/c01-battery-$1
if [ -e "$XDG_RUNTIME_DIR/sxmo_status/${SXMO_STATUS_NAME:-default}/40-battery-icon-$1" ] && [ -e "$cache" ] &&
	read -r old < "$cache" && [ "$old" = "$2 $3" ]; then
	exit 0
fi
printf '%s\n' "$2 $3" > "$cache"
exec /usr/share/sxmo/default_hooks/sxmo_hook_battery.sh "$event" "$obj"
