#!/usr/bin/env bash
# Micro-sonidos sutiles opcionales de interfaz para Remanso.
# Apagado por defecto: solo suena si ~/.config/alejodots/ui-sounds contiene "si".
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
[[ "$(tr -d '[:space:]' < "$CFG/alejodots/ui-sounds" 2>/dev/null || echo no)" == si ]] || exit 0

DIR="/usr/share/sounds/freedesktop/stereo"
case "${1:-clic}" in
  abrir)   f="$DIR/message-new-instant.oga" ;;
  listo)   f="$DIR/complete.oga" ;;
  captura) f="$DIR/camera-shutter.oga" ;;
  *)       f="$DIR/audio-volume-change.oga" ;;
esac
[[ -f "$f" ]] || exit 0

if command -v paplay >/dev/null 2>&1; then
  (paplay --volume=24000 "$f" </dev/null >/dev/null 2>&1 &)
elif command -v pw-play >/dev/null 2>&1; then
  (pw-play --volume=0.30 "$f" </dev/null >/dev/null 2>&1 &)
fi
