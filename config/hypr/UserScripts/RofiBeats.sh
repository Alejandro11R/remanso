#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# RofiBeats - unified, dynamic UI (add, remove, manage, play)

. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
mDIR="$HOME/Music/"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/icons"
rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-rofi-Beats.rasi"
rofi_theme_menu="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-rofi-Beats-menu.rasi"
music_list="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/online_music.list"

mkdir -p "$(dirname "$music_list")"
[[ -f "$music_list" ]] || touch "$music_list"

# Las opciones en el idioma de Remanso: los case de abajo comparan contra estas variables
OP_ONLINE="$(t "Emisoras en línea" "Online stations")"
OP_LOCAL="$(t "Música de tu carpeta" "Music from your folder")"
OP_SHUFFLE="$(t "Tu carpeta, al azar" "Your folder, shuffled")"
OP_STOP="$(t "Detener la música" "Stop the music")"
OP_MANAGE="$(t "Ordenar tu lista" "Edit your list")"
OP_ADD="$(t "Agregar" "Add")"
OP_REMOVE="$(t "Quitar" "Remove")"
OP_VIEW="$(t "Ver la lista" "See the list")"
# entry { placeholder: "…"; } para -theme-str
TITULO="$(t "música" "music")"
pide() { printf 'entry { placeholder: "%s"; }' "$1"; }

# Send notification
notification() {
  notify-send -u normal -i "$iDIR/music.png" "$@"
}

# Check if mpv is currently playing
music_playing() { pgrep -x "mpv" >/dev/null; }

# Stop all mpv processes except mpvpaper
stop_music() {
  mpv_pids=$(pgrep -x mpv)
  if [ -n "$mpv_pids" ]; then
    mpvpaper_pid=$(ps aux | grep -- 'unique-wallpaper-process' | grep -v 'grep' | awk '{print $2}')
    for pid in $mpv_pids; do
      if ! echo "$mpvpaper_pid" | grep -q "$pid"; then
        kill -9 $pid || true
      fi
    done
    notification "$(t "Música detenida" "Music stopped")"
  fi
}

# Populate local music file list
populate_local_music() {
  local_music=()
  filenames=()
  while IFS= read -r file; do
    local_music+=("$file")
    filenames+=("$(basename "$file")")
  done < <(find -L "$mDIR" -type f \( -iname "*.mp3" -o -iname "*.flac" -o -iname "*.wav" -o -iname "*.ogg" -o -iname "*.mp4" \))
}

# Play selected local music file
play_local_music() {
  populate_local_music
  choice=$(printf "%s\n" "${filenames[@]}" | rofi -i -dmenu -p "$TITULO" -config "$rofi_theme" \
    -theme-str "$(pide "$(t "Elige una canción…" "Choose a song…")")")
  [[ -z "$choice" ]] && exit 1
  for ((i = 0; i < "${#filenames[@]}"; ++i)); do
    if [ "${filenames[$i]}" = "$choice" ]; then
      music_playing && stop_music
      notification "$(t "Sonando" "Now playing")" "$choice"
      mpv --no-video --playlist-start="$i" --loop-playlist "${local_music[@]}"
      break
    fi
  done
}

# Shuffle and play all local music
shuffle_local_music() {
  music_playing && stop_music
  notification "$(t "Tu carpeta, al azar" "Your folder, shuffled")"
  mpv --no-video --shuffle --loop-playlist "$mDIR"
}

# Play selected online music
play_online_music() {
  if [ ! -s "$music_list" ]; then
    # shellcheck disable=SC1111  # las comillas “ ” del aviso en inglés son a propósito
    notify-send -u low -i "$iDIR/music.png" "$(t "Aún no hay emisoras" "No stations yet")" "$(t "Agrégalas en «$OP_MANAGE»" "Add some in “$OP_MANAGE”")"
    exit 0
  fi
  choice=$(awk -F'|' '{print $1}' "$music_list" | sort | rofi -i -dmenu -p "$TITULO" -config "$rofi_theme" \
    -theme-str "$(pide "$(t "Elige una emisora…" "Choose a station…")")")
  [[ -z "$choice" ]] && exit 1
  link=$(awk -F'|' -v name="$choice" '$1 == name {print $2; exit}' "$music_list")
  [[ -z "$link" ]] && {
    notify-send -u low -i "$iDIR/music.png" "$(t "No encontré la dirección de" "Couldn't find the address for")" "$choice"
    exit 1
  }
  music_playing && stop_music
  notification "$(t "Sonando" "Now playing")" "$choice"
  mpv --no-video --shuffle "$link"
}

# Manage online music list (add, remove, view)
manage_music() {
  sub_choice=$(printf "%s\n" "$OP_ADD" "$OP_REMOVE" "$OP_VIEW" | rofi -dmenu -p "$TITULO" \
    -config "$rofi_theme_menu" \
    -theme-str "$(pide "$(t "¿Qué hacemos con la lista?" "What shall we do with the list?")")")

  case "$sub_choice" in
  "$OP_ADD")
    name=$(rofi -dmenu -p "$TITULO" -lines 0 -config "$rofi_theme_menu" \
      -theme-str "$(pide "$(t "Nombre de la canción o emisora…" "Song or station name…")")")
    [[ -z "$name" ]] && return
    url=$(rofi -dmenu -p "$TITULO" -lines 0 -config "$rofi_theme_menu" \
      -theme-str "$(pide "$(t "Su dirección (URL)…" "Its address (URL)…")")")
    [[ -z "$url" ]] && return
    echo "$name|$url" >>"$music_list"
    notification "$(t "Agregada" "Added")" "$name"
    ;;
  "$OP_REMOVE")
    entry=$(awk -F'|' '{print $1}' "$music_list" | rofi -dmenu -p "$TITULO" -config "$rofi_theme_menu" \
      -theme-str "$(pide "$(t "¿Cuál quitamos?" "Which one goes?")")")
    [[ -z "$entry" ]] && return
    grep -vF "$entry" "$music_list" >"$music_list.tmp" && mv "$music_list.tmp" "$music_list"
    notification "$(t "Quitada" "Removed")" "$entry"
    ;;
  "$OP_VIEW")
    # Show only titles, not URLs
    awk -F'|' '{print $1}' "$music_list" | rofi -dmenu -p "$TITULO" -config "$rofi_theme_menu" \
      -theme-str "$(pide "$(t "Tu lista" "Your list")")" >/dev/null
    ;;
  esac
}

# Main menu
user_choice=$(printf "%s\n" \
  "$OP_ONLINE" \
  "$OP_LOCAL" \
  "$OP_SHUFFLE" \
  "$OP_STOP" \
  "$OP_MANAGE" |
  rofi -dmenu -p "$TITULO" -config "$rofi_theme_menu" \
    -theme-str "$(pide "$(t "¿Qué suena?" "What's playing?")")")

case "$user_choice" in
"$OP_ONLINE") play_online_music ;;
"$OP_LOCAL") play_local_music ;;
"$OP_SHUFFLE") shuffle_local_music ;;
"$OP_STOP") music_playing && stop_music ;;
"$OP_MANAGE") manage_music ;;
esac
