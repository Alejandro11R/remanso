#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Remanso (2026) - Smart Web Search with Prefixes
#  Project: https://github.com/Alejandro11R/remanso
# ==================================================

config_file="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserConfigs/01-UserDefaults.conf"
Search_Engine="https://www.google.com/search?q="

if [[ -f "$config_file" ]]; then
  config_content=$(sed 's/\$//g' "$config_file" | sed 's/ = /=/')
  eval "$config_content" 2>/dev/null || true
fi

rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-search.rasi"
msg="$(t "Prefijos: gh (GitHub) · aw (ArchWiki) · yt (YouTube) · ddg (DuckDuckGo) · o escribe una dirección" "Prefixes: gh (GitHub) · aw (ArchWiki) · yt (YouTube) · ddg (DuckDuckGo) · or type an address")"
busca="$(t "Buscar en la web…" "Search the web…")"

# Kill Rofi if already running
if pgrep -x "rofi" >/dev/null; then
  pkill rofi
fi

query=$(printf '' | rofi -dmenu -config "$rofi_theme" -mesg "$msg" -theme-str "entry { placeholder: \"$busca\"; }" -p "$(t "Búsqueda web" "Web search")")

if [[ -z "$query" ]]; then
  exit 0
fi

# Trim query
query="$(echo "$query" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

prefix="${query%% *}"
term="${query#* }"

if [[ "$query" =~ ^(https?://|localhost:) ]]; then
  target_url="$query"
elif [[ "$query" =~ ^[a-zA-Z0-9.-]+\.(com|org|net|io|dev|edu|gov|co)(/.*)?$ ]]; then
  target_url="https://$query"
elif [[ "$prefix" == "gh" && "$prefix" != "$query" ]]; then
  enc=$(printf '%s' "$term" | jq -sRr @uri)
  target_url="https://github.com/search?q=${enc}"
elif [[ "$prefix" == "aw" && "$prefix" != "$query" ]]; then
  enc=$(printf '%s' "$term" | jq -sRr @uri)
  target_url="https://wiki.archlinux.org/index.php?search=${enc}"
elif [[ "$prefix" == "yt" && "$prefix" != "$query" ]]; then
  enc=$(printf '%s' "$term" | jq -sRr @uri)
  target_url="https://www.youtube.com/results?search_query=${enc}"
elif [[ "$prefix" == "ddg" && "$prefix" != "$query" ]]; then
  enc=$(printf '%s' "$term" | jq -sRr @uri)
  target_url="https://duckduckgo.com/?q=${enc}"
else
  enc=$(printf '%s' "$query" | jq -sRr @uri)
  target_url="${Search_Engine}${enc}"
fi

xdg-open "$target_url" >/dev/null 2>&1 &
