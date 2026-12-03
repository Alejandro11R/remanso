#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  alejo dots (2026) - Cyber-Spotlight Launcher
#  Project: https://github.com/Alejandro11R/alejodots
# ==================================================

rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-spotlight.rasi"

if pidof rofi >/dev/null; then
  pkill -x rofi
  exit 0
fi

rofi -show drun -modi drun,run,filebrowser -config "$rofi_theme" -theme-str "entry { placeholder: \"$(t "Escribe para buscar o calcular…" "Type to search…")\"; }"
