-- ==================================================
--  Remanso: nivel de efectos (ahorro, equilibrado o completo)
--  Lo elige el instalador según el equipo y se cambia con «remanso efectos».
--  Equilibrado es lo de alejo/decorations.lua y alejo/animations.lua, pensado para un Celeron.
--  El cuidado del calor y de la batería bajan los efectos desde cualquier nivel.
-- ==================================================
local config = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
local f = io.open(config .. "/alejodots/effects", "r")
-- Sin espacios ni fin de línea de Windows, igual que lo leen «alejo» y la terminal
local nivel = (f and f:read("*l") or ""):match("^%s*(%S+)") or "equilibrado"
if f then f:close() end

if nivel == "ahorro" then
  -- Para equipos muy justos: nada que dibujar de más
  hl.config({
    decoration = { blur = { enabled = false }, shadow = { enabled = false }, wobble = { enabled = false }, dim_inactive = false },
    animations = { enabled = false },
    misc = { render_unfocused_fps = 10 },
  })
elseif nivel == "completo" then
  -- Para equipos con más fuerza: un desenfoque que deja ver las ventanas de atrás, sombras grandes y animaciones suaves y largas
  hl.config({
    decoration = {
      inactive_opacity = 0.94,
      shadow = { range = 20, render_power = 3 },
      blur = { size = 7, passes = 3, xray = false },
    },
    misc = { render_unfocused_fps = 30 },
  })
  -- La misma Niebla de Equilibrado, más lenta y amplia. Las curvas se definen otra vez aquí: si
  -- reemplazaste alejo/animations.lua por el tuyo (custom/replace), Completo sigue cargando.
  hl.curve("niebla", { type = "bezier", points = { { 0.22, 0.61 }, { 0.36, 1.0 } } })
  hl.curve("nieblaSale", { type = "bezier", points = { { 0.4, 0.0 }, { 0.2, 1.0 } } })
  for _, leaf in ipairs({ "windows", "windowsIn" }) do
    hl.animation({ leaf = leaf, enabled = true, speed = 6, bezier = "niebla", style = "popin 98%" })
  end
  hl.animation({ leaf = "windowsOut", enabled = true, speed = 5.5, bezier = "nieblaSale", style = "popin 98%" })
  hl.animation({ leaf = "windowsMove", enabled = true, speed = 6, bezier = "niebla", style = "slide" })
  for _, leaf in ipairs({ "workspaces", "workspacesIn", "specialWorkspace", "specialWorkspaceIn" }) do
    hl.animation({ leaf = leaf, enabled = true, speed = 6, bezier = "niebla", style = "fade" })
  end
  for _, leaf in ipairs({ "workspacesOut", "specialWorkspaceOut" }) do
    hl.animation({ leaf = leaf, enabled = true, speed = 5.5, bezier = "nieblaSale", style = "fade" })
  end
  for _, leaf in ipairs({ "layers", "layersIn" }) do
    hl.animation({ leaf = leaf, enabled = true, speed = 4.5, bezier = "niebla", style = "fade" })
  end
  hl.animation({ leaf = "layersOut", enabled = true, speed = 4, bezier = "nieblaSale", style = "fade" })
  -- Lo que más se ve es la opacidad de ventanas y capas: también más lenta
  hl.animation({ leaf = "fadeIn", enabled = true, speed = 6, bezier = "niebla" })
  hl.animation({ leaf = "fadeOut", enabled = true, speed = 5.5, bezier = "nieblaSale" })
  hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 4.5, bezier = "niebla" })
  hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 4, bezier = "nieblaSale" })
end
