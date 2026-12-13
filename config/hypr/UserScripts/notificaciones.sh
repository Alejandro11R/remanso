#!/usr/bin/env bash
# Arranca las notificaciones (swaync) con los textos en el idioma de Remanso.
# swaync no traduce su archivo: se escribe una copia traducida y swaync arranca con ella.
# Si algo falla (archivo dañado, sin jq), arranca igual con el original en inglés.
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
# shellcheck source=/dev/null
. "$CFG/hypr/UserScripts/lang.sh"
base="$CFG/swaync/config.json"
dir="${XDG_RUNTIME_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/remanso}"
mkdir -p "$dir" 2>/dev/null
copia="$dir/remanso-swaync.json"

if jq --arg vacio "$(t 'Todo en calma.' 'All is calm.')" \
      --arg titulo "$(t 'Notificaciones' 'Notifications')" \
      --arg limpiar "$(t 'Limpiar' 'Clear')" \
      --arg dnd "$(t 'No molestar' 'Do not disturb')" \
      '.["text-empty"] = $vacio
       | .["widget-config"].title.text = $titulo
       | .["widget-config"].title["button-text"] = $limpiar
       | .["widget-config"].dnd.text = $dnd' "$base" > "$copia.tmp" 2>/dev/null; then
  mv -f "$copia.tmp" "$copia"
else
  rm -f "$copia.tmp"; copia="$base"
fi
exec swaync -c "$copia" -s "$CFG/swaync/style.css"
