#!/usr/bin/env bash
# Captura una zona de la pantalla y la manda a OpenCode para auditoría de UI.
# Uso: opencode-capture.sh ["prompt opcional"]
set -euo pipefail

dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
img="$dir/oc-audit-$(date +%Y%m%d-%H%M%S).png"

geom="$(slurp)" || exit 0
[[ -z "$geom" ]] && exit 0

grim -g "$geom" "$img"

prompt="${*:-Audita esta captura de UI. Lista en orden de impacto: problemas de contraste, jerarquía, espaciado, affordances y accesibilidad. Da parches concretos y breves.}"

notify-send -t 1500 "OpenCode" "Captura enviada al auditor" 2>/dev/null || true

exec kitty --class opencode-audit -o background_opacity=1 --hold -e \
  opencode run --auto -f "$img" "$prompt"
