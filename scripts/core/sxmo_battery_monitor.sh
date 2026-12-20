#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright 2022 Sxmo Contributors

# shellcheck source=scripts/core/sxmo_common.sh
. sxmo_common.sh

finalize() {
	pkill -P $$
}

trap 'finalize' TERM INT

# Send the initial states to the statusbar: sxmo_hook_statusbar.sh all cleared
# it, and upower reports changes only, which may not come for minutes on a
# charged battery
upower -e | while read -r object; do
	case "$object" in
		*/DisplayDevice)
			continue
			;;
	esac
	sxmo_hook_battery.sh PropertiesChanged "$object"
done

gdbus monitor --system --dest org.freedesktop.UPower | while read -r line; do
	case "$line" in
		"/org/freedesktop/UPower/devices/DisplayDevice"*)
			continue
			;;
		*"org.freedesktop.DBus.Properties.PropertiesChanged"*)
			object="$(cut -d ':' -f 1 <<-EOF
				$line
			EOF
			)"
			set -- sxmo_hook_battery.sh PropertiesChanged "$object"

			sxmo_debug "$*"
			"$@"
			;;
	esac
done
