#!/bin/sh
# Sxmo's icons on this phone: Sxmo's own, without the open circle that the status bar shows while the phone is
# unlocked, the usual state, which read as a signal indicator (the owner, 2026-12-20). An empty icon takes the
# component off the bar; the states that need an icon keep theirs: touch off, screen off, the proximity lock.
# shellcheck source=/dev/null
. /usr/share/sxmo/default_hooks/sxmo_hook_icons.sh
icon_state_unlock=
