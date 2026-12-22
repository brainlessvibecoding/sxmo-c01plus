#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright 2022 Sxmo Contributors

# A pretty generic status content generator
# It aggregate all file content present in a folder
# It sort file elements numerically
# It can watch file events to stdout new content

ROOT="$XDG_RUNTIME_DIR/sxmo_status/${SXMO_STATUS_NAME:-default}"
[ -d "$ROOT" ] || mkdir -p "$ROOT"

nl='
'

# The number a component's file name starts with ("<priority>-<id>"), as sort -n reads it: an optional minus and
# digits; anything else is 0. In $num.
_number() {
	case "$1" in
		-*) num="${1#-}"; num="-${num%%-*}" ;;
		*) num="${1%%-*}" ;;
	esac
	case "${num#-}" in
		""|*[!0-9]*) num=0 ;;
	esac
}

# The id of a component's file name ("<priority>-<id>"): what follows the number, in $fid. Matched whole: as a
# suffix, "state" also matched "10-modem-state", so each update of the state's icon removed the modem's.
_fid() {
	case "$1" in
		-*) fid="${1#-}"; fid="${fid#*-}" ;;
		*) fid="${1#*-}" ;;
	esac
}

# The components' file names in the bar's order, one a line, in $sorted: by their number, and names with the same
# number in the order of the directory's glob, which is the order sort -n falls back to. Only the shell's own commands:
# the bar is drawn again at each change, and find, basename and sort were a process each per draw.
_components() {
	sorted=
	for _f in "$ROOT"/*; do
		[ -e "$_f" ] || continue
		_name="${_f##*/}"
		_number "$_name"
		_key="$num"
		_new=
		_placed=
		_ifs="$IFS"
		IFS="$nl"
		set -f
		for _s in $sorted; do
			if [ -z "$_placed" ]; then
				_number "$_s"
				if [ "$num" -gt "$_key" ]; then
					_new="$_new$_name$nl"
					_placed=1
				fi
			fi
			_new="$_new$_s$nl"
		done
		set +f
		IFS="$_ifs"
		[ -n "$_placed" ] || _new="$_new$_name$nl"
		sorted="$_new"
	done
}

_sorted_components_name() {
	_components
	printf "%s" "$sorted"
}

# A component's content with its line breaks as spaces (as tr '\n' ' ' gave it), in $part
_part() {
	part=
	_line=
	while IFS= read -r _line; do
		part="$part$_line "
	done < "$1"
	part="$part$_line"
}

# A component's content as it is, in $content
_content() {
	content=
	_line=
	while IFS= read -r _line; do
		content="$content$_line$nl"
	done < "$1"
	content="$content$_line"
}

# The lock file is opened for each lock and closed to release it, which is the shell's own: flock -u was one more
# process for every change of the bar
lock_ex() {
	exec 3> "$XDG_RUNTIME_DIR/sxmo_status/sxmo_status.lock"
	flock -x 3
}

lock_sh() {
	exec 3> "$XDG_RUNTIME_DIR/sxmo_status/sxmo_status.lock"
	flock -s 3
}

free() {
	exec 3>&-
}

usage() {
	printf "Usage: %s [ACTIONS]\n" "$(basename "$0")" >&2
	printf "ACTIONS:\n" >&2
	printf "	-s: the status content (default action)\n" >&2
	printf "	-w: file events and stdout status content\n" >&2
	printf "	-a <id> <priority> <content>: add a bar component\n" >&2
	printf "	-d <id>: remove a bar component\n" >&2
	printf "	-r: remove all bar components\n" >&2
	printf "	-D: the status content explained\n" >&2
	printf "	-h: this message\n" >&2
}

add() {
	id=
	priority=
	value=

	lock_ex

	while [ -n "$*" ]; do
		arg="$1"
		shift

		case "$arg" in
			"-f"|"-b"|"-t"|"-e")
				shift # we shallow this
				;;
			*)
				if [ -z "$id" ]; then
					id="$arg"
				elif [ -z "$priority" ]; then
					priority="$arg"
				elif [ -z "$value" ]; then
					value="$arg"
				fi
				;;
		esac
	done

	if [ -z "$id" ] || [ -z "$priority" ]; then
		printf "usage: %s -a <id> <priority> <value>\n" "$(basename "$0")" >&2
		exit 1
	fi

	# the component's file as it is now, if any, at any priority
	_components
	_old=
	_ifs="$IFS"
	IFS="$nl"
	set -f
	for _s in $sorted; do
		_fid "$_s"
		if [ "$fid" = "$id" ]; then
			_old="$_s"
			break
		fi
	done
	set +f
	IFS="$_ifs"

	_file="$priority-$id"
	if [ -z "$value" ]; then
		[ -z "$_old" ] || rm -f "$ROOT/$_old"
	elif [ "$_old" = "$_file" ]; then
		# rewritten only if it changes: a write is an event, and each event draws the bar again
		_content "$ROOT/$_file"
		[ "$content" = "$value" ] || printf "%s" "$value" > "$ROOT/$_file"
	else
		printf "%s" "$value" > "$ROOT/$_file"
		[ -z "$_old" ] || rm -f "$ROOT/$_old"
	fi

	free
}

del() {
	lock_ex
	id="$1"
	shift

	if [ -z "$id" ]; then
		printf "usage: %s -d <id>\n" "$(basename "$0")" >&2
		exit 1
	fi

	_components
	_ifs="$IFS"
	IFS="$nl"
	set -f
	for _s in $sorted; do
		_fid "$_s"
		if [ "$fid" = "$id" ]; then
			rm -f "$ROOT/$_s"
			break
		fi
	done
	set +f
	IFS="$_ifs"
	free
}

# Without the lock: the watcher draws again after every write and removal, so a draw that met a change half done is
# followed by one that does not, and the lock was two processes (flock) a draw
show() {
	_components
	_bar=
	_ifs="$IFS"
	IFS="$nl"
	set -f
	for _s in $sorted; do
		[ -e "$ROOT/$_s" ] || continue
		_part "$ROOT/$_s"
		_bar="$_bar$part "
	done
	set +f
	IFS="$_ifs"
	printf "%s\n" "${_bar% }"
}

debug() {
	lock_sh
	_components
	_ifs="$IFS"
	IFS="$nl"
	set -f
	for _s in $sorted; do
		[ -e "$ROOT/$_s" ] || continue
		_part "$ROOT/$_s"
		printf "%s\n>%s<\n" "$_s" "$part"
	done
	set +f
	IFS="$_ifs"
	free
}

watch() {
	FIFO="$(mktemp -u)"
	mkfifo "$FIFO"
	inotifywait -mq -e "close_write,move,delete" "$ROOT" >> "$FIFO" &
	NOTIFYPID=$!

	# shellcheck disable=SC2317
	finish() {
		kill "$NOTIFYPID"
		rm "$FIFO"
		exit 0
	}
	trap 'finish' TERM INT

	show
	# shellcheck disable=SC2034
	while read -r _; do
		show
	done < "$FIFO"
}

reset() {
	lock_ex
	set -- "$ROOT"/*
	[ -e "$1" ] && rm -rf "$@"
	free
}

if [ -n "$*" ]; then
	action="$1"
	shift
fi

case "$action" in
	""|"-s") show ;;
	"-w") watch "$@" ;;
	"-r") reset "$@" ;;
	"-a") add "$@" ;;
	"-d") del "$@" ;;
	"-D") debug "$@" ;;
	"-h") usage ;;
esac
