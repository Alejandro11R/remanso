#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Screen Text Grabber (OCR)
#  Capture any screen region and copy text to clipboard
# ==================================================

set -euo pipefail

TEMP_IMG="/tmp/ocr_capture_$$.png"
trap 'rm -f "$TEMP_IMG"' EXIT

# 1. Check dependencies
if ! command -v tesseract >/dev/null 2>&1; then
  notify-send -u normal -a "Screen OCR" -i "dialog-warning" \
    "$(t "Tesseract OCR no instalado" "Tesseract OCR is not installed")" \
    "$(t "Para activar el copiado de texto desde pantalla, corre:\nsudo pacman -S tesseract tesseract-data-eng tesseract-data-spa" "To copy text from the screen, run:\nsudo pacman -S tesseract tesseract-data-eng tesseract-data-spa")"
  echo "sudo pacman -S tesseract tesseract-data-eng tesseract-data-spa" | wl-copy
  exit 1
fi

# 2. Select region
GEOM=$(slurp 2>/dev/null || true)
if [[ -z "$GEOM" ]]; then
  exit 0
fi

# 3. Capture image
grim -g "$GEOM" "$TEMP_IMG"

# 4. Extract text using English + Spanish OCR
# Available languages check
LANG_OPTS="eng"
if tesseract --list-langs 2>/dev/null | grep -q "spa"; then
  LANG_OPTS="eng+spa"
fi

TEXT=$(tesseract "$TEMP_IMG" stdout -l "$LANG_OPTS" --psm 6 2>/dev/null || tesseract "$TEMP_IMG" stdout -l "$LANG_OPTS" 2>/dev/null || true)
TEXT_CLEAN=$(echo "$TEXT" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')

if [[ -n "$TEXT_CLEAN" ]]; then
  echo -n "$TEXT_CLEAN" | wl-copy
  PREVIEW=$(echo "$TEXT_CLEAN" | head -n 3)
  notify-send -a "Screen OCR" -i "edit-copy" \
    "$(t "📋 Texto copiado al portapapeles" "📋 Text copied to the clipboard")" \
    "$PREVIEW"
else
  notify-send -u low -a "Screen OCR" -i "dialog-information" \
    "$(t "Sin texto detectado" "No text found")" \
    "$(t "No se pudo reconocer texto en la región seleccionada." "No text was recognized in the selected area.")"
fi
