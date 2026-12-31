#!/usr/bin/env bash
# Emojis y símbolos: lo que elijas queda copiado.
# Los nombres vienen de Unicode (rofi/emojis-*.txt, hechos con installer/emojis.py). En español
# también encuentra por la palabra en inglés, y las tildes no hacen falta.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
lista="$CFG/rofi/emojis-$(t es en).txt"

# Cada línea trae "emoji  nombre", un tabulador y las palabras que sirven para buscarlo pero no se ven
elegido="$(sed 's/\t/\x00meta\x1f/' "$lista" |
  menu config-emoji "$(t emojis emoji)" "$(t "Buscar emoji…" "Search emoji…")" -normalize-match -no-custom \
    -mesg "$(t "Enter o clic para copiarlo · Ctrl+V para pegarlo" "Enter or click to copy it · Ctrl+V to paste it")")" || exit 0
[[ -n "$elegido" ]] && printf '%s' "${elegido%% *}" | wl-copy
