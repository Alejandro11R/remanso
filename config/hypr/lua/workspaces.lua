-- ==================================================
--  Workspaces Configuration - Dwindle Auto-Tiling
--  Windows tile side-by-side automatically without overlapping
-- ==================================================

hl.workspace_rule({
    workspace = "1",
    monitor = "eDP-1",
    layout = "dwindle",
})

hl.workspace_rule({
    workspace = "2",
    monitor = "eDP-1",
    layout = "dwindle",
})

hl.workspace_rule({
    workspace = "3",
    monitor = "HDMI-A-1",
    layout = "dwindle",
})

hl.workspace_rule({
    workspace = "4",
    monitor = "HDMI-A-1",
    layout = "dwindle",
})

-- Smart Gaps: No gaps or borders when only 1 tiled window is visible (w[tv1])
-- Maximizes screen real estate on 1366x768 laptop & vertical display
hl.workspace_rule({
    workspace = "w[tv1]",
    gaps_out = 0,
    gaps_in = 0,
    no_border = true,
    no_rounding = true,
})

-- Fullscreen/maximized windows (f[1]) also lose gaps and borders
hl.workspace_rule({
    workspace = "f[1]",
    gaps_out = 0,
    gaps_in = 0,
    no_border = true,
    no_rounding = true,
})
