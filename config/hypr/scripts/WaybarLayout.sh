#!/usr/bin/env bash
# Elige la disposición de Waybar (waybar/configs), o su estilo (waybar/style) con --estilos.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
if [[ "${1:-}" == --estilos ]]; then
  puesto="$CFG/waybar/style.css"; carpeta="$CFG/waybar/style"; ext=.css; tema=config-waybar-style
  nombre="$(t estilos styles)"; pregunta="$(t "Elige un estilo…" "Choose a style…")"
  nota="$(t "Algunos estilos no combinan con todas las disposiciones" "Some styles don't suit every layout")"
else
  puesto="$CFG/waybar/config"; carpeta="$CFG/waybar/configs"; ext=""; tema=config-waybar-layout
  nombre="$(t disposición layout)"; pregunta="$(t "Elige una disposición…" "Choose a layout…")"
  nota="$(t "Algunas disposiciones no combinan con todos los estilos" "Some layouts don't suit every style")"
fi

actual="$(basename "$(readlink -f "$puesto")" "$ext")"; fila=0; filas=()
while IFS= read -r f; do
  f="${f%"$ext"}"
  if [[ "$f" == "$actual" ]]; then fila=${#filas[@]}; f="$MARCA$f"; fi
  filas+=("$f")
done < <(find -L "$carpeta" -maxdepth 1 -type f -name "*$ext" ! -name '*.modules.jsonc' -printf '%f\n' | sort)   # los módulos no son una barra

elegido="$(printf '%s\n' "${filas[@]}" | menu "$tema" "$nombre" "$pregunta" -no-custom -mesg "$nota" -selected-row "$fila")" || exit 0
elegido="${elegido#"$MARCA"}"
[[ -f "$carpeta/$elegido$ext" ]] || exit 0
ln -sfn "$carpeta/$elegido$ext" "$puesto"
exec "$CFG/hypr/scripts/Refresh.sh"
