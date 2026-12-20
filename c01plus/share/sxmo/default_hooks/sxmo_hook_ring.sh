#!/bin/sh
# Sxmo's ring hook on this phone: c01-ringer (run by init, with or without a session) already rings and vibrates
# for every incoming call through the card's UCM verb, so Sxmo plays nothing of its own; a second ringtone would
# fight it for the speaker. The ringer follows Sxmo's modes (.busy, .noring, .novibrate) and its "Ignore" itself.
# The screen lock lets the call's menu show (c01-lock).
c01-lock call
exit 0
