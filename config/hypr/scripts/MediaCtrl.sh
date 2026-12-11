#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Playerctl Media HUD with real album artwork & zero lag

music_icon="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/icons/music.png"
[[ -f "$music_icon" ]] || music_icon="audio-x-generic"

# Play next track
play_next() {
  playerctl next 2>/dev/null || true
  sleep 0.15
  show_music_notification
}

# Play previous track
play_previous() {
  playerctl previous 2>/dev/null || true
  sleep 0.15
  show_music_notification
}

# Toggle play/pause
toggle_play_pause() {
  playerctl play-pause 2>/dev/null || true
  sleep 0.1
  show_music_notification
}

# Stop playback
stop_playback() {
  playerctl stop 2>/dev/null || true
  notify-send -e -u low -a "Media Player" \
    -i "$music_icon" \
    -h string:x-canonical-private-synchronous:media_hud \
    "$(t "⏹  Reproducción detenida" "⏹  Playback stopped")" "$(t "Sin audio activo" "No active audio")"
}

# Display notification with song information and album artwork
show_music_notification() {
  local status
  status=$(playerctl status 2>/dev/null || echo "NoPlayer")
  if [[ "$status" == "NoPlayer" || -z "$status" ]]; then
    notify-send -e -u low -a "Media Player" \
      -i "$music_icon" \
      -h string:x-canonical-private-synchronous:media_hud \
      "🎵 Media Player" "$(t "No hay reproductor activo" "No active player")"
    return
  fi

  local title artist album art_url cover_img
  title=$(playerctl metadata title 2>/dev/null || echo "$(t "Desconocido" "Unknown")")
  artist=$(playerctl metadata artist 2>/dev/null || echo "$(t "Desconocido" "Unknown")")
  album=$(playerctl metadata album 2>/dev/null || echo "")
  art_url=$(playerctl metadata mpris:artUrl 2>/dev/null || true)

  cover_img="$music_icon"
  if [[ -n "$art_url" ]]; then
    local cache_dir="/tmp/alejo_media"
    mkdir -p "$cache_dir"
    local local_art="$cache_dir/cover.png"

    if [[ "$art_url" =~ ^file:// ]]; then
      local raw_path="${art_url#file://}"
      if [[ -f "$raw_path" ]]; then
        cover_img="$raw_path"
      fi
    elif [[ "$art_url" =~ ^https?:// ]]; then
      if curl -s --max-time 1.2 "$art_url" -o "$cache_dir/raw_cover" 2>/dev/null; then
        if magick "$cache_dir/raw_cover" -resize 96x96^ -gravity center -extent 96x96 "$local_art" 2>/dev/null; then
          cover_img="$local_art"
        fi
      fi
    fi
  fi

  local body_text="$artist"
  [[ -n "$album" ]] && body_text="$artist — <i>$album</i>"

  # Remanso: en la Isla; sin ella (nivel Ahorro), la notificación de siempre
  local isla_img=""; [[ "$cover_img" == "$music_icon" ]] || isla_img="$cover_img"
  "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/isla.sh" musica "$status" "$title" "$artist" "$isla_img" </dev/null >/dev/null 2>&1 && return

  if [[ "$status" == "Playing" ]]; then
    notify-send -e -u low -a "Media Player" \
      -i "$cover_img" \
      -h string:x-canonical-private-synchronous:media_hud \
      "▶  $title" \
      "$body_text"
  elif [[ "$status" == "Paused" ]]; then
    notify-send -e -u low -a "Media Player" \
      -i "$cover_img" \
      -h string:x-canonical-private-synchronous:media_hud \
      "$(t "⏸  Pausado: $title" "⏸  Paused: $title")" \
      "$body_text"
  fi
}

# Handle arguments
case "$1" in
"--nxt")
  play_next
  ;;
"--prv")
  play_previous
  ;;
"--pause")
  toggle_play_pause
  ;;
"--stop")
  stop_playback
  ;;
"--info")
  show_music_notification
  ;;
*)
  echo "Usage: $0 [--nxt|--prv|--pause|--stop|--info]"
  exit 1
  ;;
esac
