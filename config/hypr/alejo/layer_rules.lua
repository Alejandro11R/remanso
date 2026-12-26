-- ==================================================
--  Barra, menús y avisos. Lo tuyo va en custom/layer_rules.lua
-- ==================================================
local apply_layer_rule = alejo.layer_rule

-- Waybar: frosted glass blur
apply_layer_rule({
  name = "waybar-cyber-glass",
  match = { namespace = "waybar" },
  blur = true,
  ignore_alpha = 0.35,
  animation = "slide",
})

-- Rofi: frosted glass blur
apply_layer_rule({
  name = "rofi-cyber-glass",
  match = { namespace = "rofi" },
  blur = true,
  ignore_alpha = 0.2,
  animation = "fade",
})

-- SwayNC control center / notifications
apply_layer_rule({
  name = "swaync-cyber-glass",
  match = { namespace = "swaync-notification-window" },
  blur = true,
  ignore_alpha = 0.2,
  animation = "fade",
})

apply_layer_rule({
  name = "swaync-cc-cyber-glass",
  match = { namespace = "swaync-control-center" },
  blur = true,
  ignore_alpha = 0.2,
  animation = "fade",
})

-- Capas nativas de Remanso (vidrio falso ligero: sin desenfoque GPU)
apply_layer_rule({
  name = "remanso-barra-crisp",
  match = { namespace = "remanso-barra" },
  blur = false,
  no_anim = true,
})

apply_layer_rule({
  name = "remanso-isla-crisp",
  match = { namespace = "remanso-isla" },
  blur = false,
})

apply_layer_rule({
  name = "alejo-cuentagotas-instant",
  match = { namespace = "alejo-cuentagotas" },
  blur = false,
  no_anim = true,
})

apply_layer_rule({
  name = "alejo-overlays-fade",
  match = { namespace = "^(alejo-lanzador|alejo-sesion|alejo-personalizar|alejo-fondos)$" },
  blur = false,
  animation = "fade",
})
