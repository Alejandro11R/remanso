#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# Textos de la pantalla de bloqueo: lockscreen-info.sh date | weather | battery   (no usa internet)
case "${1:-}" in
  date|fecha)
    [[ "$ALEJO_LANG" == es* ]] || { LC_ALL=C date "+%A, %B %-d"; exit 0; }
    d=(domingo lunes martes miércoles jueves viernes sábado)
    m=(enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre)
    read -r w dia mes < <(date '+%w %-d %-m'); echo "${d[w]}, $dia de ${m[mes-1]}" ;;
  weather|clima)   # lo último que guardó el panel, si tiene menos de 3 horas; sin nombre de ciudad
    jq -r --argjson ahora "$(date +%s)" 'select(.t > $ahora - 10800) | "\(.icono)  \(.temp)  \(.estado)"' "$HOME/.cache/alejodots/weather.json" 2>/dev/null ;;
  battery|bateria)
    for b in /sys/class/power_supply/BAT*; do
      [[ -r $b/capacity ]] || continue
      [[ "$(cat "$b/status")" == Charging ]] && e=" · $(t cargando charging)" || e=""
      echo "$(t Batería Battery) $(cat "$b/capacity") %$e"; break
    done ;;
esac
exit 0
