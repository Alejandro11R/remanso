#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Script for Oh my ZSH theme ( CTRL SHIFT O)

# preview of theme can be view here: https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# after choosing theme, TTY need to be closed and re-open

# Variables
iDIR="${XDG_CONFIG_HOME:-$HOME/.config}/swaync/images"
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-zsh-theme.rasi"
AL_AZAR="$(t "Al azar" "Random")"

if [ -n "$(grep -i nixos < /etc/os-release)" ]; then
  notify-send -i "$iDIR/note.png" "$(t "No disponible" "Not available")" "$(t "NixOS no deja cambiar el tema así" "NixOS doesn't allow changing the theme this way")"
  exit 1
fi

themes_dir="$HOME/.oh-my-zsh/themes"
file_extension=".zsh-theme"


themes_array=($(find -L "$themes_dir" -type f -name "*$file_extension" -exec basename {} \; | sed -e "s/$file_extension//"))

# Add "Random" option to the beginning of the array
themes_array=("$AL_AZAR" "${themes_array[@]}")

rofi_command=(rofi -i -dmenu -p zsh -config "$rofi_theme" -theme-str "entry { placeholder: \"$(t "Elige un tema de zsh…" "Choose a zsh theme…")\"; }")

menu() {
    for theme in "${themes_array[@]}"; do
        echo "$theme"
    done
}

main() {
    choice=$(menu | "${rofi_command[@]}")

    # if nothing selected, script won't change anything
    if [ -z "$choice" ]; then
        exit 0
    fi

    zsh_path="$HOME/.zshrc"
    var_name="ZSH_THEME"

    if [[ "$choice" == "$AL_AZAR" ]]; then
        # Pick a random theme from the original themes_array (excluding "Random")
        random_theme=${themes_array[$((RANDOM % (${#themes_array[@]} - 1) + 1))]}
        theme_to_set="$random_theme"
        notify-send -i "$iDIR/ja.png" "$(t "Tema al azar" "Random theme")" "$random_theme"
    else
        # Set theme to the selected choice
        theme_to_set="$choice"
        notify-send -i "$iDIR/ja.png" "$(t "Tema elegido" "Theme chosen")" "$choice"
    fi

    if [ -f "$zsh_path" ]; then
        sed -i "s/^$var_name=.*/$var_name=\"$theme_to_set\"/" "$zsh_path"
        notify-send -i "$iDIR/ja.png" "$(t "Tema de zsh aplicado" "Zsh theme applied")" "$(t "Abre una terminal nueva para verlo" "Open a new terminal to see it")"
    else
        notify-send -i "$iDIR/error.png" "$(t "No encontré ~/.zshrc" "Couldn't find ~/.zshrc")"
    fi
}

# Check if rofi is already running
if pidof rofi > /dev/null; then
  pkill rofi
fi

main
