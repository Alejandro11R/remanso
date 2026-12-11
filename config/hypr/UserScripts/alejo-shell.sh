#!/usr/bin/env bash
# Abre o cierra una pieza de la interfaz de alejo dots (Quickshell): alejo-shell.sh fondos
# Todas las piezas viven en un solo proceso (quickshell/alejo). Si ya corre, se le avisa;
# si no, se inicia. El proceso termina solo cuando no queda ninguna pieza abierta.
set -uo pipefail
pieza="${1:?pieza: fondos}"
P="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/alejo"
mon="$(hyprctl monitors -j 2>/dev/null | jq -r '.[]|select(.focused).name')"
if pgrep -f "^qs -p $P\$" >/dev/null; then
  exec qs -p "$P" ipc call alejo alternar "$pieza" "$mon" >/dev/null
fi
export ALEJO_ABRIR="$pieza" ALEJO_MON="$mon"
ALEJO_FONDOS="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/wallpapers"
export ALEJO_FONDOS
exec setsid -f qs -p "$P" >/dev/null 2>&1
