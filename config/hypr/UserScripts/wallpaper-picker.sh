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
  buenas=(); for f in "${filas[@]}"; do [[ "$f" == */alejodots/thumbs/* ]] && buenas+=("$f"); done
  (( ${#buenas[@]} )) && filas=("${buenas[@]}")
  i=$(( RANDOM % ${#filas[@]} ))
else
  # -format i devuelve la posición: sirve con nombres repetidos o con espacios
  i=$(for f in "${filas[@]}"; do n="${f##*/}"; printf '%s\0icon\x1f%s\n' "${n%.*}" "${f%%$'\t'*}"; done |
      rofi -dmenu -i -p "" -format i -config "$CFG/rofi/config-wallpapers.rasi" -theme-str "entry { placeholder: \"$(t "Buscar fondo…" "Search wallpapers…")\"; }") || exit 0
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
