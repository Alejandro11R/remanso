#!/usr/bin/env bash
# Brillo de la pantalla, de 10 en 10 y nunca menos de 5 %:  Brightness.sh --inc | --dec | [--get]
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
hay="$(brightnessctl -m -c backlight 2>/dev/null | awk -F, '{ print int($4); exit }')"
[[ -n "$hay" ]] || { t "Esta pantalla no deja cambiar el brillo desde aquí." "This screen's brightness cannot be changed from here." >&2; echo >&2; exit 1; }
case "${1:-}" in
  --inc) n=$((hay + 10)) ;;
  --dec) n=$((hay - 10)) ;;
  ""|--get) echo "$hay"; exit 0 ;;
  *) echo "Brightness.sh --inc | --dec | --get" >&2; exit 2 ;;
esac
n=$(( n > 100 ? 100 : n < 5 ? 5 : n ))
brightnessctl -q -c backlight set "$n%" || exit 1
isla brillo "$n" || avisa brillo display-brightness "$(t Brillo Brightness)" "$n%" "$n"
