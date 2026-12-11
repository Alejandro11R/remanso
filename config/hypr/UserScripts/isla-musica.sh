#!/usr/bin/env bash
# Muestra en la Isla la canción nueva cuando cambia sola (lista de reproducción, radio, etc.).
# Lo inicia Hyprland (base/startup.lua). Es solo playerctl esperando: unos pocos MB, sin gastar CPU.
# No avisa de la canción que ya sonaba al empezar, ni de una pausa (eso lo muestran las teclas).
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
command -v playerctl >/dev/null || exit 0
antes=""; primera=1
while :; do
  while IFS='|' read -r estado titulo artista imagen; do
    [[ -n "$titulo" ]] || continue
    clave="$titulo|$artista"
    if (( primera )); then primera=0; antes="$clave"; continue; fi
    [[ "$clave" != "$antes" ]] || continue
    antes="$clave"
    [[ "$estado" == Playing ]] || continue
    "$CFG/hypr/UserScripts/isla.sh" musica "$estado" "$titulo" "$artista" "$imagen" </dev/null >/dev/null 2>&1 || true
  done < <(playerctl --follow metadata --format '{{status}}|{{title}}|{{artist}}|{{mpris:artUrl}}' 2>/dev/null)
  [[ "${ISLA_MUSICA_REINTENTAR:-1}" == 1 ]] || exit 0
  sleep 5    # playerctl se cerró: vuelve a esperar
done
