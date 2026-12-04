#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Menú de ajustes (SUPER SHIFT E), adaptado para alejo dots.
# Solo trae opciones que funcionan aquí. Tus cambios van en hypr/custom: actualizar no los toca.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
hypr="$CFG/hypr"; custom="$hypr/custom"; scripts="$hypr/scripts"
iDIR="$CFG/swaync/images"

# Editor y terminal: los de custom/defaults.lua, si los cambiaste
term="${TERMINAL:-kitty}"; edit="${EDITOR:-nano}"; visual="${VISUAL:-}"
valor() { sed -n "s/^[[:space:]]*ALEJODOTS_DEFAULTS\.$1[[:space:]]*=[[:space:]]*\"\(.*\)\"[[:space:]]*$/\1/p" "$custom/defaults.lua" 2>/dev/null | tail -n1; }
v="$(valor term)"; [[ -n "$v" ]] && term="$v"
v="$(valor edit)"; [[ -n "$v" ]] && edit="$v"
v="$(valor visual)"; [[ -n "$v" ]] && visual="$v"

# Opciones: texto en español | texto en inglés | qué hace
opciones=(
  "Editar: programas predeterminados|Edit: default apps|edita defaults.lua"
  "Editar: atajos|Edit: keybinds|edita keybinds.lua"
  "Editar: variables de entorno|Edit: environment variables|edita env.lua"
  "Editar: programas al iniciar|Edit: startup apps|edita startup.lua"
  "Editar: reglas de ventanas|Edit: window rules|edita window_rules.lua"
  "Editar: reglas de capas|Edit: layer rules|edita layer_rules.lua"
  "Editar: ajustes generales|Edit: general settings|edita settings.lua"
  "Editar: decoración|Edit: decorations|edita decorations.lua"
  "Editar: animaciones|Edit: animations|edita animations.lua"
  "Editar: portátil|Edit: laptop settings|edita laptops.lua"
  "Elegir animaciones|Choose animations|script Animations.sh"
  "Perfiles de monitor|Monitor profiles|script MonitorProfiles.sh"
  "Monitores y espacios (nwg-displays)|Monitors and workspaces (nwg-displays)|programa nwg-displays"
  "Apariencia de ventanas GTK (nwg-look)|GTK window look (nwg-look)|programa nwg-look"
  "Apariencia de programas Qt (qt6ct)|Qt apps look (qt6ct)|programa qt6ct"
  "Tema del menú de rofi|Rofi menu theme|script RofiThemeSelector.sh"
  "Buscar atajos|Search keybinds|script KeyBinds.sh"
  "Modo juego|Game mode|script GameMode.sh"
)

abrir() {   # abre un archivo de custom con tu editor
  local f="$custom/$1" cmd
  mkdir -p "$custom"
  read -r -a cmd <<< "${visual:-$edit}"
  case "$(basename "${cmd[0]}")" in
    vi|vim|nvim|nano|hx|helix|kak|micro|emacs-nox) read -r -a t_cmd <<< "$term"; exec "${t_cmd[@]}" -e "${cmd[@]}" "$f" ;;
    *) exec "${cmd[@]}" "$f" ;;
  esac
}

if [[ "${1:-}" == --list ]]; then   # para las pruebas: cada opción y qué hace
  for o in "${opciones[@]}"; do IFS='|' read -r es en hace <<< "$o"; printf '%s|%s\n' "$(t "$es" "$en")" "$hace"; done
  exit 0
fi

if pidof rofi >/dev/null; then pkill rofi; exit 0; fi

i=$(for o in "${opciones[@]}"; do IFS='|' read -r es en _ <<< "$o"; t "$es" "$en"; echo; done |
    rofi -i -dmenu -format i -config "$CFG/rofi/config-edit.rasi" \
      -theme-str "listview { columns: 2; lines: 9; } entry { placeholder: \"$(t "Buscar ajuste…" "Search settings…")\"; }" -mesg "$(t "¿Qué quieres ajustar?" "What do you want to adjust?")") || exit 0
[[ "$i" =~ ^[0-9]+$ ]] && (( i < ${#opciones[@]} )) || exit 0

IFS='|' read -r _ _ hace <<< "${opciones[$i]}"
read -r tipo cosa <<< "$hace"
case "$tipo" in
  edita) abrir "$cosa" ;;
  script) exec "$scripts/$cosa" ;;
  programa)
    command -v "$cosa" >/dev/null || { notify-send -i "$iDIR/error.png" "$(t "Ajustes" "Settings")" "$(t "Primero instala $cosa" "Install $cosa first")"; exit 1; }
    exec "$cosa" ;;
esac
