#!/usr/bin/env bash
# Datos dinámicos de Remanso para Fastfetch (mundo, efectos y temperatura).
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
IDI="$(cat "$CFG/alejodots/language" 2>/dev/null || true)"
[[ -n "$IDI" ]] || IDI="${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}"
es=0; [[ "$IDI" == es* ]] && es=1

case "${1:-mundo}" in
  mundo)
    python3 - "$CFG/alejodots/colors.json" "$es" <<'PY' 2>/dev/null || echo "Remanso"
import json, sys
from pathlib import Path
try:
    c = json.loads(Path(sys.argv[1]).read_text())
    m = c.get("mundo") or {}
    lang = "es" if sys.argv[2] == "1" else "en"
    print((m.get(lang) or {}).get("nombre") or "Remanso")
except Exception:
    print("Remanso")
PY
    ;;
  efectos)
    n="$(cat "$CFG/alejodots/effects" 2>/dev/null | tr -d ' \r\n')"
    case "$n" in
      ahorro) (( es )) && echo "Ahorro" || echo "Saver" ;;
      completo) (( es )) && echo "Completo" || echo "Full" ;;
      *) (( es )) && echo "Equilibrado" || echo "Balanced" ;;
    esac
    ;;
  temp)
    out="—"
    for h in /sys/class/hwmon/hwmon*; do
      [[ -r "$h/name" && -r "$h/temp1_input" ]] || continue
      name="$(cat "$h/name" 2>/dev/null)"
      if [[ "$name" == coretemp || "$name" == k10temp ]]; then
        raw="$(cat "$h/temp1_input" 2>/dev/null)"
        if [[ "$raw" =~ ^[0-9]+$ ]]; then
          out="$(( raw / 1000 )) °C"
          break
        fi
      fi
    done
    echo "$out"
    ;;
esac
