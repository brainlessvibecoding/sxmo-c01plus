#!/bin/sh
# Sxmo's hook that holds off a suspend on this phone: first while a computer uses the phone over USB (a host has
# configured its gadget, the console among others), whose traffic would wake the phone at once anyway (musb arms its
# interrupt for wakeup, docs/SUSPEND.md) and whose console a sleep takes away, or while a USB device is plugged into
# the phone through an OTG adapter, which the charger's boost mode feeds only while the phone is awake (its driver
# keeps the chip's timer running); then the hook Sxmo ships, with its own checks. A test that sleeps with the cable
# in creates /run/c01-sleep-on-usb (as root) and turns musb's wakeup off.

# include common definitions
. sxmo_common.sh

usb_in_use() {
	grep -qx configured /sys/class/udc/*/state 2> /dev/null && return 0
	# devices behind the root hub (1-1, 1-1:1.0), not the root hub's own interface (1-0:1.0)
	for d in /sys/bus/usb/devices/[0-9]*-[1-9]*; do
		[ -e "$d" ] && return 0
	done
	return 1
}

delay=1
while ! [ -e /run/c01-sleep-on-usb ] && usb_in_use; do
	sxmo_log "Blocking suspend for USB"
	sleep "$delay"
	delay=$((delay * 2))
	[ "$delay" -gt 45 ] && delay=45
done
exec /usr/share/sxmo/default_hooks/sxmo_hook_block_suspend.sh "$@"
