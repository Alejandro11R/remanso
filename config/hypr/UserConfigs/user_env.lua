-- ==================================================
--  KoolDots (2026)
--  Project URL: https://github.com/LinuxBeginnings
--  License: GNU GPLv3
--  SPDX-License-Identifier: GPL-3.0-or-later
-- ==================================================

-- User ENV overrides (auto-generated).
-- Add values using: hl.env("KEY", "VALUE")
-- Example:
-- hl.env("MOZ_ENABLE_WAYLAND", "1")

-- Converted from ENVariables.conf
hl.env("LANG", "en_US.UTF-8")
hl.env("LC_ALL", "en_US.UTF-8")
hl.env("LANGUAGE", "en_US:en")

-- --------------------------------------------------
--  GPU Intel UHD 600 (Gemini Lake): corrige variables de NVIDIA
--  que trae system_env.lua. Con "nvidia" VA-API fallaba y el video
--  se decodificaba por CPU (más calor y batería).
-- --------------------------------------------------
hl.env("LIBVA_DRIVER_NAME", "iHD")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "mesa")
