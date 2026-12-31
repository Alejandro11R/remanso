-- alejo.exec_once("programa"): lo abre una vez, al entrar. Recargar la configuración no lo repite.
local pendientes = {}
hl.on("hyprland.start", function() for _, orden in ipairs(pendientes) do hl.exec_cmd(orden) end end)
return { exec_once = function(orden) pendientes[#pendientes + 1] = orden end }
