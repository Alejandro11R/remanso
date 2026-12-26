-- ==================================================
--  Custom Hyprland Settings - Performance & Clean UI
--  Optimized for Intel Celeron N4020 & UHD Graphics 600
-- ==================================================

hl.config({
  general = {
    -- gaps y border_size viven en decorations.lua (antes estaban duplicados aquí y se ignoraban)
    layout = "dwindle",
    resize_on_border = true,
    snap = {
      enabled = true,
      window_gap = 10,
      monitor_gap = 10,
      respect_gaps = true,
    },
  },
})

hl.config({
  input = {
    follow_mouse = 1,
    sensitivity = 0,
    repeat_rate = 50,
    repeat_delay = 300,
    touchpad = {
      natural_scroll = true,
      tap_to_click = true,
      disable_while_typing = true,
    },
  },
})

hl.config({
  dwindle = {
    preserve_split = true,
    smart_resizing = true,
    smart_split = true,
    split_width_multiplier = 1.25,
  },
})

hl.config({
  misc = {
    vrr = 0,                            -- Disable VRR overhead on non-VRR panels
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
    animate_manual_resizes = false,     -- Drastically reduces lag when resizing windows manually
    animate_mouse_windowdragging = false,
    enable_swallow = true,
    swallow_regex = "^(kitty)$",
    swallow_exception_regex = "^(wev|xev)$",
    initial_workspace_tracking = 2,     -- Las apps lentas abren siempre en el workspace donde se lanzaron
    render_unfocused_fps = 15,          -- Throttles unfocused background windows to 15 FPS to conserve Celeron CPU/GPU
  },
})

hl.config({
  cursor = {
    no_warps = false,                   -- Permite al cursor acompañar el cambio de ventana activa
    inactive_timeout = 5,               -- Oculta el puntero tras 5 s sin moverlo (lectura/video)
    warp_on_change_workspace = 1,       -- Salto suave al cambiar de workspace
    warp_on_monitor_change = 1,         -- Salto inmediato entre laptop y monitor vertical
  },
})

hl.config({
  render = {
    new_render_scheduling = true,       -- Hyprland 0.50+: Triple buffer dinámico sólo cuando la iGPU está bajo carga, eliminando micro-stutters
    direct_scanout = 2,                 -- Bypass completo del compositor en video fullscreen / apps a pantalla completa
    use_fp16 = 0,                       -- Ahorra ancho de banda de memoria en GPU integrada
  },
})

hl.config({
  binds = {
    workspace_back_and_forth = 2,       -- Alternar workspace previo pulsando el mismo atajo (per-monitor)
    window_direction_monitor_fallback = true,
    hide_special_on_workspace_change = true,
    movefocus_cycles_fullscreen = true,
  },
})

-- Gesto nativo de touchpad (Hyprland 0.57+): 3 dedos horizontal para cambiar de espacio
hl.gesture({
  fingers = 3,
  direction = "horizontal",
  action = "workspace",
})
