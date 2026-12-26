#!/usr/bin/env bash
# Instala el tema Plymouth "Remanso" (arranque obsidiana minimalista).
# Uso:
#   sudo bash installer/plymouth-remanso.sh
#   sudo bash installer/plymouth-remanso.sh --quitar     (vuelve la pantalla de arranque que tenías)
# REMANSO_RAIZ es solo para las pruebas: instala en esa carpeta en vez de en el sistema.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RAIZ="${REMANSO_RAIZ:-}"
SRC="$REPO/plymouth/remanso"
DST="$RAIZ/usr/share/plymouth/themes/remanso"
CONF="$RAIZ/etc/plymouth/plymouthd.conf"
ANTES="$RAIZ/etc/plymouth/.remanso-antes"   # el tema que había antes de Remanso

if (( EUID != 0 )) && [[ -z "$RAIZ" ]]; then
  echo "Este script requiere permisos de administrador:"
  echo "  sudo bash \"$REPO/installer/plymouth-remanso.sh\" ${*:-}"
  exit 1
fi

if [[ "${1:-}" == "--quitar" ]]; then
  previo="$(cat "$ANTES" 2>/dev/null || true)"
  if command -v plymouth-set-default-theme >/dev/null 2>&1; then
    if [[ -n "$previo" ]]; then plymouth-set-default-theme -R "$previo"; else plymouth-set-default-theme --reset -R; fi
    echo "Vuelve la pantalla de arranque ${previo:-por defecto} y el initramfs quedó actualizado."
  else
    if [[ -f "$CONF.antes-remanso" ]]; then mv -f "$CONF.antes-remanso" "$CONF"; else rm -f "$CONF"; fi
    echo "Vuelve tu $CONF. Recuerda regenerar tu initramfs (ej. sudo mkinitcpio -P o sudo dracut --force)."
  fi
  rm -f "$ANTES"
  rm -rf "$DST"
  echo "Tema Plymouth 'remanso' quitado."
  exit 0
fi

[[ -f "$SRC/remanso.plymouth" && -f "$SRC/remanso.script" ]] || { echo "No se encontró el tema en $SRC"; exit 1; }

mkdir -p "$DST" "$(dirname "$CONF")"
cp -a "$SRC/." "$DST/"
chmod -R a+rX "$DST"

if command -v plymouth-set-default-theme >/dev/null 2>&1; then
  actual="$(plymouth-set-default-theme 2>/dev/null || true)"
  if [[ -n "$actual" && "$actual" != remanso ]]; then printf '%s\n' "$actual" > "$ANTES"; fi
  plymouth-set-default-theme -R remanso
  echo "Tema Plymouth 'remanso' activado y initramfs actualizado."
else
  if [[ -f "$CONF" && ! -f "$CONF.antes-remanso" ]]; then cp -a "$CONF" "$CONF.antes-remanso"; fi
  printf '[Daemon]\nTheme=remanso\n' > "$CONF"
  echo "Tema copiado en $DST y seleccionado en $CONF."
  echo "Recuerda regenerar tu initramfs (ej. sudo mkinitcpio -P o sudo dracut --force)."
fi
echo "Para quitarlo: sudo bash \"$REPO/installer/plymouth-remanso.sh\" --quitar"
