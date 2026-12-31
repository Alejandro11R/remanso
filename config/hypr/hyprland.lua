-- Hyprland empieza aquí. El orden de carga está en base/load.lua; lo tuyo va en custom/
dofile((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/base/load.lua")
