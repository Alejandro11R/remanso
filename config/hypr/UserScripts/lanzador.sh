#!/usr/bin/env bash
# El lanzador de Remanso (SUPER + D): la orilla (quickshell/alejo/lanzador). En el nivel Ahorro, o sin Quickshell,
# rofi con el tema Remanso, que abre al instante. Con "ventanas" (SUPER + CTRL + S) solo cambia de ventana.
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh"

pkill rofi || true

if [[ "$(cat "$CFG/alejodots/effects" 2>/dev/null)" != ahorro && -f "$CFG/quickshell/alejo/lanzador/Lanzador.qml" ]] && command -v qs >/dev/null; then
  pieza=lanzador; [[ "${1:-}" != ventanas ]] || pieza=ventanas
  exec "$CFG/hypr/UserScripts/alejo-shell.sh" "$pieza" alternar
fi

if [[ "${1:-}" == ventanas ]]; then
  exec rofi -show window -modi window -display-window "$(t ventanas windows)" -theme-str "entry { placeholder: \"$(t 'Buscar una ventana…' 'Search a window…')\"; }"
fi

exec rofi -show drun -modi drun,filebrowser,run,window \
  -display-drun apps \
  -display-filebrowser "$(t archivos files)" \
  -display-run terminal \
  -display-window "$(t ventanas windows)" \
  -theme-str "entry { placeholder: \"$(t '¿Qué abrimos?' 'What shall we open?')\"; }"
