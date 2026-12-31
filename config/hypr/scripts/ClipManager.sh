#!/usr/bin/env bash
# Portapapeles: lo último que copiaste, con miniatura si es una imagen.
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/menu.sh"
# Las miniaturas van en tu carpeta, no en /tmp, que la comparten todos los usuarios
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cliphist_thumbs"
mkdir -p "$cache_dir"
tab=$'\t'

filas() {   # una fila de rofi por cada entrada: sin su número, y con su icono
  local e id texto icono
  for e in "${entradas[@]}"; do
    id="${e%%"$tab"*}"; texto="${e#*"$tab"}"; icono=text-x-generic
    if [[ "$texto" == "[[ binary data "* ]]; then
      icono="$cache_dir/$id.png"
      if [[ ! -s "$icono" ]]; then
        if printf '%s\n' "$e" | timeout 1 cliphist decode > "$icono.parte"; then mv "$icono.parte" "$icono"
        else rm -f "$icono.parte"; icono=image-x-generic; fi
      fi
      texto="$(t "[Imagen]" "[Image]") ${texto#"[[ binary data "}"; texto="${texto%" ]]"}"
    fi
    printf '%s\0icon\x1f%s\n' "$texto" "$icono"
  done
}

fila=0
while true; do
  mapfile -t entradas < <(cliphist list | head -n 100)
  i="$(filas | menu config-clipboard "$(t portapapeles clipboard)" "$(t "Buscar en lo copiado…" "Search what you copied…")" \
    -show-icons -no-custom -format i -selected-row "$fila" -kb-custom-1 Control-Delete -kb-custom-2 Alt-Delete \
    -mesg "$(t "Ctrl+Supr borra una entrada · Alt+Supr vacía el portapapeles" "Ctrl+Del removes an entry · Alt+Del clears the clipboard")")"
  tecla=$?
  if (( tecla == 11 )); then cliphist wipe; rm -f "$cache_dir"/*; continue; fi
  [[ "$i" =~ ^[0-9]+$ ]] && (( i < ${#entradas[@]} )) || exit 0
  case $tecla in
    0) printf '%s\n' "${entradas[i]}" | cliphist decode | wl-copy; exit 0 ;;
    10) printf '%s\n' "${entradas[i]}" | cliphist delete
        rm -f "$cache_dir/${entradas[i]%%"$tab"*}.png"; fila=$i ;;
    *) exit 0 ;;
  esac
done
