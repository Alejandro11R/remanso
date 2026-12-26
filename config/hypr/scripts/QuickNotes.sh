#!/usr/bin/env bash
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh"
# ==================================================
#  Remanso (2026) - QuickNotes (Quickshell / Rofi fallback)
#  Project: https://github.com/Alejandro11R/remanso
# ==================================================

nivel="$(cat "$CFG/alejodots/effects" 2>/dev/null || echo equilibrado)"
if [[ "$nivel" != ahorro ]] && command -v qs >/dev/null 2>&1 && [[ -f "$CFG/quickshell/alejo/notas/Notas.qml" ]]; then
  exec "$CFG/hypr/UserScripts/alejo-shell.sh" notas alternar
fi

NOTES_FILE="$(xdg-user-dir DOCUMENTS 2>/dev/null || echo "$HOME/Documents")/notas.md"
mkdir -p "$(dirname "$NOTES_FILE")"

if [[ ! -f "$NOTES_FILE" ]]; then
  echo "$(t "# Notas rápidas" "# Quick notes")" > "$NOTES_FILE"
  echo "" >> "$NOTES_FILE"
fi

# Kill any existing rofi instances
if pidof rofi >/dev/null; then
  pkill rofi
fi

rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-clipboard.rasi"
msg="$(t "Escribe texto nuevo y Enter para guardar · Selecciona y Enter para copiar · Alt+Del para borrar" "Type and press Enter to save · Select and press Enter to copy · Alt+Del to delete")"

# Read existing bullet notes (reverse order: newest first)
existing_notes=()
while IFS= read -r line; do
  if [[ "$line" =~ ^-\ \[.*\]\ (.*) ]]; then
    existing_notes+=("$line")
  fi
done < <(tac "$NOTES_FILE" 2>/dev/null || true)

# Show Rofi prompt
selected=$(
  printf '%s\n' "${existing_notes[@]}" | rofi -dmenu -i \
    -p "$(t "notas" "notes")" \
    -mesg "$msg" \
    -kb-custom-1 "Alt-Delete" \
    -config "$rofi_theme"
)
exit_code=$?

case "$exit_code" in
  1)
    exit 0
    ;;
  10)
    # Alt-Delete pressed: Delete the selected note
    if [[ -n "$selected" ]]; then
      # Escape special characters for sed
      escaped_selected=$(printf '%s\n' "$selected" | sed 's/[][\/.^$*]/\\&/g')
      sed -i "/$escaped_selected/d" "$NOTES_FILE"
      notify-send -u low -a "QuickNotes" -i "edit-delete" "$(t "Nota eliminada" "Note deleted")" "$selected"
    fi
    exit 0
    ;;
  0)
    if [[ -z "$selected" ]]; then
      exit 0
    fi

    # Check if the selection was an existing note
    is_existing=false
    for note in "${existing_notes[@]}"; do
      if [[ "$note" == "$selected" ]]; then
        is_existing=true
        break
      fi
    done

    if [[ "$is_existing" == "true" ]]; then
      # Extract text without timestamp and copy
      clean_text=$(echo "$selected" | sed -E 's/^-\ \[[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}\]\ //')
      echo -n "$clean_text" | wl-copy
      notify-send -u low -a "QuickNotes" -i "edit-paste" "$(t "Nota copiada al portapapeles" "Note copied to the clipboard")" "$clean_text"
    else
      # It's a new note: append timestamp and save
      timestamp=$(date +"%Y-%m-%d %H:%M")
      echo "- [$timestamp] $selected" >> "$NOTES_FILE"
      echo -n "$selected" | wl-copy
      notify-send -u low -a "QuickNotes" -i "document-save" "$(t "Nota guardada" "Note saved")" "$selected"
    fi
    exit 0
    ;;
esac
