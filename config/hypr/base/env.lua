-- Lo que necesitan saber los programas al abrirse. Lo de tu equipo (idioma, gráfica) va en custom/env.lua
local env = {
  -- La sesión
  XDG_CURRENT_DESKTOP = "Hyprland", XDG_SESSION_DESKTOP = "Hyprland", XDG_SESSION_TYPE = "wayland",
  -- Wayland primero; X11 solo para quien no puede
  GDK_BACKEND = "wayland,x11,*", QT_QPA_PLATFORM = "wayland;xcb", ELECTRON_OZONE_PLATFORM_HINT = "auto",
  -- Las ventanas de Qt: sus colores salen de qt6ct, y sin barra de título propia
  QT_QPA_PLATFORMTHEME = "qt6ct", QT_STYLE_OVERRIDE = "Fusion", QT_QUICK_CONTROLS_STYLE = "Basic",
  QT_WAYLAND_DISABLE_WINDOWDECORATION = "1", QT_AUTO_SCREEN_SCALE_FACTOR = "1",
  -- GTK 4 dibuja con OpenGL: con Vulkan gasta más memoria en las gráficas integradas
  GSK_RENDERER = "ngl",
  -- El cursor con el que se entra; UserScripts/cursor.sh pone el que elegiste
  XCURSOR_THEME = "Bibata-Modern-Ice", XCURSOR_SIZE = "24", HYPRCURSOR_THEME = "Bibata-Modern-Ice", HYPRCURSOR_SIZE = "24",
}
for nombre, valor in pairs(env) do hl.env(nombre, valor) end
