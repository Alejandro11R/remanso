#!/usr/bin/env bash
# Música: maneja el reproductor y muestra la canción en la Isla o, sin ella, en una notificación.
#   MediaCtrl.sh --pause | --nxt | --prv | --stop | --info
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
case "${1:-}" in
  --pause) orden=play-pause ;;
  --nxt) orden=next ;;
  --prv) orden=previous ;;
  --stop) orden=stop ;;
  --info) orden="" ;;
  *) echo "MediaCtrl.sh --pause | --nxt | --prv | --stop | --info" >&2; exit 2 ;;
esac
if [[ -n "$orden" ]]; then playerctl "$orden" 2>/dev/null; sleep 0.15; fi   # el reproductor tarda un poco en decir qué suena
dato() { playerctl metadata "$1" 2>/dev/null; }
nota() { avisa musica "${3:-audio-x-generic}" "$1" "$2"; }

estado="$(playerctl status 2>/dev/null)"
[[ "$orden" != stop ]] || { nota "$(t "Música detenida" "Music stopped")" ""; exit 0; }
[[ "$estado" == Playing || "$estado" == Paused ]] || { nota "$(t "No suena nada" "Nothing is playing")" ""; exit 0; }
titulo="$(dato title)"; artista="$(dato artist)"; foto="$(dato mpris:artUrl)"
titulo="${titulo:-$(t "Sin título" Untitled)}"

# La carátula: un archivo de este equipo, o se baja una sola vez por canción
case "$foto" in
  file://*) foto="${foto#file://}"; printf -v foto '%b' "${foto//%/\\x}"; [[ -f "$foto" ]] || foto="" ;;
  http://*|https://*)
    d="${XDG_CACHE_HOME:-$HOME/.cache}/alejodots/caratulas"; mkdir -p "$d"
    f="$d/$(printf %s "$foto" | md5sum | cut -c1-32)"
    if [[ ! -s "$f" ]]; then
      find "$d" -type f -mtime +7 -delete
      if curl -sfL --max-time 1.5 "$foto" -o "$f.$$" 2>/dev/null; then mv "$f.$$" "$f"; else rm -f "$f.$$"; fi
    fi
    foto="$f"; [[ -s "$f" ]] || foto="" ;;
  *) foto="" ;;
esac
isla musica "$estado" "$titulo" "$artista" "$foto" && exit 0
[[ "$estado" == Playing ]] || titulo="$(t "En pausa" Paused): $titulo"
nota "$titulo" "$artista" "$foto"
