#!/usr/bin/env bash
# Remanso: bloquea la pantalla. Lo llama hypridle (lock_cmd) con cada `loginctl lock-session`:
# CTRL+ALT+L, el menú de apagar, el panel de avisos y antes de suspender.
# Justo antes de bloquear mira qué pantallas hay. La hora, la contraseña y la canción van en la
# principal (la de la laptop; si no hay, la que tiene el foco) y las demás muestran solo su mundo.
# Pase lo que pase, al final abre hyprlock: si no pudo preparar nada, con el respaldo de hyprlock.conf.
#   bloquear.sh               prepara y bloquea
#   bloquear.sh --generar F   solo escribe el archivo F
#   bloquear.sh --respaldo    imprime los widgets del respaldo que lleva hyprlock.conf
# REMANSO_PRINCIPAL=NOMBRE elige la pantalla principal a mano (sirve para probar en un Hyprland anidado).
# Sin `set -e` a propósito: ningún fallo puede impedir que se bloquee.

shopt -u patsub_replacement 2>/dev/null   # que "&" en los reemplazos sea un "&" y no lo encontrado
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/alejodots"
ALEJO_LANG=""
t() { if [[ "$ALEJO_LANG" == es* ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
# shellcheck source=/dev/null
. "${BASH_SOURCE[0]%/*}/lang.sh" 2>/dev/null

# Texto para hyprlock: sin marcas de Pango ni comentarios de hyprlang
limpio() { local s="$1"; s="${s//&/&amp;}"; s="${s//</&lt;}"; s="${s//>/&gt;}"; s="${s//#/##}"; printf '%s' "$s"; }

# Un widget: w PIEZA TIPO MONITOR "clave = valor"...  (un bloque, separado por una línea en blanco)
w() {
  local pieza="$1" tipo="$2" mon="$3" kv; shift 3
  printf '# %s\n%s {\n    monitor = %s\n' "$pieza" "$tipo" "$mon"
  for kv in "$@"; do printf '    %s\n' "$kv"; done
  printf '}\n\n'
}

# Arriba no hay niebla: un halo del color del tema deja leer la canción (y la hora grande) en cualquier cielo
HALO=('shadow_passes = 2' 'shadow_size = 4' 'shadow_color = $fondo' 'shadow_boost = 1.4')

# Tamaños pensados para 768 px de lado corto; k (en milésimas) los lleva a cada pantalla
px() { echo $(( $1 * k / 1000 )); }

# El mundo y su frase abajo a la izquierda; deja en $y la altura donde sigue lo de arriba
mundo_y_frase() {
  local mon="$1" nom="$2" fra="$3"
  w frase label "$mon" "text = $fra" 'color = $texto2' "font_size = $(px 19)" 'font_family = $serif' \
    "position = $mx, $y" 'halign = left' 'valign = bottom' "${Z[@]}"
  y=$(( y + $(px 19) * 13 / 10 + $(px 6) ))
  w mundo label "$mon" "text = $nom" 'color = $texto' "font_size = $(px 28)" 'font_family = $serif Italic' \
    "position = $mx, $y" 'halign = left' 'valign = bottom' "${Z[@]}"
  y=$(( y + $(px 28) * 13 / 10 + $(px 24) ))
}

# La hora detrás del personaje (profundidad.py): "TAMAÑO ALTURA" si hay un recorte hecho para esta pantalla
# tal como está ahora (mismo tamaño, escala 1); nada si no
profundo() {
  local mon="$1" an="$2" al="$3" esc="$4" j="$CACHE/lock-$1-hora.json"
  [[ "$esc" == 1 && -r "$j" && -s "$CACHE/lock-$mon-recorte.png" ]] || return 0
  jq -r --argjson an "$an" --argjson al "$al" \
    'select(.an == $an and .al == $al and (.pt | type) == "number" and (.y | type) == "number" and .pt > 0) | "\(.pt | floor) \(.y | floor)"' \
    "$j" 2>/dev/null
}

# La pantalla principal: principal MONITOR ANCHO ALTO [NOMBRE FRASE [ESCALA]]
principal() {
  local mon="$1" an="$2" al="$3" nom="${4:-}" fra="${5:-}" esc="${6:-1}"
  local k=$(( (an < al ? an : al) * 1000 / 768 )) mx=$(( an * 5 / 100 )) my=$(( al * 10 / 100 )) arriba=$(( al * 6 / 100 ))
  local y=$my pt="" hy="" Z=()
  read -r pt hy < <(profundo "$mon" "$an" "$al" "$esc")
  # Con el personaje: la hora grande va debajo (1), el personaje encima (2) y todo lo demás sobre los dos (3)
  [[ -z "$pt" ]] || Z=('zindex = 3')
  [[ -z "$nom" ]] || mundo_y_frase "$mon" "$nom" "$fra"
  if [[ -n "$pt" ]]; then
    w fecha label "$mon" 'text = cmd[update:60000] $s date' 'color = $texto2' "font_size = $(px 15)" 'font_family = $letra' \
      "${HALO[@]}" "position = 0, -$arriba" 'halign = center' 'valign = top' "${Z[@]}"
    w hora label "$mon" 'text = cmd[update:1000] date +%-I:%M' 'color = $texto' "font_size = $pt" 'font_family = $serif' \
      "${HALO[@]}" "position = 0, -$hy" 'halign = center' 'valign = top' 'zindex = 1'
    w recorte image "$mon" "path = $CACHE/lock-$mon-recorte.png" "size = $(( an < al ? an : al ))" 'rounding = 0' 'border_size = 0' \
      'position = 0, 0' 'halign = center' 'valign = center' 'zindex = 2'
  else
    w fecha label "$mon" 'text = cmd[update:60000] $s date' 'color = $texto2' "font_size = $(px 15)" 'font_family = $letra' \
      "position = $mx, $y" 'halign = left' 'valign = bottom'
    y=$(( y + $(px 15) * 13 / 10 + $(px 4) ))
    w hora label "$mon" 'text = cmd[update:1000] date +%-I:%M' 'color = $texto' "font_size = $(px 72)" 'font_family = $serif' \
      "position = $mx, $y" 'halign = left' 'valign = bottom'
  fi
  w contraseña input-field "$mon" "size = $(px 246), $(px 46)" 'outline_thickness = 1' 'rounding = -1' \
    'dots_size = 0.2' 'dots_spacing = 0.35' 'dots_center = true' 'outer_color = $bordeVidrio' 'inner_color = $vidrio' \
    'font_color = $acento' 'font_family = $letra' 'check_color = $aviso' 'fail_color = $alerta' 'capslock_color = $aviso' \
    'fade_on_empty = false' "placeholder_text = $PH" "fail_text = $FALLO" \
    "position = -$mx, $my" 'halign = right' 'valign = bottom' "${Z[@]}"
  w caratula image "$mon" 'path = $HOME/.config/hypr/bloqueo-vacia.png' 'reload_cmd = $s cover' 'reload_time = 2' \
    "size = $(px 44)" "rounding = $(px 10)" 'border_size = 0' "position = -$mx, -$arriba" 'halign = right' 'valign = top' "${Z[@]}"
  w musica label "$mon" 'text = cmd[update:2000] $s music' 'color = $texto' "font_size = $(px 13)" 'font_family = $letra' \
    "${HALO[@]}" \
    "position = -$(( mx + $(px 44) + $(px 12) )), -$(( arriba + $(px 13) ))" 'halign = right' 'valign = top' "${Z[@]}"
  w bateria label "$mon" 'text = cmd[update:60000] $s battery-low' 'color = $texto' "font_size = $(px 12)" 'font_family = $letra' \
    "${HALO[@]}" \
    "position = -$mx, -$(( arriba + $(px 44) + $(px 14) ))" 'halign = right' 'valign = top' "${Z[@]}"
}

# Otra pantalla: solo su mundo, si el fondo es de Remanso
otra() {
  local mon="$1" an="$2" al="$3" nom="${4:-}" fra="${5:-}"
  local k=$(( (an < al ? an : al) * 1000 / 768 )) mx=$(( an * 5 / 100 )) y=$(( al * 10 / 100 )) Z=()
  [[ -z "$nom" ]] || mundo_y_frase "$mon" "$nom" "$fra"
}

# nombre<TAB>frase del fondo de una pantalla, en el idioma de Remanso; nada si el fondo es propio y no le pusiste nombre
mundo() {
  local f="$CACHE/lock-$1.src" src tabla m n l=en
  [[ -r "$f" ]] || return 0
  src="$(<"$f")"; [[ "$ALEJO_LANG" == es* ]] && l=es
  # los mundos de Remanso y, encima, los tuyos (mundos.custom.json); un archivo roto no tapa al otro
  tabla="$(for m in mundos.json mundos.custom.json; do jq -c 'select(type == "object")' "$CFG/alejodots/$m" 2>/dev/null; done | jq -cs 'add // {}')"
  n="${src##*/}"
  # la versión vertical de un fondo puede tener otra extensión: su mundo es el del fondo
  if [[ "$src" == */verticales/* ]]; then n="$(jq -r --arg n "${n%.*}" 'first(keys[] | select(sub("\\.[^.]*$"; "") == $n)) // empty' <<<"$tabla" 2>/dev/null)"; fi
  jq -r --arg f "$n" --arg l "$l" '.[$f][$l] // empty | select(.nombre and .frase) | "\(.nombre)\t\(.frase)"' <<<"$tabla" 2>/dev/null
}

# Pantallas encendidas: nombre, ancho y alto lógicos (ya girados), si tiene el foco y la escala
pantallas() {
  hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.disabled != true)
    | [.name, ((if .transform % 2 == 1 then .height else .width end) / .scale | floor),
       ((if .transform % 2 == 1 then .width else .height end) / .scale | floor), .focused, .scale] | @tsv' 2>/dev/null
}

# ¿Tapa cerrada? (REMANSO_TAPA cambia la carpeta, para las pruebas)
tapa_cerrada() { grep -qs closed "${REMANSO_TAPA:-/proc/acpi/button/lid}"/*/state; }

generar() {
  local f="$1" lineas mon an al cual="" nom fra tmp vistas
  lineas="$(pantallas)"; [[ -n "$lineas" ]] || return 1
  # Con la tapa cerrada la pantalla de la laptop sigue encendida pero nadie la ve: no cuenta, salvo que sea la única
  vistas="$lineas"
  if tapa_cerrada; then vistas="$(awk -F'\t' '$1 !~ /^(eDP|LVDS|DSI)/' <<<"$lineas")"; [[ -n "$vistas" ]] || vistas="$lineas"; fi
  cual="${REMANSO_PRINCIPAL:-}"
  [[ -n "$cual" ]] || cual="$(awk -F'\t' '$1 ~ /^(eDP|LVDS|DSI)/ {print $1; exit}' <<<"$vistas")"
  [[ -n "$cual" ]] || cual="$(awk -F'\t' '$4 == "true" {print $1; exit}' <<<"$vistas")"
  [[ -n "$cual" ]] || cual="${vistas%%$'\t'*}"
  tmp="$(mktemp "$f.XXXXXX")" || return 1
  {
    printf '# Remanso: lo escribe bloquear.sh justo antes de bloquear. Se rehace cada vez.\n'
    printf 'source = %s\n\n' "$CFG/hypr/hyprlock-base.conf"
    while IFS=$'\t' read -r mon an al _ esc; do
      nom=""; fra=""
      IFS=$'\t' read -r nom fra < <(mundo "$mon")
      [[ -z "$nom" ]] || { nom="$(limpio "$nom")"; fra="$(limpio "$fra")"; }
      if [[ "$mon" == "$cual" ]]; then principal "$mon" "$an" "$al" "$nom" "$fra" "$esc"; else otra "$mon" "$an" "$al" "$nom" "$fra"; fi
    done <<<"$lineas"
  } > "$tmp" || { rm -f "$tmp"; return 1; }
  mv -f "$tmp" "$f"
}

# El respaldo: la pantalla principal en todas las pantallas, con el mundo que diga colors.json al bloquear
respaldo() {
  PH="Contraseña / Password" FALLO="Inténtalo de nuevo / Try again"
  principal "" 1366 768 'cmd[update:0] $s mundo' 'cmd[update:0] $s frase'
}

PH="$(t "Contraseña" "Password")"; FALLO="$(t "Inténtalo de nuevo" "Try again")"
case "${1:-}" in
  --generar) generar "${2:?}"; exit ;;
  --respaldo) respaldo; exit ;;
esac

op=()
if [[ -r "$CFG/alejodots/effects" ]] && [[ "$(<"$CFG/alejodots/effects")" == ahorro* ]]; then op+=(--no-fade-in); fi
if [[ -n "${XDG_RUNTIME_DIR:-}" && -d "$XDG_RUNTIME_DIR" ]]; then F="$XDG_RUNTIME_DIR/remanso-bloqueo.conf"
else F="$CACHE/remanso-bloqueo.conf"; mkdir -p "$CACHE" 2>/dev/null; fi
if generar "$F" 2>/dev/null; then exec hyprlock "${op[@]}" -c "$F"; fi
exec hyprlock "${op[@]}"
