#!/bin/sh
# Sxmo adds its generic power binding after the config includes have run, which replaced this phone's debounced
# c01-power binding (the owner's "it blinks instead of asking for the PIN", 2026-12-14). Run Sxmo's script first,
# then leave exactly one power binding: the debounced c01-power.
/usr/bin/sxmo_swayinitconf.sh "$@"
if command -v swaymsg > /dev/null 2>&1; then
	swaymsg -- unbindsym --locked XF86PowerOff > /dev/null 2>&1
	swaymsg -- bindsym --locked --no-repeat XF86PowerOff exec c01-power > /dev/null 2>&1
fi
