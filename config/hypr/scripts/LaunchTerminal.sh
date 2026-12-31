#!/usr/bin/env bash
# Abre tu terminal; si no está o no arranca, la primera que funcione.
#   LaunchTerminal.sh ["TERMINAL"] ["ORDEN"]     LaunchTerminal.sh "kitty" "yazi"
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/abre.sh"
tuya="${1:-${TERMINAL:-kitty}}"
for x in "$tuya" kitty ghostty foot alacritty wezterm konsole gnome-terminal; do
  con=(); [[ -z "${2:-}" ]] || case "${x%% *}" in       # cada una pide la orden a su manera
    gnome-terminal) con=(-- sh -c "$2") ;;
    wezterm) con=(start -- sh -c "$2") ;;
    *) con=(-e sh -c "$2") ;;
  esac
  if abre "$x" "${con[@]}"; then
    [[ "$x" == "$tuya" ]] || avisa abrir utilities-terminal "$(t "No se pudo abrir $tuya" "Could not open $tuya")" "$(t "Se abrió $x." "Opened $x instead.")"
    exit 0
  fi
done
avisa abrir dialog-error "$(t "No hay una terminal que abrir" "There is no terminal to open")" "$(t "Instala kitty." "Install kitty.")"
exit 1
