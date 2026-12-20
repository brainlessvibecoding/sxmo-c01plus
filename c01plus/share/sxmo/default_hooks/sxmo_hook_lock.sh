#!/bin/sh
# Sxmo's lock state on this phone: the screen lock is swaylock (c01-lock, started by the screenoff hook), so the
# touchscreen must stay enabled for its keypad. Sxmo's stock 8 s idle timeout turned the screen off before a PIN
# could be entered ("blinks instead of asking for the PIN", 2026-12-14); the power key turns the screen off instead.
. sxmo_common.sh

sxmo_wm.sh display on
sxmo_wm.sh inputevent touchscreen on
