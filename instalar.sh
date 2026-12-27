#!/usr/bin/env bash
# ==================================================
#  Remanso: install with one line
#
#    curl -fsSL https://alejandro11r.github.io/remanso/instalar | bash
#
#  Downloads Remanso to ~/remanso, shows what would change and asks before
#  installing. Options go after "bash -s --", for example:
#    curl -fsSL https://alejandro11r.github.io/remanso/instalar | bash -s -- --lang en
#
#    --yes            does not ask
#    anything else    goes to install.sh (--no-packages, --dry-run, --lang es|en, --reset)
# ==================================================
# Everything is inside principal(), called on the last line: if the download
# is cut halfway, bash never reaches that line and nothing runs.

principal() {
  set -euo pipefail
  local REPO="${REMANSO_REPO:-https://github.com/Alejandro11R/remanso.git}"
  local DEST="${REMANSO_DIR:-$HOME/remanso}"
  local TTY="${REMANSO_TTY:-/dev/tty}"
  local CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
  local IDI="${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}" si=0 simular=0 a
  local -a opciones=()

  for a in "$@"; do
    case "$a" in
      --yes|--si|-y) si=1 ;;
      --dry-run|--simular) simular=1; opciones+=("$a") ;;
      *) opciones+=("$a") ;;
    esac
  done
  for ((a = 0; a < ${#opciones[@]}; a++)); do
    [[ "${opciones[a]}" == --lang ]] && IDI="${opciones[a+1]:-$IDI}"
  done
  t() { if [[ "$IDI" == es* ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
  paso() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
  hay_teclado() { [[ -r "$TTY" ]] && { : < "$TTY"; } 2>/dev/null; }

  [[ $EUID -ne 0 ]] || { echo "$(t "No lo corras con sudo: el instalador lo pide cuando haga falta." "Do not run it with sudo: the installer asks when needed.")"; exit 1; }
  if command -v pacman >/dev/null; then ins_git=(sudo pacman -S --needed --noconfirm git)
  elif command -v rpm-ostree >/dev/null; then
    echo "$(t "Fedora Atomic (Silverblue, Sway Atomic…) instala programas con rpm-ostree y el instalador de Remanso no sabe hacerlo." "Fedora Atomic (Silverblue, Sway Atomic…) installs programs with rpm-ostree and the Remanso installer cannot do that.")"; exit 1
  elif command -v dnf >/dev/null; then ins_git=(sudo dnf install -y git)
  else echo "$(t "Remanso se instala solo en Arch, CachyOS y Fedora." "Remanso installs itself on Arch, CachyOS and Fedora only.")"; exit 1; fi

  if [[ -d "$CFG/alejodots" ]]; then
    echo "$(t "Remanso ya está instalado aquí. Para traer la versión nueva usa: remanso actualizar" "Remanso is already installed here. To get the new version use: remanso update")"
    exit 0
  fi

  if ! command -v git >/dev/null; then
    paso "$(t "Instalo git, que hace falta para descargar Remanso" "Installing git, needed to download Remanso")"
    if hay_teclado; then "${ins_git[@]}" < "$TTY"; else "${ins_git[@]}"; fi
  fi

  if [[ -e "$DEST" ]]; then
    if [[ -d "$DEST/.git" && "$(git -C "$DEST" remote get-url origin 2>/dev/null)" == *Alejandro11R/* && -f "$DEST/install.sh" ]]; then
      paso "$(t "Ya estaba descargado en $DEST: lo pongo al día" "Already downloaded in $DEST: bringing it up to date")"
      git -C "$DEST" pull --ff-only
    else
      echo "$(t "Ya existe $DEST y no es Remanso. No lo toco: muévelo o elige otra carpeta con REMANSO_DIR=/otra/carpeta." "$DEST already exists and is not Remanso. I leave it alone: move it or pick another folder with REMANSO_DIR=/other/folder.")"
      exit 1
    fi
  else
    paso "$(t "Descargo Remanso en $DEST" "Downloading Remanso to $DEST")"
    git clone --depth 1 "$REPO" "$DEST"
  fi
  cd "$DEST"

  if (( simular )); then
    bash ./install.sh "${opciones[@]}"
    exit 0
  fi
  if (( ! si )); then
    paso "$(t "Esto es lo que cambiaría (todavía no se instala nada)" "This is what would change (nothing is installed yet)")"
    bash ./install.sh --dry-run "${opciones[@]}" < /dev/null
    if ! hay_teclado; then
      echo
      echo "$(t "No hay teclado para preguntarte. Para instalar, corre: cd $DEST && ./install.sh" "There is no keyboard to ask you. To install, run: cd $DEST && ./install.sh")"
      exit 0
    fi
    local r=""
    printf '\n%s [%s/N] ' "$(t "¿Instalo Remanso? Antes se hace un respaldo de tu configuración." "Install Remanso? Your configuration is backed up first.")" "$(t s y)"
    read -r r < "$TTY" || true
    if [[ "$r" != [sSyY]* ]]; then
      echo "$(t "No instalé nada. Cuando quieras: cd $DEST && ./install.sh" "Nothing was installed. Whenever you want: cd $DEST && ./install.sh")"
      exit 0
    fi
  fi
  paso "$(t "Instalo Remanso" "Installing Remanso")"
  if hay_teclado; then bash ./install.sh "${opciones[@]}" < "$TTY"; else bash ./install.sh "${opciones[@]}"; fi
}

principal "$@"
