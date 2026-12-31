#!/usr/bin/env bash
# Cicla la opacidad de la ventana activa (100% -> 88% -> 78% -> 100%) en Hyprland.
# Guarda el estado por ventana en $XDG_RUNTIME_DIR/alejodots-opacidad.json.
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/lang.sh"
RUN="${XDG_RUNTIME_DIR:-/run/user/$UID}"
STATE="$RUN/alejodots-opacidad.json"

addr="$(hyprctl activewindow -j 2>/dev/null | jq -r '.address // empty')"
[[ -n "$addr" && "$addr" != "0x0" ]] || exit 0

[[ -s "$STATE" ]] || printf '{}\n' > "$STATE"
cur="$(jq -r --arg a "$addr" '.[$a] // "1.0"' "$STATE" 2>/dev/null || echo "1.0")"

case "$cur" in
  0.88) next="0.78"; pct="78%" ;;
  0.78) next="1.0";  pct="100%" ;;
  *)    next="0.88"; pct="88%" ;;
esac

for prop in opacity opacity_inactive; do   # igual con el foco en otra ventana
  hyprctl dispatch "hl.dsp.window.set_prop({ window = \"address:$addr\", prop = \"$prop\", value = \"$next\" })" >/dev/null 2>&1 || true
done

tmp="$(mktemp "$RUN/alejodots-opacidad.XXXXXX")" && \
  jq --arg a "$addr" --arg v "$next" 'if $v == "1.0" then del(.[$a]) else .[$a] = $v end' "$STATE" > "$tmp" && \
  mv -f "$tmp" "$STATE" || rm -f "$tmp"

"$CFG/hypr/UserScripts/isla.sh" estado "$(t "Opacidad: $pct" "Opacity: $pct")" "" $'\uf042' </dev/null >/dev/null 2>&1 || true
