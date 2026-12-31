#!/usr/bin/env bash
# Menú de animaciones: la Niebla de Remanso o uno de los presets de hypr/animations.
# Lo elegido va a custom/animations.lua. Si ahí había algo tuyo, queda guardado al lado.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
carpeta="$CFG/hypr/animations"; destino="$CFG/hypr/custom/animations.lua"

mapfile -t presets < <(find -L "$carpeta" -maxdepth 1 -type f -name '*.lua' -printf '%f\n' 2>/dev/null | sed 's/\.lua$//' | sort -V)
(( ${#presets[@]} )) || { avisa animaciones dialog-information "$(t "No hay presets de animaciones" "No animation presets")" "$(t "Van en $carpeta" "They go in $carpeta")"; exit 0; }

# Cuál está puesta: 0 es la Niebla, -1 es una versión tuya
puesta=-1
if sin_ajustes "$destino"; then puesta=0
else for i in "${!presets[@]}"; do if iguales "$destino" "$carpeta/${presets[i]}.lua"; then puesta=$((i + 1)); break; fi; done; fi
niebla="$(t "Niebla (la de Remanso)" "Fog (Remanso's own)")"
filas=("$niebla" "${presets[@]}")
(( puesta < 0 )) || filas[puesta]="$MARCA${filas[puesta]}"

# shellcheck disable=SC1111  # las comillas “ ” en inglés son a propósito
elegida="$(printf '%s\n' "${filas[@]}" | menu config-Animations "$(t animaciones animations)" "$(t "Elige animaciones…" "Choose animations…")" \
  -no-custom -selected-row "$(( puesta < 0 ? 0 : puesta ))" \
  -mesg "$(t "Se copian a custom/animations.lua · «Niebla» vuelve a la de Remanso" "Copied to custom/animations.lua · “Fog” brings Remanso's back")")" || exit 0
elegida="${elegida#"$MARCA"}"
[[ "$elegida" == "$niebla" || -f "$carpeta/$elegida.lua" ]] || exit 0

mkdir -p "${destino%/*}"; nota=""
if (( puesta < 0 )); then
  guarda_copia "$destino"
  nota=$'\n'"$(t "Tu versión quedó en custom/animations.lua.antes" "Your version was saved as custom/animations.lua.antes")"
fi
if [[ "$elegida" == "$niebla" ]]; then
  # La misma plantilla que trae Remanso: solo comentarios, así manda la Niebla
  cat > "$destino" <<'PLANTILLA'
-- Tus animaciones. Se cargan después de las de Remanso, así que ganan.
-- El nivel de efectos (remanso efectos) ya cambia las animaciones: usa este archivo solo si quieres otras.
-- Ejemplo:
-- hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "default", style = "popin 80%" })
PLANTILLA
  avisa animaciones preferences-desktop-theme "$(t Niebla Fog)" "$(t "Volvió la animación de Remanso" "Remanso's animation is back")$nota"
else
  cp "$carpeta/$elegida.lua" "$destino"
  avisa animaciones preferences-desktop-theme "$elegida" "$(t "Animaciones cargadas" "Animations loaded")$nota"
fi
hyprctl reload >/dev/null
