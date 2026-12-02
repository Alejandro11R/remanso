#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Zen Mode - Deep Focus Sprints
#  Toggle: Waybar hide/show, Fullscreen, Warm light, DND
# ==================================================

session_dir="${XDG_RUNTIME_DIR:?}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:?}"
state_file="$session_dir/zen-mode.state"
exec 9>"$session_dir/zen-mode.lock" || exit 1
flock -w 3 9 || exit 1

set_window_mode() {
  local address="$1" mode="$2" result
  [[ "$address" =~ ^0x[0-9a-fA-F]+$ ]] || return 1
  result=$(hyprctl dispatch "hl.dsp.window.fullscreen_state({ window = \"address:$address\", action = \"set\", internal = $mode, client = -1 })") && [[ "$result" == ok ]]
}

start_zen() {
  local active_window address maximized=- sunset_pid=- waybar_changed=0 dnd_changed=0
  active_window=$(hyprctl -j activewindow) || return 1
  : > "$state_file" || return 1

  address=$(jq -r 'select(.fullscreen == 0) | .address // empty' <<< "$active_window")
  if [[ -n "$address" ]] && set_window_mode "$address" 1; then
    maximized="$address"
  fi

  if pkill -SIGUSR1 -u "$UID" -x waybar; then
    waybar_changed=1
  fi
  if command -v hyprsunset >/dev/null && ! pgrep -u "$UID" -x hyprsunset >/dev/null; then
    hyprsunset -t "${HYPRSUNSET_TEMP:-4500}" </dev/null >/dev/null 2>&1 9>&- &
    sunset_pid=$!
  fi
  if [[ "$(timeout 1s swaync-client --get-dnd 2>/dev/null)" == false ]] && timeout 1s swaync-client --dnd-on >/dev/null; then
    dnd_changed=1
  fi

  printf '%s %s %s %s\n' "$maximized" "$sunset_pid" "$waybar_changed" "$dnd_changed" > "$state_file"
  notify-send -u low -a "Zen Mode" "$(t "Modo Zen activado" "Zen mode on")" || true
}

stop_zen() {
  local maximized sunset_pid waybar_changed dnd_changed
  read -r maximized sunset_pid waybar_changed dnd_changed < "$state_file"

  if [[ "$maximized" != - ]] && hyprctl -j clients | jq -e --arg address "$maximized" 'any(.[]; .address == $address and .fullscreen == 1)' >/dev/null; then
    set_window_mode "$maximized" 0 || true
  fi
  if [[ "$waybar_changed" == 1 ]]; then
    pkill -SIGUSR1 -u "$UID" -x waybar || true
  fi
  if [[ "$sunset_pid" =~ ^[0-9]+$ ]] && pgrep -u "$UID" -x hyprsunset | grep -Fxq "$sunset_pid"; then
    kill "$sunset_pid" 2>/dev/null || true
  fi
  if [[ "$dnd_changed" == 1 ]]; then
    timeout 1s swaync-client --dnd-off >/dev/null || true
  fi

  rm -f "$state_file"
  notify-send -u low -a "Zen Mode" "$(t "Modo Zen desactivado" "Zen mode off")" || true
}

case "${1:-toggle}" in
  --on) [[ -f "$state_file" ]] || start_zen ;;
  --off) [[ ! -f "$state_file" ]] || stop_zen ;;
  toggle)
    if [[ -f "$state_file" ]]; then
      stop_zen
    else
      start_zen
    fi
    ;;
  *) exit 2 ;;
esac
