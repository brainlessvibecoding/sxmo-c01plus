#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright 2022 Sxmo Contributors

# include common definitions
# shellcheck source=configs/default_hooks/sxmo_hook_icons.sh
. sxmo_hook_icons.sh
# shellcheck source=scripts/core/sxmo_common.sh
. sxmo_common.sh

confirm() {
	PICKED="$(printf "Yes\nNo\n" | sxmo_dmenu.sh -p "Confirm $1")"

	if [ "$PICKED" = "Yes" ]; then
		return 0
	else
		return 1
	fi
}

supertoggle_daemon() {
	if superctl status "$1" | grep -q started; then
		superctl stop "$1"
		sxmo_notify_user.sh "$1 Stopped"
	else
		superctl start "$1"
		sxmo_notify_user.sh "$1 Started"
	fi

}

toggle_daemon() {
	name="$1"
	shift

	if sxmo_jobs.sh running "$1" -q; then
		sxmo_jobs.sh stop "$@"
		notify-send "$name Stopped"
	else
		sxmo_jobs.sh start "$@" &
		notify-send "$name Started"
	fi
}

sxmo_type() {
	sxmo_type.sh -s 200 "$@" # dunno why this is necessary but it sucks without
}

get_focused_window() {
	exec 0<<EOF
$(sxmo_wm.sh focusedwindow -r)
EOF
	read -r WMCLASS
	read -r WMNAME
}

call_entries() {
	shown_incall_menu=
	sxmo_modemcall.sh list_active_calls | while read -r line; do
		case "$line" in
			*"(ringing-in)")
				CALLID="$(printf %s "$line" | cut -d" " -f1 | xargs basename)"
				NUMBER="$(sxmo_modemcall.sh vid_to_number "$CALLID")"
				CONTACT="$(sxmo_contacts.sh --name "$NUMBER")"

				printf "%s Incoming call %s ^ 0 ^ sxmo_jobs.sh start incall_menu sxmo_modemcall.sh incoming_call_menu %s\n" \
					"$icon_phn" "$CONTACT" "$CALLID"
				;;
			*)
				[ -n "$shown_incall_menu" ] && continue
				shown_incall_menu=1
				printf "%s Incall Menu ^ 0 ^ sxmo_jobs.sh start incall_menu sxmo_modemcall.sh incall_menu\n" \
					"$icon_phn"
				;;
		esac
	done

}

getprogchoices() {
	# ModemManager's list of calls takes some 30 ms: it is asked for while the
	# context menu is made
	calls="$XDG_RUNTIME_DIR/sxmo_appmenu.$$.calls"
	call_entries > "$calls" &
	callspid=$!

	RES="$(sxmo_hook_contextmenu.sh "$WMCLASS" "$WMNAME")"
	if [ -n "$RES" ]; then
		# the first line is the title, the others the entries
		WINNAME="${RES%%"
"*}"
		case "$RES" in
			*"
"*) CHOICES="${RES#*"
"}" ;;
			*) CHOICES= ;;
		esac
	fi

	# For the Sys menu decorate at top with notifications if >1 notification
	if [ "$WINNAME" = "Sys" ]; then
		# the files sxmo_notifs.sh writes, by the shell
		NNOTIFICATIONS=0
		for notif in "$SXMO_NOTIFDIR"/* "$SXMO_NOTIFDIR"/.[!.]* "$SXMO_NOTIFDIR"/..?*; do
			if [ -f "$notif" ] && [ ! -L "$notif" ]; then
				NNOTIFICATIONS=$((NNOTIFICATIONS + 1))
			fi
		done
		if [ "$NNOTIFICATIONS" -gt 0 ]; then
			CHOICES="
				$icon_bel Notifications ($NNOTIFICATIONS) ^ 0 ^ sxmo_notifs.sh menu
				$CHOICES
			"
		fi
	fi

	wait "$callspid"
	CALLS=
	while IFS= read -r line; do
		CALLS="$CALLS
$line"
	done < "$calls"
	rm -f "$calls"

	CHOICES="
		$CALLS
		$CHOICES
	"

	# Decorate menu at bottom w/ system menu entry if not system menu
	case "$WINNAME" in
		*Sys*) ;;
		*) CHOICES="
			$CHOICES
			$icon_mnu System Menu   ^ 0 ^ sxmo_appmenu.sh sys
		" ;;
	esac

	# Decorate menu at bottom w/ close menu entry
	CHOICES="
		$CHOICES
		$icon_cls Close Menu    ^ 0 ^ quit
	"

	# without the empty lines, each line's blanks squeezed (one awk for xargs, sed and awk)
	CHOICES="$(printf "%s\n" "$CHOICES" | awk 'NF { $1 = $1; print }')"
}

quit() {
	exit 0
}

mainloop() {
	getprogchoices
	PICKED="$(
		printf "%s\n" "$CHOICES" |
		cut -d'^' -f1 |
		sxmo_dmenu.sh -i -p "$WINNAME"
	)" || quit

	CHOICE="$(echo "$CHOICES" | awk -F '^' -v picked="$PICKED" \
		'$1 == picked {print $2 "^" $3}'
	)"

	LOOP="$(echo "$CHOICE" | cut -d '^' -f1)"
	CMD="$(echo "$CHOICE" | cut -d '^' -f2)"

	if [ -z "$CMD" ]; then
		printf "%s\n" "sxmo_appmenu: Fallback: unknown choice <$PICKED> to contextmenu_fallback hook">&2
		sxmo_hook_contextmenu_fallback.sh "$WINNAME" "$PICKED"
		quit
	fi

	printf 'sxmo_appmenu: Eval: <%s> from picked <%s> with loop <%s>\n' \
		"$CMD" "$PICKED" "$LOOP" >&2

	eval "$CMD"

	if ! printf %s "$LOOP" | grep -q 1; then
		quit
	fi
}

# Allow loading from shellspec
if [ -z "$SHELLSPEC_PATH" ]; then
	if [ $# -gt 0 ] ; then
		WMCLASS="$1"
		WMNAME="$2"
	else
		get_focused_window
	fi

	while true; do
		mainloop
	done
fi
