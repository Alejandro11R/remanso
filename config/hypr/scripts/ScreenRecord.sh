#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Remanso (2026) - Fast Screen Recorder
#  Project: https://github.com/Alejandro11R/remanso
# ==================================================

SAVE_DIR="$HOME/Videos/Recordings"
mkdir -p "$SAVE_DIR"

PID_FILE="/tmp/wf_recorder.pid"
CURRENT_FILE="/tmp/wf_recorder_current_file"
isla_grabacion() { "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/isla.sh" grabacion "$@" </dev/null >/dev/null 2>&1; }

# Check if already recording
if pgrep -x wf-recorder >/dev/null 2>&1; then
  # Stop recording
  pkill -SIGINT -x wf-recorder 2>/dev/null || true
  sleep 0.8

  recorded_file="$(cat "$CURRENT_FILE" 2>/dev/null || echo "")"
  rm -f "$PID_FILE" "$CURRENT_FILE"

  if [[ -f "$recorded_file" ]]; then
    printf '%s' "$recorded_file" | wl-copy
    isla_grabacion fin "$(basename "$recorded_file")" ||
      notify-send -u normal -a "Screen Recorder" -i "video-x-generic" \
        "$(t "Grabación finalizada" "Recording finished")" \
        "$(t "Guardado" "Saved"): $(basename "$recorded_file")\n$(t "(Ruta copiada al portapapeles)" "(Path copied to the clipboard)")"
  else
    notify-send -u low -a "Screen Recorder" -i "video-x-generic" \
      "$(t "Grabación detenida" "Recording stopped")" "$(t "Proceso finalizado." "Done.")"
  fi
  exit 0
fi

# Not recording -> Select region with slurp
geometry=$(slurp -b "#11111b88" -c "#cba6f7" -w 2 2>/dev/null || true)

if [[ -z "$geometry" ]]; then
  # User cancelled selection
  exit 0
fi

output_file="$SAVE_DIR/rec_$(date +%Y-%m-%d_%H-%M-%S).mp4"
echo "$output_file" > "$CURRENT_FILE"

isla_grabacion inicio ||
  notify-send -u low -a "Screen Recorder" -i "media-record" \
    "$(t "Grabando selección" "Recording selection")" "$(t "Presiona SUPER+ALT+R para terminar y guardar." "Press SUPER+ALT+R to stop and save.")"

wf-recorder -g "$geometry" -f "$output_file" -c libx264 -p preset=ultrafast -p crf=26 -p tune=zerolatency -x yuv420p >/dev/null 2>&1 &
echo "$!" > "$PID_FILE"
