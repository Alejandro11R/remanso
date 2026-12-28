#!/usr/bin/env bash
# Manda archivos al celular con LocalSend (iPhone o Android): al-celular.sh ARCHIVO...
#   al-celular.sh --hay   termina con 0 si LocalSend está instalado
# Abre LocalSend con los archivos ya puestos; ahí se elige el celular. Si ya estaba abierto, los recibe esa ventana y te lleva a ella.
set -uo pipefail
if command -v localsend >/dev/null 2>&1; then app=(localsend)
elif command -v localsend_app >/dev/null 2>&1; then app=(localsend_app)
elif command -v flatpak >/dev/null 2>&1 && flatpak info org.localsend.localsend_app >/dev/null 2>&1; then
  app=(flatpak run --file-forwarding org.localsend.localsend_app @@)
else exit 1; fi
[[ "${1:-}" != --hay ]] || exit 0
[[ $# -gt 0 ]] || { echo "uso: al-celular.sh ARCHIVO... | --hay" >&2; exit 2; }
for f in "$@"; do [[ -r "$f" ]] || { echo "no puedo leer $f" >&2; exit 1; }; done
[[ "${app[0]}" != flatpak ]] || set -- "$@" @@
setsid -f "${app[@]}" "$@" >/dev/null 2>&1 || exit 1
# Lleva a su ventana: si ya estaba abierto en otro escritorio, no se vería que la captura llegó
command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || exit 0
for _ in {1..30}; do
  dir="$(hyprctl clients -j 2>/dev/null | jq -r 'first(.[] | select(.class | test("localsend"; "i")) | .address) // empty' 2>/dev/null)"
  [[ -z "$dir" ]] || { hyprctl dispatch "hl.dsp.focus({ window = \"address:$dir\" })" >/dev/null 2>&1; exit 0; }
  sleep 0.2
done
exit 0
