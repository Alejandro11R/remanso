#!/usr/bin/env bash
# shellcheck source=/dev/null
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Remanso (2026) - Mac-style Quick Look Viewer
#  Project: https://github.com/Alejandro11R/remanso
# ==================================================

target_file="${1:-}"

# If no file argument, try to grab selection from clipboard or recent file
if [[ -z "$target_file" ]]; then
  clip_content=$(wl-paste 2>/dev/null || true)
  if [[ -f "$clip_content" ]]; then
    target_file="$clip_content"
  fi
fi

if [[ -z "$target_file" || ! -e "$target_file" ]]; then
  # Launch a quick file selector in Rofi
  target_file=$(fd --max-depth 3 --type file . "$HOME" 2>/dev/null | \
    rofi -dmenu -i -p "$(t "vista previa" "quick look")" \
      -theme-str "entry { placeholder: \"$(t "Elegir un archivo…" "Pick a file…")\"; }" \
      -config "$HOME/.config/rofi/config-spotlight.rasi")
  [[ -z "$target_file" || ! -f "$target_file" ]] && exit 0
fi

mime=$(file --mime-type -b "$target_file")
base_name=$(basename "$target_file")

case "$mime" in
  image/*)
    if command -v loupe >/dev/null 2>&1; then
      loupe "$target_file" >/dev/null 2>&1 &
    else
      kitty --title "Quick Look: $base_name" --class "kitty-quicklook" -o background_opacity=1 -e sh -c "kitten icat --hold '$target_file'" &
    fi
    ;;
  video/*|audio/*)
    mpv --geometry=50%x50% --autofit=60%x60% "$target_file" >/dev/null 2>&1 &
    ;;
  text/*|application/json|application/javascript|application/xml|application/x-sh|application/x-subrip|inode/x-empty)
    kitty --title "Quick Look: $base_name" --class "kitty-quicklook" -o background_opacity=1 \
      -o initial_window_width=800 -o initial_window_height=560 \
      -e sh -c "bat --color=always --style=numbers,changes,header '$target_file' 2>/dev/null | less -R || cat '$target_file' | less" &
    ;;
  *)
    xdg-open "$target_file" >/dev/null 2>&1 &
    ;;
esac
