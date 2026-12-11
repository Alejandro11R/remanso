#!/usr/bin/env bash
# ==================================================
#  alejo dots (2026) - Pomodoro, temporizador y cronómetro (SUPER + SHIFT + P)
#  Project: https://github.com/Alejandro11R/alejodots
# ==================================================
# Abre la pestaña lateral (Quickshell). Sin Quickshell, un menú de rofi con lo mismo.
# El tiempo lo lleva UserScripts/reloj.sh, así que sigue corriendo aunque cierres la pestaña.
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
US="$CFG/hypr/UserScripts"
. "$US/lang.sh"
RELOJ="$US/reloj.sh"
F="${XDG_RUNTIME_DIR:-/run/user/$UID}/alejodots-reloj.json"
rofi_theme="$CFG/rofi/config-clipboard.rasi"

if command -v qs >/dev/null && [[ -f "$CFG/quickshell/alejo/shell.qml" ]]; then
  exec "$US/alejo-shell.sh" pestana
fi

menu() {   # menu PROMPT PLACEHOLDER OPCIONES
  printf "%b" "$3" | rofi -dmenu -i -p "$1" -config "$rofi_theme" -theme-str "entry { placeholder: \"$2\"; }"
}

if [[ -s "$F" ]] && command -v jq >/dev/null; then
  pausado="$(jq -r '.pausado' "$F" 2>/dev/null)"
  if [[ "$pausado" == true ]]; then pausa="$(t "▶️ Seguir" "▶️ Resume")"; else pausa="$(t "⏸️ Pausar" "⏸️ Pause")"; fi
  choice="$(menu "$(t " 🍅 Pomodoro Activo " " 🍅 Pomodoro running ")" "$(t "🍅 Pomodoro en curso…" "🍅 Pomodoro running…")" \
    "$(t "⏱️ Ver tiempo restante" "⏱️ Time left")\\n$pausa\\n$(t "🛑 Detener" "🛑 Stop")")"
  case "$choice" in
    ⏱*)
      s="$(jq -r --argjson a "$(date +%s)" 'if .tipo == "cronometro" then .acumulado + (if .pausado then 0 else $a - .inicio end)
            elif .pausado then .restante else ([.fin - $a, 0] | max) end' "$F")"
      etiqueta="$(jq -r '.etiqueta' "$F")"
      notify-send -e -u low -a Pomodoro -i alarm-clock -h string:x-canonical-private-synchronous:alejo-reloj \
        "⏱️ $etiqueta" "$(printf '%d:%02d' $(( s / 60 )) $(( s % 60 )))" ;;
    ▶*|⏸*) "$RELOJ" alternar ;;
    🛑*)   "$RELOJ" detener ;;
  esac
else
  choice="$(menu "$(t " 🍅 Iniciar Pomodoro " " 🍅 Start Pomodoro ")" "$(t "🍅 Elige cuánto tiempo…" "🍅 Pick how long…")" \
    "$(t "🍅 Sprint de estudio (25 min)\\n⚡ Sprint corto (15 min)\\n☕ Descanso corto (5 min)\\n🌴 Descanso largo (15 min)\\n⏱️ Cronómetro" \
         "🍅 Study sprint (25 min)\\n⚡ Short sprint (15 min)\\n☕ Short break (5 min)\\n🌴 Long break (15 min)\\n⏱️ Stopwatch")")"
  case "$choice" in
    🍅*) "$RELOJ" empezar pomodoro 25 "$(t "Sprint de estudio" "Study sprint")" ;;
    ⚡*) "$RELOJ" empezar pomodoro 15 "$(t "Sprint corto" "Short sprint")" ;;
    ☕*) "$RELOJ" empezar pomodoro 5 "$(t "Descanso corto" "Short break")" ;;
    🌴*) "$RELOJ" empezar pomodoro 15 "$(t "Descanso largo" "Long break")" ;;
    ⏱*)  "$RELOJ" cronometro ;;
  esac
fi
