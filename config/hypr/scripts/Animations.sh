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
  msg="$(t "Se copian a custom/animations.lua y reemplazan las de Remanso" "They're copied to custom/animations.lua and replace Remanso's")"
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
chosen_file=$(echo "$animations_list" | rofi -i -dmenu -p "$(t "animaciones" "animations")" -config "$rofi_theme" -mesg "$msg" -theme-str "entry { placeholder: \"$(t "Elige animaciones…" "Choose animations…")\"; }")

# Check if a file was selected
if [[ -n "$chosen_file" ]]; then
    full_path="$animations_dir/$chosen_file.$animation_ext"
    cp "$full_path" "$target_animation_file"
    notify-send -u low -i "$iDIR/ja.png" "$chosen_file" "$(t "Animaciones cargadas" "Animations loaded")"
fi

sleep 1
"$SCRIPTSDIR/RefreshNoWaybar.sh"
