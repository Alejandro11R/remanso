-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- Regla base plug-and-play: cualquier monitor conectado entra en orientación normal (horizontal)
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "1",
    transform = 0,
})

-- Cargar automáticamente la configuración generada por nwg-displays (~/.config/hypr/monitors.lua)
-- y cualquier perfil de usuario (~/.config/hypr/UserConfigs/monitors.lua).
do
  local configHome = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
  local files = {
    configHome .. "/hypr/monitors.lua",
    configHome .. "/hypr/UserConfigs/monitors.lua",
  }
  for _, path in ipairs(files) do
    local ok, err = pcall(dofile, path)
    if not ok and err and tostring(err):find("No such file or directory", 1, true) == nil then
      print("[WARN] Unable to load monitor config " .. path .. ": " .. tostring(err))
    end
  end
end
