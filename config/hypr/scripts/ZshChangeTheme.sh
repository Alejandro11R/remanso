#!/usr/bin/env bash
# Cambia el tema de oh-my-zsh en tu ~/.zshrc. Se ve en las terminales que abras después.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
omz="${ZSH:-$HOME/.oh-my-zsh}"; rc="$HOME/.zshrc"
azar="$(t "Al azar" "Random")"
dice() { avisa zsh "$1" "$2" "$3"; }

mapfile -t temas < <(find -L "$omz/themes" "${ZSH_CUSTOM:-$omz/custom}/themes" -maxdepth 1 -name '*.zsh-theme' -printf '%f\n' 2>/dev/null | sed 's/\.zsh-theme$//' | sort -uf)
(( ${#temas[@]} )) || { dice dialog-information "$(t "No hay temas de zsh" "No zsh themes")" "$(t "Falta oh-my-zsh en $omz" "oh-my-zsh is missing from $omz")"; exit 1; }

tema="$(printf '%s\n' "$azar" "${temas[@]}" | menu config-zsh-theme zsh "$(t "Elige un tema de zsh…" "Choose a zsh theme…")" -no-custom)" || exit 0
[[ -n "$tema" ]] || exit 0
titulo="$(t "Tema elegido" "Theme chosen")"
if [[ "$tema" == "$azar" ]]; then titulo="$(t "Tema al azar" "Random theme")"; tema="${temas[RANDOM % ${#temas[@]}]}"; fi

if [[ ! -f "$rc" ]]; then
  dice dialog-error "$titulo" "$tema"$'\n'"$(t "No encontré ~/.zshrc" "Couldn't find ~/.zshrc")"; exit 1
elif ! grep -q '^[[:space:]]*ZSH_THEME=' "$rc"; then
  dice dialog-error "$titulo" "$tema"$'\n'"$(t "Tu ~/.zshrc no tiene la línea ZSH_THEME" "Your ~/.zshrc has no ZSH_THEME line")"; exit 1
fi
if sed -i --follow-symlinks "s/^[[:space:]]*ZSH_THEME=.*/ZSH_THEME=\"$tema\"/" "$rc" 2>/dev/null; then
  dice preferences-desktop-theme "$titulo" "$tema"$'\n'"$(t "Abre una terminal nueva para verlo" "Open a new terminal to see it")"
else
  dice dialog-error "$titulo" "$tema"$'\n'"$(t "No pude escribir en ~/.zshrc" "Couldn't write to ~/.zshrc")"; exit 1
fi
