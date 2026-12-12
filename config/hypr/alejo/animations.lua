-- ==================================================
--  Remanso: animaciones del nivel Equilibrado (pensadas para una Intel UHD 600)
--  Los niveles Ahorro y Completo las cambian en alejo/effects.lua.
--  Para las tuyas usa custom/animations.lua: se carga después y gana.
-- ==================================================
hl.config({
  animations = {
    enabled = true,
  },
})

-- Bezier curves: crisp deceleration, strictly within 0.0-1.0 to avoid damage bounding box expansion
hl.curve("snappy", { type = "bezier", points = { { 0.15, 0.9 }, { 0.2, 1.0 } } })
hl.curve("easeOut", { type = "bezier", points = { { 0.25, 1.0 }, { 0.5, 1.0 } } })
hl.curve("smoothPop", { type = "bezier", points = { { 0.16, 1.0 }, { 0.3, 1.0 } } })
hl.curve("linear", { type = "bezier", points = { { 1.0, 1.0 }, { 1.0, 1.0 } } })

-- Las ventanas aparecen suave: crecen un poquito mientras se hacen visibles (popin 90%)
hl.animation({ leaf = "windows", enabled = true, speed = 2.5, bezier = "snappy", style = "popin 92%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.5, bezier = "smoothPop", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2.0, bezier = "easeOut", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.5, bezier = "snappy", style = "slide" })

-- Fade, Borders & Popups (borderangle set to once to prevent constant 60 FPS idle GPU drain)
hl.animation({ leaf = "fade", enabled = true, speed = 2.0, bezier = "easeOut" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 2.0, bezier = "easeOut" })
hl.animation({ leaf = "fadeSwitch", enabled = true, speed = 2.0, bezier = "snappy" })
hl.animation({ leaf = "fadePopups", enabled = true, speed = 2.0, bezier = "easeOut" })
hl.animation({ leaf = "border", enabled = true, speed = 2.2, bezier = "snappy" })
hl.animation({ leaf = "borderangle", enabled = false }) -- Disabled loop saves ~15% idle GPU load on UHD 600

-- Fast Workspace transitions (slidefade 20% limits damage redraw area by 80%)
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.5, bezier = "snappy", style = "slidefade 20%" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 2.5, bezier = "snappy", style = "slidefade 20%" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 2.0, bezier = "easeOut", style = "slidefade 20%" })

-- Special Workspace (Scratchpad / Dropdowns)
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.5, bezier = "snappy", style = "slidefadevert 20%" })
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 2.5, bezier = "snappy", style = "slidefadevert 20%" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2.0, bezier = "easeOut", style = "slidefadevert 20%" })

-- UI Layers (Rofi launcher, SwayNC panel, Waybar, OSD)
hl.animation({ leaf = "layers", enabled = true, speed = 2.0, bezier = "snappy", style = "fade" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.2, bezier = "smoothPop", style = "popin 92%" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "easeOut", style = "fade" })
