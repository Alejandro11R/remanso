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
