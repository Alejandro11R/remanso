#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  alejo dots (2026) - Pomodoro & Focus Timer
#  Project: https://github.com/Alejandro11R/alejodots
# ==================================================

STATE_FILE="/tmp/pomodoro_timer.state"
PID_FILE="/tmp/pomodoro_timer.pid"
SOUND_FILE="/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-clipboard.rasi"

is_running() {
  if [[ -f "$PID_FILE" ]] && kill -0 "$(cat "$PID_FILE" 2>/dev/null)" 2>/dev/null; then
    return 0
  fi
  return 1
}

stop_timer() {
  if is_running; then
    kill "$(cat "$PID_FILE")" 2>/dev/null || true
  fi
  rm -f "$STATE_FILE" "$PID_FILE"
  notify-send -e -u low -a "Pomodoro Focus" -i "alarm-clock" \
    -h string:x-canonical-private-synchronous:pomodoro_notif \
    "$(t "🛑 Pomodoro Cancelado" "🛑 Pomodoro cancelled")" "$(t "Temporizador detenido." "Timer stopped.")"
}

start_timer() {
  local minutes="$1"
  local label="$2"
  local total_seconds=$(( minutes * 60 ))
  local end_epoch=$(( $(date +%s) + total_seconds ))

  # Kill previous timer if any
  if is_running; then
    kill "$(cat "$PID_FILE")" 2>/dev/null || true
  fi

  echo "$end_epoch|$minutes|$label" > "$STATE_FILE"

  notify-send -e -u low -a "Pomodoro Focus" -i "alarm-clock" \
    -h string:x-canonical-private-synchronous:pomodoro_notif \
    "$(t "🍅 $label Iniciado" "🍅 $label started")" "$(t "$minutes minutos de concentración. ¡A darle con toda!" "$minutes minutes. You've got this!")"

  (
    echo "$BASHPID" > "$PID_FILE"

    while true; do
      local now=$(date +%s)
      local remaining=$(( end_epoch - now ))

      if (( remaining <= 0 )); then
        break
      fi

      # Halfway notification for long sessions
      if (( minutes >= 25 && remaining == 300 )); then
        notify-send -e -u normal -a "Pomodoro Focus" -i "alarm-clock" \
          -h string:x-canonical-private-synchronous:pomodoro_notif \
          "$(t "⏳ Faltan 5 minutos" "⏳ 5 minutes left")" "$(t "Ve cerrando las tareas del bloque actual." "Start wrapping up.")"
      fi

      sleep 5
    done

    # Finish celebration
    if [[ -f "$SOUND_FILE" ]]; then
      paplay "$SOUND_FILE" 2>/dev/null &
    fi

    notify-send -e -u critical -a "Pomodoro Focus" -i "alarm-clock" \
      -h string:x-canonical-private-synchronous:pomodoro_notif \
      "$(t "🎉 ¡$label Completado!" "🎉 $label finished!")" "$(t "Excelente trabajo. Tómate un merecido descanso." "Great work. Take a break.")"

    rm -f "$STATE_FILE" "$PID_FILE"
  ) &
}

show_status() {
  if ! is_running; then
    notify-send -e -u low -a "Pomodoro Focus" -i "alarm-clock" \
      -h string:x-canonical-private-synchronous:pomodoro_notif \
      "$(t "⏱️ Sin temporizador activo" "⏱️ No timer running")" "$(t "Presiona SUPER+ALT+C para iniciar uno." "Press SUPER+ALT+C to start one.")"
    return
  fi

  local info=$(cat "$STATE_FILE" 2>/dev/null || echo "")
  local end_epoch=$(echo "$info" | cut -d'|' -f1)
  local label=$(echo "$info" | cut -d'|' -f3)
  local now=$(date +%s)
  local rem=$(( end_epoch - now ))

  if (( rem <= 0 )); then
    notify-send -e -u low -a "Pomodoro Focus" -i "alarm-clock" "⏱️ $label" "$(t "A punto de terminar..." "About to finish...")"
    return
  fi

  local rem_min=$(( rem / 60 ))
  local rem_sec=$(( rem % 60 ))
  notify-send -e -u low -a "Pomodoro Focus" -i "alarm-clock" \
    -h string:x-canonical-private-synchronous:pomodoro_notif \
    "$(t "⏱️ $label en curso" "⏱️ $label running")" "$(t "Tiempo restante: ${rem_min}m ${rem_sec}s" "Time left: ${rem_min}m ${rem_sec}s")"
}

# Interactive Rofi menu
if is_running; then
  choice=$(printf "%b" "$(t "⏱️ Ver tiempo restante\\n🛑 Detener temporizador\\n🔄 Reiniciar Sprint (25 min)" "⏱️ Time left\\n🛑 Stop timer\\n🔄 Restart sprint (25 min)")" | \
    rofi -dmenu -i -p "$(t " 🍅 Pomodoro Activo " " 🍅 Pomodoro running ")" -config "$rofi_theme" \
      -theme-str "entry { placeholder: \"$(t "🍅 Pomodoro en curso…" "🍅 Pomodoro running…")\"; }")

  case "$choice" in
    ⏱*)
      show_status
      ;;
    🛑*)
      stop_timer
      ;;
    🔄*)
      start_timer 25 "$(t "Sprint de Estudio" "Study sprint")"
      ;;
  esac
else
  choice=$(printf "%b" "$(t "🍅 Sprint de Estudio (25 min)\\n⚡ Sprint Corto (15 min)\\n☕ Descanso Corto (5 min)\\n🌴 Descanso Largo (15 min)" "🍅 Study sprint (25 min)\\n⚡ Short sprint (15 min)\\n☕ Short break (5 min)\\n🌴 Long break (15 min)")" | \
    rofi -dmenu -i -p "$(t " 🍅 Iniciar Pomodoro " " 🍅 Start Pomodoro ")" -config "$rofi_theme" \
      -theme-str "entry { placeholder: \"$(t "🍅 Elige cuánto tiempo…" "🍅 Pick how long…")\"; }")

  case "$choice" in
    🍅*)
      start_timer 25 "$(t "Sprint de Estudio" "Study sprint")"
      ;;
    ⚡*)
      start_timer 15 "$(t "Sprint Corto" "Short sprint")"
      ;;
    ☕*)
      start_timer 5 "$(t "Descanso Corto" "Short break")"
      ;;
    🌴*)
      start_timer 15 "$(t "Descanso Largo" "Long break")"
      ;;
  esac
fi
