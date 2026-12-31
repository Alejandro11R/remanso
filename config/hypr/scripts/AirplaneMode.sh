#!/usr/bin/env bash
# Modo avión: apaga el wifi, o lo enciende si estaba apagado.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"
if LC_ALL=C rfkill -rno SOFT list wifi | grep -qx blocked; then
  rfkill unblock wifi && avisa avion network-wireless "$(t "Modo avión" "Airplane mode")" "$(t "Apagado: vuelve el wifi" "Off: Wi-Fi is back")"
else
  rfkill block wifi && avisa avion airplane-mode "$(t "Modo avión" "Airplane mode")" "$(t "Encendido: wifi apagado" "On: Wi-Fi is off")"
fi
