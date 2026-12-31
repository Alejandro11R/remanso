#!/usr/bin/env bash
# La vista de escritorios: se abre en la pantalla donde estás; otra vez, y se cierra del todo (cerrada no gasta nada).
P="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/overview"
# También cierra la que dejaba corriendo un Remanso anterior (qs -c overview)
pkill -f "^qs (-p $P|-c overview)$" && exit 0
OVERVIEW_MON="$(hyprctl monitors -j | jq -r '.[] | select(.focused).name')" exec setsid -f qs -p "$P" >/dev/null 2>&1
