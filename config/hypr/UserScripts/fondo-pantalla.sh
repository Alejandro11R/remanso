#!/usr/bin/env bash
# fondo-pantalla.sh IMAGEN PANTALLA: la imagen que muestra esa pantalla para ese fondo.
# En una pantalla más alta que ancha (contando el giro), la versión vertical del fondo si existe
# (verticales/<mismo nombre>.jpg|png|webp, junto al fondo); si no, el fondo tal cual.
img="${1:-}"; mon="${2:-}"
alto=$(hyprctl monitors -j 2>/dev/null | jq -r --arg m "$mon" \
  '.[] | select(.name == $m) | (if .transform % 2 == 1 then .width > .height else .height > .width end)' 2>/dev/null)
if [[ "$alto" == true && -n "$img" ]]; then
  d="$(dirname "$img")"; b="$(basename "$img")"; b="${b%.*}"
  if [[ "$(basename "$d")" != verticales ]]; then
    for e in jpg jpeg png webp JPG JPEG PNG WEBP; do
      if [[ -s "$d/verticales/$b.$e" ]]; then echo "$d/verticales/$b.$e"; exit 0; fi
    done
  fi
fi
echo "$img"
