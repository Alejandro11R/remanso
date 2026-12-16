#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
# Visual Clipboard Manager with Image Previews (cliphist + rofi + wl-copy)

rofi_theme="${XDG_CONFIG_HOME:-$HOME/.config}/rofi/config-clipboard.rasi"
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
msg="$(t "Ctrl+Supr borra una entrada · Alt+Supr vacía el portapapeles" "Ctrl+Del removes an entry · Alt+Del clears the clipboard")"
busca="$(t "Buscar en lo copiado…" "Search what you copied…")"
IMAGEN="$(t "[Imagen]" "[Image]")"; export IMAGEN
# Las miniaturas van en la carpeta privada de la sesión, no en /tmp, que comparten todos los usuarios
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cliphist_thumbs"; export cache_dir
mkdir -p "$cache_dir"

# Kill existing rofi instances
if pidof rofi > /dev/null; then
  pkill rofi
fi

# Function to generate formatted clipboard stream with image icons
get_clip_entries() {
  python3 -c '
import subprocess, os

cache_dir = os.environ["cache_dir"]
os.makedirs(cache_dir, exist_ok=True)

try:
    raw = subprocess.check_output(["cliphist", "list"], stderr=subprocess.DEVNULL).decode("utf-8", errors="ignore").splitlines()
except Exception:
    raw = []

for line in raw[:80]:
    if not line:
        continue
    parts = line.split("\t", 1)
    if len(parts) == 2:
        cid, content = parts
        if "[[ binary data" in content:
            img_path = f"{cache_dir}/{cid}.png"
            if not os.path.exists(img_path):
                try:
                    p = subprocess.Popen(["cliphist", "decode"], stdin=subprocess.PIPE, stdout=open(img_path, "wb"))
                    p.communicate(input=(line + "\n").encode("utf-8"), timeout=0.8)
                except Exception:
                    img_path = "image-x-generic"
            print(f"{cid}\t{os.environ.get("IMAGEN", "[Image]")} {content}\0icon\x1f{img_path}")
        else:
            print(f"{cid}\t{content}\0icon\x1ftext-x-generic")
'
}

while true; do
  result=$(
    get_clip_entries | rofi -i -dmenu -p "$(t "portapapeles" "clipboard")" -show-icons \
      -kb-custom-1 "Control-Delete" \
      -kb-custom-2 "Alt-Delete" \
      -config "$rofi_theme" \
      -theme-str "entry { placeholder: \"$busca\"; }" \
      -mesg "$msg"
  )

  case "$?" in
    1)
      exit 0
      ;;
    0)
      case "$result" in
        "")
          continue
          ;;
        *)
          # Extract the original ID to decode reliably
          clip_id=$(printf '%s' "$result" | cut -f1)
          if [[ -n "$clip_id" ]]; then
            printf '%s\t' "$clip_id" | cliphist decode | wl-copy
          fi
          exit 0
          ;;
      esac
      ;;
    10)
      clip_id=$(printf '%s' "$result" | cut -f1)
      if [[ -n "$clip_id" ]]; then
        printf '%s\t' "$clip_id" | cliphist delete
        rm -f "$cache_dir/$clip_id.png"
      fi
      ;;
    11)
      cliphist wipe
      rm -rf "$cache_dir"/*
      ;;
  esac
done
