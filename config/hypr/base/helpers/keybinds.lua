-- Para poner atajos: alejo.bind, alejo.unbind, alejo.exec_cmd y alejo.dispatch.
--   alejo.bind("SUPER SHIFT", "F8", alejo.exec_cmd("thunar"), { description = "Files" })
--   alejo.dispatch("movewindow", "l")   las órdenes de siempre de Hyprland, con su mismo nombre
local ventanas, fallo = ...
local dsp, win = hl.dsp, hl.dsp.window

local function trim(v) return (tostring(v or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

local function exec_cmd(orden)   -- $term, $files y $edit son los tuyos (custom/defaults.lua)
  local d = rawget(_G, "ALEJODOTS_DEFAULTS") or {}
  local tuyos = { term = d.term or os.getenv("TERMINAL") or "kitty", files = d.files or "thunar", edit = d.edit or os.getenv("EDITOR") or "nano" }
  return dsp.exec_cmd((tostring(orden):gsub("%$(%l+)", tuyos)))
end

-- --- Teclas ---
-- Los números van por su tecla (code:10 es el 1). Con SHIFT la tecla da un signo: valen los dos nombres
local SIGNOS = { "exclam", "at", "numbersign", "dollar", "percent", "asciicircum", "ampersand", "asterisk", "parenleft", "parenright" }
local MULTIMEDIA = {
  xf86audioplaypause = "XF86AudioPlay", xf86audiolowervolume = "XF86AudioLowerVolume", xf86audiomute = "XF86AudioMute",
  xf86audioraisevolume = "XF86AudioRaiseVolume", xf86audiostop = "XF86AudioStop",
}
local function key_variants(key, mods)
  key = trim(key)
  local n = tonumber(key:match("^code:(%d+)$"))
  if n and n >= 10 and n <= 19 then
    local numero = tostring((n - 9) % 10)
    if trim(mods):match("SHIFT") then return { SIGNOS[n - 9], numero } end
    return { numero }
  end
  return { MULTIMEDIA[key:lower()] or (key:gsub("^xf86", "XF86")) }
end
local function chord(mods, key)
  mods = trim(mods):gsub("%s+", " + ")
  return mods == "" and trim(key) or mods .. " + " .. trim(key)
end
local function bind(mods, key, fn, opts)
  for _, k in ipairs(key_variants(key, mods)) do hl.bind(chord(mods, k), fn, opts) end
end
local function unbind(mods, key)
  for _, k in ipairs(key_variants(key, mods)) do pcall(hl.unbind, chord(mods, k)) end
end

-- --- Órdenes de Hyprland por su nombre ---
local LADOS = { l = "left", r = "right", u = "up", d = "down" }
local function lado(v) return LADOS[v] or v end
local function escritorio(v) return tonumber(v) and not v:match("^[+-]") and tonumber(v) or v end
-- Se ejecuta al pulsar la tecla. Si en ese momento no se puede (no hay grupo, no hay otra pantalla), no pasa nada
local function al_pulsar(crea) return function() pcall(function() hl.dispatch(crea()) end) end end

local ORDENES = {
  exec = function(a) return exec_cmd(a) end,
  killactive = function() return win.close() end,
  fullscreen = function(a) return win.fullscreen({ mode = a == "1" and "maximized" or "fullscreen" }) end,
  togglefloating = function() return win.float({ action = "toggle" }) end,
  centerwindow = function() return win.center() end,
  pin = function() return win.pin() end,
  pseudo = function() return win.pseudo() end,
  bringactivetotop = function() return win.bring_to_top() end,
  resizewindow = function() return win.resize() end,
  resizeactive = function(a)
    local x, y = a:match("^(%-?%d+)%s+(%-?%d+)$")
    return win.resize({ x = tonumber(x) or 0, y = tonumber(y) or 0, relative = true })
  end,
  movewindow = function(a) if a == "" then return win.drag() end return al_pulsar(function() return win.move({ direction = lado(a) }) end) end,
  swapwindow = function(a) return al_pulsar(function() return win.swap({ direction = lado(a) }) end) end,
  movefocus = function(a) return function() ventanas.foco(lado(a)) end end,
  cyclenext = function(a) return function() ventanas.siguiente(a == "prev" or a == "b") end end,
  layoutmsg = function(a) return al_pulsar(function() return dsp.layout(a) end) end,
  splitratio = function(a) return al_pulsar(function() return dsp.layout("splitratio " .. a) end) end,
  workspace = function(a) return al_pulsar(function() return dsp.focus({ workspace = escritorio(a) }) end) end,
  movetoworkspace = function(a) return al_pulsar(function() return win.move({ workspace = escritorio(a) }) end) end,
  movetoworkspacesilent = function(a) return al_pulsar(function() return win.move({ workspace = escritorio(a), follow = false }) end) end,
  movecurrentworkspacetomonitor = function(a) return al_pulsar(function() return dsp.workspace.move({ monitor = a }) end) end,
  togglespecialworkspace = function(a) if a == "" then return dsp.workspace.toggle_special() end return dsp.workspace.toggle_special(a) end,
  togglegroup = function() return dsp.group.toggle() end,
  changegroupactive = function(a) return al_pulsar(function() return a == "b" and dsp.group.prev() or dsp.group.next() end) end,
  moveintogroup = function(a) return al_pulsar(function() return win.move({ into_group = lado(a) }) end) end,
  moveoutofgroup = function() return al_pulsar(function() return win.move({ out_of_group = true }) end) end,
  setprop = function(a)
    local prop, valor = a:match("^active%s+(%S+)%s+(.+)$")
    return al_pulsar(function() return win.set_prop({ prop = prop, value = valor }) end)
  end,
}
local function dispatch(nombre, args)
  nombre, args = trim(nombre), trim(args)
  local orden = ORDENES[nombre]
  if orden then return orden(args) end
  -- Una que no está en la lista no hace nada, y "remanso revisar" lo cuenta
  local d = debug.getinfo(2, "Sl")
  fallo((d and d.short_src .. ":" .. d.currentline .. ": " or "") .. 'alejo.dispatch("' .. nombre .. '"): unknown')
  return dsp.no_op()
end

return { bind = bind, unbind = unbind, exec_cmd = exec_cmd, dispatch = dispatch, trim = trim, chord = chord, key_variants = key_variants }
