export SXMO_STATUS_NAME=test
XDG_RUNTIME_DIR="$(mktemp -d)"
export XDG_RUNTIME_DIR
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright 2022 Sxmo Contributors

Describe 'sxmo_status.sh'
	Include scripts/core/sxmo_status.sh

	# Clean up our temporary runtime directory
	# shellcheck disable=SC2016
	AfterAll 'rm -r "$XDG_RUNTIME_DIR"'

	It 'reset the bar'
		When call reset
		The status should be success
	End

	It 'show a blank line'
		When call show
		The output should equal ''
	End

	It 'add a foo component'
		When call add foo 1 'foo'
		The status should be success
	End

	It 'show the foo with the foo component'
		When call show
		The output should equal 'foo'
	End

	It 'add a bar second component'
		When call add bar 2 'bar'
		The status should be success
	End

	It 'show the bar with the foo and bar components'
		When call show
		The output should equal 'foo bar'
	End

	It 'add a toot third component'
		When call add toot 3 "toot"
		The status should be success
	End

	It 'show the bar with the foo, bar and toot components'
		When call show
		The output should equal 'foo bar toot'
	End

	It 'del the bar second component'
		When call del bar
		The status should be success
	End

	It 'show the bar with the foo and toot components'
		When call show
		The output should equal 'foo toot'
	End

	It 'reset the bar'
		When call reset
		The status should be success
	End

	It 'show a blank line'
		When call show
		The output should equal ''
	End
	It 'orders the components by their number'
		add a 10 'ten'
		add b 9 'nine'
		add c -1 'minus'
		When call show
		The output should equal 'minus nine ten'
	End

	It 'moves a component to its new number'
		add b 11 'nine'
		When call show
		The output should equal 'minus ten nine'
	End

	It 'keeps one file for a component whose number changed'
		When call _sorted_components_name
		The output should equal "$(printf '%s\n' -1-c 10-a 11-b)"
	End

	It 'does not write a component again with the same content'
		ten="$XDG_RUNTIME_DIR/sxmo_status/test/10-a"
		touch -d '2000-01-01 00:00:00' "$ten"
		add a 10 'ten'
		When call stat -c %Y "$ten"
		The output should equal "$(date -d '2000-01-01 00:00:00' +%s)"
	End

	It 'writes a component again with another content'
		add a 10 'TEN'
		When call show
		The output should equal 'minus TEN nine'
	End

	It 'shows the line breaks of a component as spaces'
		add d 12 "$(printf 'two\nlines')"
		When call show
		The output should equal 'minus TEN nine two lines'
	End

	It 'removes a component given an empty content'
		add d 12 ''
		When call show
		The output should equal 'minus TEN nine'
	End

	It 'removes only the component of that name'
		add x.y 13 'dots'
		add xzy 14 'zed'
		del x.y
		When call show
		The output should equal 'minus TEN nine zed'
	End

	It 'keeps a component whose name ends in the name of another'
		add modem-state 20 'modem'
		add state 21 'state'
		add state 21 'state2'
		When call show
		The output should equal 'minus TEN nine zed modem state2'
	End

	It 'removes the component of that name, not one whose name ends in it'
		del state
		When call show
		The output should equal 'minus TEN nine zed modem'
	End

	It 'reset the bar again'
		When call reset
		The status should be success
	End

	It 'show a blank line again'
		When call show
		The output should equal ''
	End
End
