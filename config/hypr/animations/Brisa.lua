-- Brisa: las ventanas entran deslizándose por su lado y los escritorios corren de izquierda a derecha.
hl.curve("brisa", { type = "bezier", points = { { 0.2, 0.8 }, { 0.3, 1.0 } } })
for hoja, a in pairs({
  windowsIn = { 4, "slide" }, windowsOut = { 3.5, "slide" }, windowsMove = { 4, "slide" },
  workspaces = { 4.5, "slide" }, workspacesIn = { 4.5, "slide" }, workspacesOut = { 4.5, "slide" },
  specialWorkspace = { 4, "slidevert" }, specialWorkspaceIn = { 4, "slidevert" }, specialWorkspaceOut = { 3.5, "slidevert" },
}) do hl.animation({ leaf = hoja, enabled = true, speed = a[1], bezier = "brisa", style = a[2] }) end
