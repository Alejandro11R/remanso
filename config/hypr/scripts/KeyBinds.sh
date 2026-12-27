#!/usr/bin/env bash
# Buscador de atajos (SUPER + SHIFT + K). Muestra los que Hyprland tiene cargados ahora.
if pidof rofi >/dev/null; then pkill -x rofi; exit 0; fi
exec "$HOME/.local/bin/remanso" atajos --menu
