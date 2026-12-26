#!/usr/bin/env bash
# Cambia el cursor del escritorio entre oscuro (obsidiana) y claro.
# Uso: cursor.sh oscuro | claro | estado | aplicar
#   aplicar: al entrar a la sesión pone el que elegiste (sin elección, el del entorno, como siempre)
set -euo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
PREF="$CFG/alejodots/cursor"
SIZE=24

tiene_tema() {
  local name="$1"
  [[ -d "/usr/share/icons/$name/cursors" || -d "$HOME/.icons/$name/cursors" || -d "$HOME/.local/share/icons/$name/cursors" ]]
}

elegir() {
  local modo="$1"
  if [[ "$modo" == "oscuro" ]]; then
    if tiene_tema "Bibata-Modern-Classic"; then echo "Bibata-Modern-Classic"
    elif tiene_tema "breeze_cursors"; then echo "breeze_cursors"
    else echo "Adwaita"; fi
  else
    if tiene_tema "Bibata-Modern-Ice"; then echo "Bibata-Modern-Ice"
    elif tiene_tema "Breeze_Light"; then echo "Breeze_Light"
    else echo "Adwaita"; fi
  fi
}

cmd="${1:-estado}"
case "$cmd" in
  estado)
    cat "$PREF" 2>/dev/null || echo "claro"
    ;;
  aplicar)
    modo="$(tr -d '[:space:]' < "$PREF" 2>/dev/null || true)"
    case "$modo" in
      oscuro|claro) tema="$(elegir "$modo")" ;;
      *) tema="${HYPRCURSOR_THEME:-Bibata-Modern-Ice}" ;;
    esac
    if command -v hyprctl >/dev/null 2>&1; then hyprctl setcursor "$tema" "${HYPRCURSOR_SIZE:-$SIZE}" >/dev/null 2>&1 || true; fi
    if [[ -n "$modo" ]] && command -v gsettings >/dev/null 2>&1; then
      gsettings set org.gnome.desktop.interface cursor-theme "$tema" >/dev/null 2>&1 || true
    fi
    ;;
  oscuro|claro)
    tema="$(elegir "$cmd")"
    mkdir -p "$(dirname "$PREF")"
    printf '%s\n' "$cmd" > "$PREF"
    if command -v hyprctl >/dev/null 2>&1; then
      hyprctl setcursor "$tema" "$SIZE" >/dev/null 2>&1 || true
    fi
    if command -v gsettings >/dev/null 2>&1; then
      gsettings set org.gnome.desktop.interface cursor-theme "$tema" >/dev/null 2>&1 || true
      gsettings set org.gnome.desktop.interface cursor-size "$SIZE" >/dev/null 2>&1 || true
    fi
    echo "$tema"
    ;;
  *)
    echo "Uso: cursor.sh oscuro | claro | estado | aplicar" >&2
    exit 2
    ;;
esac
