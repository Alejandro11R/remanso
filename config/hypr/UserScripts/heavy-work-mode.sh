#!/usr/bin/env bash
# Modo de trabajo pesado (SUPER+F3): apaga efectos y limita a los agentes de herdr
# a 1 núcleo, para que el escritorio responda. Repetir = volver a lo normal.
set -uo pipefail
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
est="${XDG_RUNTIME_DIR:?}/heavy-work-mode"
LIMITE="${TRABAJO_LIMITE:-100%}"          # 100% = un núcleo completo
exec 9>"$est.lock"; flock -n 9 || exit 0
unidades() { systemctl --user list-units 'herdr-server*.service' --state=running --plain --no-legend | awk '{print $1}'; }
efectos() { hyprctl eval "hl.config({ animations = { enabled = $1 }, decoration = { shadow = { enabled = $1 }, blur = { enabled = $2 } } })" >/dev/null; }
gelatina() { hyprctl eval "hl.config({ decoration = { wobble = { enabled = $1 } } })" >/dev/null; }   # solo vuelve si estaba puesta

if [[ -e "$est" ]]; then
  while read -r u; do [[ -n "$u" ]] && systemctl --user set-property --runtime "$u" CPUQuota= 2>/dev/null; done < "$est"
  rm -f "$est"
  # En modo Eco el blur queda apagado, como lo deja AutoPowerProfile; en el nivel Ahorro no hay efectos
  [[ "$("$(dirname "$(readlink -f "$0")")/perfil-energia.sh" get 2>/dev/null)" == power-saver ]] && b=false || b=true
  a=true; [[ "$(cat "${XDG_CONFIG_HOME:-$HOME/.config}/alejodots/effects" 2>/dev/null)" == ahorro ]] && { a=false; b=false; }
  efectos "$a" "$b"
  [[ -e "$est.gelatina" ]] && { rm -f "$est.gelatina"; [[ "$a" == true ]] && gelatina true; }
  notify-send -u low -a "$(t "Trabajo pesado" "Heavy work")" "$(t "Modo normal" "Normal mode")" "$(t "Efectos activos y agentes sin límite" "Effects on, agents unlimited")"
else
  : > "$est"; n=0
  while read -r u; do
    [[ -n "$u" ]] && systemctl --user set-property --runtime "$u" CPUQuota="$LIMITE" && { echo "$u" >> "$est"; n=$((n+1)); }
  done < <(unidades)
  efectos false false
  if hyprctl getoption decoration:wobble:enabled -j 2>/dev/null | grep -q '"bool": *true'; then : > "$est.gelatina"; gelatina false; fi
  if (( n )); then m="$(t "Sin efectos; los agentes usan máximo 1 núcleo" "Effects off; agents limited to 1 core")"; else m="$(t "Sin efectos. No hay agentes de herdr abiertos" "Effects off. No herdr agents running")"; fi
  notify-send -u low -a "$(t "Trabajo pesado" "Heavy work")" "$(t "Modo de trabajo pesado" "Heavy work mode")" "$m"
fi
