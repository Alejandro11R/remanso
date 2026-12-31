#!/usr/bin/env bash
# Arranca la barra al iniciar sesión: la Isla o Waybar, la que uses.
# Antes espera (5 segundos como mucho) los portales: sin ellos, la barra tarda en salir.
vars=(WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP XDG_SESSION_TYPE XDG_DATA_DIRS)
if command -v systemctl >/dev/null; then
  sleep 1
  systemctl --user import-environment "${vars[@]}" 2>/dev/null
  dbus-update-activation-environment --systemd "${vars[@]}" 2>/dev/null
  systemctl --user stop xdg-desktop-portal-gtk.service 2>/dev/null   # vuelve solo cuando alguien lo pide
  timeout 5 systemctl --user restart xdg-desktop-portal-hyprland.service xdg-desktop-portal.service 2>/dev/null
fi
exec "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/barra.sh" iniciar
