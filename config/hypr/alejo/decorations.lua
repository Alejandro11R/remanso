-- ==================================================
--  Catppuccin Cyber-Glass - Modern Frosted Glass Aesthetic
--  Inspired by macOS Liquid Vibrancy, Tailored for Intel UHD 600
-- ==================================================

hl.config({
  general = {
    border_size = 1,      -- un borde fino de luz, del color del fondo
    gaps_in = 5,
    gaps_out = 9,
    col = {
      -- Specular Rim-Light: Reflejo tridimensional de cristal en ángulo de 45°
      active_border = { colors = { "rgba(cba6f7dd)", "rgba(89b4fa77)", "rgba(17172722)" }, angle = 45 },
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
    dim_strength = 0.07,
    shadow = {
      enabled = true,
      range = 8,
      render_power = 1,
      color = "rgba(17, 17, 27, 0.50)",
      color_inactive = "rgba(17, 17, 27, 0.20)",
    },
    blur = {
      enabled = true,
      size = 5,
      passes = 1,                 -- Menos trabajo de desenfoque para la iGPU
      noise = 0.035,              -- Micro-grano físico que evita banding y da textura esmerilada
      contrast = 0.95,
      brightness = 0.90,
      vibrancy = 0.22,            -- Realce de color de fondo a través del cristal
      vibrancy_darkness = 0.05,
      new_optimizations = true,   -- Caching agresivo de texturas estáticas para GPU UHD 600
      xray = true,                -- El blur solo muestra el wallpaper, no las ventanas de detrás (más barato)
      ignore_opacity = true,
      popups = true,              -- Efecto cristal en menús y tooltips
    },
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
