#!/usr/bin/env bash
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh"
# ==================================================
#  Remanso (2026) - Cyber-Spotlight Launcher
#  Project: https://github.com/Alejandro11R/remanso
# ==================================================

# Fuera del nivel Ahorro, usa el lanzador unificado nativo en Quickshell
nivel="$(cat "$CFG/alejodots/effects" 2>/dev/null || echo equilibrado)"
if [[ "$nivel" != ahorro ]] && command -v qs >/dev/null 2>&1 && [[ -f "$CFG/quickshell/alejo/lanzador/Lanzador.qml" ]]; then
  exec "$CFG/hypr/UserScripts/alejo-shell.sh" lanzador alternar
fi

rofi_theme="$CFG/rofi/config-spotlight.rasi"

if pidof rofi >/dev/null; then
  pkill -x rofi
  exit 0
fi

rofi -show drun -modi drun,run,filebrowser -config "$rofi_theme" -theme-str "entry { placeholder: \"$(t "Escribe para buscar o calcular…" "Type to search…")\"; }"
