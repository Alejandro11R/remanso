#!/usr/bin/env bash
# El menú de apagado. Otra vez, y se cierra. En el nivel Ahorro usa wlogout, que no necesita Quickshell.
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh"
if [[ "$(cat "$CFG/alejodots/effects" 2>/dev/null)" != ahorro && -f "$CFG/quickshell/alejo/sesion/Sesion.qml" ]] && command -v qs >/dev/null; then
  exec "$CFG/hypr/UserScripts/alejo-shell.sh" sesion alternar
fi
pkill -u "$UID" -x wlogout && exit 0

# Seis botones casi cuadrados en el centro: tres por fila, o dos si la pantalla está de pie
read -r an al < <(hyprctl monitors -j | jq -r '.[] | select(.focused) | [.width, .height] as [$a, $b]
  | (if .transform % 2 == 1 then [$b, $a] else [$a, $b] end) as $m | [$m[] / .scale | floor] | @tsv' 2>/dev/null)
an="${an:-1366}" al="${al:-768}" col=3 fil=2
(( an >= al )) || { col=2; fil=3; }
lado=$(( an / (col + 1) < al / (fil + 1) ? an / (col + 1) : al / (fil + 1) ))
h=$(( (an - lado * col) / 2 )) v=$(( (al - lado * fil) / 2 ))
textos="$CFG/wlogout/layout"; [[ "$(t es en)" == es && -f "$textos.es" ]] && textos+=.es
exec wlogout -l "$textos" -p layer-shell -b $col -L $h -R $h -T $v -B $v
