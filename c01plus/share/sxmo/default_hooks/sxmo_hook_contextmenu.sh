#!/bin/sh
# Sxmo's menus on this phone (docs/UI.md, "The menus"), by the owner's choices of 2026-12-10. The system menu keeps
# what is used all the time, the most used first: a button that shows or hides the on-screen keyboard (a swipe up from
# the bottom edge shows it as well, sxmo_hook_lisgdstart.sh), the windows, the previous and the next desktop
# (c01-desks: the desktops with windows and a free one, each window on a desktop of its own), the applications, the
# sites (c01-site) in a Web apps menu of their own, the files in Midnight Commander, then the Phone menu, the scripts
# and the flashlight. There is no Help (Sxmo's man page in a terminal) nor Binaries (every program in PATH). The Phone
# menu has the rest, what belongs to the phone: the dialer, the texts, the contacts, the modem, the networks,
# Bluetooth, the audio, the configuration and the power. The Config menu has no package upgrade nor configuration
# migration (both are done from the PC), nor the switch that turns the touchscreen off (nothing but the touchscreen
# could turn it on again), nor adaptive brightness (the light sensor reads 0 lux whatever the light, docs/SENSORS.md,
# so it would hold the screen at Sxmo's lowest brightness), and ends with About phone (c01-about). Every other menu is the one of the hook Sxmo ships.
# The entries are Sxmo's, told by their commands, so that their icons, states and conditions (Bluetooth only when it
# is not blocked) stay its own; an entry that a new Sxmo adds comes after ours.

# shellcheck source=/dev/null
. sxmo_hook_icons.sh

# Sxmo's hook. Its last case, for any window without a menu of its own, is the system menu.
sxmo_menu() {
	/usr/share/sxmo/default_hooks/sxmo_hook_contextmenu.sh "$@"
}

# arrange ORDER [DROP]: a menu on the input, its title then "icon label ^ loop ^ command" lines, printed with the
# entries whose commands ORDER lists (one a line) first, in that order, then the others as they came. Without DROP,
# only the entries of ORDER are printed; with it, the others but those whose commands DROP lists. Empty lines go.
arrange() {
	awk -F '^' -v order="$1" -v drop="${2-}" -v all="${2+1}" '
	BEGIN {
		n = split(order, want, "\n")
		for (i = 1; i <= n; i++)
			rank[want[i]] = i
		k = split(drop, d, "\n")
		for (i = 1; i <= k; i++)
			dropped[d[i]]
	}
	NR == 1 {
		print
		next
	}
	{
		cmd = $3
		gsub(/^[ \t]+|[ \t]+$/, "", cmd)
		if (cmd == "" || cmd in dropped)
			next
		if (cmd in rank)
			line[rank[cmd]] = $0
		else if (all)
			rest[++m] = $0
	}
	END {
		for (i = 1; i <= n; i++)
			if (i in line)
				print line[i]
		for (i = 1; i <= m; i++)
			print rest[i]
	}'
}

phone="sxmo_modemdial.sh
sxmo_modemtext.sh
sxmo_contactmenu.sh
sxmo_appmenu.sh modem
sxmo_networks.sh
sxmo_bluetoothmenu.sh
sxmo_audio.sh
sxmo_appmenu.sh config
sxmo_appmenu.sh power
sxmo_flashtoggle.sh"

case "$1" in
touch.render)
	printf '%s\n' "Touch Render" "$icon_ror Rotate ^ 0 ^ wtype -k bracketright"
	exit 0
	;;
phone)
	sxmo_menu | {
		read -r _
		echo Phone
		cat
	} | arrange "$phone"
	exit 0
	;;
webapps)
	echo "Web apps"
	# a launcher each in /usr/local/share/applications (rootfs/c01-site/README.md)
	for f in /usr/local/share/applications/c01-site-*.desktop; do
		[ -e "$f" ] || continue
		name=$(sed -n 's/^Name=//p' "$f" | head -n 1)
		cmd=$(sed -n 's/^Exec=//p' "$f" | head -n 1)
		printf "%s %s ^ 0 ^ %s\n" "$icon_glb" "$name" "$cmd"
	done
	exit 0
	;;
esac

menu=$(sxmo_menu "$@")
case "${menu%%"
"*}" in
Sys)
	# the keyboard shows and hides itself as well (sxmo_keyboard.sh), so the entry has no state
	printf '%s\n' "$menu" \
		"$icon_kbd Keyboard ^ 0 ^ sxmo_keyboard.sh toggle" \
		"$icon_win App menu ^ 0 ^ c01-appmenu" \
		"$icon_cls Kill window ^ 0 ^ sxmo_killwindow.sh" \
		"$icon_glb Web apps ^ 0 ^ sxmo_appmenu.sh webapps" \
		"$icon_dir Files ^ 0 ^ sxmo_terminal.sh mc" \
		"$icon_phn Phone ^ 0 ^ sxmo_appmenu.sh phone" |
		arrange "sxmo_keyboard.sh toggle
c01-appmenu
sxmo_wmmenu.sh
sxmo_killwindow.sh
sxmo_appmenu.sh applications
sxmo_appmenu.sh webapps
sxmo_terminal.sh mc
sxmo_appmenu.sh phone
sxmo_appmenu.sh scripts" "$phone
sxmo_flashtoggle.sh
sxmo_files.sh
sxmo_brun.sh
sxmo_terminal.sh man sxmo"
	;;
Mupdf)
	printf '%s\n' "$menu" "$icon_ror Rotate ^ 0 ^ wtype -k bracketright" |
		arrange "wtype -k bracketright"
	;;
Config)
	printf '%s\n' "$menu" "$icon_inf About phone ^ 0 ^ c01-about menu" |
		arrange "" "sxmo_terminal.sh sxmo_upgrade.sh
sxmo_terminal.sh sxmo_migrate.sh
sxmo_wm.sh inputevent touchscreen off
sxmo_wm.sh inputevent touchscreen on
supertoggle_daemon sxmo_adaptivebrightness"
	;;
*)
	printf '%s\n' "$menu"
	;;
esac
