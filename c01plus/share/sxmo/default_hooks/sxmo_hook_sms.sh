#!/bin/sh
# Sxmo's hook for a received SMS on this phone: c01-ringer (run by init, with or without a session) already chimes and
# vibrates for every received SMS, as Sxmo's modes (.busy, .noring, .novibrate) allow, so Sxmo adds no sound of its
# own.
exit 0
