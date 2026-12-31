-- Los atajos de siempre. Los de Remanso están en alejo/keybinds.lua y los tuyos van en custom/keybinds.lua
-- La descripción es la que busca SUPER + SHIFT + K; su español está en UserScripts/shortcuts.es.json
local V, orden = alejo.ventanas, alejo.dispatch
local S, U = "$HOME/.config/hypr/scripts/", "$HOME/.config/hypr/UserScripts/"

-- tecla("MODS", "TECLA", qué hace, "descripción" [, opciones]). Un texto es un programa que se abre
local function tecla(mods, k, que, descripcion, opciones)
  local o = { description = descripcion }
  for n, v in pairs(opciones or {}) do o[n] = v end
  alejo.bind(mods, k, type(que) == "string" and alejo.exec_cmd(que) or que, o)
end
local function llama(f, ...) local a = { ... }; return function() f(table.unpack(a)) end end

-- --- Programas y menús ---
tecla("SUPER", "D", U .. "lanzador.sh", "App launcher")
tecla("SUPER CTRL", "S", U .. "lanzador.sh ventanas", "Window switcher")
tecla("SUPER", "Return", S .. "LaunchTerminal.sh \"$term\"", "Open terminal")
tecla("SUPER SHIFT", "Return", llama(V.desplegable, "kitty"), "DropDown terminal")
tecla("SUPER", "E", S .. "LaunchFileManager.sh \"$files\" \"$term\"", "File manager")
tecla("SUPER", "B", "xdg-open \"https://\"", "Open default browser")
tecla("SUPER", "S", S .. "RofiSearch.sh", "Web search")
tecla("SUPER", "C", S .. "rofi-ssh-menu.sh", "SSH session manager")
tecla("SUPER ALT", "C", U .. "RofiCalc.sh", "Calculator")
tecla("SUPER ALT", "E", S .. "RofiEmoji.sh", "Emoji menu")
tecla("SUPER ALT", "V", S .. "ClipManager.sh", "Clipboard manager")
tecla("SUPER SHIFT", "M", U .. "RofiBeats.sh", "Online music")

-- --- Ayuda y aspecto ---
tecla("SUPER", "H", S .. "KeyHints.sh", "Help / cheat sheet")
tecla("SUPER SHIFT", "K", S .. "KeyBinds.sh", "Search keybinds")
tecla("SUPER SHIFT", "E", U .. "ajustes.sh", "Quick settings menu")
tecla("SUPER SHIFT", "N", "swaync-client -t -sw", "Notification panel")
tecla("SUPER", "N", S .. "Hyprsunset.sh toggle", "Night light")
tecla("SUPER SHIFT", "W", S .. "WallpaperEffects.sh", "Wallpaper effects")
tecla("SUPER SHIFT", "A", S .. "Animations.sh", "Animations menu")
tecla("SUPER SHIFT", "O", S .. "ZshChangeTheme.sh", "Change ZSH (oh-my-zsh) theme")
tecla("SUPER SHIFT", "G", S .. "GameMode.sh", "Toggle game mode")
tecla("SUPER ALT", "R", S .. "Refresh.sh", "Refresh bar and menus")
tecla("SUPER CTRL", "B", S .. "WaybarStyles.sh", "Waybar styles menu")
tecla("SUPER ALT", "B", S .. "WaybarLayout.sh", "Waybar layout menu")
tecla("SUPER CTRL ALT", "B", "pkill -SIGUSR1 waybar", "Toggle waybar on/off")
tecla("SUPER ALT", "O", llama(V.desenfoque), "Toggle blur")
tecla("SUPER ALT", "mouse_down", llama(V.zoom, 2), "Zoom in")
tecla("SUPER ALT", "mouse_up", llama(V.zoom, 0.5), "Zoom out")

-- --- Bloquear y salir ---
tecla("CTRL ALT", "L", S .. "LockScreen.sh", "Lock screen")
tecla("SUPER ALT", "L", S .. "LockScreen.sh", "Lock screen")   -- están juntas: con cualquiera se bloquea
tecla("CTRL ALT", "P", S .. "Wlogout.sh", "Powermenu")
tecla("CTRL ALT", "Delete", S .. "Logout.sh", "Exit Hyprland")

-- --- Capturas ---
for _, c in ipairs({
  { "SUPER", "Print", "now", "Screenshot now" }, { "ALT", "Print", "active", "Screenshot active window" },
  { "SUPER SHIFT", "Print", "area", "Screenshot (area)" }, { "ALT SHIFT", "S", "area", "Screenshot (area)" },
  { "SUPER SHIFT", "S", "swappy", "Screenshot (swappy)" },
  { "SUPER CTRL", "Print", "in5", "Screenshot in 5s" }, { "SUPER CTRL SHIFT", "Print", "in10", "Screenshot in 10s" },
}) do tecla(c[1], c[2], S .. "ScreenShot.sh --" .. c[3], c[4]) end

-- --- La ventana activa ---
tecla("SUPER", "Q", orden("killactive"), "Close active window")
tecla("SUPER SHIFT", "Q", llama(V.terminar), "Terminate active process")
tecla("SUPER", "F", orden("fullscreen", "1"), "Maximize window")
tecla("SUPER SHIFT", "F", orden("fullscreen"), "Fullscreen")
tecla("SUPER ALT", "SPACE", llama(V.flotar_todas), "Float all windows")
tecla("SUPER CTRL", "O", orden("setprop", "active opaque toggle"), "Toggle active window opacity")
tecla("SUPER SHIFT", "H", S .. "Toggle-Active-Window-Audio.sh", "Toggle Mute/Unmute for Active-Window")
tecla("SUPER", "mouse:272", orden("movewindow"), "Move window")
tecla("SUPER", "mouse:273", orden("resizewindow"), "Resize window")

-- --- Flechas: SUPER va, SHIFT cambia el tamaño, CTRL mueve y ALT intercambia ---
for lado, d in pairs({ left = { "l", "-50 0", "-50" }, right = { "r", "50 0", "+50" }, up = { "u", "0 -50", "-50" }, down = { "d", "0 50", "+50" } }) do
  tecla("SUPER", lado, llama(V.foco, lado), "Focus " .. lado .. " (layout-aware)")
  tecla("SUPER SHIFT", lado, orden("resizeactive", d[2]), "Resize " .. lado .. " (" .. d[3] .. ")", { ["repeat"] = true })
  tecla("SUPER CTRL", lado, orden("movewindow", d[1]), "Move window " .. lado)
  tecla("SUPER ALT", lado, orden("swapwindow", d[1]), "Swap window " .. lado)
end
tecla("SUPER", "j", llama(V.siguiente), "Cycle next (layout-aware)")
tecla("SUPER", "k", llama(V.siguiente, true), "Cycle previous (layout-aware)")
tecla("ALT", "Tab", orden("cyclenext"), "Cycle next window")

-- --- Cómo se ordenan ---
for i, f in ipairs({ "dwindle", "master", "scrolling", "monocle" }) do tecla("SUPER ALT", tostring(i), llama(V.disposicion, f), "Layout " .. f) end
tecla("SUPER", "P", orden("pseudo"), "Toggle pseudo (dwindle)")
tecla("SUPER", "M", orden("splitratio", "0.3 exact"), "Set split ratio 0.3")
tecla("SUPER CTRL", "Return", orden("layoutmsg", "swapwithmaster"), "Swap with master")
tecla("SUPER CTRL", "D", orden("layoutmsg", "removemaster"), "Remove master")
-- Columnas
tecla("SUPER", "R", llama(V.ancho), "Cycle column width preset (scrolling)")
tecla("SUPER ALT", "S", llama(V.sentido), "Toggle scrolling V/H")
tecla("SUPER ALT", "H", llama(V.sentido, "right"), "Horizonal scroll right")
tecla("SUPER SHIFT", "period", orden("layoutmsg", "move +col"), "Move to right column")
tecla("SUPER SHIFT", "comma", orden("layoutmsg", "move -col"), "Move to left column")
tecla("SUPER ALT", "period", orden("layoutmsg", "swapcol r"), "Swap columns right")
tecla("SUPER ALT", "comma", orden("layoutmsg", "swapcol l"), "Swap columns left")
-- Grupos: varias ventanas en el mismo sitio
tecla("SUPER", "G", orden("togglegroup"), "Toggle group")
tecla("SUPER CTRL", "Tab", orden("changegroupactive", "f"), "Change active in group")
tecla("SUPER CTRL", "K", orden("moveintogroup", "l"), "Move left into group")
tecla("SUPER CTRL", "L", orden("moveintogroup", "r"), "Move Right into group")
tecla("SUPER CTRL", "H", orden("moveoutofgroup"), "Move active out of group")

-- --- Escritorios: SUPER va, SHIFT lleva la ventana y CTRL la manda sin ir ---
for n = 1, 10 do
  local k, a = "code:" .. (n + 9), tostring(n)      -- por el lugar de la tecla: sirve en cualquier idioma
  tecla("SUPER", k, orden("workspace", a), "Workspace " .. a)
  tecla("SUPER SHIFT", k, orden("movetoworkspace", a), "Move to workspace " .. a)
  tecla("SUPER CTRL", k, orden("movetoworkspacesilent", a), "Move silently to workspace " .. a)
end
for k, d in pairs({ bracketleft = { "-1", "previous" }, bracketright = { "+1", "next" } }) do
  tecla("SUPER SHIFT", k, orden("movetoworkspace", d[1]), "Move to " .. d[2] .. " workspace")
  tecla("SUPER CTRL", k, orden("movetoworkspacesilent", d[1]), "Move silently to " .. d[2] .. " workspace")
end
tecla("SUPER", "mouse_down", orden("workspace", "e+1"), "Next workspace")
tecla("SUPER", "mouse_up", orden("workspace", "e-1"), "Previous workspace")
tecla("SUPER", "A", S .. "OverviewToggle.sh", "Desktop overview")
tecla("SUPER", "U", orden("togglespecialworkspace"), "Toggle special workspace")
tecla("SUPER SHIFT", "U", orden("movetoworkspace", "special"), "Move to special workspace")
for k, d in pairs({ F9 = { "l", "left" }, F10 = { "r", "right" }, F11 = { "u", "up" }, F12 = { "d", "down" } }) do
  tecla("SUPER CTRL", k, orden("movecurrentworkspacetomonitor", d[1]), "Move workspace to " .. d[2] .. " monitor")
end

-- --- Teclado, sonido y las teclas de las laptops: también con la pantalla bloqueada ---
local bloqueada, seguida = { locked = true }, { locked = true, ["repeat"] = true }
tecla("ALT_L", "SHIFT_L", llama(V.teclado), "Switch keyboard layout globally", bloqueada)
tecla("SHIFT_L", "ALT_L", llama(V.teclado_ventana), "Switch keyboard layout per-window", bloqueada)
tecla("", "XF86AudioRaiseVolume", S .. "Volume.sh --inc", "Volume up", seguida)
tecla("", "XF86AudioLowerVolume", S .. "Volume.sh --dec", "Volume down", seguida)
tecla("ALT", "XF86AudioRaiseVolume", S .. "Volume.sh --inc-precise", "Volume up precise", seguida)
tecla("ALT", "XF86AudioLowerVolume", S .. "Volume.sh --dec-precise", "Volume down precise", seguida)
tecla("", "XF86AudioMute", S .. "Volume.sh --toggle", "Toggle mute", bloqueada)
tecla("", "XF86AudioMicMute", S .. "Volume.sh --toggle-mic", "Toggle mic mute", bloqueada)
tecla("", "XF86AudioPause", S .. "MediaCtrl.sh --pause", "Pause", bloqueada)
tecla("", "XF86AudioNext", S .. "MediaCtrl.sh --nxt", "Next track", bloqueada)
tecla("", "XF86AudioPrev", S .. "MediaCtrl.sh --prv", "Previous track", bloqueada)
tecla("", "XF86AudioStop", S .. "MediaCtrl.sh --stop", "Stop", bloqueada)
tecla("", "XF86Sleep", "systemctl suspend", "Sleep", bloqueada)
tecla("", "XF86RFKill", S .. "AirplaneMode.sh", "Airplane mode", bloqueada)
