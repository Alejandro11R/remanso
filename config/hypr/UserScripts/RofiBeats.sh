#!/usr/bin/env bash
# Música sin abrir nada más: emisoras en línea o las canciones de tu carpeta, con mpv.
# Tus emisoras están en rofi/online_music.list, una por línea: nombre|dirección. Al empezar trae las de emisoras.list.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
lista="$CFG/rofi/online_music.list"
[[ -e "$lista" ]] || cp "$CFG/rofi/emisoras.list" "$lista" 2>/dev/null || : > "$lista"
musica="$(xdg-user-dir MUSIC 2>/dev/null)"
[[ -d "$musica" && "$musica" != "$HOME" ]] || musica="$HOME/Music"
corre="${XDG_RUNTIME_DIR:-/tmp}/remanso-musica.pid"

nombre="$(t música music)"
en_linea="$(t "Emisoras en línea" "Online stations")"; canciones="$(t "Música de tu carpeta" "Music from your folder")"
azar="$(t "Tu carpeta, al azar" "Your folder, shuffled")"; detener="$(t "Detener la música" "Stop the music")"
ordenar="$(t "Ordenar tu lista" "Edit your list")"
agregar="$(t Agregar Add)"; quitar="$(t Quitar Remove)"; ver="$(t "Ver la lista" "See the list")"

dice() { avisa musica "${3:-audio-x-generic}" "$1" "$2"; }
opciones() { local p="$1"; shift; printf '%s\n' "$@" | menu config-rofi-Beats-menu "$nombre" "$p" -no-custom; }
escribe() { menu config-rofi-Beats-menu "$nombre" "$1" -lines 0 </dev/null; }
nombres() { awk -F'|' 'NF > 1 { sub(/\|[^|]*$/, ""); print }' "$lista"; }

# Solo detiene la música que abrió este menú, nunca un video tuyo ni el fondo animado
para() {
  local pid; pid="$(cat "$corre" 2>/dev/null)"; rm -f "$corre"
  [[ "$pid" =~ ^[0-9]+$ && "$(cat "/proc/$pid/comm" 2>/dev/null)" == mpv ]] && kill "$pid"
}
suena() {   # suena TÍTULO [opciones de mpv]
  local titulo="$1"; shift
  command -v mpv >/dev/null || { dice "$(t "Música" "Music")" "$(t "Primero instala mpv" "Install mpv first")" dialog-error; exit 1; }
  para
  dice "$(t Sonando "Now playing")" "$titulo"
  echo $$ > "$corre"
  exec mpv --no-video --really-quiet "$@"
}
busca_canciones() {
  mapfile -t archivos < <(find -L "$musica" -type f -regextype posix-extended -iregex '.*\.(mp3|flac|wav|ogg|opus|m4a|aac|mp4|webm)' 2>/dev/null | sort)
  (( ${#archivos[@]} )) || { dice "$(t "No hay canciones" "No songs")" "$(t "Las busqué en $musica" "I looked in $musica")"; exit 0; }
}

case "$(opciones "$(t "¿Qué suena?" "What's playing?")" "$en_linea" "$canciones" "$azar" "$detener" "$ordenar")" in
  "$en_linea")
    # shellcheck disable=SC1111  # las comillas “ ” en inglés son a propósito
    [[ -n "$(nombres)" ]] || { dice "$(t "Aún no hay emisoras" "No stations yet")" "$(t "Agrégalas en «$ordenar»" "Add some in “$ordenar”")"; exit 0; }
    e="$(nombres | menu config-rofi-Beats "$nombre" "$(t "Elige una emisora…" "Choose a station…")" -no-custom)"
    [[ -n "$e" ]] || exit 0
    url="$(E="$e" awk 'index($0, ENVIRON["E"] "|") == 1 { print substr($0, length(ENVIRON["E"]) + 2); exit }' "$lista")"
    [[ -n "$url" ]] || exit 1
    suena "$e" --shuffle -- "$url" ;;
  "$canciones")
    busca_canciones
    i="$(printf '%s\n' "${archivos[@]##*/}" | menu config-rofi-Beats "$nombre" "$(t "Elige una canción…" "Choose a song…")" -no-custom -format i)"
    [[ "$i" =~ ^[0-9]+$ ]] || exit 0
    printf '%s\n' "${archivos[@]}" > "$corre.m3u"
    suena "${archivos[i]##*/}" --loop-playlist --playlist-start="$i" --playlist="$corre.m3u" ;;
  "$azar")
    busca_canciones
    printf '%s\n' "${archivos[@]}" > "$corre.m3u"
    suena "$azar" --loop-playlist --shuffle --playlist="$corre.m3u" ;;
  "$detener")
    if para; then dice "$(t "Música detenida" "Music stopped")" ""
    else dice "$(t "No hay nada sonando" "Nothing is playing")" "$(t "Este menú solo detiene la música que abre" "This menu only stops the music it starts")"; fi ;;
  "$ordenar")
    case "$(opciones "$(t "¿Qué hacemos con la lista?" "What shall we do with the list?")" "$agregar" "$quitar" "$ver")" in
      "$agregar")
        n="$(escribe "$(t "Nombre de la canción o emisora…" "Song or station name…")")"; n="${n//|/-}"; [[ -n "$n" ]] || exit 0
        url="$(escribe "$(t "Su dirección (URL)…" "Its address (URL)…")")"; [[ -n "$url" ]] || exit 0
        printf '%s|%s\n' "$n" "$url" >> "$lista"
        dice "$(t Agregada Added)" "$n" ;;
      "$quitar")
        e="$(nombres | menu config-rofi-Beats-menu "$nombre" "$(t "¿Cuál quitamos?" "Which one goes?")" -no-custom)"; [[ -n "$e" ]] || exit 0
        nueva="$(E="$e" awk 'index($0, ENVIRON["E"] "|") != 1' "$lista")"
        printf '%s' "${nueva:+$nueva$'\n'}" > "$lista"
        dice "$(t Quitada Removed)" "$e" ;;
      "$ver") nombres | menu config-rofi-Beats-menu "$nombre" "$(t "Tu lista" "Your list")" >/dev/null ;;
    esac ;;
esac
exit 0
