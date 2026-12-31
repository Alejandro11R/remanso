#!/usr/bin/env bash
# Selector de barra de Remanso:
#   barra.sh modo       -> imprime "isla" o "waybar"
#   barra.sh iniciar    -> arranca la barra correspondiente si no está en marcha (y cierra la otra)
#   barra.sh reiniciar  -> reinicia la barra correspondiente
#   barra.sh isla       -> guarda "isla" en ~/.config/alejodots/bar y la activa (salvo en Ahorro)
#   barra.sh waybar     -> guarda "waybar" en ~/.config/alejodots/bar y la activa
# Waybar sigue intacto como respaldo cuando el nivel de efectos es Ahorro o el usuario lo elige.
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh" 2>/dev/null || t() { echo "$1"; }

PREF="$CFG/alejodots/bar"
BARRA="$CFG/quickshell/barra"
EFECTOS="$(cat "$CFG/alejodots/effects" 2>/dev/null | tr -d ' \n' || echo equilibrado)"

modo() {
  if [[ "$EFECTOS" == ahorro ]]; then
    echo waybar
    return 0
  fi
  local p
  p="$(cat "$PREF" 2>/dev/null | tr -d ' \n' || true)"
  if [[ "$p" == waybar ]]; then
    echo waybar
  elif command -v qs >/dev/null 2>&1 && [[ -f "$BARRA/shell.qml" ]]; then
    echo isla
  else
    echo waybar
  fi
}

isla_activa() {
  pgrep -f "^qs -p $BARRA\$" >/dev/null 2>&1
}

WB='waybar|\.waybar-wrapped'   # el segundo nombre es el de NixOS
waybar_activa() { pgrep -x "$WB" >/dev/null; }

parar_isla() {
  pkill -f "^qs -p $BARRA\$" >/dev/null 2>&1 || true
  sleep 0.15
  if isla_activa; then
    pkill -9 -f "^qs -p $BARRA\$" >/dev/null 2>&1 || true
  fi
}

# Primero el servicio: si solo se cierra el programa, systemd lo vuelve a abrir
parar_waybar() {
  systemctl --user stop waybar.service 2>/dev/null
  waybar_activa || return 0
  pkill -x "$WB"; sleep 0.15
  ! waybar_activa || pkill -9 -x "$WB"
}

lanzar_isla() {
  parar_waybar
  parar_isla
  setsid -f qs -p "$BARRA" >/dev/null 2>&1
}

# Con su servicio si lo hay; si no arranca, directo
lanzar_waybar() {
  parar_isla
  if systemctl --user start waybar.service 2>/dev/null; then sleep 0.3; waybar_activa && return 0; fi
  local w; w="$(command -v waybar || command -v .waybar-wrapped)" || return 1
  setsid -f "$w" >/dev/null 2>&1
}

cmd="${1:-iniciar}"
case "$cmd" in
  modo)
    modo
    ;;
  iniciar)
    if [[ "$(modo)" == isla ]]; then
      parar_waybar
      isla_activa || setsid -f qs -p "$BARRA" >/dev/null 2>&1
    else
      parar_isla
      waybar_activa || lanzar_waybar
    fi
    ;;
  reiniciar)
    parar_waybar
    parar_isla
    if [[ "$(modo)" == isla ]]; then
      setsid -f qs -p "$BARRA" >/dev/null 2>&1
    else
      lanzar_waybar
    fi
    ;;
  isla|island)
    mkdir -p "$(dirname "$PREF")"
    printf 'isla\n' > "$PREF"
    if [[ "$EFECTOS" == ahorro ]]; then
      echo "$(t "Preferencia guardada: Isla Dinámica. Mientras sigas en nivel Ahorro se usa Waybar." "Preference saved: Dynamic Island. While on Saver level, Waybar is used.")"
      "$0" iniciar
    elif ! command -v qs >/dev/null 2>&1 || [[ ! -f "$BARRA/shell.qml" ]]; then
      echo "$(t "No encuentro Quickshell o quickshell/barra: se mantiene Waybar." "Quickshell or quickshell/barra is missing: keeping Waybar.")" >&2
      lanzar_waybar
      exit 1
    else
      lanzar_isla
    fi
    ;;
  waybar)
    mkdir -p "$(dirname "$PREF")"
    printf 'waybar\n' > "$PREF"
    lanzar_waybar
    ;;
  *)
    echo "barra.sh modo|iniciar|reiniciar|isla|waybar" >&2
    exit 2
    ;;
esac
