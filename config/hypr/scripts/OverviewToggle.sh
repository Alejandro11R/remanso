#!/usr/bin/env bash
# La vista de escritorios (pozas): se abre en la pantalla donde estás; otra vez, y se cierra del todo (cerrada no gasta nada).
Q="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell"
# También cierra la que dejaba corriendo un Remanso anterior (qs -c overview)
pkill -f "^qs (-p $Q/(pozas|overview)|-c overview)$" && exit 0
POZAS_MON="$(hyprctl monitors -j | jq -r '.[] | select(.focused).name')" exec setsid -f qs -p "$Q/pozas" >/dev/null 2>&1
