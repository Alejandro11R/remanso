-- Las teclas de ventanas con un hl falso que anota lo que se le pide.
--   lua ventanas.lua CARPETA_HYPR CASO     sale con error si algo no cuadra
local hypr, caso = arg[1], arg[2]
local hechas, config, eventos, avisos = {}, { ["decoration.blur.enabled"] = true, ["cursor.zoom_factor"] = 1.0, ["scrolling.direction"] = "right" }, {}, {}
local function txt(v)
  if type(v) ~= "table" then return tostring(v) end
  if v.address then return v.address end
  local k = {}; for c in pairs(v) do k[#k + 1] = tostring(c) end table.sort(k)
  for i, c in ipairs(k) do k[i] = c .. "=" .. txt(v[c] == nil and v[tonumber(c)] or v[c]) end
  return "{" .. table.concat(k, ",") .. "}"
end
local function grupo(nombre) return setmetatable({}, { __index = function(_, k) return function(a) return nombre .. k .. " " .. txt(a == nil and "" or a) end end }) end
local ws = { id = 3, name = "3", special = false, tiled_layout = "dwindle" }
local activa = { address = "0xa", class = "a", floating = false, workspace = ws }
local otra = { address = "0xb", class = "b", floating = false, workspace = ws }
local ventanas, monitor = { activa, otra }, { name = "eDP-1", x = 100, y = 0, width = 1000, height = 500, scale = 1, transform = 0 }
local teclados = { { type = "keyboard", main = true, layout = "us,es", active_layout_index = 0 } }
local dsp = grupo(""); dsp = setmetatable({ window = grupo("window."), group = grupo("group."), workspace = grupo("workspace.") }, { __index = getmetatable(dsp).__index })
hl = {
  dsp = dsp, dispatch = function(d) if type(d) == "function" then d() else hechas[#hechas + 1] = d end end,
  exec_cmd = function(c, r) hechas[#hechas + 1] = (c:match("avisos.sh") and "aviso" or "exec " .. c) .. (r and " " .. txt(r) or "") end,
  get_active_window = function() return activa end, get_active_workspace = function() return ws end, get_active_monitor = function() return monitor end,
  get_windows = function() return ventanas end, get_workspace_windows = function() return ventanas end, get_devices = function() return teclados end,
  get_config = function(k) return config[k] end, config = function(t) hechas[#hechas + 1] = "config " .. txt(t) end,
  workspace_rule = function(t) hechas[#hechas + 1] = "regla " .. txt(t) end, on = function(e, f) eventos[e] = f; return {} end,
  bind = function(t, f) hechas[#hechas + 1] = "bind " .. t end, unbind = function(t) hechas[#hechas + 1] = "unbind " .. t end,
}
local function carga(n, ...) return assert(loadfile(hypr .. "/base/helpers/" .. n .. ".lua"))(...) end
local fallos = {}
local V = carga("ventanas"); local K = carga("keybinds", V, function(t) fallos[#fallos + 1] = t end)
local function sale(esperado)
  local real = table.concat(hechas, "\n"); hechas = {}
  if real ~= esperado then io.stderr:write("esperaba:\n", esperado, "\nsalió:\n", real, "\n"); os.exit(1) end
end
local function orden(n, a) hl.dispatch(K.dispatch(n, a)) end
local ARRIBA = "\nwindow.bring_to_top "

local casos = {
  foco = function()
    V.foco("left"); sale("focus {direction=left}")
    ws.tiled_layout = "monocle"; V.foco("left"); sale("layout cycleprev" .. ARRIBA); V.foco("down"); sale("layout cyclenext" .. ARRIBA)
    ws.tiled_layout = "scrolling"; V.siguiente(); sale("layout focus r" .. ARRIBA)
    activa.floating = true; V.siguiente(true); sale("window.cycle_next {next=false}" .. ARRIBA)
  end,
  forma = function()
    V.disposicion("monocle"); sale("regla {layout=monocle,workspace=3}\naviso")
    V.disposicion(); sale("regla {layout=master,workspace=3}\naviso")
    V.disposicion("inventada"); sale("")
    carga("ventanas").recuerda(); sale("regla {layout=master,workspace=3}")      -- como al recargar la configuración
  end,
  ordenes = function()
    for _, o in ipairs({ { "movewindow", "l", "window.move {direction=left}" }, { "swapwindow", "u", "window.swap {direction=up}" },
      { "togglegroup", "", "group.toggle " }, { "changegroupactive", "b", "group.prev " }, { "moveintogroup", "r", "window.move {into_group=right}" },
      { "moveoutofgroup", "", "window.move {out_of_group=true}" }, { "layoutmsg", "swapcol l", "layout swapcol l" }, { "pseudo", "", "window.pseudo " },
      { "splitratio", "0.3 exact", "layout splitratio 0.3 exact" }, { "movecurrentworkspacetomonitor", "l", "workspace.move {monitor=l}" },
      { "setprop", "active opaque toggle", "window.set_prop {prop=opaque,value=toggle}" }, { "workspace", "4", "focus {workspace=4}" },
      { "movetoworkspace", "+1", "window.move {workspace=+1}" }, { "resizeactive", "-50 0", "window.resize {relative=true,x=-50,y=0}" },
      { "killactive", "", "window.close " }, { "exec", "thunar", "exec_cmd thunar" } }) do orden(o[1], o[2]); sale(o[3]) end
  end,
  desconocida = function() orden("inventada", "x"); sale("no_op "); assert(#fallos == 1 and fallos[1]:match("inventada")) end,
  teclas = function()
    K.bind("SUPER SHIFT", "code:10", "x"); sale("bind SUPER + SHIFT + exclam\nbind SUPER + SHIFT + 1")
    K.bind("SUPER", "code:19", "x"); K.unbind("", "xf86audiomute"); sale("bind SUPER + 0\nunbind XF86AudioMute")
    ALEJODOTS_DEFAULTS = { term = "foot" }; assert(K.exec_cmd("$term -e top $HOME") == "exec_cmd foot -e top $HOME")
  end,
  flotar = function()
    otra.floating = true; V.flotar_todas(); sale("window.float {action=on,window=0xa}\nwindow.float {action=on,window=0xb}")
    activa.floating = true; V.flotar_todas(); sale("window.float {action=off,window=0xa}\nwindow.float {action=off,window=0xb}")
  end,
  desplegable = function()
    local FONDO = { id = -98, name = "special:scratchpad", special = true }
    V.desplegable("kitty", true); sale("exec kitty -o remember_window_size=no --class kitty-dropterm {float=true,tag=+desplegable,workspace=special:scratchpad silent}")
    V.desplegable("kitty"); sale("exec kitty -o remember_window_size=no --class kitty-dropterm {float=true,move=175 50,size=650 325,tag=+desplegable}")
    local d = { address = "0xd", class = "kitty-dropterm", workspace = FONDO }; ventanas[3] = d
    V.desplegable("kitty", true); sale("")
    monitor.transform = 1      -- girada: 500 de ancho y 1000 de alto
    V.desplegable("kitty")
    local todo = table.concat(hechas, "\n"); hechas = {}
    assert(todo:find("resize {window=0xd,x=325,y=650}", 1, true) and todo:find("window.move {window=0xd,x=187,y=100}", 1, true) and todo:find("focus {window=0xd}", 1, true), todo)
    d.workspace = ws; V.desplegable("kitty"); sale("window.move {follow=false,window=0xd,workspace=special:scratchpad}")   -- se funde: ni se achica ni se desliza
    d.class, d.tags = "foot", { "desplegable*" }; V.desplegable("foot"); sale("window.move {follow=false,window=0xd,workspace=special:scratchpad}")
  end,
  teclado = function()
    V.teclado(); sale("exec hyprctl switchxkblayout all 1\naviso")
    V.teclado_ventana(); sale("exec hyprctl switchxkblayout all 1\naviso"); teclados[1].active_layout_index = 1
    eventos["window.active"](otra); sale("exec hyprctl switchxkblayout all 0"); eventos["window.active"](activa); sale("")
    V.teclado(); sale("exec hyprctl switchxkblayout all 0\naviso"); eventos["window.active"](otra); sale("")
    teclados[1].layout = "latam"; teclados[1].active_layout_index = 0; V.teclado(); sale("aviso")
  end,
  pantalla = function()
    V.desenfoque(); sale("config {decoration={blur={enabled=false}}}\naviso")
    V.zoom(2); V.zoom(0.5); sale("config {cursor={zoom_factor=2.0}}\nconfig {cursor={zoom_factor=1.0}}")
    V.sentido(); sale("config {scrolling={direction=down}}"); V.ancho(); sale("")
    ws.tiled_layout = "scrolling"; V.ancho(); sale("layout colresize +conf"); V.terminar(); sale("window.signal {signal=15}")
  end,
}
casos[caso]()
