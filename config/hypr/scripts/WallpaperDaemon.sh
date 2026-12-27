#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Start wallpaper daemon, preferring awww with swww fallback
#   WallpaperDaemon.sh         al iniciar sesión: arranca el programa y pone el fondo de cada pantalla
#   WallpaperDaemon.sh giro    Remanso: cambió una pantalla (base/startup.lua); si se giró, le pone la versión que le toca

SCRIPTSDIR="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts"
# shellcheck source=/dev/null
. "$SCRIPTSDIR/WallpaperCmd.sh"

if [ "${1:-}" != giro ] && command -v "$WWW_DAEMON" >/dev/null 2>&1 && command -v "$WWW_CMD" >/dev/null 2>&1 && ! pgrep -x "$WWW_DAEMON" >/dev/null 2>&1; then
  "$WWW_DAEMON" "${WWW_DAEMON_ARGS[@]}" &
fi

# Give the daemon a moment to become ready
[ "${1:-}" = giro ] || for _ in {1..50}; do
  "$WWW_CMD" query >/dev/null 2>&1 && break
  sleep 0.1
done

wallpaper_link="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/.current_wallpaper"
wallpaper_current="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/wallpaper_effects/.wallpaper_current"

read_cached_wallpaper() {
  local cache_file="$1"
  [ -f "$cache_file" ] || return 1
  awk 'NF && $0 !~ /^filter/ {print; exit}' "$cache_file"
}

get_monitors() {
  if command -v jq >/dev/null 2>&1; then
    hyprctl monitors -j | jq -r '.[].name'
  else
    hyprctl monitors | awk '/^Monitor/{print $2}'
  fi
}

apply_wallpaper_for_monitor() {
  local monitor="$1"
  local per_monitor_link="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/.current_wallpaper_${monitor}"
  local per_monitor_current="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/wallpaper_effects/.wallpaper_current_${monitor}"
  local wallpaper_path=""

  # Prefer per-monitor symlink target if valid
  if [ -L "$per_monitor_link" ]; then
    local resolved
    resolved="$(readlink -f "$per_monitor_link")"
    if [ -n "$resolved" ] && [ -f "$resolved" ]; then
      wallpaper_path="$resolved"
    fi
  fi

  # Fall back to per-monitor files
  if [ -z "$wallpaper_path" ] && [ -f "$per_monitor_link" ]; then
    wallpaper_path="$per_monitor_link"
  fi
  if [ -z "$wallpaper_path" ] && [ -f "$per_monitor_current" ]; then
    wallpaper_path="$per_monitor_current"
  fi

  # Fall back to global files
  if [ -z "$wallpaper_path" ] && [ -L "$wallpaper_link" ]; then
    local resolved_global
    resolved_global="$(readlink -f "$wallpaper_link")"
    if [ -n "$resolved_global" ] && [ -f "$resolved_global" ]; then
      wallpaper_path="$resolved_global"
    fi
  fi
  if [ -z "$wallpaper_path" ] && [ -f "$wallpaper_link" ]; then
    wallpaper_path="$wallpaper_link"
  fi
  if [ -z "$wallpaper_path" ] && [ -f "$wallpaper_current" ]; then
    wallpaper_path="$wallpaper_current"
  fi

  # Last resort: use per-monitor cache
  if [ -z "$wallpaper_path" ]; then
    local cache_file="$WWW_CACHE_DIR/$monitor"
    local cache_fallback=""
    if [ "$WWW_CACHE_DIR" = "$HOME/.cache/awww" ]; then
      cache_fallback="$HOME/.cache/swww/$monitor"
    else
      cache_fallback="$HOME/.cache/awww/$monitor"
    fi
    wallpaper_path="$(read_cached_wallpaper "$cache_file")"
    if [ -z "$wallpaper_path" ] && [ -n "$cache_fallback" ]; then
      wallpaper_path="$(read_cached_wallpaper "$cache_fallback")"
    fi
  fi

  # Remanso: en una pantalla girada, la versión vertical del fondo si la tiene
  local original="$wallpaper_path"
  local vertical="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/fondo-pantalla.sh"
  if [ -n "$wallpaper_path" ] && [ -x "$vertical" ]; then
    local v
    v="$("$vertical" "$wallpaper_path" "$monitor" 2>/dev/null)"
    if [ -n "$v" ] && [ -f "$v" ]; then wallpaper_path="$v"; fi
  fi

  if [ -n "$wallpaper_path" ] && [ -f "$wallpaper_path" ]; then
    local resize_mode
    resize_mode="$(wallpaper_resize_mode "$wallpaper_path" "$monitor")"
    if "$WWW_CMD" img -o "$monitor" --resize "$resize_mode" "$wallpaper_path" >/dev/null 2>&1; then
      puesto="$wallpaper_path"
    else
      sleep 0.3
      # Remanso: si la versión vertical está dañada, el fondo tal cual
      { "$WWW_CMD" img -o "$monitor" --resize "$resize_mode" "$wallpaper_path" ||
        { [ "$wallpaper_path" != "$original" ] && "$WWW_CMD" img -o "$monitor" --resize "$resize_mode" "$original"; }; } >/dev/null 2>&1 &
    fi
    # Remanso: si la pantalla se giró desde la última vez, su foto de bloqueo se rehace con la imagen que muestra ahora
    local tema="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/wallpaper-theme.py"
    local fuente="${XDG_CACHE_HOME:-$HOME/.cache}/alejodots/lock-$monitor.src" antes=""
    if [ -r "$fuente" ] && [ -x "$tema" ]; then
      antes="$(cat "$fuente")"
      local a="${antes##*/}" b="${wallpaper_path##*/}"
      if [ "${a%.*}" = "${b%.*}" ] && [ "$antes" != "$(readlink -f "$wallpaper_path")" ]; then
        nice -n 19 "$tema" --lock-photo "$original" "$monitor" >/dev/null 2>&1 &
      fi
    fi
  fi
}

# Remanso: solo toca la pantalla que muestra la otra versión de su fondo. Si ya muestra la que le toca,
# o un efecto u otra imagen, la deja como está.
girar_pantalla() {
  local monitor="$1" enlace="${wallpaper_link}_$1" muestra original toca a b puesto=""
  if [ ! -e "$enlace" ]; then
    # Sin enlace propio: si hay una copia suya no se sabe de qué fondo salió; si no, usa el de todas
    [ ! -f "${wallpaper_current}_$monitor" ] || return 0
    enlace="$wallpaper_link"
  fi
  original="$(readlink -f "$enlace")"
  muestra="$("$WWW_CMD" query 2>/dev/null | grep -F "$monitor: " | sed -n 's/.*currently displaying: image: //p' | head -n1)"
  [ -f "$original" ] && [ -n "$muestra" ] || return 0
  toca="$("${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/fondo-pantalla.sh" "$original" "$monitor" 2>/dev/null)"
  a="${muestra##*/}" b="${original##*/}"
  [ -f "$toca" ] && [ "${a%.*}" = "${b%.*}" ] && [ "$(readlink -f "$muestra")" != "$(readlink -f "$toca")" ] || return 0
  apply_wallpaper_for_monitor "$monitor"
  # Los efectos de fondo parten de estas copias. Sin enlace propio no se crean: taparían el fondo de todas
  if [ -n "$puesto" ] && [ "$enlace" != "$wallpaper_link" ]; then
    cp -f "$puesto" "${wallpaper_current}_$monitor"
    cp -f "$puesto" "${wallpaper_current%_current}_base_$monitor"
  fi
}

if [ "${1:-}" = giro ]; then
  "$WWW_CMD" query >/dev/null 2>&1 || exit 0   # al iniciar sesión el fondo todavía no está: lo pone el arranque
  exec 9>"${XDG_RUNTIME_DIR:-/tmp}/remanso-giro.lock"; flock 9   # un giro puede avisar dos veces: de a uno
  sleep 0.5                                      # que la pantalla termine de acomodarse
  while read -r monitor; do
    if [ -n "$monitor" ]; then girar_pantalla "$monitor" 9>&-; fi
  done < <(get_monitors)
  exit 0
fi

while read -r monitor; do
  [ -n "$monitor" ] || continue
  apply_wallpaper_for_monitor "$monitor"
done < <(get_monitors)
