#!/bin/sh
# Sxmo's touch gestures on this phone (docs/UI.md, "Gestures"), by the owner's choices of 2026-12-10, in place of
# the 46 of the hook Sxmo ships, whose edge and corner swipes went off by accident while using an app (workspaces,
# volume, brightness, rotation, the keyboard). The rest of the hook is Sxmo's: lisgd on the panel, its thresholds,
# and sxmo_hook_inputhandler.sh with Sxmo's actions for the first two:
# - down from the top edge: always the system menu (c01-shade); its "App menu" entry opens the app menu;
# - up to the top edge (uptopedge), the way back: closes the menu (and the notifications' popups). A swipe up that ends
#   lower would end on a line of the menu, which bemenu then runs (a touch that ends on a line picks it);
# - up from the bottom edge (or one of its corners, which lisgd counts for the edge): the on-screen keyboard, which
#   has a key that hides it (c01-gesture keyboard);
# - left or right across the screen: in Midnight Commander, the other panel (c01-gesture left, right). lisgd runs the
#   first gesture that matches, and its edge is the start's, else the end's, so the swipes up stay apart.

# shellcheck source=/dev/null
. sxmo_common.sh

LISGD_THRESHOLD="${SXMO_LISGD_THRESHOLD:-125}"
LISGD_THRESHOLD_PRESSED="${SXMO_LISGD_THRESHOLD_PRESSED:-60}"
LISGD_INPUT_DEVICE="${SXMO_LISGD_INPUT_DEVICE:-"/dev/input/by-path/first-touchscreen"}"
LISGD_EDGE_SIZE="${SXMO_LISGD_EDGE_SIZE:-1.0}"

# -g fingers,swipe,edge,distance,command
lisgd "$@" -d "$LISGD_INPUT_DEVICE" \
	-s "$LISGD_EDGE_SIZE" -t "$LISGD_THRESHOLD" -T "$LISGD_THRESHOLD_PRESSED" \
	-g "1,UD,T,*,setsid -f c01-shade" \
	-g "1,DU,T,*,setsid -f sxmo_hook_inputhandler.sh uptopedge" \
	-g "1,DU,B,*,setsid -f c01-gesture keyboard" \
	-g "1,RL,*,*,setsid -f c01-gesture left" \
	-g "1,LR,*,*,setsid -f c01-gesture right"
