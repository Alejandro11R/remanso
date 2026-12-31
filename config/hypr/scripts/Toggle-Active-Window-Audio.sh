#!/usr/bin/env bash
# Silencia la ventana donde estás, o le devuelve el sonido. Las demás siguen sonando.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
IFS=$'\t' read -r pid clase < <(hyprctl activewindow -j | jq -r 'select(.pid) | "\(.pid)\t\(.class)"')
[[ -n "${pid:-}" ]] || exit 0

# El programa y todos los que abrió: un navegador suena desde un proceso hijo
suyos="$(ps -e -o pid=,ppid= | awk -v raiz="$pid" '
  { padre[$1] = $2 }
  END { for (p in padre) { q = p; while (q in padre && q != raiz) q = padre[q]; if (q == raiz) print p } }' | jq -cs .)"
# Lo que suena de esos procesos; si nada coincide (flatpak y otros aislados), por el nombre del programa
sonidos="$(pactl -f json list sink-inputs 2>/dev/null | jq -c --argjson suyos "$suyos" --arg clase "$clase" '
  def nombre: (. // "") | ascii_downcase;
  ($clase | nombre) as $c
  | [.[] | select((.properties["application.process.id"] // "" | tonumber? // -1) as $p | $suyos | index($p))] as $por_pid
  | if $por_pid != [] then $por_pid
    else [.[] | select($c != "" and any(.properties["application.name", "application.id", "application.process.binary"]; nombre == $c))] end')"

if [[ "$(jq length <<< "${sonidos:-[]}")" == 0 ]]; then
  avisa sonido-ventana audio-volume-low "$(t "Esta ventana no está sonando" "This window is not playing anything")" "$clase"; exit 0
fi
if jq -e 'all(.mute)' <<< "$sonidos" >/dev/null; then mudo=0; icono=audio-volume-high; titulo="$(t "Con sonido" "Unmuted")"
else mudo=1; icono=audio-volume-muted; titulo="$(t "Silenciada" "Muted")"; fi
for i in $(jq '.[].index' <<< "$sonidos"); do pactl set-sink-input-mute "$i" "$mudo"; done
avisa sonido-ventana "$icono" "$titulo" "$clase"
