# Abre un programa y dice si arrancó. Se carga con:  . abre.sh
#   abre "ORDEN" [argumentos...]   falla si no está instalado o si se cierra con error nada más abrir
# ORDEN es la que escribió la persona: puede llevar sus opciones ("kitty --single-instance")
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
abre() {
  local orden p; eval "orden=($1)" 2>/dev/null; shift
  [[ -n "${orden[0]:-}" ]] && command -v "${orden[0]}" >/dev/null || return 127
  "${orden[@]}" "$@" >/dev/null 2>&1 & p=$!
  sleep 0.4
  kill -0 $p 2>/dev/null || wait $p      # los que se entregan a una ventana ya abierta terminan enseguida, y bien
}
