#!/usr/bin/env bash
# Modo juego: sin efectos, sin espacios entre ventanas y sin el programa del fondo. Otra vez, y todo vuelve.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
. "$(dirname "${BASH_SOURCE[0]}")/WallpaperCmd.sh"
titulo="$(t "Modo juego" "Game mode")"

# Está puesto si las ventanas no tienen esquinas redondas (heat-monitor.py lo reconoce igual)
if [[ "$(hyprctl getoption decoration:rounding -j | jq -r .int)" != 0 ]]; then
  hyprctl eval "hl.config({
    animations = { enabled = false },
    decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false }, wobble = { enabled = false } },
    general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
  })" >/dev/null
  hyprctl eval "hl.window_rule({ name = 'modo-juego', match = { class = '.*' }, opacity = 1.0 })" >/dev/null
  "$WWW_CMD" kill >/dev/null 2>&1
  avisa juego input-gaming "$titulo" "$(t "Encendido" "On")"
else
  # Recarga la configuración con tu nivel de efectos; lo que el calor o la batería tengan apagado sigue apagado
  "$HOME/.local/bin/remanso" efectos reaplicar >/dev/null 2>&1 || hyprctl reload >/dev/null
  "$(dirname "${BASH_SOURCE[0]}")/WallpaperDaemon.sh"
  avisa juego input-gaming "$titulo" "$(t "Apagado" "Off")"
fi
