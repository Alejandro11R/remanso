#!/usr/bin/env bash
# Abre o cierra el panel. panel.sh todo | musica
set -uo pipefail
modo="${1:-todo}"; [[ "$modo" == musica ]] || modo=todo
P="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/panel"
est="${XDG_RUNTIME_DIR:-/tmp}/panel-tema"
if pid=$(pgrep -f "^qs -p $P\$"); then
  kill $pid; antes="$(cat "$est" 2>/dev/null)"
  [[ "$antes" == "$modo" ]] && exit 0
  sleep 0.2
fi
echo "$modo" > "$est"
for h in /sys/class/hwmon/hwmon*; do
  [[ "$(cat "$h/name" 2>/dev/null)" =~ ^(coretemp|k10temp)$ ]] && export PANEL_TEMP="$h/temp1_input"
done
export PANEL_MODO="$modo" PANEL_MON="$(hyprctl monitors -j | jq -r '.[]|select(.focused).name')"
exec setsid -f qs -p "$P" >/dev/null 2>&1
