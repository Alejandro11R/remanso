#!/usr/bin/env bash
# Widgets del escritorio (hora, fecha, clima, canción): solo se ven cuando el espacio de la pantalla
# en uso no tiene ventanas. Este vigilante escucha a Hyprland y abre o cierra la pieza "escritorio"
# de la interfaz (quickshell/alejo); con ventanas encima no existe y no gasta memoria.
#   escritorio-vigia.sh            escucha (lo inicia Hyprland, base/startup.lua)
#   escritorio-vigia.sh revisar    revisa una vez
# No se muestran con el nivel de efectos Ahorro, ni si ~/.config/alejodots/widgets dice "no".
set -uo pipefail
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
P="$CFG/quickshell/alejo"
EST="${XDG_RUNTIME_DIR:-/run/user/$UID}/alejodots-escritorio"

revisar() {
  local quiere=no antes
  if [[ "$(cat "$CFG/alejodots/effects" 2>/dev/null)" != ahorro && "$(cat "$CFG/alejodots/widgets" 2>/dev/null)" != no ]]; then
    # Vacío: el espacio visible de la pantalla en uso sin ventanas y sin la terminal desplegable encima
    if jq -en --argjson m "$(hyprctl monitors -j 2>/dev/null || echo null)" --argjson w "$(hyprctl workspaces -j 2>/dev/null || echo null)" '
        ($m | map(select(.focused)) | first) as $f
        | $f != null and ($f.specialWorkspace.name // "") == ""
          and (([$w[] | select(.id == $f.activeWorkspace.id) | .windows] | first) // 0) == 0' >/dev/null 2>&1; then
      quiere=si
    fi
  fi
  antes="$(cat "$EST" 2>/dev/null)"
  if [[ "$quiere" == si ]]; then
    if [[ "$antes" != si ]] || ! pgrep -f "^qs -p $P\$" >/dev/null; then
      "$CFG/hypr/UserScripts/alejo-shell.sh" escritorio abrir </dev/null >/dev/null 2>&1
    fi
  elif [[ "$antes" == si ]]; then
    "$CFG/hypr/UserScripts/alejo-shell.sh" escritorio cerrar </dev/null >/dev/null 2>&1
  fi
  echo "$quiere" > "$EST"
}

# Una revisión cuando los avisos se calman (0,3 s), no una por cada aviso
escuchar() {
  local sock="${XDG_RUNTIME_DIR:-/run/user/$UID}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock" l rc pend=0
  while :; do
    if IFS= read -r -t 0.3 l; then
      case "${l%%>>*}" in
        workspace|workspacev2|focusedmon|focusedmonv2|openwindow|closewindow|movewindow|movewindowv2|activespecial|activespecialv2|changefloatingmode) pend=1 ;;
      esac
    else
      rc=$?
      if (( pend )); then revisar; pend=0; fi
      (( rc > 128 )) || return 0     # se cerró la conexión
    fi
  done < <(socat -U - "UNIX-CONNECT:$sock" 2>/dev/null)
}

case "${1:-}" in
  revisar) revisar ;;
  "")
    command -v socat >/dev/null || exit 0
    rm -f "$EST"; revisar
    while :; do
      escuchar
      [[ "${ESCRITORIO_REINTENTAR:-1}" == 1 ]] || exit 0
      sleep 2
    done ;;
  *) echo "escritorio-vigia.sh [revisar]" >&2; exit 2 ;;
esac
