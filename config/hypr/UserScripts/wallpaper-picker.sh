#!/usr/bin/env bash
# Selector de fondos (SUPER+W), fondo al azar (wallpaper-picker.sh random)
# y aplicar uno ya elegido (wallpaper-picker.sh pon RUTA, lo usa el selector de Quickshell;
# con --todas al final, en todas las pantallas: lo usa mundos-hora.py).
# Cambia el fondo del monitor con foco y saca de ahí los colores del escritorio.
set -uo pipefail
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"; US="$CFG/hypr/UserScripts"
DIRF="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/wallpapers"
if [[ "${1:-}" == pon ]]; then
  [[ -f "${2:-}" ]] || { notify-send "$(t Fondos Wallpapers)" "$(t "No existe: ${2:-}" "Not found: ${2:-}")"; exit 1; }
  filas=($'\t'"$2"); i=0
elif [[ -z "${1:-}" ]] && command -v qs >/dev/null && [[ -f "$CFG/quickshell/alejo/shell.qml" ]]; then
  exec "$US/alejo-shell.sh" fondos                     # el selector nuevo; rofi queda de respaldo
else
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
fi
img="${filas[$i]#*$'\t'}"
mon="$(hyprctl monitors -j | jq -r '.[]|select(.focused).name')"
[[ -n "$mon" ]] || exit 1
otras=(); if [[ "${1:-}" == pon && "${3:-}" == --todas ]]; then mapfile -t otras < <(hyprctl monitors -j | jq -r '.[]|select(.focused|not).name'); fi

awww query >/dev/null 2>&1 || { setsid -f awww-daemon >/dev/null 2>&1; sleep 1; }
# La transición sigue el nivel de efectos (remanso efectos): en Niebla, el fondo viejo se disuelve
# despacio en el nuevo. Si el PC está caliente o en modo de trabajo pesado, siempre es el
# fundido corto, que casi no usa la gráfica.
nivel="$(cat "$CFG/alejodots/effects" 2>/dev/null)"
RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"
if [[ -e "$RUN/heavy-work-mode" ]] || jq -e '(.quitados // []) | length > 0' "$RUN/alejodots-heat.json" >/dev/null 2>&1; then nivel=ahorro; fi
case "$nivel" in
  ahorro)   paso=(--transition-type fade --transition-duration 0.4 --transition-fps 20) ;;
  completo) paso=(--transition-type fade --transition-duration 2 --transition-fps 60 --transition-bezier ".4,0,.2,1") ;;
  *)        paso=(--transition-type fade --transition-duration 1.5 --transition-fps 30 --transition-bezier ".4,0,.2,1") ;;
esac
# En una pantalla girada, la versión vertical del fondo (si la tiene): se ve entera y más clara.
# Si esa versión está dañada, el fondo tal cual.
poner() { awww img -o "$1" --resize crop "${paso[@]}" "$ver"; }
pantalla() {   # pantalla MONITOR: le pone el fondo y lo deja anotado (WallpaperDaemon.sh lee el enlace al iniciar sesión)
  ver="$("$US/fondo-pantalla.sh" "$img" "$1" 2>/dev/null)"; [[ -f "$ver" ]] || ver="$img"
  poner "$1" || { [[ "$ver" != "$img" ]] && ver="$img" && poner "$1"; } || return 1
  ln -sfn "$img" "$CFG/rofi/.current_wallpaper_$1"
  cp -f "$ver" "$CFG/hypr/wallpaper_effects/.wallpaper_current_$1"
  cp -f "$ver" "$CFG/hypr/wallpaper_effects/.wallpaper_base_$1"
}
pantalla "$mon" || { notify-send "$(t Fondos Wallpapers)" "$(t "No se pudo aplicar" "Could not apply it")"; exit 1; }
listas=(); for m in "${otras[@]}"; do pantalla "$m" && listas+=("$m"); done
ln -sfn "$img" "$CFG/rofi/.current_wallpaper"
cp -f "$img" "$CFG/hypr/wallpaper_effects/.wallpaper_current"
"$US/wallpaper-theme.py" "$img" --monitor="$mon" >/dev/null || notify-send "$(t Fondos Wallpapers)" "$(t "El fondo cambió, pero no los colores" "The wallpaper changed, but not the colors")"
for m in "${listas[@]}"; do nice -n 19 "$US/wallpaper-theme.py" --lock-photo "$img" "$m" >/dev/null; done   # su foto de bloqueo
# Si agregaste fondos nuevos, deja listas sus miniaturas
setsid -f nice -n 19 "$US/thumbnails.py" "$DIRF" --create >/dev/null 2>&1
