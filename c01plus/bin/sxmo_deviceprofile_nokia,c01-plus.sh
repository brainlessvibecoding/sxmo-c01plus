#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright 2026 Sxmo Contributors

export SXMO_MONITOR="DSI-1"
# No SXMO_POWER_BUTTON: the power key's binding is in /etc/sway/config.d/c01-keys, which does not repeat it while it
# is held. No SXMO_VOLUME_BUTTON: the volume keys change the volume (c01-keys too) instead of working Sxmo's menus and
# keyboard.
export SXMO_VIBRATE_DEV="/dev/input/by-path/platform-41800000.spi-platform-sc2721-vibrator.8.auto-event"
export SXMO_SWAY_SCALE="2"
