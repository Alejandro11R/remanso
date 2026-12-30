-- ==================================================
--  Remanso - Bordes, esquinas y desenfoque (Equilibrado para Intel UHD 600)
-- ==================================================

hl.config({
  general = {
    border_size = 1,      -- un borde fino de luz, del color del fondo
    gaps_in = 5,
    gaps_out = 9,
    col = {
      -- Specular Rim-Light: Reflejo tridimensional de cristal en ángulo de 45°
      active_border = { colors = { "rgba(aeb9d6dd)", "rgba(c79db066)", "rgba(090b1022)" }, angle = 45 },
      inactive_border = "rgba(49506833)",
    },
  },
})

hl.config({
  decoration = {
    rounding = 12,
    active_opacity = 0.98,
    inactive_opacity = 1.0,     -- Opaco: evita re-desenfocar cada ventana inactiva en cada frame (la UHD 600 lo agradece); el dim ya las distingue
    fullscreen_opacity = 1.0,
    dim_inactive = true,
    dim_strength = 0.13,
    shadow = {
      enabled = true,
      range = 8,
      render_power = 1,
      color = "rgba(7, 9, 14, 0.62)",
      color_inactive = "rgba(17, 17, 27, 0.20)",
    },
    blur = {
      enabled = true,
      size = 5,
      passes = 1,                 -- Menos trabajo de desenfoque para la iGPU
      noise = 0.035,              -- Micro-grano físico que evita banding y da textura esmerilada
      contrast = 0.95,
      brightness = 0.80,
      vibrancy = 0.18,            -- Realce de color de fondo a través del cristal
      vibrancy_darkness = 0.05,
      new_optimizations = true,   -- Caching agresivo de texturas estáticas para GPU UHD 600
      xray = true,                -- El blur solo muestra el wallpaper, no las ventanas de detrás (más barato)
      ignore_opacity = true,
      popups = true,              -- Efecto cristal en menús y tooltips
    },
    -- Gelatina: las ventanas se curvan al moverlas. Más o menos fuerte con intensity (0.2 suave, 0.7 fuerte).
    -- Para quitarla, en custom/decorations.lua: hl.config({ decoration = { wobble = { enabled = false } } })
    wobble = { enabled = true, intensity = 0.4, damping = 9, stiffness = 170 },
  },
})

hl.config({
  group = {
    col = {
      border_active = "rgba(cba6f7ee)",
      border_inactive = "rgba(49506844)",
    },
    groupbar = {
      col = {
        active = "rgba(30, 30, 46, 0.85)",
        inactive = "rgba(17, 17, 27, 0.50)",
      },
    },
  },
})

-- Colores sacados del fondo (los genera UserScripts/wallpaper-theme.py). Si no existen, quedan los de arriba.
pcall(dofile, (os.getenv("HOME") or "") .. "/.config/alejodots/hypr.lua")
