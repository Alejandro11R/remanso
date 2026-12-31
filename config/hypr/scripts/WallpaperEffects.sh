#!/usr/bin/env bash
# Efectos sobre el fondo de la pantalla donde estás (con ImageMagick). Siempre parten del fondo original.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
. "$CFG/hypr/scripts/WallpaperCmd.sh"   # WWW_CMD y wallpaper_resize_mode

# español|inglés|lo que recibe ImageMagick (nada: el fondo como es)
efectos=(
  "Sin efectos|No effects|"
  "Blanco y negro|Black & White|-colorspace gray -sigmoidal-contrast 10,40%"
  "Desenfocado|Blurred|-blur 0x10"
  "Más nítido|Sharpen|-sharpen 0x5"
  "Sepia|Sepia|-sepia-tone 65%"
  "Óleo|Oil paint|-paint 4"
  "Carboncillo|Charcoal|-charcoal 0x5"
  "Posterizado|Posterized|+dither -posterize 4"
  "Solarizado|Solarized|-solarize 80%"
  "Negativo|Negative|-negate"
  "Bordes|Edges|-edge 1"
  "Relieve|Embossed|-emboss 0x5"
  "Viñeta|Vignette|-background black -vignette 0x60"
)
nombres=(); for e in "${efectos[@]}"; do IFS='|' read -r es en _ <<< "$e"; nombres+=("$(t "$es" "$en")"); done
elegido="$(printf '%s\n' "${nombres[@]}" | menu config-wallpaper-effect "$(t efectos effects)" "$(t "Elige un efecto…" "Choose an effect…")" -no-custom)" || exit 0
args=""; hay=0
for i in "${!nombres[@]}"; do if [[ "${nombres[i]}" == "$elegido" ]]; then IFS='|' read -r _ _ args <<< "${efectos[i]}"; hay=1; fi; done
(( hay )) || exit 0
falla() { avisa efectos dialog-error "$(t "No se pudo aplicar el efecto" "Couldn't apply the effect")" "$elegido"; exit 1; }

# El original y la imagen con efecto, por pantalla
pantalla="$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')"
d="$CFG/hypr/wallpaper_effects"; mkdir -p "$d"
original="$d/.wallpaper_base_$pantalla"
[[ -f "$original" ]] || original="$d/.wallpaper_base"
[[ -f "$original" ]] || cp "$d/.wallpaper_current" "$original" || falla
imagen="$original"
if [[ -n "$args" ]]; then
  avisa efectos image-x-generic "$(t Aplicando Applying)" "$elegido"
  imagen="$d/.wallpaper_modified_$pantalla"
  read -r -a args <<< "$args"
  magick "$original" "${args[@]}" "$imagen" || falla
fi

killall -SIGUSR1 swaybg mpvpaper 2>/dev/null   # los que pintan el fondo por encima
"$WWW_CMD" img -o "$pantalla" --resize "$(wallpaper_resize_mode "$imagen" "$pantalla")" \
  --transition-type fade --transition-duration 1.5 --transition-fps 60 "$imagen" || falla

# El fondo de ahora, para el bloqueo y los menús
for s in "" "_$pantalla"; do
  cp -f "$imagen" "$d/.wallpaper_current$s"
  ln -sfn "$imagen" "$CFG/rofi/.current_wallpaper$s"
done
if [[ -n "$args" ]]; then avisa efectos image-x-generic "$(t "Efecto aplicado" "Effect applied")" "$elegido"
else avisa efectos image-x-generic "$(t "Fondo sin efectos" "Wallpaper without effects")" ""; fi
