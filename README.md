# Unofficial: Sxmo for the Nokia C01 Plus

**No longer developed.** The phone's interface moves to a program of its own,
[mapache](https://github.com/brainlessvibecoding/mapache). This branch stays for
reading, with the fixes made until December 27, 2026.

This is not the Sxmo project, and the Sxmo developers do not support it.
Branch `c01-1.19` is `sxmo-utils` 1.19.0 with the fixes that the Nokia C01 Plus
port needs in Sxmo itself, and in `c01plus/` that phone's hooks, settings and
scripts (`c01plus/README.md`).

The fixes on 1.19.0:

- `sxmo_battery_monitor.sh` sends each battery's state to the status bar when
  it starts, as the network monitor does for the network; before, the bar had
  no battery after a session start until UPower's next change, minutes on a
  full battery on the charger.

- Text from outside runs no commands: the sender's name of an SMS, the text of a
  message, names of files, networks and Bluetooth devices.
- The status bar, the menus and the screen states start fewer processes.
- The rest is in the commit messages.

They were written with an AI coding assistant. Sxmo accepts no contribution
made with LLMs (<https://sxmo.org/contribute/>), so they are kept here and are
not sent to Sxmo. Please do not report problems with this branch to Sxmo: open
an issue in this repository instead.

Sxmo's own README follows.

---

# sxmo-utils

[![builds.sr.ht status](https://builds.sr.ht/~mil/sxmo-utils/commits.svg)](https://builds.sr.ht/~mil/sxmo-utils/commits?)

This repository contains scripts and C programs to support Sxmo.

Note all scripts pass shellcheck and are tab-idented.

    <Various scripts and small C programs that glue the Sxmo environment together>
    Copyright (C) <2022>  <Sxmo Contributors>

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as published by
    the Free Software Foundation, version 3 of the License only.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.

