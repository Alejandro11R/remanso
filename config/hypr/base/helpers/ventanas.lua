-- Lo que hacen las teclas de ventanas. Todo pasa dentro de Hyprland, sin abrir programas.
-- En tus archivos de custom lo tienes como alejo.ventanas; por ejemplo:
--   alejo.bind("SUPER", "F9", function() alejo.ventanas.disposicion("scrolling") end)
local V = {}
local dsp = hl.dsp
local FONDO = "special:scratchpad"      -- donde espera escondida la terminal desplegable
local CLASE = "kitty-dropterm"

-- Una orden que no se puede cumplir (no hay ventana en ese lado…) no hace nada
local function haz(orden) if orden then pcall(hl.dispatch, orden) end end
local function comillas(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

-- Notificación en el idioma de Remanso
local function avisa(grupo, icono, es, en, texto)
  hl.exec_cmd("bash -c " .. comillas([[. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/avisos.sh"; avisa "$1" "$2" "$(t "$3" "$4")" "$5"]])
    .. " _ " .. table.concat({ comillas(grupo), comillas(icono), comillas(es), comillas(en), comillas(texto or "") }, " "))
end

local function forma() local e = hl.get_active_workspace(); return e and e.tiled_layout or "dwindle" end

-- --- Ir de una ventana a otra ---
local ATRAS = { left = true, up = true }
function V.siguiente(atras)
  local w, f = hl.get_active_window(), forma()
  if w and not w.floating and f == "scrolling" then haz(dsp.layout(atras and "focus l" or "focus r"))
  elseif w and not w.floating and f == "monocle" then haz(dsp.layout(atras and "cycleprev" or "cyclenext"))
  else haz(dsp.window.cycle_next({ next = not atras })) end
  haz(dsp.window.bring_to_top())
end
-- Hacia un lado. En monocle solo se ve una ventana: las flechas pasan a la anterior o a la siguiente
function V.foco(lado)
  local w = hl.get_active_window()
  if w and not w.floating and forma() == "monocle" then V.siguiente(ATRAS[lado]) else haz(dsp.focus({ direction = lado })) end
end

-- --- Cómo se ordenan las ventanas de este escritorio ---
local FORMAS = { "dwindle", "master", "scrolling", "monocle" }
local NOMBRES = {
  dwindle = { "Orden en espiral", "Spiral layout" }, master = { "Orden con ventana principal", "Main window layout" },
  scrolling = { "Orden en columnas", "Columns layout" }, monocle = { "Una ventana a la vez", "One window at a time" },
}
-- Lo elegido dura toda la sesión, también si la configuración se vuelve a cargar
local memoria = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/remanso-formas-" .. (os.getenv("HYPRLAND_INSTANCE_SIGNATURE") or "0")
local elegidas = {}
local function pon(escritorio, cual) hl.workspace_rule({ workspace = escritorio, layout = cual }) end

function V.disposicion(cual)   -- sin nombre: la siguiente de la lista
  local e = hl.get_active_workspace()
  if not e then return end
  if not cual then
    cual = FORMAS[1]
    for i, f in ipairs(FORMAS) do if f == e.tiled_layout then cual = FORMAS[i % #FORMAS + 1] end end
  end
  if not NOMBRES[cual] then return end
  local id = (e.special and e.name) or (e.id and e.id > 0 and tostring(e.id)) or ("name:" .. e.name)
  pon(id, cual)
  elegidas[id] = cual
  local f = io.open(memoria, "w")
  if f then for k, v in pairs(elegidas) do f:write(v, " ", k, "\n") end f:close() end
  avisa("ventanas", "view-grid-symbolic", NOMBRES[cual][1], NOMBRES[cual][2])
end
function V.recuerda()   -- la llama load.lua al terminar de cargar
  local f = io.open(memoria, "r")
  if not f then return end
  for linea in f:lines() do
    local cual, id = linea:match("^(%l+) (.+)$")
    if NOMBRES[cual] then elegidas[id] = cual; pon(id, cual) end
  end
  f:close()
end

-- En columnas, la ventana pasa al siguiente ancho; en las demás formas no hace nada
function V.ancho() if forma() == "scrolling" then haz(dsp.layout("colresize +conf")) end end
function V.sentido(cual)   -- hacia dónde corren las columnas: "right", "down" o, sin nombre, la otra
  hl.config({ scrolling = { direction = cual or (hl.get_config("scrolling.direction") == "right" and "down" or "right") } })
end

-- Si queda alguna acomodada, flotan todas; si ya flotan todas, vuelven a acomodarse
function V.flotar_todas()
  local e = hl.get_active_workspace()
  local todas, accion = e and hl.get_workspace_windows(e) or {}, "off"
  for _, w in ipairs(todas) do if not w.floating then accion = "on" end end
  for _, w in ipairs(todas) do haz(dsp.window.float({ window = w, action = accion })) end
end

function V.terminar() if hl.get_active_window() then haz(dsp.window.signal({ signal = 15 })) end end   -- el programa entero, no solo la ventana

-- --- Pantalla ---
function V.desenfoque()
  local si = not hl.get_config("decoration.blur.enabled")
  hl.config({ decoration = { blur = { enabled = si } } })
  avisa("ventanas", "preferences-desktop-display", "Desenfoque", "Blur", si and "✓" or "✕")
end
function V.zoom(por) hl.config({ cursor = { zoom_factor = math.max(1.0, math.min(16.0, hl.get_config("cursor.zoom_factor") * por)) } }) end

-- --- Terminal desplegable ---
local function la_desplegable()
  for _, w in ipairs(hl.get_windows()) do
    if w.class == CLASE or w.initial_class == CLASE then return w end
    for _, e in ipairs(type(w.tags) == "table" and w.tags or {}) do if e:gsub("%*$", "") == "desplegable" then return w end end
  end
end
local function lugar()   -- 65 % de la pantalla, centrada y a un 10 % del borde de arriba
  local m = hl.get_active_monitor()
  local an, al = m.width / m.scale, m.height / m.scale
  if m.transform % 2 == 1 then an, al = al, an end      -- pantalla girada
  local w, h = math.floor(an * 0.65), math.floor(al * 0.65)
  return { x = math.floor((an - w) / 2), y = math.floor(al * 0.1), w = w, h = h, mx = m.x, my = m.y }
end
-- La muestra donde estás o la esconde. Con lista = true solo la deja abierta y escondida (al iniciar sesión)
function V.desplegable(terminal, lista)
  terminal = terminal or "kitty"
  local w, aqui = la_desplegable(), hl.get_active_workspace()
  if not w then
    -- kitty se abre maximizada si la anterior lo estaba: esta no
    if terminal:match("^kitty") and not terminal:match("%-%-class") then terminal = terminal:gsub("^kitty", "kitty -o remember_window_size=no --class " .. CLASE, 1) end
    local reglas = { float = true, tag = "+desplegable" }
    if lista then reglas.workspace = FONDO .. " silent"
    else local l = lugar(); reglas.size, reglas.move = l.w .. " " .. l.h, l.x .. " " .. l.y end
    return hl.exec_cmd(terminal, reglas)
  end
  if lista then return end
  if w.workspace and aqui and w.workspace.name == aqui.name then
    return haz(dsp.window.move({ window = w, workspace = FONDO, follow = false }))
  end
  local l = lugar()
  haz(dsp.window.move({ window = w, workspace = aqui, follow = false }))
  haz(dsp.window.fullscreen_state({ window = w, internal = 0, client = 0 }))
  haz(dsp.window.float({ window = w, action = "on" }))
  haz(dsp.window.resize({ window = w, x = l.w, y = l.h }))
  haz(dsp.window.move({ window = w, x = l.mx + l.x, y = l.my + l.y }))
  haz(dsp.focus({ window = w }))
end

-- --- Idioma del teclado (los de kb_layout, en custom/keyboard.lua) ---
local por_ventana   -- nil: el mismo en todas; si no, el que usa cada ventana
local function teclado()
  local k
  for _, d in ipairs(hl.get_devices()) do if d.type == "keyboard" and (d.main or not k) then k = d end end
  local idiomas = {}
  for l in ((k and k.layout) or ""):gmatch("[^,%s]+") do idiomas[#idiomas + 1] = l end
  return idiomas, (k and k.active_layout_index) or 0
end
local function escribe_en(i) hl.exec_cmd("hyprctl switchxkblayout all " .. i) end
local function cambia_teclado()
  local idiomas, i = teclado()
  if #idiomas == 0 then return end
  i = (i + 1) % #idiomas
  if #idiomas > 1 then escribe_en(i) end
  avisa("teclado", "input-keyboard", "Teclado", "Keyboard", idiomas[i + 1])
  return i
end
function V.teclado() por_ventana = nil; cambia_teclado() end
function V.teclado_ventana()
  local w = hl.get_active_window()
  if not w then return end
  if not por_ventana then
    por_ventana = {}
    if not V.oyendo then
      V.oyendo = hl.on("window.active", function(v)
        if not (por_ventana and v) then return end
        local idiomas, i = teclado()
        local suyo = por_ventana[v.address] or 0
        if suyo ~= i and suyo < #idiomas then escribe_en(suyo) end
      end)
      hl.on("window.destroy", function(v) if por_ventana and v then por_ventana[v.address] = nil end end)
    end
  end
  por_ventana[w.address] = cambia_teclado()
end

return V
