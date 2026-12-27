#!/usr/bin/env bash
# ==================================================
#  Remanso: downloads the newest version and installs it
#  It makes a backup first and keeps the files you edited.
#
#    ./update.sh                  shows what is new and asks
#    ./update.sh --dry-run        only shows what is new
#    ./update.sh --yes            does not ask
#    ./update.sh --no-packages    configuration only
#    ./update.sh --reset          replaces the files you edited too
#    ./update.sh --lang es|en     language
#  If Hyprland rejects the new configuration, yours comes back by itself.
# ==================================================
set -euo pipefail
main() {      # everything in a function: git replaces this file while it runs
  local AQUI CFG EST IDI SI=0 SIM=0 pasa=() r="" aqui alla
  AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  : "${HOME:?}"; CFG="${XDG_CONFIG_HOME:-$HOME/.config}"; EST="${XDG_STATE_HOME:-$HOME/.local/state}/alejodots"
  IDI="$(cat "$CFG/alejodots/language" 2>/dev/null || true)"; IDI="${IDI:-${LC_ALL:-${LC_MESSAGES:-${LANG:-en}}}}"
  t() { if [[ "$IDI" == es* ]]; then printf '%s' "$1"; else printf '%s' "$2"; fi; }
  no() { echo "$(t "$1" "$2")"; exit 1; }
  while (( $# )); do case "$1" in
    --yes|-y) SI=1 ;; --dry-run) SIM=1 ;; --no-packages|--reset) pasa+=("$1") ;;
    --lang) IDI="${2:-}"; [[ "$IDI" == es || "$IDI" == en ]] || { echo "--lang es|en"; exit 2; }; pasa+=(--lang "$IDI"); shift ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "$(t "Opción desconocida" "Unknown option"): $1"; exit 2 ;; esac; shift; done
  [[ $EUID -ne 0 ]] || no "No lo corras con sudo." "Do not run it with sudo."
  if [[ -z "${PERFIL:-}" && -f "$AQUI/installer/.personal" && "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" == "$(cat "$AQUI/installer/.personal")" ]]; then
    no "Este es el equipo del autor: aquí se usa ./sync.sh." "This is the author's machine: use ./sync.sh here."
  fi
  [[ -d "$CFG/alejodots" ]] || no "Remanso no está instalado. Usa ./install.sh" "Remanso is not installed. Use ./install.sh"
  cd "$AQUI"
  command -v git >/dev/null || no "Falta git." "git is missing."
  [[ "$(git rev-parse --show-toplevel 2>/dev/null)" == "$AQUI" ]] || no "Esta carpeta no se descargó con git clone: no se puede actualizar." "This folder was not downloaded with git clone: it can't be updated."
  [[ -z "$(git status --porcelain --untracked-files=no)" ]] || no "Cambiaste archivos en esta carpeta. Guárdalos (git commit) o deshazlos y repite. No toqué nada." "You changed files in this folder. Save them (git commit) or undo them, then try again. Nothing was touched."
  git rev-parse -q --verify '@{u}' >/dev/null 2>&1 || no "Esta rama no está unida a ninguna en internet." "This branch does not follow one on the internet."
  GIT_TERMINAL_PROMPT=0 git fetch -q 2>/dev/null || no "No pude conectarme. No cambié nada." "Could not connect. Nothing was changed."
  git merge-base --is-ancestor HEAD '@{u}' || no "Esta copia tiene cambios propios: únelos a mano con git. No toqué nada." "This copy has its own changes: merge them by hand with git. Nothing was touched."
  aqui="$(git rev-parse HEAD)"; alla="$(git rev-parse '@{u}')"
  if [[ "$aqui" == "$alla" && "$(cat "$EST/commit" 2>/dev/null)" == "$aqui" ]]; then echo "$(t "No hay nada nuevo." "Nothing new.")"; exit 0; fi
  echo "$(t "Cambios nuevos:" "What is new:")"; git --no-pager log --format='  %cs  %s' "$aqui..$alla"
  if [[ "$aqui" == "$alla" ]]; then echo "  $(t "(ya descargado, falta instalarlo)" "(already downloaded, not installed yet)")"; fi
  if (( SIM )); then echo "$(t "Simulación: no se cambió nada." "Dry run: nothing was changed.")"; exit 0; fi
  if (( ! SI )); then
    if [[ -t 0 ]]; then read -rp "$(t "¿Actualizo? [s/N] " "Update? [y/N] ")" r; fi
    [[ "$r" == [sSyY]* ]] || no "Cancelado: no se cambió nada." "Cancelled: nothing was changed."
  fi
  git merge -q --ff-only '@{u}'
  # Si la configuración nueva no pasa la revisión de Hyprland, install.sh devuelve la tuya y sale con 3:
  # aquí la carpeta vuelve también a la versión que tenías, y la próxima vez se intenta de nuevo.
  local rc=0
  REMANSO_VOLVER_SI_FALLA=1 bash "$AQUI/install.sh" "${pasa[@]}" || rc=$?
  if (( rc == 3 )); then
    git reset -q --keep "$aqui" && echo "$(t "  Esta carpeta también volvió a tu versión. Cuando se arregle, remanso actualizar lo intenta otra vez." "  This folder went back to your version too. Once it is fixed, remanso update tries again.")"
  fi
  return "$rc"
}
main "$@"; exit
