#!/bin/sh
# Sxmo's hook after the last call ended, on this phone: the screen lock again if the call unlocked it (c01-lock),
# then the hook Sxmo ships.
c01-lock aftercall
exec /usr/share/sxmo/default_hooks/sxmo_hook_after_call.sh "$@"
