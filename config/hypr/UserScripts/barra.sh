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

waybar_activa() {
  pgrep -x waybar >/dev/null 2>&1 || pgrep -x '\.waybar-wrapped' >/dev/null 2>&1
}

parar_isla() {
  pkill -f "^qs -p $BARRA\$" >/dev/null 2>&1 || true
  sleep 0.15
  if isla_activa; then
    pkill -9 -f "^qs -p $BARRA\$" >/dev/null 2>&1 || true
  fi
}

parar_waybar() {
  if command -v systemctl >/dev/null 2>&1; then
    if systemctl --user --quiet is-active waybar.service 2>/dev/null || systemctl --user --quiet is-enabled waybar.service 2>/dev/null; then
      systemctl --user stop waybar.service >/dev/null 2>&1 || true
    fi
  fi
  pkill -x waybar >/dev/null 2>&1 || true
  pkill -x '.waybar-wrapped' >/dev/null 2>&1 || true
  sleep 0.15
  if waybar_activa; then
    pkill -9 -x waybar >/dev/null 2>&1 || true
    pkill -9 -x '.waybar-wrapped' >/dev/null 2>&1 || true
  fi
}

lanzar_isla() {
  parar_waybar
  parar_isla
  setsid -f qs -p "$BARRA" >/dev/null 2>&1
}

lanzar_waybar() {
  parar_isla
  local manage_with_systemd=0
  if command -v systemctl >/dev/null 2>&1; then
    local load_state
    load_state="$(systemctl --user show waybar.service --property=LoadState --value 2>/dev/null || true)"
    [[ -n "$load_state" && "$load_state" != not-found ]] && manage_with_systemd=1
  fi
  if [[ "$manage_with_systemd" -eq 1 ]]; then
    if systemctl --user start waybar.service >/dev/null 2>&1; then
      sleep 0.3
      waybar_activa && return 0
    fi
  fi
  if command -v waybar >/dev/null 2>&1; then
    setsid -f waybar >/dev/null 2>&1
  elif command -v .waybar-wrapped >/dev/null 2>&1; then
    setsid -f .waybar-wrapped >/dev/null 2>&1
  else
    return 1
  fi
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
