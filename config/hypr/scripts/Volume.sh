#!/usr/bin/env bash
# Volumen y micrófono: cambia uno y lo muestra en la Isla o, sin ella, en una notificación.
#   Volume.sh --inc | --dec                    5 puntos (hasta 150)
#   Volume.sh --inc-precise | --dec-precise    1 punto
#   Volume.sh --toggle                         silencia o devuelve el sonido
#   Volume.sh --mic-inc | --mic-dec | --toggle-mic
#   Volume.sh [--get]                          dice el nivel
# Con el sonido en silencio, subir o bajar solo lo devuelve.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
cual=(); [[ "${1:-}" != *mic* ]] || cual=(--default-source)
pa() { pamixer "${cual[@]}" "$@"; }
mudo() { [[ "$(pa --get-mute)" == true ]]; }

muestra() {
  local n; n="$(pa --get-volume)"
  if mudo || (( n == 0 )); then n=0; fi
  if (( ${#cual[@]} )); then
    if (( n )); then avisa volumen audio-input-microphone "$(t Micrófono Microphone)" "$n%" "$n"
    else avisa volumen microphone-sensitivity-muted "$(t Micrófono Microphone)" "$(t "En silencio" Muted)"; fi
    return
  fi
  if (( n == 0 )); then
    isla volumen mudo || avisa volumen audio-volume-muted "$(t Volumen Volume)" "$(t "En silencio" Muted)"
    return
  fi
  local icono=audio-volume-high
  if (( n <= 30 )); then icono=audio-volume-low; elif (( n <= 60 )); then icono=audio-volume-medium; fi
  isla volumen "$n" || avisa volumen "$icono" "$(t Volumen Volume)" "$n%" "$n"
  [[ "$1" != suena ]] || "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts/Sounds.sh" --volume
}
mueve() {   # mueve -i|-d PUNTOS
  if mudo; then pa -u; muestra callado; return; fi
  local tope=(); if [[ "$1" == -i ]] && (( ! ${#cual[@]} )); then tope=(--allow-boost --set-limit 150); fi
  if [[ "$1" == -d ]] && (( ! ${#cual[@]} )); then tope=(--allow-boost); fi   # si no, desde 150 bajaría de golpe a 100
  pa "$1" "$2" "${tope[@]}" && muestra suena
}

case "${1:-}" in
  --inc|--mic-inc) mueve -i 5 ;;
  --dec|--mic-dec) mueve -d 5 ;;
  --inc-precise) mueve -i 1 ;;
  --dec-precise) mueve -d 1 ;;
  --toggle|--toggle-mic) if mudo; then pa -u; else pa -m; fi; muestra callado ;;
  ""|--get) if mudo; then t "En silencio" Muted; echo; else echo "$(pa --get-volume) %"; fi ;;
  *) sed -n '3,7s/^# *//p' "$0" >&2; exit 2 ;;
esac
