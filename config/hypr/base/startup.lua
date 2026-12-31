-- Lo que se abre al entrar. Lo tuyo va en custom/startup.lua
local S = "@HOME@/.config/hypr/scripts/"
local con_waybar = '[ "$(@HOME@/.config/hypr/UserScripts/barra.sh modo 2>/dev/null)" = waybar ] && exec '   -- la barra de Remanso ya trae red y Bluetooth

for _, orden in ipairs({
  -- systemd y D-Bus tienen que saber en qué pantalla están
  "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP || systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
  S .. "Polkit.sh",                                            -- la ventana de contraseña
  "@HOME@/.config/hypr/UserScripts/notificaciones.sh",
  S .. "WaybarStartup.sh",
  con_waybar .. "nm-applet",
  con_waybar .. "blueman-applet",
  "sleep 0.3; @HOME@/.config/hypr/UserScripts/cursor.sh aplicar",
  "sleep 2; " .. S .. "WallpaperDaemon.sh",
  "hypridle",
  S .. "Hyprsunset.sh init",
  S .. "LuaAutoReload.sh",
  "wl-paste --type text --watch cliphist store",               -- el portapapeles recuerda
  "wl-paste --type image --watch cliphist store",
  "@HOME@/.config/hypr/UserScripts/isla-musica.sh",      -- la canción nueva aparece en la Isla
  "@HOME@/.config/hypr/UserScripts/escritorio-vigia.sh", -- los widgets, solo con el escritorio vacío
  "@HOME@/.config/hypr/UserScripts/bienvenida.sh",       -- el recorrido de la primera vez
  "sleep 8; @HOME@/.config/hypr/UserScripts/mundos-hora.py iniciar",
}) do alejo.exec_once(orden) end

hl.on("hyprland.start", function() alejo.ventanas.desplegable("kitty", true) end)   -- la terminal desplegable espera escondida
-- Al girar una pantalla, su fondo pasa a la versión vertical o vuelve a la horizontal
hl.on("monitor.layout_changed", function() hl.exec_cmd("@HOME@/.config/hypr/scripts/WallpaperDaemon.sh giro") end)
