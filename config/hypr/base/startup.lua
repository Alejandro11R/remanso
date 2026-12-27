-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- System defaults migrated from configs/Startup_Apps.conf (auto-generated).
-- Add commands with exec_once("your command")
-- Example:
-- exec_once("swaync")

local session = os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "default"

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function exec_once(cmd)
  local key = cmd:gsub("[^%w_.-]", "_"):sub(1, 80)
  local marker = "/tmp/hypr-lua-system-exec-once-" .. session .. "-" .. key
  local log = "/tmp/hypr-lua-system-startup-" .. key .. ".log"
  local readiness = "runtime=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}; export XDG_RUNTIME_DIR=\"$runtime\"; for _ in $(seq 1 200); do if [ -n \"$WAYLAND_DISPLAY\" ] && [ -S \"$runtime/$WAYLAND_DISPLAY\" ]; then break; fi; for sock in \"$runtime\"/wayland-[0-9]*; do [ -S \"$sock\" ] || continue; case \"$(basename \"$sock\")\" in *awww*) continue ;; esac; export WAYLAND_DISPLAY=\"$(basename \"$sock\")\"; break 2; done; sleep 0.1; done; if [ -n \"$HYPRLAND_INSTANCE_SIGNATURE\" ]; then hypr_sock=\"$runtime/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket.sock\"; for _ in $(seq 1 200); do [ -S \"$hypr_sock\" ] && break; sleep 0.1; done; fi"
  local inner = readiness .. "; " .. cmd
  local script = "[ -e " .. shell_quote(marker) .. " ] || { touch " .. shell_quote(marker) .. " && sh -lc " .. shell_quote(inner) .. " >>" .. shell_quote(log) .. " 2>&1 & }"
  os.execute("sh -lc " .. shell_quote(script))
end

-- Converted from configs/Startup_Apps.conf
local startup_commands = {
  "sh -c 'sleep 2; @HOME@/.config/hypr/scripts/WallpaperDaemon.sh'",
  "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP || systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
  "@HOME@/.config/hypr/scripts/Polkit.sh",
  "sh -c '[ \"$(\"$HOME/.config/hypr/UserScripts/barra.sh\" modo 2>/dev/null)\" = waybar ] && exec nm-applet'",
  "@HOME@/.config/hypr/UserScripts/notificaciones.sh",
  "@HOME@/.config/hypr/scripts/PortalHyprland.sh",
  "sh @HOME@/.config/hypr/scripts/WaybarStartup.sh",
  "sh -c 'sleep 0.3; \"$HOME/.config/hypr/UserScripts/cursor.sh\" aplicar'",   -- el cursor que elegiste (oscuro o claro) vuelve al entrar
  -- "qs -c overview", -- Desactivado para liberar CPU y RAM
  "hypridle",
  "@HOME@/.config/hypr/scripts/LuaAutoReload.sh",
  "@HOME@/.config/hypr/scripts/Hyprsunset.sh init",
  "@HOME@/.config/hypr/scripts/Dropterminal.sh --startup kitty",
  "wl-paste --type text --watch cliphist store",
  "wl-paste --type image --watch cliphist store",
  "sh -c '[ \"$(\"$HOME/.config/hypr/UserScripts/barra.sh\" modo 2>/dev/null)\" = waybar ] && exec blueman-applet'",
  "@HOME@/.config/hypr/scripts/KeybindsLayoutInit.sh",
  "@HOME@/.config/hypr/UserScripts/isla-musica.sh", -- Remanso: la canción nueva aparece en la Isla
  "@HOME@/.config/hypr/UserScripts/escritorio-vigia.sh", -- Remanso: widgets solo con el escritorio vacío
  "sh -c 'sleep 8; \"$HOME/.config/hypr/UserScripts/mundos-hora.py\" iniciar'", -- Remanso: mundos según la hora, si está encendido
  "@HOME@/.config/hypr/UserScripts/bienvenida.sh", -- Remanso: tour visual la primera vez
}

local function run_startup_commands()
  for _, cmd in ipairs(startup_commands) do
    exec_once(cmd)
  end
end

if hl and hl.on then
  hl.on("hyprland.start", run_startup_commands)
  -- Remanso: al girar una pantalla, su fondo pasa a la versión vertical o vuelve a la horizontal
  hl.on("monitor.layout_changed", function() hl.exec_cmd("@HOME@/.config/hypr/scripts/WallpaperDaemon.sh giro") end)
else
  run_startup_commands()
end
