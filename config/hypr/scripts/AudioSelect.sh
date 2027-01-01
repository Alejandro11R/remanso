#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
# ==================================================
#  Remanso (2026) - Audio output switcher
#  Project: https://github.com/Alejandro11R/remanso
# ==================================================
set -uo pipefail
mapfile -t salidas < <(pactl -f json list sinks | jq -r '.[] | "\(.description)\t\(.name)"')
mudo="$(t "Silenciar/activar la ventana enfocada" "Mute/unmute the focused window")"
vol="$(t "Abrir control de volumen" "Open volume control")"
i=$({ for s in "${salidas[@]}"; do echo "${s%%$'\t'*}"; done; echo "$mudo"; echo "$vol"; } |
    menu config-edit "$(t "salida de audio" "audio output")" "$(t "¿Por dónde suena?" "Where should it play?")" -format i -no-custom) || exit 0
[[ "$i" =~ ^[0-9]+$ ]] || exit 0
n=${#salidas[@]}
if (( i < n )); then
  pactl set-default-sink "${salidas[$i]#*$'\t'}" && notify-send -u low "$(t "Salida de audio" "Audio output")" "${salidas[$i]%%$'\t'*}"
elif (( i == n )); then "$HOME/.config/hypr/scripts/Toggle-Active-Window-Audio.sh"
else pavucontrol & fi
