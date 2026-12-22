#!/bin/sh
# The on-screen keyboard on this phone (docs/UI.md, "The on-screen keyboard"), in place of Sxmo's sxmo_keyboard.sh
# (ahead of it in PATH), with its commands. One copy of wvkbd-c01 runs all the time, hidden (the superd service
# c01-keyboard): it shows only when the user asks (the owner's choice, 2026-12-22; with --auto it showed itself when
# a text field took the focus), and hides with its own key; this script shows and hides it with signals, at once,
# instead of starting and ending a program. A call's dialer (SXMO_KEYBOARD_ARGS="-l dialer" from sxmo_dtmf.sh) is a copy of
# its own, started and ended as Sxmo does; other SXMO_KEYBOARD_ARGS (a user's, such as the key clicks of Sxmo's
# profile template) do not concern the service's copy. SXMO_NO_VIRTUAL_KEYBOARD set: nothing is shown, as in Sxmo's.
#   sxmo_keyboard.sh [open]   show it (the swipe up from the bottom edge)
#   sxmo_keyboard.sh close    hide it, and end a dialer
#   sxmo_keyboard.sh toggle   show or hide it (the system menu's Keyboard)
#   sxmo_keyboard.sh isopen   whether a dialer runs (the copy's own state is its own)

# shellcheck source=/dev/null
. sxmo_common.sh

# the service's copy: SIGUSR2 shows it, SIGUSR1 hides it, SIGRTMIN toggles
signal() {
	pid=$(superctl status c01-keyboard 2> /dev/null | awk '$1 == "PID:" { print $2 }')
	case "$pid" in
	'' | *[!0-9]*) return 1 ;;
	esac
	kill "-$1" "$pid"
}

dialer() {
	sxmo_jobs.sh running sxmo_keyboard -q
}

case "${1:-open}" in
open)
	[ -z "$SXMO_NO_VIRTUAL_KEYBOARD" ] || exit 0
	case "$SXMO_KEYBOARD_ARGS" in
	*"-l dialer"*)
		signal USR1
		sxmo_jobs.sh start --group sxmo_keyboard sh -c "wvkbd-c01 $SXMO_KEYBOARD_ARGS" &
		;;
	*)
		signal USR2
		;;
	esac
	;;
close)
	dialer && sxmo_jobs.sh stop sxmo_keyboard
	signal USR1
	;;
toggle)
	if dialer; then
		sxmo_jobs.sh stop sxmo_keyboard
	else
		signal RTMIN
	fi
	;;
isopen)
	dialer
	;;
*)
	echo "usage: sxmo_keyboard.sh [open|close|toggle|isopen]" >&2
	exit 2
	;;
esac
