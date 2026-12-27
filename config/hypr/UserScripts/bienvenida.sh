#!/usr/bin/env bash
# Bienvenida de Remanso: abre `remanso personalizar` una sola vez en el primer arranque.
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
EST="${XDG_STATE_HOME:-$HOME/.local/state}/alejodots"
MARCA="$EST/bienvenida"

[[ ! -e "$MARCA" ]] || exit 0
mkdir -p "$EST"
: > "$MARCA"

sleep 2
command -v qs >/dev/null || exit 0
[[ -x "$CFG/hypr/UserScripts/alejo-shell.sh" ]] || exit 0
exec "$CFG/hypr/UserScripts/alejo-shell.sh" personalizar abrir
