#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# Textos de la pantalla de bloqueo: lockscreen-info.sh date | weather | battery | battery-low | music | cover | mundo | frase
# y la fecha corta de la barra (fecha-corta: "sábado 12"), en el idioma de Remanso aunque LC_ALL diga otro
# Solo cover usa internet: baja una vez la carátula de la canción si el reproductor da una dirección web.
case "${1:-}" in
  date|fecha)
    [[ "$ALEJO_LANG" == es* ]] || { LC_ALL=C date "+%A, %B %-d"; exit 0; }
    d=(domingo lunes martes miércoles jueves viernes sábado)
    m=(enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre)
    read -r w dia mes < <(date '+%w %-d %-m'); echo "${d[w]}, $dia de ${m[mes-1]}" ;;
  short-date|fecha-corta)
    read -r w dia < <(date '+%w %-d')
    if [[ "$ALEJO_LANG" == es* ]]; then d=(domingo lunes martes miércoles jueves viernes sábado)
    else d=(Sunday Monday Tuesday Wednesday Thursday Friday Saturday); fi
    echo "${d[w]} $dia" ;;
  weather|clima)   # lo último que guardó el panel, si tiene menos de 3 horas; sin nombre de ciudad
    jq -r --argjson ahora "$(date +%s)" 'select(.t > $ahora - 10800) | "\(.icono)  \(.temp)  \(.estado)"' "$HOME/.cache/alejodots/weather.json" 2>/dev/null ;;
  battery|bateria)
    for b in ${SYSFS:-/sys}/class/power_supply/BAT*; do
      [[ -r $b/capacity ]] || continue
      [[ "$(cat "$b/status")" == Charging ]] && e=" · $(t cargando charging)" || e=""
      echo "$(t Batería Battery) $(cat "$b/capacity") %$e"; break
    done ;;
  mundo|frase)     # el mundo del fondo actual (colors.json), para el respaldo de hyprlock.conf; nada si es propio
    l=en; [[ "$ALEJO_LANG" == es* ]] && l=es; k=nombre; [[ $1 == frase ]] && k=frase
    jq -r --arg l "$l" --arg k "$k" '.mundo[$l][$k] // empty' "${XDG_CONFIG_HOME:-$HOME/.config}/alejodots/colors.json" 2>/dev/null |
      sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g' ;;
  battery-low|bateria-baja)   # solo si está baja (≤ 20 %) y no se está cargando: si no, nada
    for b in "${SYSFS:-/sys}"/class/power_supply/BAT*; do
      [[ -r $b/capacity ]] || continue
      c="$(cat "$b/capacity")"; [[ "$(cat "$b/status" 2>/dev/null)" == Charging ]] && break
      (( c <= 20 )) && echo "$(t Batería Battery) $c %"; break
    done ;;
  music|musica)    # la canción del reproductor, si suena o está en pausa; nada si no hay
    e="$(playerctl status 2>/dev/null)"
    [[ "$e" == Playing || "$e" == Paused ]] || exit 0
    ti="$(playerctl metadata title 2>/dev/null)"; ar="$(playerctl metadata artist 2>/dev/null)"
    [[ -n "$ti" ]] || exit 0
    l="$ti${ar:+ · $ar}"; (( ${#l} > 60 )) && l="${l:0:59}…"
    if [[ "$e" == Playing ]]; then echo "▶  $l"; else echo "⏸  $l"; fi ;;
  cover|caratula)  # ruta de la carátula para hyprlock; sin música, una imagen vacía (no la de antes)
    c="$HOME/.cache/alejodots"; mkdir -p "$c"
    vacia="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/bloqueo-vacia.png"   # transparente, 64 px: una de 1 px estirada se ve como un cuadro azul
    [[ -s "$vacia" ]] || { vacia="$c/bloqueo-vacia.png"; [[ -s "$vacia" ]] || base64 -d > "$vacia" <<<'iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAAJ0lEQVR42u3BAQ0AAADCoPdPbQ43oAAAAAAAAAAAAAAAAAAAAIB3A0BAAAGveg7oAAAAAElFTkSuQmCC'; }
    e="$(playerctl status 2>/dev/null)"; u=""
    [[ "$e" == Playing || "$e" == Paused ]] && u="$(playerctl metadata mpris:artUrl 2>/dev/null)"
    case "$u" in
      file://*) f="${u#file://}"; f="$(printf '%b' "${f//%/\\x}")"; [[ -f "$f" ]] && { echo "$f"; exit 0; } ;;
      http://*|https://*)
        f="$c/bloqueo-$(printf '%s' "$u" | md5sum | cut -c1-16).png"
        if [[ ! -s "$f" ]] && curl -fsL --max-time 3 "$u" -o "$f.tmp" 2>/dev/null; then
          if command -v magick >/dev/null; then magick "$f.tmp" -resize 160x160^ -gravity center -extent 160x160 "$f" 2>/dev/null || mv "$f.tmp" "$f"; else mv "$f.tmp" "$f"; fi
          rm -f "$f.tmp"
        fi
        [[ -s "$f" ]] && { echo "$f"; exit 0; } ;;
    esac
    echo "$vacia" ;;
esac
exit 0
