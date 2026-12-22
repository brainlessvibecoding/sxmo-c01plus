#!/bin/sh
# Sxmo's unlock hook on this phone: the screen is on in this state, so first what the phone does below the interface
# when it comes on (c01-screen), the status bar's update once a minute and the screen's rotation, if the screenoff
# hook stopped them, as the session's start runs them, and the desktop's weather if it is 30 minutes old (c01-weather);
# then the hook Sxmo ships. While the screen lock shows its keypad (c01-lock), the screen goes off after the idle time
# of Sxmo's lock state instead of the unlocked one's, also when the Config menu's Auto-screen-off is off (the owner's
# choice since 2026-12-22: the screen goes off and locks by the power key only, but a keypad woken in a pocket must
# not stay lit).
doas -n /usr/local/sbin/c01-screen on
sxmo_jobs.sh start --no-restart statusbar_periodics sxmo_run_aligned.sh 60 sxmo_hook_statusbar.sh periodics
if [ -e "$XDG_RUNTIME_DIR/c01-autorotate.paused" ]; then
	rm -f "$XDG_RUNTIME_DIR/c01-autorotate.paused"
	sxmo_jobs.sh start autorotate sxmo_autorotate.sh &
fi
c01-weather stale > /dev/null 2>&1 &
if pidof swaylock > /dev/null; then
	# the keypad is up: swaylock consumes the touches, so Sxmo's idle watcher does not see them; 8 s turned the
	# screen off while a PIN was being entered (the owner's report, 2026-12-11). Keep it up long enough to type.
	export SXMO_UNLOCK_IDLE_TIME="${SXMO_LOCK_IDLE_TIME:-60}"
fi
/usr/share/sxmo/default_hooks/sxmo_hook_unlock.sh "$@"
ret=$?
if pidof swaylock > /dev/null && [ -e "${XDG_CACHE_HOME:-$HOME/.cache}/sxmo/sxmo.noidle" ]; then
	# Sxmo's hook starts no idle watcher with Auto-screen-off off: start the one it starts on sway
	sxmo_jobs.sh start idle_locker sxmo_idle.sh -w timeout "$SXMO_UNLOCK_IDLE_TIME" 'sh -c "
		swaymsg mode default;
		exec sxmo_state.sh idle
	"'
fi
exit "$ret"
