#!/usr/bin/env bash
# Bloquea la pantalla (lo hace UserScripts/bloquear.sh, por medio de hypridle) y de paso pone al día el clima.
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/weather-panel.py" >/dev/null 2>&1 &
loginctl lock-session
