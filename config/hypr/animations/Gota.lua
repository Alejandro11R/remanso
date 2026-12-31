-- Gota: las ventanas caen en su sitio y rebotan un poco. Redibuja más: mejor en equipos con fuerza.
hl.curve("gota", { type = "bezier", points = { { 0.3, 1.35 }, { 0.5, 1.0 } } })
hl.curve("gotaSale", { type = "bezier", points = { { 0.4, 0.0 }, { 0.8, 0.4 } } })
for hoja, a in pairs({
  windowsIn = { 5, "gota", "popin 70%" }, windowsOut = { 3, "gotaSale", "popin 80%" }, windowsMove = { 5, "gota", "slide" },
  workspaces = { 5, "gota", "slidefade 20%" }, workspacesIn = { 5, "gota", "slidefade 20%" }, workspacesOut = { 5, "gota", "slidefade 20%" },
  specialWorkspace = { 5, "gota", "slidevert" }, specialWorkspaceIn = { 5, "gota", "slidevert" }, specialWorkspaceOut = { 3, "gotaSale", "slidevert" },
}) do hl.animation({ leaf = hoja, enabled = true, speed = a[1], bezier = a[2], style = a[3] }) end
