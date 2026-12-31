#!/usr/bin/env bash
# La ventana que pide tu contraseña cuando un programa necesita permisos.
# Solo puede haber una: dos se pelean al registrarse y la que pierde se cierra con error.
# Si el sistema ya la trae como servicio, la arranca él
S=hyprpolkitagent.service
systemctl --user is-enabled --quiet $S 2>/dev/null && systemctl --user start $S 2>/dev/null && exit 0
pgrep -u "$UID" -f 'hyprpolkitagent|xfce-polkit|polkit-(gnome|kde|mate)-authentication-agent-1' >/dev/null && exit 0

# Cada sistema la guarda en un sitio: Arch, Fedora y Debian
for a in "/usr/lib/hyprpolkitagent/hyprpolkitagent" "/usr/libexec/hyprpolkitagent" "/usr/lib/hyprpolkitagent" \
  "/usr/lib/xfce-polkit/xfce-polkit" "/usr/libexec/xfce-polkit" "/usr/bin/xfce-polkit" \
  "/usr/lib/mate-polkit/polkit-mate-authentication-agent-1" "/usr/libexec/polkit-mate-authentication-agent-1" \
  "/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1" "/usr/libexec/polkit-gnome-authentication-agent-1" \
  "/usr/lib/polkit-kde-authentication-agent-1" "/usr/libexec/polkit-kde-authentication-agent-1"; do
  [[ -f "$a" && -x "$a" ]] && exec "$a"
done
echo "No password window found: install hyprpolkitagent" >&2
exit 1
