#!/usr/bin/env bash
# El fondo de cada pantalla.
#   WallpaperDaemon.sh         al iniciar sesión: arranca el programa y pone el fondo que tenía cada una
#   WallpaperDaemon.sh giro    cambió una pantalla (base/startup.lua): si se giró, le pone la versión que le toca
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"; US="$CFG/hypr/UserScripts"
. "$CFG/hypr/scripts/WallpaperCmd.sh"
enlace="$CFG/rofi/.current_wallpaper"                          # el fondo elegido; con _PANTALLA, el de esa pantalla
copia="$CFG/hypr/wallpaper_effects/.wallpaper_current"         # una copia de lo último que se mostró

pantallas() { hyprctl monitors -j | jq -r '.[].name'; }
pinta() { "$WWW_CMD" img -o "$1" --resize "$WWW_RESIZE" "$2" >/dev/null 2>&1; }

fondo_de() {   # el fondo que le toca a la pantalla $1: el suyo, o el de todas
  local f
  for f in "${enlace}_$1" "${copia}_$1" "$enlace" "$copia"; do
    if [[ -f "$f" ]]; then readlink -f "$f"; return 0; fi
  done
  return 1
}
version_de() {   # la imagen que muestra la pantalla $2 para el fondo $1: en una girada, su versión vertical
  local v; v="$("$US/fondo-pantalla.sh" "$1" "$2" 2>/dev/null)"
  if [[ -f "$v" ]]; then echo "$v"; else echo "$1"; fi
}
mismo_nombre() { local a="${1##*/}" b="${2##*/}"; [[ "${a%.*}" == "${b%.*}" ]]; }

puesta=""   # lo que quedó en la pantalla
pon() {   # pon PANTALLA FONDO
  local toca antes img; toca="$(version_de "$2" "$1")"; puesta=""
  # Dos intentos, por si el programa apenas arranca. Si la versión vertical está dañada, el fondo tal cual
  for img in "$toca" "$toca" "$2"; do
    if pinta "$1" "$img"; then puesta="$img"; break; fi
    sleep 0.3
  done
  # Si la pantalla se giró desde la última vez, su foto de bloqueo se rehace con la imagen de ahora
  antes="$(cat "${XDG_CACHE_HOME:-$HOME/.cache}/alejodots/lock-$1.src" 2>/dev/null)"
  if [[ -n "$antes" && "$antes" != "$(readlink -f "$toca")" ]] && mismo_nombre "$antes" "$toca"; then
    nice -n 19 "$US/wallpaper-theme.py" --lock-photo "$2" "$1" >/dev/null 2>&1 &
  fi
}

gira() {   # solo toca la pantalla que muestra la otra versión de su fondo; con un efecto u otra imagen la deja como está
  local original muestra toca propio=1
  if [[ ! -e "${enlace}_$1" ]]; then
    [[ ! -f "${copia}_$1" ]] || return 0      # hay una copia suya, pero no se sabe de qué fondo salió
    propio=0
  fi
  original="$(fondo_de "$1")" || return 0
  muestra="$("$WWW_CMD" query | sed -n "s/^.*\b$1: .*currently displaying: image: //p" | head -n1)"
  toca="$(version_de "$original" "$1")"
  [[ -n "$muestra" ]] && mismo_nombre "$muestra" "$original" && [[ "$(readlink -f "$muestra")" != "$(readlink -f "$toca")" ]] || return 0
  pon "$1" "$original"
  # De estas copias parte el menú de efectos. Sin fondo propio no se crean: taparían el de todas
  if [[ -n "$puesta" ]] && (( propio )); then
    cp -f "$puesta" "${copia}_$1"; cp -f "$puesta" "${copia%_current}_base_$1"
  fi
}

if [[ "${1:-}" == giro ]]; then
  "$WWW_CMD" query >/dev/null 2>&1 || exit 0      # al iniciar sesión todavía no hay fondo: lo pone el arranque
  exec 9>"${XDG_RUNTIME_DIR:-/tmp}/remanso-giro.lock"; flock 9   # un giro puede avisar dos veces: de a uno
  sleep 0.5                                        # que la pantalla termine de acomodarse
  while read -r p; do gira "$p" 9>&-; done < <(pantallas)
  exit 0
fi

pgrep -x "$WWW_DAEMON" >/dev/null || setsid -f "$WWW_DAEMON" >/dev/null 2>&1
for _ in {1..50}; do "$WWW_CMD" query >/dev/null 2>&1 && break; sleep 0.1; done
while read -r p; do
  if f="$(fondo_de "$p")"; then pon "$p" "$f"; fi
done < <(pantallas)
