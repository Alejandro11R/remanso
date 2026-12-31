-- Carga la configuración de Hyprland con un hl falso, desde XDG_CONFIG_HOME/hypr.
--   lua configuracion.lua carga | arranque | descripciones | tecla "SUPER + X" | ventana CLASE TÍTULO
local caso, uno, dos = arg[1], arg[2], arg[3]
local cualquiera; cualquiera = setmetatable({}, { __index = function() return cualquiera end, __call = function() return cualquiera end })
local reglas, eventos, teclas, abiertos = {}, {}, {}, {}
hl = setmetatable({
  window_rule = function(r) reglas[#reglas + 1] = r end,
  on = function(e, f) eventos[e] = eventos[e] or {}; table.insert(eventos[e], f) end,
  bind = function(t, que, o) teclas[t] = { que = que, texto = o and o.description or "" } end,
  unbind = function(t) teclas[t] = nil end,
  exec_cmd = function(c) abiertos[#abiertos + 1] = c end,
  get_windows = function() return {} end,
  dsp = setmetatable({ exec_cmd = function(c) return c end }, { __index = cualquiera }),
}, { __index = function() return function() return cualquiera end end })
local function carga() eventos = {}; dofile(os.getenv("XDG_CONFIG_HOME") .. "/hypr/hyprland.lua") end
carga()

-- Las expresiones de Hyprland (RE2) las lee grep -P, que las entiende igual
local function cumple(patron, texto)
  local no = patron:match("^negative:(.*)")
  local function q(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
  local si = os.execute("printf %s " .. q(texto) .. " | grep -qxP -- " .. q(no or patron)) and true or false
  return si == (no == nil)
end
if caso == "arranque" then
  assert(#abiertos == 0, "abrió programas al cargar")
  for _, f in ipairs(eventos["hyprland.start"]) do f() end
  local n = #abiertos; assert(n > 10, "faltan programas: " .. n)
  local visto = {}; for _, c in ipairs(abiertos) do assert(not visto[c], "repetido: " .. c); visto[c] = true end
  carga(); assert(#abiertos == n, "recargar volvió a abrir programas")
elseif caso == "descripciones" then for _, t in pairs(teclas) do print(t.texto) end
elseif caso == "tecla" then print(assert(teclas[uno], "sin atajo").que)
elseif caso == "ventana" then
  local final, etiquetas = {}, {}
  for _, r in ipairs(reglas) do
    local si = true
    for k, v in pairs(r.match) do
      if k:match("class$") then si = si and cumple(v, uno) elseif k:match("title$") then si = si and cumple(v, dos)
      elseif k == "tag" then si = si and etiquetas[v] else si = false end
    end
    if si then for k, v in pairs(r) do if k == "tag" then etiquetas[v:gsub("^%+", "")] = true elseif k ~= "match" and k ~= "name" then final[k] = tostring(v) end end end
  end
  for k, v in pairs(final) do print(k .. "=" .. v) end
end
