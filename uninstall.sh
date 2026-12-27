#!/usr/bin/env bash
# ==================================================
#  Remanso: brings back the configuration you had before
#  It deletes nothing: what it takes out goes to ~/.config/_alejodots_removed_DATE
#
#    ./uninstall.sh                asks first
#    ./uninstall.sh --dry-run      show what would happen, change nothing
#    ./uninstall.sh --yes          do not ask
#    ./uninstall.sh --no-restore   take Remanso out and bring nothing back: you are left
#                                  without a desktop configuration (asks for a word)
#    ./uninstall.sh --lang es|en   language
# ==================================================
set -Eeuo pipefail
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
: "${HOME:?}"; CFG="${XDG_CONFIG_HOME:-$HOME/.config}"; EST="${XDG_STATE_HOME:-$HOME/.local/state}/alejodots"
SI=0; SIM=0; VOLVER=1
IDI="$(cat "$CFG/alejodots/language" 2>/dev/null || true)"; IDI="${IDI:-${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}}"
t() { if [[ "$IDI" == es* ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
while (( $# )); do case "$1" in
  --yes|-y) SI=1 ;; --dry-run) SIM=1 ;; --no-restore) VOLVER=0 ;;
  --lang) IDI="${2:-}"; [[ "$IDI" == es || "$IDI" == en ]] || { echo "--lang es|en"; exit 2; }; shift ;;
  -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
  *) echo "$(t "Opción desconocida" "Unknown option"): $1"; exit 2 ;; esac; shift; done
[[ $EUID -ne 0 || -n "${CI:-}" ]] || { echo "$(t "No lo corras con sudo." "Do not run it with sudo.")"; exit 1; }
[[ -d "$CFG/alejodots" ]] || { echo "$(t "Remanso no está instalado aquí." "Remanso is not installed here.")"; exit 1; }

carpetas=(hypr waybar rofi swaync wlogout quickshell kitty fastfetch fontconfig alejodots)
if [[ -s "$EST/bin" ]]; then mapfile -t bins < "$EST/bin"; else bins=(); for f in "$AQUI"/bin/*; do bins+=("$(basename "$f")"); done; fi
if [[ -s "$EST/units" ]]; then mapfile -t unid < "$EST/units"; else unid=(); for f in "$AQUI"/config/systemd/user/*.service; do unid+=("$(basename "$f")"); done; fi

# ---------- 1. Qué respaldo devolver ----------
B=""
if (( VOLVER )); then
  if [[ -s "$EST/original" ]]; then B="$(cat "$EST/original")"
  else for b in "$CFG"/_alejodots_backup_*/; do if [[ -d "$b" ]]; then B="${b%/}"; fi; break; done; fi
  if [[ -z "$B" || ! -d "$B" ]]; then
    echo "$(t "No encuentro el respaldo de lo que tenías antes. No cambié nada." "I can't find the backup of what you had before. Nothing was changed.")"
    exit 1
  fi
fi
X="$CFG/_alejodots_removed_$(date +%Y%m%d-%H%M%S)"

echo "$(t "Se aparta a" "Moved to"): $X"
for d in "${carpetas[@]}"; do if [[ -e "$CFG/$d" || -L "$CFG/$d" ]]; then echo "  $CFG/$d"; fi; done
if [[ -n "$B" ]]; then echo "$(t "Vuelve desde" "Brought back from"): $B"; for d in "${carpetas[@]}"; do if [[ -e "$B/$d" || -L "$B/$d" ]]; then echo "  $d"; fi; done; fi
if (( SIM )); then echo "$(t "Simulación: no se cambió nada." "Dry run: nothing was changed.")"; exit 0; fi
if (( ! VOLVER )); then
  palabra="$(t QUITAR REMOVE)"; r=""
  echo "$(t "OJO: no volverá nada. Te quedas sin configuración de escritorio." "WARNING: nothing will be brought back. You are left without a desktop configuration.")"
  if [[ -t 0 ]]; then read -rp "$(t "Para seguir escribe" "To continue type") $palabra: " r; fi
  [[ "$r" == "$palabra" ]] || { echo "$(t "Cancelado: no se cambió nada." "Cancelled: nothing was changed.")"; exit 1; }
elif (( ! SI )); then
  r=""; if [[ -t 0 ]]; then read -rp "$(t "¿Sigo? [s/N] " "Continue? [y/N] ")" r; fi
  [[ "$r" == [sSyY]* ]] || { echo "$(t "Cancelado: no se cambió nada." "Cancelled: nothing was changed.")"; exit 1; }
fi

# ---------- 2. Copia completa del respaldo antes de mover nada ----------
P="$(mktemp -d "$CFG/_alejodots_restore.XXXXXX")"; trap 'rm -rf "${P:?}"' EXIT
mkdir "$P/bin" "$P/systemd-user"
if [[ -n "$B" ]] && ! cp -a "$B/." "$P/"; then
  echo "$(t "No pude leer el respaldo completo. No cambié nada." "Could not read the whole backup. Nothing was changed.")"; exit 1
fi

# ---------- 3. Cambio ----------
trap 'echo "$(t "Se detuvo a medias. Nada se borró: está en" "It stopped halfway. Nothing was deleted: it is in") $X. $(t "Puedes repetirlo." "You can run it again.")"' ERR
mkdir -p "$X/bin" "$X/systemd-user"
for u in "${unid[@]}"; do if [[ ! -e "$P/systemd-user/$u" ]]; then systemctl --user disable --now "$u" >/dev/null 2>&1 || true; fi; done
aparta() { if [[ -e "$1" || -L "$1" ]]; then mv "$1" "$2"; fi; }
vuelve() { if [[ -e "$1" || -L "$1" ]]; then mkdir -p "$(dirname "$2")"; mv "$1" "$2"; fi; }
for b in "${bins[@]}"; do aparta "$HOME/.local/bin/$b" "$X/bin/"; vuelve "$P/bin/$b" "$HOME/.local/bin/$b"; done
for u in "${unid[@]}"; do aparta "$CFG/systemd/user/$u" "$X/systemd-user/"; vuelve "$P/systemd-user/$u" "$CFG/systemd/user/$u"; done
for d in "${carpetas[@]}"; do aparta "$CFG/$d" "$X/$d"; vuelve "$P/$d" "$CFG/$d"; done     # alejodots va de último: mientras exista, se puede repetir
aparta "${XDG_CACHE_HOME:-$HOME/.cache}/alejodots" "$X/cache"
aparta "${XDG_STATE_HOME:-$HOME/.local/state}/heat-monitor" "$X/heat-monitor"
if [[ -s "$EST/gsettings" ]] && command -v gsettings >/dev/null; then
  while read -r k v; do      # solo si el tema sigue siendo el que puso Remanso
    case "$(gsettings get org.gnome.desktop.interface "$k" 2>/dev/null || true)" in
      *prefer-dark*|*Flat-Remix-GTK-Blue-Dark*|*Flat-Remix-Blue-Dark*|*alejo-dots*) if [[ -n "$v" ]]; then gsettings set org.gnome.desktop.interface "$k" "$v" 2>/dev/null || true; fi ;;
    esac
  done < "$EST/gsettings"
fi
# Las carpetas de color: si el tema sigue puesto (no había registro), queda el original
if command -v gsettings >/dev/null && [[ "$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null || true)" == *alejo-dots* ]]; then gsettings set org.gnome.desktop.interface icon-theme Flat-Remix-Blue-Dark 2>/dev/null || true; fi
if command -v gsettings >/dev/null && [[ "$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null || true)" == *alejo-dots* ]]; then gsettings set org.gnome.desktop.interface gtk-theme Flat-Remix-GTK-Blue-Dark 2>/dev/null || true; fi
aparta "${XDG_DATA_HOME:-$HOME/.local/share}/icons/alejo-dots" "$X/folder-icons"
aparta "${XDG_DATA_HOME:-$HOME/.local/share}/themes/alejo-dots" "$X/window-theme"
aparta "${XDG_DATA_HOME:-$HOME/.local/share}/fonts/remanso" "$X/fonts"
aparta "${XDG_DATA_HOME:-$HOME/.local/share}/alejodots/profundidad" "$X/profundidad"   # la hora detrás del personaje (remanso profundidad)
rmdir "${XDG_DATA_HOME:-$HOME/.local/share}/alejodots" 2>/dev/null || true
aparta "$CFG/btop/themes/remanso.theme" "$X/btop-remanso.theme"
rmdir "$CFG/btop/themes" "$CFG/btop" 2>/dev/null || true
systemctl --user daemon-reload >/dev/null 2>&1 || true
aparta "$EST" "$X/record"
trap - ERR

# Las pantallas de inicio y de arranque se instalan aparte, con sudo: aquí solo se dice cómo quitarlas
RAIZ="${REMANSO_RAIZ:-}"
pantallas=()
[[ -d "$RAIZ/usr/share/sddm/themes/remanso" ]] && pantallas+=("sudo bash \"$AQUI/installer/sddm-remanso.sh\" --quitar")
[[ -d "$RAIZ/usr/share/plymouth/themes/remanso" ]] && pantallas+=("sudo bash \"$AQUI/installer/plymouth-remanso.sh\" --quitar")

if [[ "$IDI" == es* ]]; then cat <<FIN
Listo. Cierra sesión para terminar.
  Lo que saqué está en: $X
  No quité programas, fondos ni servicios del sistema (Bluetooth, red, pantalla de inicio).
FIN
else cat <<FIN
Done. Log out to finish.
  What was taken out is in: $X
  Programs, wallpapers and system services (Bluetooth, network, login screen) were not removed.
FIN
fi
if (( ${#pantallas[@]} )); then
  echo "  $(t 'Las pantallas de inicio y de arranque de Remanso siguen puestas. Para quitarlas:' 'The Remanso login and boot screens are still on. To take them off:')"
  printf '    %s\n' "${pantallas[@]}"
fi
