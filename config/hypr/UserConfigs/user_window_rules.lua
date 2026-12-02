-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- User window rule overrides (auto-generated).
-- Add your own rules with apply_window_rule({...})
-- Example:
-- apply_window_rule({
--   name = "My Float Rule",
--   match = { class = "^pavucontrol$" },
--   float = true,
--   center = true,
-- })

local user_window_rules_helper = nil
do
  local source = (debug.getinfo(1, "S") or {}).source or ""
  local source_path = source:match("^@(.+)$")
  local source_dir = source_path and source_path:match("^(.*)/[^/]+$") or nil
  local home = os.getenv("HOME") or ""
  local candidate_paths = {
    source_dir and (source_dir .. "/../lua/user_window_rules_helper.lua") or nil,
    home ~= "" and (home .. "/.config/hypr/lua/user_window_rules_helper.lua") or nil,
    home ~= "" and (home .. "/.config/hypr/user_window_rules_helper.lua") or nil,
  }

  local tried_paths = {}
  for _, helper_path in ipairs(candidate_paths) do
    if helper_path then
      table.insert(tried_paths, helper_path)
      local f = io.open(helper_path, "r")
      if f then
        f:close()
        local loaded_ok, loaded_helpers = pcall(dofile, helper_path)
        if loaded_ok and type(loaded_helpers) == "table" and loaded_helpers.apply_window_rule then
          user_window_rules_helper = loaded_helpers
          break
        end
      end
    end
  end

  if not user_window_rules_helper then
    error("Failed to load user_window_rules_helper.lua from: " .. table.concat(tried_paths, ", "))
  end
end
local apply_window_rule = user_window_rules_helper.apply_window_rule

-- Converted from WindowRules.conf
apply_window_rule({
  name = "Maskot Desktop Pet",
  match = {
    class = "^(maskot)$",
  },
  float = true,
  pin = true,
  decorate = false,
  no_shadow = true,
  no_blur = true,
  no_focus = true,
  no_anim = true,
})

apply_window_rule({
  name = "Picture-in-Picture",
  match = {
    title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)$",
  },
  float = true,
  pin = true,
})

apply_window_rule({
  name = "System Mixers and Bluetooth",
  match = {
    class = "^(pavucontrol|org.pulseaudio.pavucontrol|blueman-manager|nm-connection-editor|qalculate-gtk)$",
  },
  float = true,
  center = true,
})

-- Modo Estudio & Lectura: Apps de lectura/documentos en monitor vertical (Workspace 3)
apply_window_rule({
  name = "Document Reading on Vertical Monitor",
  match = {
    class = "^(org.pwmt.zathura|zathura|evince|okular)$",
  },
  workspace = "3",
})

-- Monitoreo de Recursos en monitor vertical (Workspace 4)
apply_window_rule({
  name = "System Monitor on Vertical Monitor",
  match = {
    title = "^(btop|htop)$",
  },
  workspace = "4",
})

-- macOS Quick Look File Previewer (SUPER + Y)
apply_window_rule({
  name = "Quick Look Viewer",
  match = {
    class = "^(kitty-quicklook)$",
  },
  float = true,
  center = true,
})

