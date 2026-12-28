#!/usr/bin/env bash
# Manda archivos al celular con LocalSend (iPhone o Android): al-celular.sh ARCHIVO...
#   al-celular.sh --hay   termina con 0 si LocalSend está instalado
# Abre LocalSend con los archivos ya puestos; ahí se elige el celular. Si ya estaba abierto, los recibe esa ventana.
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
exec setsid -f "${app[@]}" "$@" >/dev/null 2>&1
