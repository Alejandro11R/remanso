#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Smart Eco / Power Profile Manager
#  Dynamically tunes Celeron CPU, powerprofilesctl & Hyprland
# ==================================================

AC_SUPPLY="/sys/class/power_supply/ADP1/online"

set_profile() (
  local profile="$1" previous blur fps title icon result
  exec 9>"${XDG_RUNTIME_DIR:-/run/user/$UID}/hypr-power-profile.lock" || return 1
  flock -w 3 9 || return 1

  previous=$(powerprofilesctl get) || return 1
  if [[ "$profile" == toggle ]]; then
    if [[ "$previous" == power-saver ]]; then
      profile=balanced
    else
      profile=power-saver
    fi
  fi
  case "$profile" in
    balanced)
      blur=true
      fps=15
      title="$(t "Perfil equilibrado" "Balanced profile")"
      icon=battery-charging
      ;;
    power-saver)
      blur=false
      fps=10
      title="$(t "Modo Eco" "Eco mode")"
      icon=battery-low
      ;;
  esac

  if ! powerprofilesctl set "$profile"; then
    notify-send -u normal -a "Power Manager" "$(t "No se pudo cambiar el perfil de energía" "Could not change the power profile")"
    return 1
  fi

  if ! result=$(hyprctl eval "hl.config({ decoration = { blur = { enabled = $blur } }, misc = { render_unfocused_fps = $fps } })") || [[ "$result" != ok ]]; then
    powerprofilesctl set "$previous" || true
    notify-send -u normal -a "Power Manager" "$(t "No se pudo aplicar el perfil en Hyprland" "Could not apply the profile in Hyprland")"
    return 1
  fi

  notify-send -u low -a "Power Manager" -i "$icon" "$title" || true
)

apply_profile() {
  local is_online
  is_online=$(cat "$AC_SUPPLY" 2>/dev/null) || is_online=1
  if [[ "$is_online" == 1 ]]; then
    set_profile balanced
  else
    set_profile power-saver
  fi
}

# If run with --toggle
if [[ "${1:-}" == "--toggle" ]]; then
  set_profile toggle
  exit $?
fi

# If run once
if [[ "${1:-}" != "--daemon" ]]; then
  apply_profile
  exit $?
fi

# Daemon mode: Listen to kernel power_supply uevents (0% idle CPU)
apply_profile
udevadm monitor --subsystem-match=power_supply --udev | while read -r line; do
  if echo "$line" | grep -q "change"; then
    sleep 0.5
    apply_profile
  fi
done
