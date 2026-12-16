-- ==================================================
--  Remanso: animaciones del nivel Equilibrado, en Niebla (pensadas para una Intel UHD 600)
--  Todo aparece y cambia con fundidos suaves, casi sin movimiento.
--  Los niveles Ahorro y Completo las cambian en alejo/effects.lua.
--  Para las tuyas usa custom/animations.lua: se carga después y gana.
-- ==================================================
hl.config({
  animations = {
    enabled = true,
  },
})

-- Curvas de Niebla: frenan suave al final. Dentro de 0-1, así no crece el área que se redibuja.
hl.curve("niebla", { type = "bezier", points = { { 0.22, 0.61 }, { 0.36, 1.0 } } })
hl.curve("nieblaSale", { type = "bezier", points = { { 0.4, 0.0 }, { 0.2, 1.0 } } })
-- Las de antes siguen definidas por si tu custom/animations.lua las usa
hl.curve("snappy", { type = "bezier", points = { { 0.15, 0.9 }, { 0.2, 1.0 } } })
hl.curve("easeOut", { type = "bezier", points = { { 0.25, 1.0 }, { 0.5, 1.0 } } })
hl.curve("smoothPop", { type = "bezier", points = { { 0.16, 1.0 }, { 0.3, 1.0 } } })
hl.curve("linear", { type = "bezier", points = { { 1.0, 1.0 }, { 1.0, 1.0 } } })

-- Ventanas: aparecen y se van con un fundido, creciendo apenas (98 %); al reacomodarse se deslizan suave
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "niebla", style = "popin 98%" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "niebla", style = "popin 98%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3.5, bezier = "nieblaSale", style = "popin 98%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "niebla", style = "slide" })

-- Fundidos, bordes y menús emergentes (borderangle apagado: su bucle gasta ~15 % de la gráfica en reposo)
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "niebla" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 3, bezier = "niebla" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 2.5, bezier = "nieblaSale" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 3, bezier = "niebla" })
hl.animation({ leaf = "fadeSwitch", enabled = true, speed = 3, bezier = "niebla" })
hl.animation({ leaf = "fadePopups", enabled = true, speed = 2.5, bezier = "niebla" })
hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "niebla" })
hl.animation({ leaf = "borderangle", enabled = false })

-- Escritorios: uno se funde en el otro, sin moverse
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "niebla", style = "fade" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 4, bezier = "niebla", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 4, bezier = "nieblaSale", style = "fade" })

-- Escritorio especial (terminal desplegable): también fundido
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, bezier = "niebla", style = "fade" })
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 4, bezier = "niebla", style = "fade" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 4, bezier = "nieblaSale", style = "fade" })

-- Capas (lanzador, notificaciones, paneles, overview, isla): se aclaran
hl.animation({ leaf = "layers", enabled = true, speed = 3, bezier = "niebla", style = "fade" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3, bezier = "niebla", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.5, bezier = "nieblaSale", style = "fade" })
-- Lo que se ve de una capa es su opacidad: va en sus propias hojas
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 3, bezier = "niebla" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2.5, bezier = "nieblaSale" })
