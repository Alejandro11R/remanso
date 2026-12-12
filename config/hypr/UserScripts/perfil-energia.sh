#!/usr/bin/env bash
# Perfil de energía:  perfil-energia.sh get | set power-saver|balanced|performance
# Usa powerprofilesctl si está. Si no (Fedora trae tuned-ppd, que no lo incluye), habla con la misma
# interfaz D-Bus que ofrecen power-profiles-daemon y tuned-ppd.
set -uo pipefail
if command -v powerprofilesctl >/dev/null 2>&1; then exec powerprofilesctl "$@"; fi
B=(org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile)
case "${1:-}" in
  get)
    r="$(busctl get-property "${B[@]}" 2>/dev/null)" || exit 1
    r="${r#s \"}"; r="${r%\"}"
    [[ -n "$r" ]] || exit 1
    printf '%s\n' "$r" ;;
  set)
    [[ -n "${2:-}" ]] || exit 2
    busctl set-property "${B[@]}" s "$2" ;;
  *) echo "perfil-energia.sh get | set PERFIL" >&2; exit 2 ;;
esac
