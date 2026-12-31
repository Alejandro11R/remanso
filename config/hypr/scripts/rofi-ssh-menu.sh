#!/usr/bin/env bash
# Equipos de tu ~/.ssh/config (y de los archivos que incluya): elige uno y se abre la sesión en tu terminal.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
config="$HOME/.ssh/config"
[[ -f "$config" ]] || { avisa ssh dialog-error SSH "$(t "No encontré la configuración de SSH: $config" "Couldn't find the SSH config: $config")"; exit 1; }

archivos=("$config")
while read -r clave valor; do
  [[ "${clave,,}" == include ]] || continue
  read -r -a patrones <<< "$valor"
  for p in "${patrones[@]}"; do
    p="${p/#\~/$HOME}"; [[ "$p" == /* ]] || p="$HOME/.ssh/$p"
    while IFS= read -r f; do [[ -f "$f" ]] && archivos+=("$f"); done < <(compgen -G "$p")
  done
done < "$config"

# Una fila por equipo: "nombre   usuario@dirección". Los que llevan * ? ! son reglas, no equipos
equipos="$(awk -v yo="${USER:-$(id -un)}" '
  function cierra(   i) {
    for (i = 1; i <= n; i++) if (!(h[i] in visto)) { visto[h[i]] = 1; print h[i] "   " (u ? u : yo) "@" (d ? d : h[i]) }
    n = 0; u = d = ""
  }
  { sub(/=/, " "); clave = tolower($1) }
  clave == "host" || clave == "match" || FNR == 1 { cierra() }
  clave == "host" { for (i = 2; i <= NF; i++) if ($i !~ /[*?!#]/) h[++n] = $i; else if ($i ~ /^#/) break }
  clave == "hostname" && !d { d = $2 }
  clave == "user" && !u { u = $2 }
  END { cierra() }' "${archivos[@]}")"
[[ -n "$equipos" ]] || { avisa ssh dialog-information SSH "$(t "No hay equipos en $config" "No hosts in $config")"; exit 1; }

elegido="$(menu config SSH "$(t "Elige un equipo…" "Choose a host…")" -no-custom \
  -mesg "$(t "Elige un equipo para conectarte por SSH" "Choose a host to connect to over SSH")" <<< "$equipos")" || exit 0
equipo="${elegido%% *}"
[[ -n "$equipo" ]] || exit 0
# Si la conexión falla, la ventana espera para que alcances a leer por qué
# shellcheck disable=SC2016  # $1 y $2 los lee el sh de adentro
en_terminal "SSH $equipo" sh -c 'ssh -- "$1" || { printf "\n%s" "$2"; read -r _; }' sh "$equipo" "$(t "Enter para cerrar" "Enter to close")"
