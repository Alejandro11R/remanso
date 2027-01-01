# Lo que comparten los menús. Se carga con:  . menu.sh   (trae también t, isla y avisa)
#   menu ESTILO NOMBRE PREGUNTA [opciones de rofi]   muestra lo que llega por la entrada y escribe lo elegido
#   elige [opciones de rofi]                         lo mismo, con todas las opciones a mano
# Fuera del nivel Ahorro salen en la poza de Remanso (menu-remanso.py); en Ahorro, o sin Quickshell, en rofi.
#   ajuste CLAVE                                     tu valor en custom/defaults.lua (term, edit, visual…)
#   en_terminal TÍTULO PROGRAMA [ARGUMENTOS]         lo abre en tu terminal
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
. "$CFG/hypr/UserScripts/avisos.sh"
MARCA="• "   # delante de la opción que está puesta

menu_propio() {
  [[ "$(cat "$CFG/alejodots/effects" 2>/dev/null)" != ahorro && -f "$CFG/quickshell/alejo/menu/Menu.qml" ]] && command -v qs >/dev/null
}

elige() {
  if menu_propio; then "$CFG/hypr/UserScripts/menu-remanso.py" -i -dmenu "$@"; return; fi
  # Un rofi abierto no deja abrir otro: se cierra y se espera a que termine
  if pidof rofi >/dev/null; then
    pkill -x rofi
    for _ in {1..20}; do pidof rofi >/dev/null || break; sleep 0.05; done
  fi
  rofi -i -dmenu "$@"
}

menu() {
  local estilo="$1" nombre="$2" pregunta="$3"; shift 3
  elige -p "$nombre" -config "$CFG/rofi/$estilo.rasi" -theme-str "entry { placeholder: \"$pregunta\"; }" "$@"
}

ajuste() { sed -n "s/^[[:space:]]*ALEJODOTS_DEFAULTS\.$1[[:space:]]*=[[:space:]]*\"\(.*\)\"[[:space:]]*$/\1/p" "$CFG/hypr/custom/defaults.lua" 2>/dev/null | tail -n1; }

en_terminal() {
  local titulo="$1" term c; shift
  term="$(ajuste term)"
  for c in "${term:-${TERMINAL:-kitty}}" kitty ghostty foot alacritty; do
    read -r -a c <<< "$c"
    command -v "${c[0]}" >/dev/null || continue
    [[ "${c[0]##*/}" != kitty ]] || c+=(--title "$titulo")
    exec "${c[@]}" -e "$@"
  done
  avisa terminal dialog-error "$titulo" "$(t "No encontré una terminal para abrirlo" "Couldn't find a terminal to open it")"
  return 1
}

# --- Menús que ponen un archivo .lua en custom (animaciones y monitores) ---
iguales() { [[ -f "$1" && -f "$2" && "$(<"$1")" == "$(<"$2")" ]]; }
sin_ajustes() { [[ ! -e "$1" ]] || ! grep -qvE '^[[:space:]]*(--.*)?$' "$1"; }   # no existe, o solo tiene comentarios
# guarda_copia ARCHIVO [DE]: lo guarda en ARCHIVO.antes. Si ya había una copia distinta, esa queda con la fecha
guarda_copia() {
  local de="${2:-$1}"
  if [[ -e "$1.antes" ]] && ! iguales "$de" "$1.antes"; then mv "$1.antes" "$1.antes.$(date +%Y%m%d-%H%M%S)"; fi
  cp "$de" "$1.antes"
}
