#!/usr/bin/env bash
# El lanzador de Remanso (SUPER + D): rofi con el tema Remanso, la frase de búsqueda y los nombres de
# los modos en el idioma de Remanso. Como antes, cierra cualquier menú de rofi abierto y abre el lanzador.
# Con "ventanas" (SUPER + CTRL + S) abre el selector de ventanas, con su frase en el mismo idioma.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"

pkill rofi || true
"$HOME/.config/hypr/scripts/RofiFocusedWallpaperLink.sh" >/dev/null 2>&1 || true

if [[ "${1:-}" == ventanas ]]; then
  exec rofi -show window -modi window -display-window "$(t ventanas windows)" -theme-str "entry { placeholder: \"$(t 'Buscar una ventana…' 'Search a window…')\"; }"
fi

exec rofi -show drun -modi drun,filebrowser,run,window \
  -display-drun apps \
  -display-filebrowser "$(t archivos files)" \
  -display-run terminal \
  -display-window "$(t ventanas windows)" \
  -theme-str "entry { placeholder: \"$(t '¿Qué abrimos?' 'What shall we open?')\"; }"
