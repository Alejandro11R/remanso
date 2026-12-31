#!/usr/bin/env bash
# Reinicia la barra (la Isla o Waybar, la que uses) y las notificaciones, y cierra los menús abiertos.
U="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts"
pkill -x rofi
"$U/barra.sh" reiniciar
pkill -x swaync
for _ in {1..20}; do pgrep -x swaync >/dev/null || break; sleep 0.1; done
setsid -f "$U/notificaciones.sh" >/dev/null 2>&1
exit 0
