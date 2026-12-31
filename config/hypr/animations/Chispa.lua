-- Chispa: todo responde al instante, con el movimiento justo para no perderse.
hl.curve("chispa", { type = "bezier", points = { { 0.1, 0.9 }, { 0.2, 1.0 } } })
for hoja, a in pairs({
  windowsIn = { 1.8, "popin 94%" }, windowsOut = { 1.5, "popin 94%" }, windowsMove = { 1.8, "slide" },
  workspaces = { 2, "slidefade 12%" }, workspacesIn = { 2, "slidefade 12%" }, workspacesOut = { 2, "slidefade 12%" },
  specialWorkspace = { 1.8, "fade" }, specialWorkspaceIn = { 1.8, "fade" }, specialWorkspaceOut = { 1.5, "fade" },
  layersIn = { 1.5, "fade" }, layersOut = { 1.2, "fade" },
}) do hl.animation({ leaf = hoja, enabled = true, speed = a[1], bezier = "chispa", style = a[2] }) end
for hoja, tiempo in pairs({ fadeIn = 1.5, fadeOut = 1.2, fadeLayersIn = 1.5, fadeLayersOut = 1.2, border = 1.5 }) do
  hl.animation({ leaf = hoja, enabled = true, speed = tiempo, bezier = "chispa" })
end
