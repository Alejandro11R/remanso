#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Remanso: abre el overview ya visible en la pantalla con foco, o lo cierra si está abierto.
# Al cerrarse termina el proceso (como el panel): cerrado no gasta nada.

set -uo pipefail

P="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/overview"
# También el que dejaba corriendo un Remanso anterior (qs -c overview)
if pid=$(pgrep -f "^qs (-p $P|-c overview)$"); then
  kill $pid
  exit 0
fi
OVERVIEW_MON="$(hyprctl monitors -j | jq -r '.[]|select(.focused).name')"
export OVERVIEW_MON
exec setsid -f qs -p "$P" >/dev/null 2>&1
