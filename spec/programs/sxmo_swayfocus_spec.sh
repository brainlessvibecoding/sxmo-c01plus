# shellcheck disable=SC2317,SC2329
# SPDX-License-Identifier: AGPL-3.0-only
# Copyright 2026 Sxmo Contributors

#Disabled checks:
#SC2317 -- Command appears to be unreachable.
#SC2329 -- This function is never invoked

focus() {
	./programs/sxmo_swayfocus -
}

Describe 'sxmo_swayfocus'
	It 'prints the app id and the title of the focused window'
		Data
			#|{"type": "root", "focused": false, "nodes": [{"type": "output", "focused": false, "nodes": [
			#|  {"type": "workspace", "name": "1", "focused": false, "nodes": [
			#|    {"type": "con", "name": "Other", "app_id": "Other", "focused": false, "nodes": []},
			#|    {"type": "con", "name": "Sxmo Selftest Helper", "app_id": "Foot", "focused": true, "nodes": []}
			#|  ]}]}]}
		End
		When call focus
		The status should be success
		The stdout should equal "$(printf 'foot\nsxmo selftest helper')"
		The stderr should equal ""
	End

	It 'takes the class of an Xwayland window'
		Data
			#|{"focused": false, "nodes": [{"name": "Xterm", "app_id": null,
			#|  "window_properties": {"class": "XTerm", "instance": "xterm"}, "focused": true, "nodes": []}]}
		End
		When call focus
		The status should be success
		The stdout should equal "$(printf 'xterm\nxterm')"
	End

	It 'writes a newline of the title as \n and decodes escapes'
		Data
			#|{"focused": false, "nodes": [{"focused": true, "app_id": "a", "name": "One\nTwo \u00c9 \ud83d\ude00 \"q\"", "nodes": []}]}
		End
		When call focus
		The status should be success
		The stdout should equal "$(printf 'a\none\\ntwo \303\211 \360\237\230\200 "q"')"
	End

	It 'fails without output when the focused node is a workspace'
		Data
			#|{"focused": false, "nodes": [{"type": "workspace", "name": "1", "focused": true, "nodes": []}]}
		End
		When call focus
		The status should be failure
		The stdout should equal ""
	End

	It 'prints nothing when no node under nodes has the focus'
		Data
			#|{"focused": false, "nodes": [], "floating_nodes": [{"focused": true, "app_id": "a", "name": "b"}]}
		End
		When call focus
		The status should be success
		The stdout should equal ""
	End

	It 'fails on a tree that is cut short'
		Data
			#|{"focused": false, "nodes": [{"focused": true, "app_id": "a", "name": "b
		End
		When call focus
		The status should be failure
		The stdout should equal ""
	End

	outputs() {
		./programs/sxmo_swayfocus "$1" -
	}

	Describe 'of the focused output'
		Data
			#|[{"name": "HDMI-A-1", "focused": false, "transform": "normal"},
			#| {"name": "DSI-1", "current_mode": {"focused": true, "name": "nested"}, "focused": true, "transform": "90"}]
		End

		It 'prints its name'
			When call outputs output
			The status should be success
			The stdout should equal "DSI-1"
		End

		It 'prints its transform'
			When call outputs transform
			The status should be success
			The stdout should equal "90"
		End
	End

	It 'prints null for a transform the output does not have'
		Data
			#|[{"name": "DSI-1", "focused": true}]
		End
		When call outputs transform
		The status should be success
		The stdout should equal "null"
	End

	It 'refuses what it does not know'
		When run ./programs/sxmo_swayfocus focus
		The status should equal 2
		The stderr should equal "usage: sxmo_swayfocus [window | output | transform] [-]"
	End
End
