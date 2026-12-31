#!/usr/bin/env bash
# Luz del teclado, en los que la tienen:  BrightnessKbd.sh --inc | --dec | [--get]
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
luz() { brightnessctl -d '*::kbd_backlight' "$@"; }
case "${1:-}" in
  --inc) luz -q set +34% || exit 1 ;;      # muchos teclados solo tienen 3 niveles
  --dec) luz -q set 34%- || exit 1 ;;
  ""|--get) ;;
  *) echo "BrightnessKbd.sh --inc | --dec | --get" >&2; exit 2 ;;
esac
n="$(luz -m 2>/dev/null | awk -F, '{ print int($4); exit }')"
[[ -n "$n" ]] || exit 1
case "${1:-}" in --inc|--dec) avisa brillo keyboard-brightness "$(t "Luz del teclado" "Keyboard light")" "$n%" "$n" ;; *) echo "$n" ;; esac
