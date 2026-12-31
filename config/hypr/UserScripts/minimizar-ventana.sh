#!/usr/bin/env bash
# Pila ligera para minimizar y restaurar ventanas usando special:minimized (Hyprland 0.57 Lua).
# Uso:
#   minimizar-ventana.sh ocultar
#   minimizar-ventana.sh restaurar
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh"

accion="${1:-ocultar}"

case "$accion" in
  ocultar)
    info="$(hyprctl activewindow -j 2>/dev/null || echo '{}')"
    addr="$(jq -r '.address // empty' <<<"$info")"
    tit="$(jq -r '.title // empty' <<<"$info" | cut -c1-40)"
    [[ -n "$addr" && "$addr" != "0x0" ]] || exit 0
    hyprctl dispatch "hl.dsp.window.move({ window = \"address:$addr\", workspace = \"special:minimized\", follow = false })" >/dev/null 2>&1 || exit 1
    "$CFG/hypr/UserScripts/isla.sh" estado "$(t "Ventana minimizada" "Window minimized")" "$tit" $'\uf2d1' </dev/null >/dev/null 2>&1 || true
    ;;
  restaurar)
    ultimo="$(hyprctl clients -j 2>/dev/null | jq -r '[.[] | select(.workspace.name == "special:minimized")] | last // empty')"
    [[ -n "$ultimo" ]] || {
      "$CFG/hypr/UserScripts/isla.sh" estado "$(t "Sin ventanas minimizadas" "No minimized windows")" "" $'\uf2d0' </dev/null >/dev/null 2>&1 || true
      exit 0
    }
    addr="$(jq -r '.address // empty' <<<"$ultimo")"
    tit="$(jq -r '.title // empty' <<<"$ultimo" | cut -c1-40)"
    ws="$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // 1')"
    [[ -n "$addr" ]] || exit 0
    hyprctl dispatch "hl.dsp.window.move({ window = \"address:$addr\", workspace = $ws, follow = false })" >/dev/null 2>&1 || exit 1
    hyprctl dispatch "hl.dsp.focus({ window = \"address:$addr\" })" >/dev/null 2>&1 || true
    "$CFG/hypr/UserScripts/isla.sh" estado "$(t "Ventana restaurada" "Window restored")" "$tit" $'\uf2d0' </dev/null >/dev/null 2>&1 || true
    ;;
  *)
    echo "Uso: minimizar-ventana.sh [ocultar|restaurar]" >&2
    exit 2
    ;;
esac
