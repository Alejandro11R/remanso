#!/usr/bin/env bash
. "${XDG_CONFIG_HOME:-$HOME/.config}/hypr/UserScripts/lang.sh"
# ==================================================
#  Remanso (2026) - System Cleaner & Resource Booster
#  Project: https://github.com/Alejandro11R/remanso
# ==================================================

notify-send -e -u low -a "System Cleaner" -i "system-cleaner" \
  -h string:x-canonical-private-synchronous:cleaner_notif \
  "$(t "🧹 Optimizando Sistema..." "🧹 Cleaning up...")" "$(t "Purgando cachés temporales y registros antiguos." "Removing temporary caches and old logs.")"

before_avail=$(df -h / | awk 'NR==2 {print $4}')

# 1. Vacuum systemd logs to 3 days / 50M
journalctl --user --vacuum-time=3d --vacuum-size=30M >/dev/null 2>&1 || true

# 2. Clean thumbnail cache older than 7 days
if [[ -d "$HOME/.cache/thumbnails" ]]; then
  find "$HOME/.cache/thumbnails" -type f -atime +7 -delete 2>/dev/null || true
fi

# 3. Clean temporary cliphist thumbs older than 2 days
if [[ -d "${XDG_CACHE_HOME:-$HOME/.cache}/cliphist_thumbs" ]]; then
  find "${XDG_CACHE_HOME:-$HOME/.cache}/cliphist_thumbs" -type f -mtime +2 -delete 2>/dev/null || true
fi

# 4. Clean Yay / Pacman cached packages if tool is available
if command -v paccache >/dev/null 2>&1; then
  # Keeps latest 2 package versions for rollback safety
  paccache -r -k2 >/dev/null 2>&1 || true
elif command -v dnf >/dev/null 2>&1; then
  # Fedora keeps no packages by default; this only cleans if that was turned on. -n: a shortcut never asks a password
  sudo -n dnf clean packages >/dev/null 2>&1 || true
fi

# 5. Flush file system writes
sync

after_avail=$(df -h / | awk 'NR==2 {print $4}')
ram_info=$(free -h | awk 'NR==2 {print $3 "/" $2}')

notify-send -e -u normal -a "System Cleaner" -i "dialog-information" \
  -h string:x-canonical-private-synchronous:cleaner_notif \
  "$(t "✨ Sistema Optimizado" "✨ Clean-up finished")" \
  "$(t "Espacio libre en disco: ${after_avail}\nMemoria RAM en uso: ${ram_info}\n¡Todo limpio y fluido!" "Free disk space: ${after_avail}\nRAM in use: ${ram_info}")"
