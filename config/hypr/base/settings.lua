-- Cómo se comporta Hyprland. Aquí solo está lo que cambia de fábrica; el resto lo pone alejo/settings.lua
hl.config({
  input = {
    numlock_by_default = true,
    float_switch_override_focus = 0,      -- pasar el puntero de una ventana flotante a otra no cambia el foco
  },
  cursor = {
    hide_on_key_press = true,             -- al escribir, el puntero no estorba
    hide_on_touch = false,
    hotspot_padding = 1,
  },
  binds = { allow_workspace_cycles = true },
  misc = {
    force_default_wallpaper = 0,
    middle_click_paste = false,           -- la rueda no pega texto por accidente
    mouse_move_enables_dpms = true,       -- mover el ratón enciende la pantalla
    allow_session_lock_restore = true,    -- si el bloqueo se cae, se puede volver a bloquear y entrar
    anr_missed_pings = 15,                -- un programa lento no es un programa colgado
    on_focus_under_fullscreen = 1,
  },
  scrolling = { column_width = 0.8 },
  xwayland = { force_zero_scaling = true },   -- los programas X11 se ven nítidos con la pantalla ampliada
})
