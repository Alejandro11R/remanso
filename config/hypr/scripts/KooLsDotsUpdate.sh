#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  alejo dots (2026) - Opens update.sh in a terminal
#  Project: https://github.com/Alejandro11R/alejodots
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
repo="$(cat "${XDG_STATE_HOME:-$HOME/.local/state}/alejodots/repo" 2>/dev/null)"
if [[ -z "$repo" || ! -f "$repo/update.sh" ]]; then
  notify-send "alejo dots" "$(t "No encuentro la carpeta desde donde se instaló." "Can't find the folder it was installed from.")"; exit 1
fi
exec kitty --hold -e bash "$repo/update.sh"
