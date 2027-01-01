#!/usr/bin/env bash
# Perfiles de monitor: pone un archivo de hypr/Monitor_Profiles en custom/monitors.lua.
# Después pregunta si se ve bien. Sin respuesta en 15 segundos vuelve a lo de antes, por si la pantalla quedó negra.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
carpeta="$CFG/hypr/Monitor_Profiles"; destino="$CFG/hypr/custom/monitors.lua"
nombre="$(t monitores monitors)"

mapfile -t perfiles < <(find -L "$carpeta" -maxdepth 1 -type f -name '*.lua' -printf '%f\n' 2>/dev/null | sed 's/\.lua$//' | sort -V)
(( ${#perfiles[@]} )) || { avisa monitores dialog-information "$(t "Perfiles de monitor" "Monitor profiles")" "$(t "No hay perfiles .lua en $carpeta" "No .lua profiles in $carpeta")"; exit 1; }
tuyo=1; sin_ajustes "$destino" && tuyo=0
for i in "${!perfiles[@]}"; do
  if iguales "$destino" "$carpeta/${perfiles[i]}.lua"; then perfiles[i]="$MARCA${perfiles[i]}"; tuyo=0; fi
done

perfil="$(printf '%s\n' "${perfiles[@]}" | menu config-Monitors "$nombre" "$(t "Elige un perfil de monitor…" "Choose a monitor profile…")" \
  -no-custom -mesg "$(t "Reemplaza custom/monitors.lua" "It replaces custom/monitors.lua")")" || exit 0
perfil="${perfil#"$MARCA"}"
[[ -f "$carpeta/$perfil.lua" ]] || exit 0

mkdir -p "${destino%/*}"
antes="$(mktemp)"; trap 'rm -f "$antes"' EXIT
habia=0; if [[ -e "$destino" ]]; then habia=1; cp "$destino" "$antes"; fi
cp "$carpeta/$perfil.lua" "$destino"
hyprctl reload >/dev/null; sleep 1

si="$(t "Sí, dejarlo así" "Yes, keep it")"
export -f menu elige menu_propio; export CFG
respuesta="$(printf '%s\n' "$si" "$(t "No, volver a lo de antes" "No, go back")" |
  timeout 15 bash -c 'menu "$@"' _ config-Monitors "$nombre" "$(t "¿Se ve bien?" "Does it look right?")" -no-custom \
    -mesg "$(t "Sin respuesta, vuelve solo en 15 segundos" "Without an answer, it goes back in 15 seconds")")"
if [[ "$respuesta" == "$si" ]]; then
  nota=""
  if (( tuyo )); then
    guarda_copia "$destino" "$antes"
    nota=$'\n'"$(t "Lo tuyo quedó en custom/monitors.lua.antes" "Yours was saved as custom/monitors.lua.antes")"
  fi
  avisa monitores video-display "$perfil" "$(t "Perfil de monitor puesto" "Monitor profile set")$nota"
else
  if (( habia )); then cp "$antes" "$destino"; else rm -f "$destino"; fi
  hyprctl reload >/dev/null
  avisa monitores video-display "$perfil" "$(t "Volví a los monitores de antes" "Went back to your previous monitors")"
fi
