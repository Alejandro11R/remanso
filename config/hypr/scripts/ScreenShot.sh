#!/usr/bin/env bash
# Capturas: guarda la imagen, la copia y deja su miniatura en la esquina (UserScripts/captura.sh).
#   ScreenShot.sh --now               todas las pantallas
#   ScreenShot.sh --in5 | --in10      lo mismo, con cuenta atrás
#   ScreenShot.sh --area              la zona que elijas
#   ScreenShot.sh --active            la ventana activa (--win hace lo mismo)
#   ScreenShot.sh --swappy            una zona que solo se copia: no se guarda
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
S="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts"
suena() { "$S/Sounds.sh" "$1" >/dev/null 2>&1 & }
falla() { suena --error; avisa captura dialog-error "$(t "No se pudo capturar" "Could not take the screenshot")" "$1"; exit 1; }

"$U/captura.sh" --quitar 2>/dev/null      # la miniatura anterior no debe salir en esta
donde=(); guardar=1; nombre=""
case "${1:-}" in
  --now) ;;
  --in5|--in10)
    for ((s = ${1#--in}; s > 0; s--)); do avisa captura camera-photo "$(t "Captura en" "Screenshot in") $s" ""; sleep 1; done
    swaync-client --hide-latest >/dev/null 2>&1; sleep 0.4 ;;   # que la cuenta no salga en la foto
  --area|--swappy|--swapp|--swap)
    z="$(slurp 2>/dev/null)"; [[ -n "$z" ]] || exit 0            # Esc: no pasa nada
    donde=(-g "$z"); [[ "$1" == --area ]] || guardar=0 ;;
  --active|--win)
    v="$(hyprctl -j activewindow 2>/dev/null)"
    z="$(jq -r 'select(.size) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' <<<"$v" 2>/dev/null)"
    [[ -n "$z" ]] || falla "$(t "No hay una ventana activa." "There is no active window.")"
    donde=(-g "$z"); nombre="_$(jq -r '.class | gsub("[^A-Za-z0-9.-]"; "")' <<<"$v")" ;;
  *) sed -n '3,7s/^# *//p' "$0" >&2; exit 2 ;;
esac

if (( guardar )); then
  d="$(xdg-user-dir PICTURES 2>/dev/null)" || d=""
  d="${d:-$HOME/Pictures}/Screenshots"; mkdir -p "$d"
  base="$d/$(date +%Y-%m-%d_%H-%M-%S)$nombre"; f="$base.png"
  for ((i = 2; ; i++)); do [[ -e "$f" ]] || break; f="${base}_$i.png"; done
else
  f="$(mktemp --suffix=.png)"
fi
if ! grim "${donde[@]}" - > "$f" || [[ ! -s "$f" ]]; then rm -f "$f"; falla "grim"; fi
wl-copy --type image/png < "$f"
suena --screenshot
"$U/captura.sh" "$f" 2>/dev/null && exit 0

# Sin miniatura: una notificación con dos botones
que="$(notify-send -a Remanso -i "$f" -t 8000 -A "abrir=$(t Abrir Open)" -A "borrar=$(t Borrar Delete)" "$(t "Captura lista" "Screenshot ready")" "${f##*/}")"
case "$que" in
  abrir) if (( guardar )); then xdg-open "$f"; else swappy -f "$f"; fi ;;
  borrar) rm -f "$f" ;;
esac
