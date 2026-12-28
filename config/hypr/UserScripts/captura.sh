#!/usr/bin/env bash
# Muestra la miniatura de una captura (quickshell/alejo, pieza "captura"): captura.sh ARCHIVO
#   captura.sh --quitar   la esconde antes de capturar, para que no salga en la foto (si no llega otra, se cierra sola)
# Termina con 1 si no se puede mostrar: entonces ScreenShot.sh usa el aviso de siempre.
set -uo pipefail
P="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/alejo"
corre() { pgrep -f "^qs -p $P\$" >/dev/null 2>&1; }
if [[ "${1:-}" == --quitar ]]; then
  if corre; then qs -p "$P" ipc call alejo ocultarCaptura >/dev/null 2>&1; sleep 0.15; fi
  exit 0
fi
ruta="${1:?uso: captura.sh ARCHIVO | --quitar}"
[[ -s "$ruta" && -f "$P/captura/Captura.qml" ]] && command -v qs >/dev/null 2>&1 || exit 1
mon="$(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.focused).name' 2>/dev/null)"
if corre; then
  # Si justo se estaba cerrando, no contesta: entonces se abre de nuevo abajo
  qs -p "$P" ipc call alejo captura "$ruta" "$mon" >/dev/null 2>&1 && exit 0
  sleep 0.3
fi
ALEJO_ABRIR=captura ALEJO_MON="$mon" ALEJO_CAPTURA="$ruta" setsid -f qs -p "$P" >/dev/null 2>&1
