#!/usr/bin/env bash
# Cierra la sesión. Prueba de la forma más amable a la más brusca y pasa a la siguiente solo si Hyprland sigue abierto.
R="${XDG_RUNTIME_DIR:-/run/user/$UID}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}"
read -r pid 2>/dev/null < "$R/hyprland.lock" || pid="$(pgrep -u "$UID" -xo Hyprland)" || exit 1   # el Hyprland de esta sesión, no otro
abierto() { [[ -d "/proc/$pid" ]]; }
espera() { for ((i = 0; i < 30; i++)); do abierto || exit 0; sleep 0.1; done; }

pkill -u "$UID" -x wlogout
if command -v hyprshutdown >/dev/null; then hyprshutdown --no-fork; espera; fi        # pide a cada programa que se cierre
if command -v uwsm >/dev/null && uwsm check is-active >/dev/null 2>&1; then uwsm stop; espera; fi
hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1; espera
kill "$pid"; espera
kill -9 "$pid"
