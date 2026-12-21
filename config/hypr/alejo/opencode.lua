-- ==================================================
--  OpenCode scratchpad (SUPER + O) + captura -> auditoría (SUPER + ALT + A)
--  El scratchpad vive en un special workspace sobre el monitor.
-- ==================================================

-- Ventana del scratchpad: flotante, centrada, casi pantalla completa, sin adornos.
-- Tamaño fijo pensado para el monitor en vertical (1080x1920).
hl.window_rule({
  name = "opencode-scratch",
  match = { class = "^(opencode-scratch)$" },
  float = true,
  size = "1032 1800",
  center = true,
  no_blur = true,
  no_shadow = true,
  no_anim = true,
})

-- Ventana de resultados del auditor: flotante en el monitor activo.
hl.window_rule({
  name = "opencode-audit",
  match = { class = "^(opencode-audit)$" },
  float = true,
  size = "900 1200",
  center = true,
  no_blur = true,
  no_shadow = true,
})

-- --------------------------------------------------
--  SUPER + O -> toggle scratchpad de OpenCode
-- --------------------------------------------------
local prev_workspace = nil
local HDMI_WORKSPACE = "3" -- workspace anclado a HDMI-A-1 (monitor vertical)

hl.bind("SUPER + O", function()
  local special = hl.get_active_special_workspace()

  -- Ya visible: ocultar y devolver el foco a donde estabas.
  if special and special.name == "special:opencode" then
    hl.dsp.workspace.toggle_special("opencode")
    if prev_workspace then
      hl.dsp.focus({ workspace = prev_workspace })
    end
    return
  end

  local current = hl.get_active_workspace()
  if current and not current.special then
    prev_workspace = current.name
  end

  -- El special se muestra en el monitor con foco: forzamos el monitor vertical.
  hl.dsp.focus({ workspace = HDMI_WORKSPACE })
  hl.dsp.workspace.toggle_special("opencode")

  -- Se lanza después de mostrar el special para que nazca ya dentro de él.
  if #hl.get_windows({ class = "opencode-scratch" }) == 0 then
    hl.dsp.exec_cmd("kitty --class opencode-scratch -o background_opacity=1 -e opencode mini")
  end
end, { description = "OpenCode window" })

-- --------------------------------------------------
--  SUPER + ALT + A -> captura de zona y auditoría con OpenCode
-- --------------------------------------------------
hl.bind("SUPER + ALT + A",
  hl.dsp.exec_cmd("$HOME/.config/hypr/scripts/opencode-capture.sh"), { description = "Capture an area and review it with OpenCode" })
