#!/usr/bin/env bash
# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================

# For Hyprlock
#pidof hyprlock || hyprlock -q

# Actualiza el clima de la ciudad de weather.json (no busca la ubicación por internet)
python3 "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/weather-panel.py" >/dev/null 2>&1 &

loginctl lock-session

