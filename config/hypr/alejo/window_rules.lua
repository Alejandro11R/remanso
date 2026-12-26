-- ==================================================
--  Reglas de ventanas de Remanso. Las tuyas van en custom/window_rules.lua
-- ==================================================
local apply_window_rule = alejo.window_rule

apply_window_rule({
  name = "Picture-in-Picture",
  match = {
    title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)$",
  },
  float = true,
  pin = true,
  size = "420 236",
  move = "(monitor_w-436) (monitor_h-252)",
  keep_aspect_ratio = true,
  no_dim = true,
  opacity = "1.0 1.0",
})

apply_window_rule({
  name = "System Mixers and Bluetooth",
  match = {
    class = "^(pavucontrol|org.pulseaudio.pavucontrol|blueman-manager|nm-connection-editor|qalculate-gtk)$",
  },
  float = true,
  center = true,
})

-- Modo Estudio & Lectura: Apps de lectura/documentos en monitor vertical (Workspace 3)
apply_window_rule({
  name = "Document Reading on Vertical Monitor",
  match = {
    class = "^(org.pwmt.zathura|zathura|evince|okular)$",
  },
  workspace = "3",
})

-- Monitoreo de Recursos en monitor vertical (Workspace 4)
apply_window_rule({
  name = "System Monitor on Vertical Monitor",
  match = {
    title = "^(btop|htop)$",
  },
  workspace = "4",
})

-- kitty pone su propia transparencia según el nivel de efectos (alejodots/kitty.conf): solo el fondo,
-- el texto queda nítido. Esta regla anula la opacidad de ventana que base/ da a las terminales.
apply_window_rule({
  name = "alejo-kitty-own-opacity",
  match = {
    class = "^(kitty|kitty-dropterm)$",
  },
  opacity = "1.0 1.0",
})

-- macOS Quick Look File Previewer (SUPER + Y)
apply_window_rule({
  name = "Quick Look Viewer",
  match = {
    class = "^(kitty-quicklook)$",
  },
  float = true,
  center = true,
})

-- Diálogos del sistema y selectores de archivo: siempre flotantes y cómodos
apply_window_rule({
  name = "System Dialogs and File Pickers",
  match = {
    class = "^(xdg-desktop-portal-gtk|file-roller|org\\.gnome\\.FileRoller|nwg-look|qt6ct)$",
  },
  float = true,
  center = true,
  size = "(monitor_w*0.65) (monitor_h*0.65)",
})

apply_window_rule({
  name = "Localized Save and Open Dialogs",
  match = {
    title = "^(Abrir|Guardar|Guardar como|Seleccionar archivo|Open File|Save File).*$",
  },
  float = true,
  center = true,
  size = "(monitor_w*0.65) (monitor_h*0.65)",
})

-- Fidelidad de color y sin atenuación en video y diseño
apply_window_rule({
  name = "Media and Design Color Fidelity",
  match = {
    class = "^(mpv|vlc|gimp|org\\.inkscape\\.Inkscape|com\\.obsproject\\.Studio)$",
  },
  opacity = "1.0 1.0",
  no_dim = true,
  idle_inhibit = "fullscreen",
})
