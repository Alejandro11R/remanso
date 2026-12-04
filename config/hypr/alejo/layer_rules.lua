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
  animation = "popin 85%",
})

-- SwayNC control center / notifications
apply_layer_rule({
  name = "swaync-cyber-glass",
  match = { namespace = "swaync-notification-window" },
  blur = true,
  ignore_alpha = 0.2,
  animation = "slide",
})

apply_layer_rule({
  name = "swaync-cc-cyber-glass",
  match = { namespace = "swaync-control-center" },
  blur = true,
  ignore_alpha = 0.2,
  animation = "slide",
})
