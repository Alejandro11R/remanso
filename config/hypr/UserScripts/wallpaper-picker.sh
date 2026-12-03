#!/usr/bin/env bash
# Selector de fondos (SUPER+W) y fondo al azar (wallpaper-picker.sh random).
# Cambia el fondo del monitor con foco y saca de ahí los colores del escritorio.
set -uo pipefail
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"; US="$CFG/hypr/UserScripts"
DIRF="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/wallpapers"
if pidof rofi >/dev/null; then pkill -x rofi; exit 0; fi

mapfile -t filas < <("$US/thumbnails.py" "$DIRF")
(( ${#filas[@]} )) || { notify-send "$(t Fondos Wallpapers)" "$(t "No hay imágenes en $DIRF" "No images in $DIRF")"; exit 1; }

if [[ "${1:-}" == random || "${1:-}" == azar ]]; then
  # solo imágenes con miniatura: así no sale un archivo dañado
  buenas=(); for f in "${filas[@]}"; do [[ "$f" == */alejodots/thumbs-wide/* ]] && buenas+=("$f"); done
  (( ${#buenas[@]} )) && filas=("${buenas[@]}")
  i=$(( RANDOM % ${#filas[@]} ))
else
  # Columnas según el ancho real de la pantalla con foco (cuenta rotación y escala)
  ancho=$(hyprctl monitors -j | jq -r '.[]|select(.focused)|(if .transform%2==1 then .height else .width end)/.scale|floor')
  [[ "$ancho" =~ ^[0-9]+$ ]] || ancho=1366
  ventana=$(( ancho * 9 / 10 )); (( ventana > 1500 )) && ventana=1500
  col=$(( (ventana - 36) / 270 )); (( col < 2 )) && col=2
  celda=$(( (ventana - 36 - (col - 1) * 12) / col )); n=${#filas[@]}
  if (( n < col )); then col=$n                                                 # pocos fondos: sin huecos
  elif (( n <= col * 3 )); then for (( c = col; c > 1; c-- )); do (( n % c == 0 && n / c <= 3 )) && { col=$c; break; }; done; fi
  ventana=$(( celda * col + (col - 1) * 12 + 36 ))
  fil=$(( (${#filas[@]} + col - 1) / col )); (( fil > 3 )) && fil=3
  # rofi carga cada imagen del alto del cuadro: se le da alto de sobra (para que salga nítida) y se descuenta por fuera
  aw=$(( celda - 8 )); ah=$(( aw * 9 / 16 )); sobra=$(( aw - ah ))
  forma="window { width: ${ventana}px; } inputbar { margin: 0px $(( ventana / 5 ))px; } listview { columns: $col; lines: $fil; } element { padding: 4px 4px $(( 4 - sobra ))px 4px; } element-icon { size: ${ah}px; padding: 0px 0px ${sobra}px 0px; }"
  # -format i devuelve la posición: sirve con nombres repetidos o con espacios
  i=$(for f in "${filas[@]}"; do n="${f##*/}"; printf '%s\0icon\x1f%s\n' "${n%.*}" "${f%%$'\t'*}"; done |
      rofi -dmenu -i -p "" -format i -config "$CFG/rofi/config-wallpapers.rasi" -theme-str "$forma" -theme-str "entry { placeholder: \"$(t "Buscar fondo…" "Search wallpapers…")\"; }") || exit 0
  [[ "$i" =~ ^[0-9]+$ ]] || exit 0
fi
img="${filas[$i]#*$'\t'}"
mon="$(hyprctl monitors -j | jq -r '.[]|select(.focused).name')"
[[ -n "$mon" ]] || exit 1

awww query >/dev/null 2>&1 || { setsid -f awww-daemon >/dev/null 2>&1; sleep 1; }
# Transición corta y a 30 fps: se ve bien sin castigar la gráfica
awww img -o "$mon" --resize crop --transition-type grow --transition-pos 0.5,0.5 \
  --transition-duration 0.8 --transition-fps 30 "$img" || { notify-send "$(t Fondos Wallpapers)" "$(t "No se pudo aplicar" "Could not apply it")"; exit 1; }

# WallpaperDaemon.sh lee estos enlaces al iniciar sesión
ln -sfn "$img" "$CFG/rofi/.current_wallpaper_$mon"
ln -sfn "$img" "$CFG/rofi/.current_wallpaper"
cp -f "$img" "$CFG/hypr/wallpaper_effects/.wallpaper_current"
cp -f "$img" "$CFG/hypr/wallpaper_effects/.wallpaper_current_$mon"
cp -f "$img" "$CFG/hypr/wallpaper_effects/.wallpaper_base_$mon"
"$US/wallpaper-theme.py" "$img" --monitor="$mon" >/dev/null || notify-send "$(t Fondos Wallpapers)" "$(t "El fondo cambió, pero no los colores" "The wallpaper changed, but not the colors")"
# Si agregaste fondos nuevos, deja listas sus miniaturas
setsid -f nice -n 19 "$US/thumbnails.py" "$DIRF" --create >/dev/null 2>&1
