-- User keybind overrides (auto-generated).
-- Add keybinds with bind("MODS", "KEY", fn, opts).
-- Example:
-- bind("SUPER", "Z", exec_cmd("ghostty"), { description = "Launch ghostty" })
-- Helper functions live in ~/.config/hypr/lua/user_keybinds_helper.lua so they can be updated separately.
local user_keybinds_helper = nil
do
  local source = (debug.getinfo(1, "S") or {}).source or ""
  local source_path = source:match("^@(.+)$")
  local source_dir = source_path and source_path:match("^(.*)/[^/]+$") or nil
  local home = os.getenv("HOME") or ""
  local candidate_paths = {
    source_dir and (source_dir .. "/../lua/user_keybinds_helper.lua") or nil,
    home ~= "" and (home .. "/.config/hypr/lua/user_keybinds_helper.lua") or nil,
    home ~= "" and (home .. "/.config/hypr/user_keybinds_helper.lua") or nil,
  }

  local tried_paths = {}
  for _, helper_path in ipairs(candidate_paths) do
    if helper_path then
      table.insert(tried_paths, helper_path)
      local f = io.open(helper_path, "r")
      if f then
        f:close()
        local loaded_ok, loaded_helpers = pcall(dofile, helper_path)
        if loaded_ok and type(loaded_helpers) == "table" and loaded_helpers.bind then
          user_keybinds_helper = loaded_helpers
          break
        end
      end
    end
  end

  if not user_keybinds_helper then
    error("Failed to load user_keybinds_helper.lua from: " .. table.concat(tried_paths, ", "))
  end
end
local exec_cmd = user_keybinds_helper.exec_cmd
local bind = user_keybinds_helper.bind
local dispatch = user_keybinds_helper.dispatch
local unbind = user_keybinds_helper.unbind

-- Cyber-Spotlight (SUPER + Espacio) estilo macOS
unbind("SUPER", "SPACE")
bind("SUPER", "SPACE", exec_cmd("$HOME/.config/hypr/scripts/Spotlight.sh"), { description = "Cyber-Spotlight Launcher" })
bind("SUPER SHIFT", "SPACE", dispatch("togglefloating", ""), { description = "Float current window" })

-- Quick Look: Vista Previa Instantánea de Archivos (SUPER + Y)
bind("SUPER", "Y", exec_cmd("$HOME/.config/hypr/scripts/QuickLook.sh"), { description = "Quick Look File Previewer" })

-- Toggle Split Dirección (Horizontal / Vertical) en Dwindle (SUPER + V)
bind("SUPER", "V", dispatch("layoutmsg", "togglesplit"), { description = "Toggle window split (Horizontal / Vertical)" })

-- Zen Coding Mode (SUPER + Z)
bind("SUPER", "Z", exec_cmd("$HOME/.config/hypr/scripts/ZenMode.sh"), { description = "Toggle Zen Focus Mode" })

bind("SUPER SHIFT", "Z", function()
  hl.dispatch(hl.dsp.focus({ workspace = "3" }))
  hl.dispatch(exec_cmd('"$HOME/.config/hypr/scripts/ZenMode.sh" --on && "$HOME/.config/hypr/scripts/PomodoroTimer.sh"'))
end, { description = "Study: workspace 3, Zen mode and Pomodoro" })

-- Screen Text Grabber (OCR) (SUPER + ALT + T)
bind("SUPER ALT", "T", exec_cmd("$HOME/.config/hypr/scripts/ScreenOCR.sh"), { description = "Screen Text Grabber (OCR)" })

-- SUPER + H (cheat sheet) ya viene definido en system_keybinds.lua

-- Modo Rendimiento Extremo / Game Mode (SUPER + F1)
bind("SUPER", "F1", exec_cmd("$HOME/.config/hypr/scripts/GameMode.sh"), { description = "Toggle Game / Performance Mode" })

-- Selector Rápido de Salida de Audio (SUPER + ALT + M)
bind("SUPER ALT", "M", exec_cmd("$HOME/.config/hypr/scripts/AudioSelect.sh"), { description = "Quick Audio Output Switcher" })

-- Controles Multimedia Rápidos con Carátula (SUPER + ALT + P / Flechas)
bind("SUPER ALT", "P", exec_cmd("$HOME/.config/hypr/scripts/MediaCtrl.sh --pause"), { description = "Media Play/Pause HUD" })
bind("SUPER ALT", "Right", exec_cmd("$HOME/.config/hypr/scripts/MediaCtrl.sh --nxt"), { description = "Media Next Track" })
bind("SUPER ALT", "Left", exec_cmd("$HOME/.config/hypr/scripts/MediaCtrl.sh --prv"), { description = "Media Previous Track" })
bind("SUPER ALT", "I", exec_cmd("$HOME/.config/hypr/scripts/MediaCtrl.sh --info"), { description = "Media Current Song Info HUD" })

-- QuickNotes / Bloc de Notas Rápido en Rofi (SUPER + ALT + N)
bind("SUPER ALT", "N", exec_cmd("$HOME/.config/hypr/scripts/QuickNotes.sh"), { description = "QuickNotes scratchpad in Rofi" })

-- Selector de Perfil de Energía Eco / Rendimiento (SUPER + F2)
bind("SUPER", "F2", exec_cmd("$HOME/.config/hypr/scripts/AutoPowerProfile.sh --toggle"), { description = "Toggle Power Profile (Balanced / Eco)" })

-- Selector Universal de Emojis y Símbolos (SUPER + .) estilo Windows.
-- Reemplaza "siguiente workspace" del sistema (sigue disponible con SUPER + Tab).
unbind("SUPER", "period")
bind("SUPER", "period", exec_cmd("$HOME/.config/hypr/scripts/RofiEmoji.sh"), { description = "Emoji & Symbols Selector" })

-- Pomodoro Focus Timer (SUPER + SHIFT + P). SUPER + ALT + C queda para la calculadora
bind("SUPER SHIFT", "P", exec_cmd("$HOME/.config/hypr/scripts/PomodoroTimer.sh"), { description = "Pomodoro Focus Timer" })

-- Grabador de Pantalla & Región a MP4 (SUPER + SHIFT + R). SUPER + ALT + R queda para refrescar la barra
bind("SUPER SHIFT", "R", exec_cmd("$HOME/.config/hypr/scripts/ScreenRecord.sh"), { description = "Fast Screen / Region Recorder" })

-- Centro de Limpieza y Mantenimiento del Sistema (SUPER + SHIFT + C)
bind("SUPER SHIFT", "C", exec_cmd("$HOME/.config/hypr/scripts/SystemClean.sh"), { description = "Clean Cache and Optimize System" })

-- --------------------------------------------------
--  Conflictos internos de system_keybinds.lua resueltos aquí
--  (así sobreviven a las actualizaciones de los dots)
-- --------------------------------------------------

-- SUPER + ALT + V: portapapeles. La dirección del scroll se cambia con SUPER + ALT + S
unbind("SUPER ALT", "V")
bind("SUPER ALT", "V", exec_cmd("$HOME/.config/hypr/scripts/ClipManager.sh"), { description = "Clipboard manager" })

-- SUPER + CTRL + K: mover al grupo (pareja de SUPER + CTRL + L). Temas de Kitty -> SUPER + CTRL + T
unbind("SUPER CTRL", "K")
bind("SUPER CTRL", "K", dispatch("moveintogroup", "l"), { description = "Move left into group" })
bind("SUPER CTRL", "T", exec_cmd("$HOME/.config/hypr/scripts/Kitty_themes.sh"), { description = "Kitty theme selector" })

-- Tecla Play: estaba registrada dos veces (Play y PlayPause) y pausaba+reanudaba a la vez
unbind("", "XF86AudioPlay")
bind("", "XF86AudioPlay", exec_cmd("$HOME/.config/hypr/scripts/MediaCtrl.sh --pause"), { description = "Play/pause", locked = true })

-- --------------------------------------------------
--  Fondos y panel (colores automáticos según el fondo)
-- --------------------------------------------------
unbind("SUPER", "W")
bind("SUPER", "W", exec_cmd("$HOME/.config/hypr/UserScripts/wallpaper-picker.sh"), { description = "Wallpaper picker" })
unbind("CTRL ALT", "W")
bind("CTRL ALT", "W", exec_cmd("$HOME/.config/hypr/UserScripts/wallpaper-picker.sh random"), { description = "Random wallpaper" })
bind("SUPER", "X", exec_cmd("$HOME/.config/hypr/UserScripts/panel.sh todo"), { description = "Panel: clock, calendar, music and system" })

-- Cruces que faltaban (la revisión anterior distinguía mayúsculas: "Left" y "left" son la misma tecla)
-- SUPER + ALT + flechas: intercambiar ventanas. Canción anterior/siguiente: teclas multimedia o el panel
for _, d in ipairs({ { "left", "l" }, { "right", "r" } }) do
  unbind("SUPER ALT", d[1])
  unbind("SUPER ALT", d[1]:gsub("^%l", string.upper))
  bind("SUPER ALT", d[1], dispatch("swapwindow", d[2]), { description = "Swap window " .. d[1] })
end
-- SUPER + Tab: workspaces. Los grupos se recorren con SUPER + CTRL + Tab
for _, d in ipairs({ { "SUPER", "m+1", "Next workspace" }, { "SUPER SHIFT", "m-1", "Previous workspace" } }) do
  unbind(d[1], "Tab")
  unbind(d[1], "tab")
  bind(d[1], "Tab", dispatch("workspace", d[2]), { description = d[3] })
end

-- Modo de trabajo pesado (SUPER + F3): sin efectos y agentes limitados a 1 núcleo
bind("SUPER", "F3", exec_cmd("$HOME/.config/hypr/UserScripts/heavy-work-mode.sh"), { description = "Heavy work mode" })
