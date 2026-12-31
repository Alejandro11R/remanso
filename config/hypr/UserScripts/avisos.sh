# Avisos cortos de las teclas (volumen, brillo, música, capturas). Se carga con:  . avisos.sh
#   isla TIPO DATOS...                         en la Isla; falla si no se puede mostrar (nivel Ahorro)
#   avisa GRUPO ICONO TÍTULO TEXTO [NIVEL]     notificación; cada una reemplaza a la anterior de su grupo
# Los iconos son los del tema del sistema.
U="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts"
. "$U/lang.sh"
isla() { "$U/isla.sh" "$@" </dev/null >/dev/null 2>&1; }
avisa() {
  local extra=(); [[ -z "${5:-}" ]] || extra=(-h "int:value:$5")
  notify-send -e -u low -a Remanso -i "$2" -h "string:x-canonical-private-synchronous:remanso-$1" \
    -h boolean:SWAYNC_BYPASS_DND:true "${extra[@]}" "$3" "$4"
}
