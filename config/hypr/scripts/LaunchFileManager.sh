#!/usr/bin/env bash
# Abre tu explorador de archivos; si no está o no arranca, el primero que funcione, o yazi en una terminal.
#   LaunchFileManager.sh ["EXPLORADOR"] ["TERMINAL"]
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/abre.sh"
tuyo="${1:-${FILE_MANAGER:-thunar}}"
for x in "$tuyo" thunar dolphin nautilus nemo; do
  if abre "$x"; then
    [[ "$x" == "$tuyo" ]] || avisa abrir system-file-manager "$(t "No se pudo abrir $tuyo" "Could not open $tuyo")" "$(t "Se abrió $x." "Opened $x instead.")"
    exit 0
  fi
done
command -v yazi >/dev/null && exec "${BASH_SOURCE[0]%/*}/LaunchTerminal.sh" "${2:-}" yazi
avisa abrir dialog-error "$(t "No hay un explorador de archivos" "There is no file manager")" "$(t "Instala thunar." "Install thunar.")"
exit 1
