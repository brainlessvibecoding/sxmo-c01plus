#!/bin/sh
# Sxmo's status bar on this phone: the hook Sxmo ships, then one icon for a headset in place of two. With a headset
# in, Sxmo shows its microphone (a headset) and the output (headphones) side by side, two icons of the same thing
# (the owner, 2026-12-20); headphones without a microphone keep their icon.
/usr/share/sxmo/default_hooks/sxmo_hook_statusbar.sh "$@"
r=$?
case "$1" in
all|volume)
	# shellcheck source=/dev/null
	. sxmo_hook_icons.sh
	# shellcheck source=/dev/null
	. sxmo_common.sh
	vol=$(cat "$XDG_RUNTIME_DIR/sxmo_status/${SXMO_STATUS_NAME:-default}/50-volume" 2> /dev/null)
	case "$vol" in
	"$icon_hst $icon_hdp"*)
		sxmobar -a volume 50 "$icon_hst${vol#"$icon_hst $icon_hdp"}"
		;;
	esac
	;;
esac
exit "$r"
