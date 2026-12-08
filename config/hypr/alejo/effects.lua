-- ==================================================
--  alejo dots: nivel de efectos (ahorro, equilibrado o completo)
--  Lo elige el instalador según el equipo y se cambia con «alejo efectos».
--  Equilibrado es lo de alejo/decorations.lua y alejo/animations.lua, pensado para un Celeron.
--  El cuidado del calor y de la batería bajan los efectos desde cualquier nivel.
-- ==================================================
local config = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
local f = io.open(config .. "/alejodots/effects", "r")
local nivel = f and f:read("*l") or "equilibrado"
if f then f:close() end

if nivel == "ahorro" then
  -- Para equipos muy justos: nada que dibujar de más
  hl.config({
    decoration = { blur = { enabled = false }, shadow = { enabled = false }, dim_inactive = false },
    animations = { enabled = false },
    misc = { render_unfocused_fps = 10 },
  })
elseif nivel == "completo" then
  -- Para equipos con más fuerza: un desenfoque que deja ver las ventanas de atrás, sombras grandes y animaciones con rebote
  hl.config({
    decoration = {
      inactive_opacity = 0.94,
      shadow = { range = 20, render_power = 3 },
      blur = { size = 7, passes = 3, xray = false },
    },
    misc = { render_unfocused_fps = 30 },
  })
  hl.curve("rebote", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
  hl.curve("suave", { type = "bezier", points = { { 0.25, 0.1 }, { 0.25, 1.0 } } })
  hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "rebote", style = "popin 80%" })
  hl.animation({ leaf = "windowsOut", enabled = true, speed = 4, bezier = "suave", style = "popin 80%" })
  hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "rebote", style = "slide" })
  for _, leaf in ipairs({ "workspaces", "workspacesIn", "workspacesOut" }) do
    hl.animation({ leaf = leaf, enabled = true, speed = 5, bezier = "suave", style = "slide" })
  end
  hl.animation({ leaf = "layersIn", enabled = true, speed = 3.5, bezier = "rebote", style = "popin 85%" })
end
