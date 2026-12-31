-- Marea: los escritorios suben y bajan, y las ventanas crecen despacio. Para quien va sin prisa.
hl.curve("marea", { type = "bezier", points = { { 0.35, 0.0 }, { 0.15, 1.0 } } })
for hoja, a in pairs({
  windowsIn = { 6, "popin 85%" }, windowsOut = { 5, "popin 85%" }, windowsMove = { 6, "slide" },
  workspaces = { 7, "slidefadevert 25%" }, workspacesIn = { 7, "slidefadevert 25%" }, workspacesOut = { 7, "slidefadevert 25%" },
  specialWorkspace = { 6, "slidefadevert 25%" }, specialWorkspaceIn = { 6, "slidefadevert 25%" }, specialWorkspaceOut = { 5, "slidefadevert 25%" },
}) do hl.animation({ leaf = hoja, enabled = true, speed = a[1], bezier = "marea", style = a[2] }) end
