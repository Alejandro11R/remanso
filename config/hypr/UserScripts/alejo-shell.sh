#!/usr/bin/env bash
# Abre o cierra una pieza de la interfaz de Remanso (Quickshell):
#   alejo-shell.sh fondos|pestana|progreso|escritorio|personalizar|lanzador|ventanas|sesion|cuentagotas|notas [alternar|abrir|cerrar]
# Las piezas viven en un solo proceso (quickshell/alejo), menos el lanzador. Si ya corre, se le avisa;
# si no, se inicia. El proceso termina solo cuando no queda ninguna pieza abierta.
set -uo pipefail
pieza="${1:?pieza: fondos | pestana | progreso | escritorio | personalizar | lanzador | ventanas | sesion | cuentagotas | notas}"
accion="${2:-alternar}"
[[ "$accion" == alternar || "$accion" == abrir || "$accion" == cerrar ]] || { echo "acción: alternar | abrir | cerrar" >&2; exit 2; }
P="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/alejo"
[[ "$pieza" != lanzador && "$pieza" != ventanas ]] || P="$P/agua.qml"   # el lanzador va aparte, con los menús: abre antes
mon="$(hyprctl monitors -j 2>/dev/null | jq -r '.[]|select(.focused).name')"
if [[ "$pieza" == cuentagotas && "$accion" != cerrar ]] && command -v grim >/dev/null 2>&1; then
  RUN="${XDG_RUNTIME_DIR:-/tmp}"
  if [[ -n "$mon" ]]; then
    grim -o "$mon" -t png "$RUN/remanso-cuentagotas.png" >/dev/null 2>&1 || true
  else
    grim -t png "$RUN/remanso-cuentagotas.png" >/dev/null 2>&1 || true
  fi
fi
if pgrep -f "^qs -p $P\$" >/dev/null; then
  exec qs -p "$P" ipc call alejo "$accion" "$pieza" "$mon" >/dev/null
fi
[[ "$accion" != cerrar ]] || exit 0
export ALEJO_ABRIR="$pieza" ALEJO_MON="$mon"
ALEJO_FONDOS="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/wallpapers"
export ALEJO_FONDOS
exec setsid -f qs -p "$P" >/dev/null 2>&1
