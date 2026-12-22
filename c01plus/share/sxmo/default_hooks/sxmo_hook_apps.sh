#!/bin/sh
# Sxmo's list of apps on this phone: the FM radio's menu (c01-fm), Telegram's desktop client when installed (Sxmo's
# hook does not know it; Alpine's telegram-desktop names its binary Telegram), then the apps Sxmo knows (the hook it
# ships). The sites (c01-site) have a menu of their own, Web apps (sxmo_hook_contextmenu.sh).

# shellcheck source=/dev/null
. sxmo_hook_icons.sh

printf "%s FM radio ^ 0 ^ c01-fm menu\n" "$icon_rad"
command -v Telegram > /dev/null && printf "%s Telegram ^ 0 ^ Telegram\n" "$icon_tgm"

/usr/share/sxmo/default_hooks/sxmo_hook_apps.sh
