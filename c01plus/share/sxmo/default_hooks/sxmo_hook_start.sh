#!/bin/sh
# Sxmo's start hook on this phone: the hook Sxmo ships, then geoclue's agent, which Sxmo starts only from GNOME Maps'
# context menu. Without an agent in the session geoclue gives no application a position, and the GNSS receiver
# (sprd-gnssd, docs/GNSS.md) stays off; with it, geoclue runs the receiver while an application asks. Then the
# screen's rotation, which follows the phone from the start (the owner's choice of 2026-12-10; Sxmo's Config menu
# turns it off and on). Then the screen lock: a phone with a PIN starts locked, and the unlock state is set again for
# the lock screen's idle time (sxmo_hook_unlock.sh). Then the weather above the desktop's calendar (c01-weather), and
# a desktop of its own for every new window (c01-desks), and the on-screen keyboard, hidden until a text field or the
# swipe up from the bottom edge asks for it (c01-keyboard, sxmo_keyboard.sh). The volume keys, the phone's and a
# headset's, are in /etc/sway/config.d/c01-keys.
/usr/share/sxmo/default_hooks/sxmo_hook_start.sh "$@"
status=$?
# the panel can start at 10% (25/255), which looks black outdoors: lift it to 60% once at session start
br=$(cat /sys/class/backlight/backlight/brightness 2>/dev/null || echo 255)
[ "$br" -lt 64 ] && brightnessctl -q set 60% 2>/dev/null
superctl start geoclue-agent
# as Sxmo's Config menu starts it
sxmo_jobs.sh start autorotate sxmo_autorotate.sh &
c01-lock && pidof swaylock > /dev/null && sxmo_state.sh set unlock
superctl start c01-weather
superctl start c01-desks
superctl start c01-keyboard
exit "$status"
# screen colour temperature/brightness by time of day
pgrep -x c01-eyecare >/dev/null 2>&1 || setsid -f /usr/local/bin/c01-eyecare daemon >/dev/null 2>&1 &
