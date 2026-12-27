#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# For applying Animations from different users

# Check if rofi is already running
if pidof rofi > /dev/null; then
  pkill rofi
fi

# Variables
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
SCRIPTSDIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts"
animations_dir="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/animations"
UserConfigs="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs"
rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-Animations.rasi"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
hypr_dir="$config_home/hypr"
lua_entry="$hypr_dir/hyprland.lua"
legacy_lua_entry="$config_home/hyprland.lua"

# Detect active Hyprland config mode (Lua entrypoint vs legacy .conf includes)
if [[ -f "$lua_entry" || -f "$legacy_lua_entry" ]]; then
  hypr_config_mode="lua"
  animation_ext="lua"
  target_animation_file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/custom/animations.lua"
  # shellcheck disable=SC1111  # las comillas “ ” de la nota en inglés son a propósito
  msg="$(t "Se copian a custom/animations.lua · «Niebla» vuelve a la de Remanso" "Copied to custom/animations.lua · “Fog” brings Remanso's back")"
else
  hypr_config_mode="conf"
  animation_ext="conf"
  target_animation_file="$UserConfigs/UserAnimations.conf"
  msg="$(t "Se copian a UserAnimations.conf y reemplazan las de Remanso" "They're copied to UserAnimations.conf and replace Remanso's")"
fi

# list of animation files, sorted alphabetically with numbers first
animations_list=$(find -L "$animations_dir" -maxdepth 1 -type f -name "*.${animation_ext}" | sed 's/.*\///' | sed "s/\.${animation_ext}$//" | sort -V)

if [[ -z "$animations_list" ]]; then
    notify-send -u normal -i "$iDIR/ja.png" "$(t "No hay presets de animaciones" "No animation presets")" "$(t "Busqué *.${animation_ext} en $animations_dir" "Looked for *.${animation_ext} in $animations_dir")"
    exit 0
fi

# Rofi Menu
titulo="$(t "animaciones" "animations")"
busca="entry { placeholder: \"$(t "Elige animaciones…" "Choose animations…")\"; }"

if [[ "$hypr_config_mode" != "lua" ]]; then
    chosen_file=$(echo "$animations_list" | rofi -i -dmenu -p "$titulo" -config "$rofi_theme" -mesg "$msg" -theme-str "$busca")
    if [[ -n "$chosen_file" ]]; then
        cp "$animations_dir/$chosen_file.$animation_ext" "$target_animation_file"
        notify-send -u low -i "$iDIR/ja.png" "$chosen_file" "$(t "Animaciones cargadas" "Animations loaded")"
    fi
else
    NIEBLA="$(t "Niebla (la de Remanso)" "Fog (Remanso's own)")"
    MARKER="•"

    # 0 si no hay archivo o solo tiene comentarios y líneas vacías: entonces manda la Niebla de Remanso
    solo_comentarios() { [[ ! -e "$1" ]] || ! grep -qvE '^[[:space:]]*(--.*)?$' "$1"; }

    # Mismo contenido, sin depender de cmp (diffutils no viene en todo Arch)
    iguales() { [[ -f "$1" && -f "$2" && "$(sha256sum < "$1")" == "$(sha256sum < "$2")" ]]; }

    # La plantilla de config/hypr/custom/animations.lua, la misma que instala Remanso
    escribe_plantilla() {
        cat > "$1" <<'PLANTILLA'
-- Tus animaciones. Se cargan después de las de Remanso, así que ganan.
-- El nivel de efectos (remanso efectos) ya cambia las animaciones: usa este archivo solo si quieres otras.
-- Ejemplo:
-- hl.animation({ leaf = "windowsIn", enabled = true, speed = 3, bezier = "default", style = "popin 80%" })
PLANTILLA
    }

    mapfile -t presets <<< "$animations_list"
    options=("$NIEBLA" "${presets[@]}")

    # Cuál está puesta: la Niebla, un preset igual al archivo, o ninguna si es tuyo
    puesta=-1
    if solo_comentarios "$target_animation_file"; then
        puesta=0
    else
        for i in "${!presets[@]}"; do
            if iguales "$target_animation_file" "$animations_dir/${presets[i]}.$animation_ext"; then
                puesta=$((i + 1))
                break
            fi
        done
    fi
    seleccion=0
    if (( puesta >= 0 )); then
        options[puesta]="$MARKER ${options[puesta]}"
        seleccion=$puesta
    fi

    chosen=$(printf '%s\n' "${options[@]}" | rofi -i -dmenu -p "$titulo" -config "$rofi_theme" -mesg "$msg" \
        -theme-str "$busca" -selected-row "$seleccion")
    chosen=${chosen#"$MARKER "}

    if [[ -n "$chosen" ]] && { [[ "$chosen" == "$NIEBLA" ]] || [[ -f "$animations_dir/$chosen.$animation_ext" ]]; }; then
        mkdir -p "$(dirname "$target_animation_file")"
        guardada=""
        if (( puesta < 0 )); then
            # Si ya había una copia distinta, no se pierde: queda con la fecha
            if [[ -e "$target_animation_file.antes" ]] && ! iguales "$target_animation_file" "$target_animation_file.antes"; then
                mv "$target_animation_file.antes" "$target_animation_file.antes.$(date +%Y%m%d-%H%M%S)"
            fi
            cp "$target_animation_file" "$target_animation_file.antes"
            guardada=$'\n'"$(t "Tu versión quedó en custom/animations.lua.antes" "Your version was saved as custom/animations.lua.antes")"
        fi
        if [[ "$chosen" == "$NIEBLA" ]]; then
            escribe_plantilla "$target_animation_file"
            notify-send -u low -i "$iDIR/ja.png" "$(t "Niebla" "Fog")" "$(t "Volvió la animación de Remanso" "Remanso's animation is back")$guardada"
        else
            cp "$animations_dir/$chosen.$animation_ext" "$target_animation_file"
            notify-send -u low -i "$iDIR/ja.png" "$chosen" "$(t "Animaciones cargadas" "Animations loaded")$guardada"
        fi
    fi
fi
sleep 1
"$SCRIPTSDIR/RefreshNoWaybar.sh"
