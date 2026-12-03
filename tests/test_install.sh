#!/usr/bin/env bash
# Installs and uninstalls in throwaway home folders. It never touches your real one.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
W="$(mktemp -d)"; trap 'rm -rf "${W:?}"' EXIT
OK=0; BAD=0
ok()   { OK=$((OK+1)); printf '  ok    %s\n' "$1"; }
bad()  { BAD=$((BAD+1)); printf '  FAIL  %s\n' "$1"; [[ -z "${LOG:-}" || ! -f "$LOG" ]] || tail -5 "$LOG" | sed 's/^/          /'; }
check() { local n="$1"; shift; if "$@"; then ok "$n"; else bad "$n"; fi; }
not()  { ! "$@"; }
refuses() { run "$@"; local r=$?; (( r == 1 || r == 2 )); }   # a missing script (127) is not a refusal

# A copy without .git: the tests see uncommitted changes too
mkdir "$W/repo"; (cd "$REPO" && { git ls-files -z -co --exclude-standard 2>/dev/null || find . -type f -not -path './.git/*' -print0; }) |
  while IFS= read -r -d '' f; do [[ -e "$REPO/$f" ]] && printf '%s\0' "$f"; done | rsync -a --from0 --files-from=- "$REPO/" "$W/repo/"

# Fake system: anything outside the home folder goes through these
mkdir "$W/bin" "$W/sys"; mkdir -m 700 "$W/run"
cat > "$W/bin/systemctl" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/systemctl.log"
S
cat > "$W/bin/sudo" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/sudo.log"; exit 1
S
cat > "$W/bin/gsettings" <<'S'
#!/bin/bash
f="$HOME/gsettings.$3"
if [[ $1 == get ]]; then cat "$f" 2>/dev/null || echo "'default'"; else echo "'${4//\'/}'" > "$f"; fi
S
for c in Hyprland waybar rofi swaync awww qs kitty jq playerctl wlogout hyprlock pacman; do
  command -v "$c" >/dev/null || printf '#!/bin/bash\n' > "$W/bin/$c"      # only the ones this machine lacks
done
chmod +x "$W/bin"/*

nhome() { H="$W/h$((++NH))"; mkdir -p "$H"; LOG="$H/log"; C="$H/.config"; }
NH=0
run() { local s="$1"; shift; env -i HOME="$H" PATH="$W/bin:$PATH" LANG="${TL:-C.UTF-8}" USER=tester XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" bash "$W/repo/$s" "$@" </dev/null >"$LOG" 2>&1; }
setup() { run install.sh --no-packages --lang en || { bad "install finishes"; return 1; }; }
# Every file, link and content of the home, except what is meant to stay
snap() { (cd "$H" && find . \( -path './.config/_alejodots_*' -o -path './Pictures' -o -path './.cache' -o -path './.local/state' -o -name '*.log' -o -name log -o -name 'gsettings.*' \) -prune -o \
  \( -type l -printf 'L %p %l\n' -o -type f -printf 'F %p %m ' -exec sha256sum {} \; \) | sed 's#  \./.*##' | sort); }
one() { compgen -G "$1" >/dev/null; }

echo "Clean home"
nhome; before="$(snap)"
if setup; then
  ok "install finishes"
  check "the bar is installed" test -e "$C/waybar/config"
  check "the language is saved" grep -qx en "$C/alejodots/language"
  check "no password was asked" not test -e "$H/sudo.log"
  echo x > "$C/hypr/mine.txt"
  check "uninstall finishes" run uninstall.sh --yes
  check "the home is as it was" test "$(snap)" = "$before"
  check "my own file is kept aside" one "$C/_alejodots_removed_*/hypr/mine.txt"
  check "the services are turned off" grep -q 'disable.*heat-monitor' "$H/systemctl.log"
  check "the previous icon theme is back" test "$(cat "$H/gsettings.color-scheme" 2>/dev/null)" = "'default'"
  check "the wallpapers stay" one "$H/Pictures/wallpapers/*.jpg"
  check "a second uninstall refuses" refuses uninstall.sh --yes
fi

echo "Home with its own configuration"
own() { mkdir -p "$C"/{hypr,kitty,nvim,systemd/user} "$H/.local/bin" "$H/dots/waybar"
  echo mine > "$C/hypr/hyprland.conf"; echo font > "$C/kitty/kitty.conf"; echo v > "$C/nvim/init.lua"; echo bar > "$H/dots/waybar/config"
  ln -s "$H/dots/waybar" "$C/waybar"; echo '#mine' > "$H/.local/bin/heat-report"; chmod 700 "$H/.local/bin/heat-report"
  echo unit > "$C/systemd/user/heat-monitor.service"; }
nhome; own; before="$(snap)"
if setup; then
  check "a linked folder is not written into" test "$(cat "$H/dots/waybar/config")" = bar
  check "a dry run changes nothing" eval 's1="$(snap)"; run uninstall.sh --dry-run && [[ "$(snap)" == "$s1" ]] && ! one "$C/_alejodots_removed_*"'
  check "without a terminal it does nothing" eval 's1="$(snap)"; refuses uninstall.sh && [[ "$(snap)" == "$s1" ]]'
  setup; echo changed >> "$C/hypr/hyprland.lua"
  check "installing twice keeps the first backup" run uninstall.sh --yes
  check "everything is as before" test "$(snap)" = "$before"
  check "my edit is kept aside" eval 'grep -qx changed "$C"/_alejodots_removed_*/hypr/hyprland.lua'
  check "a service I already had stays on" not grep -q 'disable.*heat-monitor' "$H/systemctl.log"
  echo newer > "$C/hypr/hyprland.conf"; before="$(snap)"
  setup
  check "after reinstalling, the newest state comes back" eval 'run uninstall.sh --yes && [[ "$(snap)" == "$before" ]]'
fi

echo "Theme changed later by the person"
nhome; if setup; then echo "'other'" > "$H/gsettings.color-scheme"; check "their theme is kept" eval 'run uninstall.sh --yes && [[ "$(cat "$H/gsettings.color-scheme")" == *other* ]]'; fi

echo "Installed with an older version (no record)"
nhome; own; before="$(snap)"
if setup; then
  rm -rf "${H:?}/.local/state/alejodots"; sleep 1; setup
  check "the oldest backup is used" eval 'run uninstall.sh --yes && [[ "$(snap)" == "$before" ]]'
fi

echo "Refusals"
nhome; own; before="$(snap)"
check "not installed: refuses" refuses uninstall.sh --yes
check "not installed: changes nothing" test "$(snap)" = "$before"
check "unknown option: refuses" refuses uninstall.sh --banana
check "install, unknown option: refuses" refuses install.sh --banana
if setup; then
  rm -rf "${C:?}"/_alejodots_backup_*; s1="$(snap)"
  check "lost backup: refuses" refuses uninstall.sh --yes
  check "lost backup: changes nothing" test "$(snap)" = "$s1"
  check "lost backup: --no-restore works" eval 'run uninstall.sh --yes --no-restore && ! test -e "$C/alejodots" && one "$C/_alejodots_removed_*/hypr/hyprland.lua"'
fi

echo "Interrupted uninstall"
nhome; own; before="$(snap)"
if setup; then
  chmod 000 "$C"/_alejodots_backup_*/kitty
  if [[ $EUID -ne 0 ]]; then
    check "an unreadable backup stops it before moving anything" eval 's1="$(snap)"; refuses uninstall.sh --yes && [[ "$(snap)" == "$s1" ]]'
  fi
  chmod 755 "$C"/_alejodots_backup_*/kitty
  printf '#!/bin/bash\n[[ "$1" != */.config/kitty ]] || exit 1\nexec /usr/bin/mv "$@"\n' > "$W/bin/mv"; chmod +x "$W/bin/mv"
  check "a failure halfway is reported" eval 'refuses uninstall.sh --yes && grep -q "run it again" "$LOG"'
  rm "$W/bin/mv"; sleep 1
  check "it can be repeated afterwards" eval 'run uninstall.sh --yes && [[ "$(snap)" == "$before" ]]'
fi

echo "Languages"
nhome; if TL=es_CO.UTF-8 run install.sh --no-packages; then check "Spanish from the system" grep -qx es "$C/alejodots/language"; check "Spanish uninstall" eval 'run uninstall.sh --yes && grep -q Listo "$LOG"'; else bad "Spanish install"; fi

printf '\n%s passed, %s failed\n' "$OK" "$BAD"; (( BAD == 0 ))
