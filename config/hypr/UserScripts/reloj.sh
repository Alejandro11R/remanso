#!/usr/bin/env bash
# Pomodoro, temporizador y cronómetro de Remanso. Lo usan la pestaña lateral (SUPER + SHIFT + P),
# el menú de rofi y la barra.
#   reloj.sh empezar pomodoro|temporizador MINUTOS [ETIQUETA]    (MINUTOS también acepta segundos: 90s)
#   reloj.sh cronometro | pausar | seguir | alternar | detener | barra
# El estado vive en $XDG_RUNTIME_DIR/alejodots-reloj.json y quien lo lee calcula el tiempo con la hora,
# así que no hace falta nada abierto para que el tiempo corra. Mientras corre una cuenta atrás, un
# vigilante revisa cada 5 s si ya terminó. Con el nivel de efectos Ahorro el tiempo se ve en la barra;
# con los otros, en una línea fina arriba de la pantalla (quickshell/alejo/progreso).
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh"
RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"
F="$RUN/alejodots-reloj.json"
PASO="${RELOJ_PASO:-5}"
SONIDO=/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga
estado=""

uso() {
  echo "$(t Uso Usage): reloj.sh empezar pomodoro|temporizador MINUTOS [ETIQUETA]" >&2
  echo "       reloj.sh cronometro | pausar | seguir | alternar | detener | barra" >&2
  exit 2
}
aviso() {     # en la Isla si se puede; el final (critical) también queda como notificación para no perderlo
  local ti="$2" w="${2%% *}"; [[ "$ti" != "$w" && "$w" != *[A-Za-z0-9]* ]] && ti="${ti#* }"   # la Isla ya pone su ícono: sin el emoji
  if "$CFG/hypr/UserScripts/isla.sh" reloj "$ti" "${3:-}" </dev/null >/dev/null 2>&1 && [[ "$1" != critical ]]; then return 0; fi
  notify-send -e -u "$1" -a Pomodoro -i alarm-clock -h string:x-canonical-private-synchronous:alejo-reloj "$2" "${3:-}" >/dev/null 2>&1 || true
}
ahora() { date +%s; }
nivel() { local n; n="$(cat "$CFG/alejodots/effects" 2>/dev/null)"; echo "${n:-equilibrado}"; }
leer() { estado="$(cat "$F" 2>/dev/null)" && [[ -n "$estado" ]]; }
campo() { jq -r --arg k "$1" '.[$k] | if . == null then "" else tostring end' <<<"$estado"; }
guardar() {   # escribe de una vez (nadie lee medio archivo) y le avisa a la barra
  printf '%s\n' "$1" > "$F.$$" && mv -f "$F.$$" "$F"
  pkill -RTMIN+10 -x waybar >/dev/null 2>&1 || true
}
borrar() { rm -f "$F"; pkill -RTMIN+10 -x waybar >/dev/null 2>&1 || true; linea cerrar; }
linea() {     # abrir | cerrar: la línea de progreso de Quickshell (no en Ahorro)
  [[ "$1" == cerrar || "$(nivel)" != ahorro ]] || return 0
  command -v qs >/dev/null && [[ -f "$CFG/quickshell/alejo/shell.qml" ]] || return 0
  "$CFG/hypr/UserScripts/alejo-shell.sh" progreso "$1" </dev/null >/dev/null 2>&1
}
duracion() { local s="$1"; if (( s < 60 )); then echo "$s s"; else echo "$(( (s + 59) / 60 )) min"; fi; }

vigilar() {   # termina solo si el estado cambia (pausa, otro reloj, detener)
  local id="$1"
  (
    exec </dev/null >/dev/null 2>&1
    leer || exit 0
    avisado=0; (( $(campo fin) - $(ahora) <= 300 )) && avisado=1
    while sleep "$PASO"; do
      leer || exit 0
      IFS=$'\t' read -r eid pausado fin total etiqueta < <(jq -r '[.id, .pausado, .fin, .total, .etiqueta] | @tsv' <<<"$estado")
      [[ "$eid" == "$id" && "$pausado" == false ]] || exit 0
      queda=$(( fin - $(ahora) ))
      if (( total >= 1500 && queda <= 300 && queda > 0 && !avisado )); then
        avisado=1
        aviso normal "$(t "⏳ Faltan 5 minutos" "⏳ 5 minutes left")" "$(t "Ve cerrando lo que estás haciendo." "Start wrapping up.")"
      fi
      (( queda <= 0 )) || continue
      borrar
      if [[ -f "$SONIDO" ]] && command -v paplay >/dev/null; then paplay "$SONIDO" & fi
      aviso critical "$(t "🎉 $etiqueta: terminado" "🎉 $etiqueta: done")" "$(t "Buen trabajo. Tómate un descanso." "Good work. Take a break.")"
      exit 0
    done
  ) &
  disown 2>/dev/null || true
}

empezar() {
  local tipo="${1:-}" tiempo="${2:-}" etiqueta="${3:-}" seg id
  [[ "$tipo" == pomodoro || "$tipo" == temporizador ]] || uso
  if [[ "$tiempo" =~ ^([0-9]+)s$ ]]; then seg=$(( 10#${BASH_REMATCH[1]} ))
  elif [[ "$tiempo" =~ ^[0-9]+$ ]]; then seg=$(( 10#$tiempo * 60 ))
  else uso; fi
  (( seg > 0 && seg <= 86400 )) || uso
  [[ -n "$etiqueta" ]] || { [[ "$tipo" == pomodoro ]] && etiqueta=Pomodoro || etiqueta="$(t Temporizador Timer)"; }
  id="$RANDOM$RANDOM"
  guardar "$(jq -nc --arg tipo "$tipo" --arg e "$etiqueta" --argjson total "$seg" --argjson fin "$(( $(ahora) + seg ))" --arg id "$id" \
    '{tipo: $tipo, etiqueta: $e, total: $total, fin: $fin, restante: $total, pausado: false, id: $id}')"
  vigilar "$id"
  linea abrir
  aviso low "$(t "🍅 $etiqueta: empezó" "🍅 $etiqueta: started")" "$(duracion "$seg")"
}

cronometro() {
  guardar "$(jq -nc --arg e "$(t Cronómetro Stopwatch)" --argjson a "$(ahora)" \
    '{tipo: "cronometro", etiqueta: $e, inicio: $a, acumulado: 0, pausado: false, id: ""}')"
  linea cerrar
}

pausar() {
  leer || return 0
  [[ "$(campo pausado)" == false ]] || return 0
  if [[ "$(campo tipo)" == cronometro ]]; then
    guardar "$(jq -c --argjson a "$(ahora)" '.acumulado += ($a - .inicio) | .pausado = true' <<<"$estado")"
  else
    guardar "$(jq -c --argjson a "$(ahora)" '.restante = ([.fin - $a, 0] | max) | .pausado = true | .id = ""' <<<"$estado")"
  fi
}

seguir() {
  leer || return 0
  [[ "$(campo pausado)" == true ]] || return 0
  if [[ "$(campo tipo)" == cronometro ]]; then
    guardar "$(jq -c --argjson a "$(ahora)" '.inicio = $a | .pausado = false' <<<"$estado")"
  else
    local id="$RANDOM$RANDOM"
    guardar "$(jq -c --argjson a "$(ahora)" --arg id "$id" '.fin = $a + .restante | .pausado = false | .id = $id' <<<"$estado")"
    vigilar "$id"
    linea abrir
  fi
}

detener() {
  leer || return 0
  borrar
  [[ "$(campo tipo)" == cronometro ]] || aviso low "$(t "🛑 $(campo etiqueta): detenido" "🛑 $(campo etiqueta): stopped")"
}

barra() {     # para Waybar: solo con el nivel Ahorro, que no tiene línea de progreso
  if ! leer || [[ "$(nivel)" != ahorro ]]; then echo '{"text": ""}'; return; fi
  jq -c --argjson a "$(ahora)" '
    (if .tipo == "cronometro" then .acumulado + (if .pausado then 0 else $a - .inicio end)
     else (if .pausado then .restante else ([.fin - $a, 0] | max) end) end) as $s
    | (if .tipo == "cronometro" then ($s / 60 | floor) else (($s + 59) / 60 | floor) end) as $m
    | {text: ((if .tipo == "cronometro" then "󰔛 " else "󰔟 " end) + ($m | tostring) + " min"),
       tooltip: .etiqueta, class: (if .pausado then "pausado" else "corriendo" end)}' <<<"$estado"
}

case "${1:-}" in
  empezar)    shift; empezar "$@" ;;
  cronometro) cronometro ;;
  pausar)     pausar ;;
  seguir)     seguir ;;
  alternar)   leer || exit 0; if [[ "$(campo pausado)" == true ]]; then seguir; else pausar; fi ;;
  detener)    detener ;;
  barra)      barra ;;
  *)          uso ;;
esac
