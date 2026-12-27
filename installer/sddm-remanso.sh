#!/usr/bin/env bash
# Instala el tema SDDM "Remanso" (Qt6, cero blur) y lo activa en /etc/sddm.conf.d/remanso.conf.
# Uso:
#   sudo bash installer/sddm-remanso.sh
#   sudo bash installer/sddm-remanso.sh --sync-wallpaper
#   sudo bash installer/sddm-remanso.sh --quitar     (vuelve la pantalla de inicio que tenías)
# Además deja un Xsetup (installer/sddm-pantallas.py) para que, antes de la pantalla de inicio, cada pantalla
# tenga su modo, su giro y su lugar, como en tu escritorio (~/.config/hypr/monitors.lua). Sin él, X las enciende
# todas a una resolución común, una encima de la otra, y la pantalla de inicio se ve corrida a una esquina.
# Si cambias tus pantallas, vuelve a correr este script.
# REMANSO_RAIZ es solo para las pruebas: instala en esa carpeta en vez de en el sistema.
# REMANSO_MONITORES también: el monitors.lua que se lee.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RAIZ="${REMANSO_RAIZ:-}"
SRC="$REPO/sddm/remanso"
DST="$RAIZ/usr/share/sddm/themes/remanso"
CONF="$RAIZ/etc/sddm.conf.d/remanso.conf"
PRINCIPAL="$RAIZ/etc/sddm.conf"
ANTES="$RAIZ/etc/sddm.conf.d/.remanso-antes"   # el Current= que había en sddm.conf antes de Remanso

if (( EUID != 0 )) && [[ -z "$RAIZ" ]]; then
  echo "Este script requiere permisos de administrador:"
  echo "  sudo bash \"$REPO/installer/sddm-remanso.sh\" ${*:-}"
  exit 1
fi

if [[ "${1:-}" == "--quitar" ]]; then
  rm -f "$CONF"
  if [[ -f "$PRINCIPAL" ]] && grep -qE '^\s*Current\s*=\s*remanso\s*$' "$PRINCIPAL"; then
    previo="$(cat "$ANTES" 2>/dev/null || true)"
    sed -i "s|^\(\s*Current\s*=\).*|\1${previo}|" "$PRINCIPAL"
    echo "En $PRINCIPAL vuelve Current=${previo:-(el tema por defecto)}"
  fi
  rm -f "$ANTES"
  rm -rf "$DST"
  echo "Tema SDDM 'remanso' quitado. La próxima vez que entres verás la pantalla de inicio que tenías."
  exit 0
fi

[[ -f "$SRC/Main.qml" && -f "$SRC/metadata.desktop" ]] || { echo "No se encontró el tema en $SRC"; exit 1; }

mkdir -p "$DST" "$(dirname "$CONF")"
cp -a "$SRC/." "$DST/"

USER_HOME="$(getent passwd "${SUDO_USER:-${USER:-}}" 2>/dev/null | cut -d: -f6 || true)"
if [[ "${1:-}" == "--sync-wallpaper" ]]; then
  IMG="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("image",""))' "$USER_HOME/.config/alejodots/colors.json" 2>/dev/null || true)"
  if [[ -n "$IMG" && -f "$IMG" ]]; then
    cp -f "$IMG" "$DST/background.png"
    echo "Fondo sincronizado desde: $IMG"
  else
    echo "Aviso: no se encontró fondo actual en colors.json; se mantiene background.png del tema."
  fi
fi

# Las pantallas como en el escritorio (si no se puede leer monitors.lua, la interna de principal y las demás a su derecha)
MONITORES="${REMANSO_MONITORES:-${USER_HOME:+$USER_HOME/.config/hypr/monitors.lua}}"
XSETUP=/usr/share/sddm/themes/remanso/Xsetup
# El DisplayCommand que ya había (por ejemplo el de NVIDIA, que conecta la tarjeta de video): se sigue corriendo
antes=""
for f in "$RAIZ"/etc/sddm.conf.d/*.conf "$PRINCIPAL"; do
  [[ -f "$f" && "$f" != "$CONF" ]] || continue
  v="$(sed -n 's/^[[:space:]]*DisplayCommand[[:space:]]*=[[:space:]]*//p' "$f" | tail -n1)"
  if [[ -n "$v" && "$v" != "$XSETUP" ]]; then antes="$v"; fi
done
if [[ -f "$PRINCIPAL" ]] && grep -qE '^[[:space:]]*DisplayCommand[[:space:]]*=' "$PRINCIPAL"; then
  echo "Aviso: $PRINCIPAL ya tiene su propio DisplayCommand y gana sobre el de Remanso: las pantallas de la pantalla de inicio quedan como están."
fi
python3 "$REPO/installer/sddm-pantallas.py" "$MONITORES" "$RAIZ" "$antes" > "$DST/Xsetup"
chmod 755 "$DST/Xsetup"

chmod -R a+rX "$DST"
cat > "$CONF" << 'EOF'
[Theme]
Current=remanso

[X11]
DisplayCommand=/usr/share/sddm/themes/remanso/Xsetup
EOF

# /etc/sddm.conf tiene mayor prioridad que /etc/sddm.conf.d/*.conf según man sddm.conf
if [[ -f "$PRINCIPAL" ]] && grep -qE '^\s*Current=' "$PRINCIPAL"; then
  if [[ ! -f "$PRINCIPAL.bak" ]]; then
    cp -a "$PRINCIPAL" "$PRINCIPAL.bak"
    echo "Respaldo creado: $PRINCIPAL.bak"
  fi
  actual="$(sed -n 's|^\s*Current\s*=\s*\(.*\)$|\1|p' "$PRINCIPAL" | head -n1 | tr -d '[:space:]')"
  if [[ "$actual" != remanso ]]; then printf '%s\n' "$actual" > "$ANTES"; fi
  sed -i 's|^\(\s*Current\s*=\).*|\1remanso|' "$PRINCIPAL"
  echo "Actualizado Current=remanso en $PRINCIPAL"
fi

echo "Tema SDDM 'remanso' instalado en $DST"
echo "Configuración escrita en $CONF"
echo "Para quitarlo: sudo bash \"$REPO/installer/sddm-remanso.sh\" --quitar"
echo "Para previsualizar sin cerrar sesión:"
echo "  sddm-greeter-qt6 --test-mode --theme $DST"
