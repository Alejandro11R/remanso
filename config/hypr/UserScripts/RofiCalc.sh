#!/usr/bin/env bash
# Calculadora: escribe una cuenta y Enter. El resultado queda copiado y puedes seguir con otra.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"

mensaje=()
while cuenta="$(menu config-calc "$(t calculadora calculator)" "$(t "Escribe una cuenta…" "Type a sum…")" "${mensaje[@]}" </dev/null)"; do
  [[ -n "$cuenta" ]] || continue
  if ! command -v qalc >/dev/null; then
    avisa calculadora dialog-error "$(t "Calculadora" "Calculator")" "$(t "Primero instala qalculate" "Install qalculate first")"; exit 1
  fi
  resultado="$(qalc -t -set "ignore dot off" -- "$cuenta")"   # en español, 3.5 también es tres y medio
  printf '%s' "$resultado" | wl-copy
  linea="$cuenta = $resultado"
  linea="${linea//&/"&amp;"}"; linea="${linea//</"&lt;"}"   # rofi lee el mensaje como texto con formato
  mensaje=(-mesg "$linea")
done
