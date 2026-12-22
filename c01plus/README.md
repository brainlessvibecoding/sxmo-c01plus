# c01plus: the Nokia C01 Plus files

Sxmo on the Nokia C01 Plus: the hooks, settings and scripts that this phone's
port uses in place of, or beside, those of [Sxmo](https://sxmo.org). This is not
the Sxmo project, and the Sxmo developers do not support it.

It goes on top of `sxmo-utils` 1.19.0 (this branch's, or Alpine Linux's) with sway. Sxmo finds its
hooks and settings through `XDG_DATA_DIRS` and its scripts through `PATH`, both
with `/usr/local` first, so these replace Sxmo's files of the same name without
touching them:

| File | What |
|---|---|
| `bin/sxmo_deviceprofile_nokia,c01-plus.sh` | the device profile: the screen and its scale, the vibrator; the power and volume keys are left to the port's sway bindings |
| `bin/sxmo_autorotate.sh` | the screen's rotation |
| `bin/sxmo_keyboard.sh` | shows and hides the port's on-screen keyboard, which runs all the time (`wvkbd-c01`) |
| `bin/sxmo_swayinitconf.sh` | runs Sxmo's, then leaves one power key binding: the port's debounced one |
| `share/sxmo/default_hooks/sxmo_hook_contextmenu.sh` | the menus |
| `share/sxmo/default_hooks/sxmo_hook_lisgdstart.sh` | the touch gestures |
| `share/sxmo/default_hooks/sxmo_hook_apps.sh` | the list of apps |
| `share/sxmo/default_hooks/sxmo_hook_start.sh` | the session's start |
| `share/sxmo/default_hooks/sxmo_hook_lock.sh`, `_unlock.sh`, `_screenoff.sh` | the screen states and the screen lock |
| `share/sxmo/default_hooks/sxmo_hook_battery.sh` | battery changes, drawn only when the state or the percentage changed |
| `share/sxmo/default_hooks/sxmo_hook_statusbar.sh`, `sxmo_hook_icons.sh` | the status bar: one icon for a headset, no icon for the usual unlocked state |
| `share/sxmo/default_hooks/sxmo_hook_block_suspend.sh` | what holds off a suspend |
| `share/sxmo/default_hooks/sxmo_hook_ring.sh`, `_sms.sh`, `_after_call.sh` | calls and texts |
| `share/sxmo/appcfg/conky.conf`, `share/conky/calendar.lua` | the month and the weather on the desktop as conky drew them until 2026-12-22; the port's `c01-calendar` draws them since, and these stay to go back to conky |
| `etc/superd/services/sxmo_soundmonitor.service` | Sxmo's sound monitor, restarted however often it stops |
| `etc/superd/services/sxmo_conky.service` | Sxmo's conky masked (a link to `/dev/null`, made by `make install`): the start hook starts `c01-calendar` in its place |

`make install` in this directory puts them in `/usr/local` and `/etc`, and links Sxmo's udev rules
into `/etc/udev/rules.d`.

The hooks call programs of the same port that are not in this repository
(`c01-lock`, `c01-desks`, `c01-appmenu`, `c01-gesture`, `c01-shade`,
`c01-weather`, `c01-calendar`, `c01-ringer`, `c01-fm`, `c01-power`, `c01-screen`, `wvkbd-c01`
and others),
and the comments refer to the port's notes (`docs/UI.md` and others). On
another device they are a starting point, not something to install as is.

The files were written with an AI coding assistant. Sxmo accepts no
contribution made with LLMs (<https://sxmo.org/contribute/>), so they are kept
here and are not sent to Sxmo. Please do not report problems with them to Sxmo:
open an issue in this repository instead.

Licence: AGPL-3.0-only, as `sxmo-utils` (`../LICENSE`).
