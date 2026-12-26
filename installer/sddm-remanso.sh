#!/usr/bin/env bash
# Instala el tema SDDM "Remanso" (Qt6, cero blur) y lo activa en /etc/sddm.conf.d/remanso.conf.
# Uso:
#   sudo bash installer/sddm-remanso.sh
#   sudo bash installer/sddm-remanso.sh --sync-wallpaper
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$REPO/sddm/remanso"
DST="/usr/share/sddm/themes/remanso"
CONF="/etc/sddm.conf.d/remanso.conf"

if (( EUID != 0 )); then
  echo "Este script requiere permisos de administrador:"
  echo "  sudo bash \"$REPO/installer/sddm-remanso.sh\" ${*:-}"
  exit 1
fi

[[ -f "$SRC/Main.qml" && -f "$SRC/metadata.desktop" ]] || { echo "No se encontró el tema en $SRC"; exit 1; }

mkdir -p "$DST" /etc/sddm.conf.d
cp -a "$SRC/." "$DST/"

if [[ "${1:-}" == "--sync-wallpaper" ]]; then
  USER_HOME="$(getent passwd "${SUDO_USER:-$USER}" | cut -d: -f6)"
  IMG="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("image",""))' "$USER_HOME/.config/alejodots/colors.json" 2>/dev/null || true)"
  if [[ -n "$IMG" && -f "$IMG" ]]; then
    cp -f "$IMG" "$DST/background.png"
    echo "Fondo sincronizado desde: $IMG"
  else
    echo "Aviso: no se encontró fondo actual en colors.json; se mantiene background.png del tema."
  fi
fi

chmod -R a+rX "$DST"
cat > "$CONF" << 'EOF'
[Theme]
Current=remanso
EOF

# /etc/sddm.conf tiene mayor prioridad que /etc/sddm.conf.d/*.conf según man sddm.conf
if [[ -f /etc/sddm.conf ]] && grep -qE '^\s*Current=' /etc/sddm.conf; then
  if [[ ! -f /etc/sddm.conf.bak ]]; then
    cp -a /etc/sddm.conf /etc/sddm.conf.bak
    echo "Respaldo creado: /etc/sddm.conf.bak"
  fi
  sed -i 's|^\(\s*Current\s*=\).*|\1remanso|' /etc/sddm.conf
  echo "Actualizado Current=remanso en /etc/sddm.conf"
fi

echo "Tema SDDM 'remanso' instalado en $DST"
echo "Configuración escrita en $CONF"
echo "Para previsualizar sin cerrar sesión:"
echo "  sddm-greeter-qt6 --test-mode --theme $DST"
