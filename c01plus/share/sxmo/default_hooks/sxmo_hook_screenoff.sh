#!/bin/sh
# Sxmo's screenoff hook on this phone: first the screen lock, which returns once sway shows it, so that neither the
# screen goes off nor the phone sleeps with the session open (c01-lock; nothing without a PIN, or in a call); then
# what the phone does below the interface with its screen off (c01-screen); then the status bar's update once a
# minute stops, as nothing shows it (each minute it drew the bar again several times, some 300 processes,
# docs/UI.md; the lock and unlock hooks start it again); then the hook Sxmo ships. That one starts a job that blinks
# the status LED every 2 s also when Sxmo found none (SXMO_DISABLE_LEDS, as on this phone): two processes every 2 s
# for nothing, stopped here. The screen's rotation pauses too: the accelerometer it reads adds 45 interrupts a second
# (q1284); the lock and unlock hooks start it again.
c01-lock
doas -n /usr/local/sbin/c01-screen off
sxmo_jobs.sh stop statusbar_periodics
if sxmo_jobs.sh running autorotate -q; then
	sxmo_jobs.sh stop autorotate
	touch "$XDG_RUNTIME_DIR/c01-autorotate.paused"
fi
/usr/share/sxmo/default_hooks/sxmo_hook_screenoff.sh "$@"
ret=$?
[ -z "$SXMO_DISABLE_LEDS" ] || sxmo_jobs.sh stop periodic_blink
exit "$ret"
