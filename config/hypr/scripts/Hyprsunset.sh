#!/usr/bin/env bash
# Luz nocturna: colores más cálidos para descansar la vista.
#   Hyprsunset.sh toggle   la enciende o la apaga
#   Hyprsunset.sh init     al entrar: la enciende si la dejaste encendida
#   Hyprsunset.sh status   para una barra propia (JSON de Waybar)
# HYPRSUNSET_TEMP cambia el tono: 4500 si no dices nada; más bajo es más cálido.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
F="$HOME/.cache/.hyprsunset_state"   # "on" u "off": lo leen también el panel y los modos
K="${HYPRSUNSET_TEMP:-4500}"
encendida() { [[ "$(cat "$F" 2>/dev/null)" == on ]]; }
enciende() { pgrep -u "$UID" -x hyprsunset >/dev/null || setsid -f hyprsunset -t "$K" >/dev/null 2>&1; }

case "${1:-}" in
  init) if encendida; then enciende; fi ;;
  toggle)
    mkdir -p "${F%/*}"
    if encendida; then
      echo off > "$F"; pkill -u "$UID" -x hyprsunset   # al cerrarse, los colores vuelven solos
      for _ in {1..20}; do pgrep -u "$UID" -x hyprsunset >/dev/null || break; sleep 0.05; done
      pkill -9 -u "$UID" -x hyprsunset       # a veces se cuelga y no se cierra por las buenas
      avisa luz weather-clear-night "$(t "Luz nocturna apagada" "Night light off")" ""
    elif ! command -v hyprsunset >/dev/null; then
      avisa luz dialog-error "$(t "Falta hyprsunset" "hyprsunset is missing")" ""; exit 1
    else
      echo on > "$F"; enciende
      avisa luz weather-clear-night "$(t "Luz nocturna encendida" "Night light on")" "$K K"
    fi ;;
  status)
    if encendida; then printf '{"text":"☾","class":"on","tooltip":"%s"}\n' "$(t "Luz nocturna: $K K" "Night light: $K K")"
    else printf '{"text":"☀","class":"off","tooltip":"%s"}\n' "$(t "Luz nocturna apagada" "Night light off")"; fi ;;
  *) sed -n '3,6s/^# *//p' "$0" >&2; exit 2 ;;
esac
