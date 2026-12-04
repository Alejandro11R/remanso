-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- Converted from config/hypr/UserConfigs/01-UserDefaults.conf (active values only).

ALEJODOTS_DEFAULTS = ALEJODOTS_DEFAULTS or {}
local editor = os.getenv("EDITOR")
if editor == nil or editor == "" then
  editor = "nano"
end
local visual = os.getenv("VISUAL")
if visual == nil then
  visual = ""
end
ALEJODOTS_DEFAULTS.edit = editor
ALEJODOTS_DEFAULTS.visual = visual
ALEJODOTS_DEFAULTS.term = "kitty"
ALEJODOTS_DEFAULTS.files = "thunar"
ALEJODOTS_DEFAULTS.search_engine = "https://www.google.com/search?q={}"

-- Para cambiarlos: custom/defaults.lua
