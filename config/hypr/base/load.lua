-- ==================================================
--  Remanso: carga la configuración en este orden
--    1. base    lo que necesita cualquier escritorio
--    2. alejo   la manera de Remanso
--    3. custom  lo de cada persona (actualizar no lo toca)
--  Si algo se repite, gana lo último. Para cambiar un archivo entero de
--  base o alejo, pon tu versión en custom/replace/base o custom/replace/alejo.
-- ==================================================
local config = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
local hypr = config .. "/hypr"

local function exists(path)
  local f = io.open(path, "r")
  if f then f:close() end
  return f ~= nil
end

-- Un archivo con un error se salta, para que el resto del escritorio cargue igual.
-- Los errores quedan anotados para "remanso revisar".
local errors = {}
local function load(dir, name)
  local path = hypr .. "/" .. dir .. "/" .. name .. ".lua"
  local own = hypr .. "/custom/replace/" .. dir .. "/" .. name .. ".lua"
  if dir ~= "custom" and exists(own) then path = own end
  if not exists(path) then return end
  local ok, err = pcall(dofile, path)
  if not ok then
    print("[WARN] " .. tostring(err))
    table.insert(errors, (tostring(err):gsub("\n.*", "")))
  end
end

-- Lo que pueden usar los archivos de alejo y custom
local function helper(name, ...) return assert(loadfile(hypr .. "/base/helpers/" .. name .. ".lua"))(...) end
local ventanas = helper("ventanas")
local keys = helper("keybinds", ventanas, function(text) table.insert(errors, text) end)
alejo = {
  ventanas = ventanas,
  bind = keys.bind,
  unbind = keys.unbind,
  exec_cmd = keys.exec_cmd,
  dispatch = keys.dispatch,
  exec_once = helper("startup").exec_once,
  window_rule = function(regla) hl.window_rule(regla) end,
  layer_rule = function(regla) hl.layer_rule(regla) end,
}

load("base", "defaults")
load("custom", "defaults")
for _, name in ipairs({ "env", "startup", "window_rules", "layer_rules", "keybinds", "settings", "laptops" }) do
  load("base", name)
end
for _, name in ipairs({ "window_rules", "layer_rules", "keybinds", "settings", "decorations", "animations", "effects", "opencode", "workspaces" }) do
  load("alejo", name)
end
for _, name in ipairs({ "env", "startup", "window_rules", "layer_rules", "keybinds", "settings", "keyboard", "decorations", "animations", "laptops" }) do
  load("custom", name)
end
load("base", "monitors")
load(".", "monitors")           -- lo que guarda nwg-displays
load("custom", "monitors")
load("custom", "workspaces")
pcall(ventanas.recuerda)        -- el orden de ventanas que elegiste en esta sesión

local note = io.open((os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/alejodots-errors", "w")
if note then
  note:write(table.concat(errors, "\n"))
  note:close()
end
