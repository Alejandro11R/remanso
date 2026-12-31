#!/usr/bin/env bash
# Busca en la web (SUPER + S). «yt jazz» busca en YouTube; una dirección se abre directo.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
declare -A sitios=(
  [gh]="https://github.com/search?q=" [aw]="https://wiki.archlinux.org/index.php?search="
  [yt]="https://www.youtube.com/results?search_query=" [ddg]="https://duckduckgo.com/?q="
)
ayuda="gh GitHub · aw ArchWiki · yt YouTube · ddg DuckDuckGo · $(t "o una dirección" "or an address")"
read -r texto < <(menu config-search "$(t "Búsqueda web" "Web search")" "$(t "Buscar en la web…" "Search the web…")" -mesg "$ayuda" </dev/null)
[[ -n "$texto" ]] || exit 0

read -r sitio resto <<< "$texto"
if [[ "$texto" =~ ^(https?://|localhost(:|/|$)) ]]; then url="$texto"
elif [[ "$texto" =~ ^[[:alnum:].-]+\.[[:alpha:]]{2,}(/[^[:space:]]*)?$ ]]; then url="https://$texto"
else
  base="$(ajuste search_engine)"; base="${base:-https://www.google.com/search?q=}"; base="${base%\{\}}"   # el tuyo, en custom/defaults.lua
  if [[ -n "$resto" && -n "${sitios[$sitio]:-}" ]]; then base="${sitios[$sitio]}"; texto="$resto"; fi
  url="$base$(jq -rn --arg q "$texto" '$q | @uri')"
fi
xdg-open "$url" >/dev/null 2>&1 &
