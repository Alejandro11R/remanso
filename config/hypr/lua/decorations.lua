-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- Converted from config/hypr/UserConfigs/UserDecorations.conf.
-- NOTE: wallust-hyprland.conf is hyprlang-sourced in the original config.
-- Lua parity for importing that file is still evolving; using static color fallbacks here.

-- Catppuccin Cyber-Glass / Obsidian Neon (UHD 600 friendly)
hl.config({
    general = {
        border_size = 2,
        gaps_in = 6,
        gaps_out = 10,
        col = {
            -- rim-light gradient: cyan -> mauve (neon)
            active_border = "rgba(89dcebff) rgba(cba6f7ff) 45deg",
            inactive_border = "rgba(585b70ff)",
        },
    },
})

hl.config({
    decoration = {
        rounding = 14,
        active_opacity = 0.96,
        inactive_opacity = 0.88,
        fullscreen_opacity = 1.0,
        dim_inactive = true,
        dim_strength = 0.08,
        dim_special = 0.7,
        shadow = {
            enabled = true,
            range = 8,
            render_power = 2,
            color = "rgba(00000055)",
            color_inactive = "rgba(00000033)",
            offset = "0 3",
        },
        blur = {
            enabled = true,
            size = 5,
            passes = 2,
            new_optimizations = true,
            xray = true,
            ignore_opacity = true,
            noise = 0.012,
            contrast = 1.0,
            brightness = 0.92,
            vibrancy = 0.18,
            vibrancy_darkness = 0.55,
            special = true,
            popups = true,
        },
    },
})

hl.config({
    group = {
        col = {
            border_active = "rgba(ffffffff)",
        },
        groupbar = {
            col = {
                active = "rgba(0f111aff)",
            },
        },
    },
})
