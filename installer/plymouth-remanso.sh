#!/usr/bin/env bash
# Instala el tema Plymouth "Remanso" (arranque obsidiana minimalista).
# Uso: sudo bash installer/plymouth-remanso.sh
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO/plymouth/remanso"
DST="/usr/share/plymouth/themes/remanso"

if (( EUID != 0 )); then
  echo "Este script requiere permisos de administrador:"
  echo "  sudo bash \"$REPO/installer/plymouth-remanso.sh\""
  exit 1
fi

[[ -f "$SRC/remanso.plymouth" && -f "$SRC/remanso.script" ]] || { echo "No se encontró el tema en $SRC"; exit 1; }

mkdir -p "$DST"
cp -a "$SRC/." "$DST/"
chmod -R a+rX "$DST"

if command -v plymouth-set-default-theme >/dev/null 2>&1; then
  plymouth-set-default-theme -R remanso
  echo "Tema Plymouth 'remanso' activado y initramfs actualizado."
else
  mkdir -p /etc/plymouth
  printf '[Daemon]\nTheme=remanso\n' > /etc/plymouth/plymouthd.conf
  echo "Tema copiado en $DST y seleccionado en /etc/plymouth/plymouthd.conf."
  echo "Recuerda regenerar tu initramfs (ej. sudo mkinitcpio -P o sudo dracut --force)."
fi
