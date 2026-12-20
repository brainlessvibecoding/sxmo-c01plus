#!/bin/sh
# The screen's rotation on this phone (docs/UI.md, "The screen's rotation"), in place of Sxmo's sxmo_autorotate.sh
# (ahead of it in PATH; started and stopped as Sxmo's is: our start, lock and screenoff hooks, Sxmo's Config menu).
# Programs turn with the phone, the desktop does not (the owner's choice of 2026-12-10): a desktop with a window
# follows the accelerometer as Sxmo's script does, a desktop without one (the wallpaper and the calendar) stays
# upright. It follows iio-sensor-proxy's orientation (monitor-sensor) and sway's events that change what is shown: a
# desktop shown, a window opened, closed or moved. Turning is Sxmo's sxmo_rotate.sh.

# shellcheck source=/dev/null
. sxmo_common.sh

# iio-sensor-proxy starts once the sensor hub's sensors exist (rc.c01); a session or an unlock that comes first waits
# for it up to a minute, so that the rotation is not left off for the session (monitor-sensor itself waits for a proxy
# that goes away and comes back)
accelerometer() {
	dbus-send --system --dest=net.hadess.SensorProxy --print-reply=literal /net/hadess/SensorProxy \
		org.freedesktop.DBus.Properties.Get string:net.hadess.SensorProxy string:HasAccelerometer 2> /dev/null |
		grep -q true
}
tries=12
until accelerometer; do
	tries=$((tries - 1))
	[ $tries -gt 0 ] || exit
	sleep 5
done

# in a process group of its own, which it ends with itself (sxmo_jobs.sh starts it so; started otherwise, it makes one)
[ "$(cut -d ' ' -f 5 "/proc/$$/stat")" = "$$" ] || exec setsid "$0" "$@"
trap 'trap - INT TERM; kill 0' INT TERM

# the windows on the desktop shown: the workspace with the focus on itself or on something in it
windows='[.nodes[].nodes[] | select(.type == "workspace")
	| select([.. | objects | select(.focused? == true)] != [])
	| .. | objects | select(.shell? != null)] | length'

orientation=normal
{
	monitor-sensor --accel | while read -r line; do
		# "=== Has accelerometer (orientation: normal, tilt: ...)", "Accelerometer orientation changed: left-up"
		case "$line" in
		*orientation*)
			o=${line##*orientation}
			o=${o#*: }
			echo "sensor ${o%%[,)]*}"
			;;
		esac
	done &
	swaymsg -t subscribe -m '["workspace", "window"]' |
		jq --unbuffered -r 'select(.change | IN("focus", "new", "close", "move"))
			| select(.change != "focus" or .current != null) | "desktop"' &
	wait
} | while read -r what value; do
	[ "$what" = sensor ] && orientation=$value
	if [ "$(swaymsg -t get_tree | jq "$windows")" -gt 0 ]; then
		case "$orientation" in
		bottom-up) want=invert transform=180 ;;
		left-up) want=left transform=270 ;;
		right-up) want=right transform=90 ;;
		# "undefined" on the sensor's first claim, as Sxmo's script reads it
		*) want=normal transform=normal ;;
		esac
	else
		want=normal transform=normal
	fi
	now=$(swaymsg -t get_outputs | jq -r '[.[] | select(.focused)][0].transform')
	[ "$now" = "$transform" ] || sxmo_rotate.sh "rot$want" > /dev/null
done &
# in the background, as a trap runs only once the command waited for ends, and wait ends at a signal
wait
