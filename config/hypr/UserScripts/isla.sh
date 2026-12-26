#!/usr/bin/env bash
# La Isla de Remanso: una píldora arriba al centro que muestra un aviso corto y se recoge sola.
#   isla.sh volumen NIVEL|mudo
#   isla.sh brillo NIVEL
#   isla.sh musica ESTADO TÍTULO ARTISTA [IMAGEN]      (ESTADO: Playing | Paused | Stopped)
#   isla.sh reloj TÍTULO [TEXTO]
#   isla.sh estado TÍTULO [TEXTO] [ICONO]
#   isla.sh grabacion ESTADO [ARCHIVO]                 (ESTADO: inicio | fin)
# Vive en el proceso de la interfaz (quickshell/alejo, pieza "isla"): si está cerrado se abre y,
# cuando la Isla se recoge, termina y no gasta memoria. Sale con 1 si no puede mostrarla (nivel de
# efectos Ahorro o sin Quickshell): quien la llamó avisa entonces con una notificación, como siempre.
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
P="$CFG/quickshell/alejo"
tipo="${1:-}"; shift || true
case "$tipo" in
  volumen|brillo) datos="$(jq -nc --arg t "$tipo" --arg v "${1:-}" '{tipo: $t, valor: $v}')" ;;
  musica) datos="$(jq -nc --arg e "${1:-}" --arg ti "${2:-}" --arg a "${3:-}" --arg i "${4:-}" '{tipo: "musica", estado: $e, titulo: $ti, artista: $a, imagen: $i}')" ;;
  reloj) datos="$(jq -nc --arg ti "${1:-}" --arg tx "${2:-}" '{tipo: "reloj", titulo: $ti, texto: $tx}')" ;;
  estado) datos="$(jq -nc --arg ti "${1:-}" --arg tx "${2:-}" --arg ic "${3:-}" '{tipo: "estado", titulo: $ti, texto: $tx, icono: $ic}')" ;;
  grabacion) datos="$(jq -nc --arg e "${1:-}" --arg f "${2:-}" '{tipo: "grabacion", estado: $e, archivo: $f}')" ;;
  *) echo "isla.sh volumen|brillo|musica|reloj|estado|grabacion ..." >&2; exit 2 ;;
esac
[[ "$(cat "$CFG/alejodots/effects" 2>/dev/null)" != ahorro ]] || exit 1
command -v qs >/dev/null || exit 1
[[ -n "$datos" ]] || exit 1
mon="$(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.focused).name' 2>/dev/null)"
if pgrep -f "^qs -p $P\$" >/dev/null; then
  # Si justo se estaba cerrando, no contesta: entonces se abre de nuevo abajo
  qs -p "$P" ipc call alejo isla "$datos" "$mon" >/dev/null 2>&1 && exit 0
  sleep 0.3
fi
ALEJO_ABRIR=isla ALEJO_MON="$mon" ALEJO_ISLA="$datos" setsid -f qs -p "$P" >/dev/null 2>&1
