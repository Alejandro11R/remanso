#!/usr/bin/env bash
# Installs and uninstalls in throwaway home folders. It never touches your real one.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
W="$(mktemp -d)"; trap 'rm -rf "${W:?}"' EXIT
OK=0; BAD=0
ok()   { OK=$((OK+1)); printf '  ok    %s\n' "$1"; }
bad()  { BAD=$((BAD+1)); printf '  FAIL  %s\n' "$1"; [[ -z "${LOG:-}" || ! -f "$LOG" ]] || tail -5 "$LOG" | sed 's/^/          /'; }
check() { local n="$1"; shift; if "$@"; then ok "$n"; else bad "$n"; fi; }
IGUAL() { [[ -f "$1" && -f "$2" && "$(sha256sum < "$1")" == "$(sha256sum < "$2")" ]]; }   # el CI de Arch no trae cmp
not()  { ! "$@"; }
# ATAJO MODS TECLA FINAL: con toda la configuración cargada, ese atajo abre algo que termina en FINAL
ATAJO() { grep -q -- "$3\$" <<<"$(env -i HOME="$W" PATH="$PATH" XDG_CONFIG_HOME="$W/repo/config" XDG_RUNTIME_DIR="$W" lua "$W/repo/tests/configuracion.lua" tecla "${1// / + } + $2")"; }
refuses() { run "$@"; local r=$?; (( r == 1 || r == 2 )); }   # a missing script (127) is not a refusal

# A copy without .git: the tests see uncommitted changes too
mkdir "$W/repo"; (cd "$REPO" && { git ls-files -z -co --exclude-standard 2>/dev/null || find . -type f -not -path './.git/*' -print0; }) |
  while IFS= read -r -d '' f; do [[ -e "$REPO/$f" ]] && printf '%s\0' "$f"; done | rsync -a --from0 --files-from=- "$REPO/" "$W/repo/"

# Fake system: anything outside the home folder goes through these
mkdir "$W/bin" "$W/sys" "$W/proc"; mkdir -m 700 "$W/run"   # $W/proc: an empty /proc, so no real kitty gets a reload signal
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
cat > "$W/bin/localectl" <<'S'
#!/bin/bash
[[ ! -e "$HOME/.x11" ]] || cat "$HOME/.x11"
S
cat > "$W/bin/hyprctl" <<'S'
#!/bin/bash
case "$1" in
  binds) cat "$HOME/.binds" 2>/dev/null || exit 1; exit ;;
  configerrors) [[ -e "$HOME/.binds" ]] || exit 1; echo; exit ;;
esac
[[ $1 == getoption && -e "$HOME/.hyprkb" ]] || exit 1
v=""; if [[ $2 == input:kb_layout ]]; then v="$(cat "$HOME/.hyprkb")"; fi
printf '{"option": "%s", "str": "%s", "set": true}\n' "$2" "$v"
S
printf '#!/bin/bash\n' > "$W/bin/qs"   # siempre de mentira: el Quickshell real se cae sin pantalla (tests/qml.sh lo prueba de verdad)
for c in Hyprland waybar rofi swaync awww kitty jq playerctl wlogout hyprlock pacman; do
  command -v "$c" >/dev/null || printf '#!/bin/bash\n' > "$W/bin/$c"      # only the ones this machine lacks
done
chmod +x "$W/bin"/*

nhome() { H="$W/h$((++NH))"; mkdir -p "$H"; LOG="$H/log"; C="$H/.config"; }
NH=0
run() { local s="$1"; shift; env -i HOME="$H" REMANSO_RAIZ="${RAIZ:-}" PROC="$W/proc" PATH="$W/bin:$PATH" LANG="${TL:-C.UTF-8}" USER=tester XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" VCONSOLE="$H/.vconsole" bash "$W/repo/$s" "$@" </dev/null >"$LOG" 2>&1; }
# Same, but with a (fake) terminal where someone types $1
typed() { local w="$1" s="$2"; shift 2; printf '%s\n' "$w" | env -i HOME="$H" PROC="$W/proc" PATH="$W/bin:$PATH" LANG=C.UTF-8 USER=tester TERM=dumb SHELL=/bin/bash XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" script -qec "bash $W/repo/$s $*" /dev/null >"$LOG" 2>&1; }
setup() { run install.sh --no-packages --lang en || { bad "install finishes"; return 1; }; }
# Every file, link and content of the home, except what is meant to stay
snap() { (cd "$H" && find . \( -path './.config/_alejodots_*' -o -path './Pictures' -o -path './.cache' -o -path './.local/state' -o -name '*.log' -o -name log -o -name 'gsettings.*' \) -prune -o \
  \( -type l -printf 'L %p %l\n' -o -type f -printf 'F %p %m ' -exec sha256sum {} \; \) | sed 's#  \./.*##' | sort); }
one() { compgen -G "$1" >/dev/null; }

echo "Clean home"
nhome; before="$(snap)"
check "install dry run lists files without creating configuration" eval 'run install.sh --dry-run --no-packages --lang en && grep -Eq "^  Copy +hypr/hyprland.lua$" "$LOG" && [[ ! -e "$C" && ! -e "$H/.local/state" ]]'
mkdir -p "$C/fontconfig"; printf '<fontconfig><!-- mio --></fontconfig>\n' > "$C/fontconfig/fonts.conf"; before="$(snap)"   # la persona ya tenía su propio fonts.conf
if setup; then
  ok "install finishes"
  check "the bar is installed" test -e "$C/waybar/config"
  check "the terminal has the wallpaper colors" eval 'grep -qx "background $(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))[\"fondo\"])" "$C/alejodots/colors.json")" "$C/alejodots/kitty.conf" && grep -q "alejodots/kitty.conf" "$C/kitty/alejo.conf"'
  check "the terminal is as clear as the chosen effects level" eval 'o=$(sed -n "s/^background_opacity //p" "$C/alejodots/kitty.conf"); case "$(cat "$C/alejodots/effects")" in ahorro) [[ $o == 1.0 ]];; completo) [[ $o == 0.8 ]];; *) [[ $o == 0.86 ]];; esac'
  check "the power menu icons exist" eval 'n=0; for f in $(grep -o "icons/[a-z-]*\.svg" "$C/wlogout/style.css"); do test -s "$C/wlogout/$f" && n=$((n+1)); done; (( n == 6 ))'
  check "each Remanso wallpaper comes with its vertical version, for screens turned upright" eval 'nv=0; for f in "$H/Pictures/wallpapers/"*.jpg; do test -s "$H/Pictures/wallpapers/verticales/${f##*/}" && nv=$((nv+1)); done; (( nv == 11 ))'
  check "the language is saved" grep -qx en "$C/alejodots/language"
  check "an effects level is chosen for this computer and announced" eval 'grep -Eqx "ahorro|equilibrado|completo" "$C/alejodots/effects" && grep -q "Effects:" "$LOG"'
  check "no password was asked" not test -e "$H/sudo.log"
  check "your own fonts.conf is left as it was" grep -q "mio" "$C/fontconfig/fonts.conf"
  check "Remanso's fonts go in a file of their own" test -s "$C/fontconfig/conf.d/50-remanso.conf"
  echo x > "$C/hypr/mine.txt"
  mkdir -p "$W/raiz/usr/share/sddm/themes/remanso" "$W/raiz/usr/share/plymouth/themes/remanso"
  check "uninstall finishes" eval 'RAIZ="$W/raiz" run uninstall.sh --yes'
  check "uninstall says how to take off the login and boot screens it cannot undo" eval 'grep -qF "installer/sddm-remanso.sh\" --quitar" "$LOG" && grep -qF "installer/plymouth-remanso.sh\" --quitar" "$LOG"'
  check "the home is as it was" test "$(snap)" = "$before"
  check "my own file is kept aside" one "$C/_alejodots_removed_*/hypr/mine.txt"
  check "the services are turned off" grep -q 'disable.*heat-monitor' "$H/systemctl.log"
  check "the previous icon theme is back" test "$(cat "$H/gsettings.color-scheme" 2>/dev/null)" = "'default'"
  check "the wallpapers stay" one "$H/Pictures/wallpapers/*.jpg"
  check "a second uninstall refuses" refuses uninstall.sh --yes
fi

echo "Folder icons"
nhome; FI="$H/.icons/Flat-Remix-Blue-Dark/places/scalable"; mkdir -p "$FI"; FN="$H/.local/share/icons/alejo-dots/places/scalable"
echo '<svg fill="#367bf0" stroke="#2b62c0"/>' > "$FI/folder.svg"; cp "$FI/folder.svg" "$FI/folder-red.svg"; before="$(snap)"
if setup; then
  check "the folders take the wallpaper color" eval 'test -s "$FN/folder.svg" && ! grep -qE "367bf0|2b62c0" "$FN/folder.svg"'
  check "folders of a fixed color are left alone" not test -e "$FN/folder-red.svg"
  check "the original icons are not changed" grep -q '367bf0' "$FI/folder.svg"
  check "the folder icons are in use" test "$(cat "$H/gsettings.icon-theme")" = "'alejo-dots'"
  echo "'Papirus'" > "$H/gsettings.icon-theme"
  check "icons the user chose survive an update" eval 'sleep 1; run install.sh --no-packages --lang en && [[ "$(cat "$H/gsettings.icon-theme")" == *Papirus* ]]'
  echo "'alejo-dots'" > "$H/gsettings.icon-theme"
  check "uninstall removes the folder icons" eval 'run uninstall.sh --yes && [[ "$(snap)" == "$before" ]] && one "$C/_alejodots_removed_*/folder-icons/index.theme"'
  check "the icon theme from before is back" test "$(cat "$H/gsettings.icon-theme")" = "'default'"
fi

echo "Window theme"
nhome; GB="$H/.themes/Flat-Remix-GTK-Blue-Dark/gtk-3.0"; mkdir -p "$GB/assets"; GN="$H/.local/share/themes/alejo-dots"
echo 'a { color: #2777ff; background: rgba(39, 119, 255, 0.5); border-color: #bf1717; }' > "$GB/gtk.css"; before="$(snap)"
if setup; then
  check "the windows take the wallpaper color" eval 'test -s "$GN/gtk-3.0/gtk.css" && ! grep -qE "2777ff|39, 119, 255" "$GN/gtk-3.0/gtk.css" && grep -qE "rgba\([0-9, ]+, 0.5\)" "$GN/gtk-3.0/gtk.css"'
  check "warning colors stay the same" grep -q 'bf1717' "$GN/gtk-3.0/gtk.css"
  check "the original window theme is not changed" grep -q '2777ff' "$GB/gtk.css"
  check "the window theme is in use" test "$(cat "$H/gsettings.gtk-theme")" = "'alejo-dots'"
  echo "'Adwaita'" > "$H/gsettings.gtk-theme"
  check "a window theme the user chose survives an update" eval 'sleep 1; run install.sh --no-packages --lang en && [[ "$(cat "$H/gsettings.gtk-theme")" == *Adwaita* ]]'
  echo "'alejo-dots'" > "$H/gsettings.gtk-theme"
  check "uninstall removes the window theme" eval 'run uninstall.sh --yes && [[ "$(snap)" == "$before" ]] && one "$C/_alejodots_removed_*/window-theme/index.theme"'
  check "the window theme from before is back" test "$(cat "$H/gsettings.gtk-theme")" = "'default'"
fi

echo "Home with its own configuration"
own() { mkdir -p "$C"/{hypr,kitty,nvim,systemd/user} "$H/.local/bin" "$H/dots/waybar"
  echo mine > "$C/hypr/hyprland.conf"; echo font > "$C/kitty/kitty.conf"; echo v > "$C/nvim/init.lua"; echo bar > "$H/dots/waybar/config"
  ln -s "$H/dots/waybar" "$C/waybar"; echo '#mine' > "$H/.local/bin/heat-report"; chmod 700 "$H/.local/bin/heat-report"
  echo unit > "$C/systemd/user/heat-monitor.service"; }
nhome; own; printf '%s\n' '-- personal monitor configuration' > "$C/hypr/monitors.lua"; before="$(snap)"
mkdir -p "$H/Pictures/wallpapers/verticales"; cp "$W/repo/assets/wallpapers/01-sunset.jpg" "$H/Pictures/wallpapers/"; echo mia > "$H/Pictures/wallpapers/verticales/02-night.jpg"; cp "$W/repo/assets/wallpapers/02-night.jpg" "$H/Pictures/wallpapers/"
cp "$W/repo/assets/wallpapers/"{04-lavender,07-sea}.jpg "$H/Pictures/wallpapers/"; echo mia > "$H/Pictures/wallpapers/verticales/04-lavender.png"; ln -s /no/existe "$H/Pictures/wallpapers/verticales/07-sea.jpg"; echo otra > "$H/Pictures/wallpapers/06-city.jpg"
check "install dry run distinguishes replaced and protected paths" eval 'run install.sh --dry-run --no-packages --lang en && grep -Eq "^  Keep +hypr/monitors.lua$" "$LOG" && grep -Eq "^  Replace +kitty/kitty.conf$" "$LOG" && grep -Fq "waybar (symbolic link)" "$LOG" && ! grep -Eq "^  (Replace|Copy) +hypr/monitors.lua$" "$LOG" && [[ "$(snap)" == "$before" ]]'
if setup; then
  check "with wallpapers of your own, Remanso adds only the verticals of its wallpapers you have" eval 'test -s "$H/Pictures/wallpapers/verticales/01-sunset.jpg" && ! test -e "$H/Pictures/wallpapers/verticales/03-forest.jpg" && ! test -e "$H/Pictures/wallpapers/03-forest.jpg"'
  check "a vertical version you already had is not replaced" grep -qx mia "$H/Pictures/wallpapers/verticales/02-night.jpg"
  check "a vertical version of yours in another format is not shadowed by ours" not test -e "$H/Pictures/wallpapers/verticales/04-lavender.jpg"
  check "a wallpaper of yours that only shares the name does not get our vertical version" not test -e "$H/Pictures/wallpapers/verticales/06-city.jpg"
  check "a broken link among the vertical versions is left alone" eval '[[ "$(readlink "$H/Pictures/wallpapers/verticales/07-sea.jpg")" == /no/existe ]]'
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

nhome; mkdir -p "$H/Pictures/wallpapers"; cp "$W/repo/assets/wallpapers/01-sunset.jpg" "$H/Pictures/wallpapers/"; echo x > "$H/Pictures/wallpapers/verticales"
check "if the vertical versions cannot be copied, the install still finishes and says so" eval 'setup && grep -q "vertical versions" "$LOG" && test -s "$C/alejodots/colors.json"'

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
  check "lost backup: it does not suggest --no-restore" eval '! grep -q -- --no-restore "$LOG"'
  check "--no-restore needs a terminal, even with --yes" eval 'refuses uninstall.sh --yes --no-restore && [[ "$(snap)" == "$s1" ]]'
  check "--no-restore: a plain y is not enough" eval '! typed y uninstall.sh --no-restore && [[ "$(snap)" == "$s1" ]]'
  check "--no-restore: the whole word works" eval 'typed REMOVE uninstall.sh --no-restore; ! test -e "$C/alejodots" && one "$C/_alejodots_removed_*/hypr/hyprland.lua"'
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

echo "Keyboard"
KB() { grep -qE "^ *kb_layout = \"$1\"" "$C/hypr/custom/keyboard.lua" && grep -qE "^ *kb_variant = \"$2\"" "$C/hypr/custom/keyboard.lua"; }
nhome; if setup; then check "no information: us" KB us ""; fi
nhome; printf '   VC Keymap: fr\n  X11 Layout: ch\n X11 Variant: fr\n' > "$H/.x11"; if setup; then check "the system keyboard and its variant are kept" KB ch fr; fi
nhome; echo 'KEYMAP=la-latin1' > "$H/.vconsole"; if setup; then check "the console keyboard is used when there is no other" KB latam ""; fi
nhome; echo 'X11 Layout: us' > "$H/.x11"; echo de > "$H/.hyprkb"; if setup; then
  check "the keyboard of the session in use comes first" KB de ""
  check "no other file sets a keyboard" eval '[[ "$(grep -rlE "^ *kb_layout = \"[a-z]+\"" "$C/hypr/alejo" "$C/hypr/custom" | wc -l)" == 1 ]]'
fi
nhome; echo 'X11 Layout: x";os.execute("boom")' > "$H/.x11"; if setup; then check "strange keyboard names are ignored" eval '! grep -q boom "$C/hypr/custom/keyboard.lua"'; fi

echo "Own folder (custom)"
nhome; echo 'X11 Layout: es' > "$H/.x11"; if setup; then
  echo '-- mine' >> "$C/hypr/custom/keybinds.lua"; echo '-- new file' > "$C/hypr/custom/extra.lua"; rm "$C/hypr/custom/README.md"; echo 'X11 Layout: fr' > "$H/.x11"; sleep 1
  check "updating does not touch it" eval 'run install.sh --no-packages --lang en && grep -qx -- "-- mine" "$C/hypr/custom/keybinds.lua" && test -e "$C/hypr/custom/extra.lua" && KB es "" && ! one "$C/hypr/custom/*.new"'
  check "what is missing is put back" test -e "$C/hypr/custom/README.md"
  check "not even --reset touches it" eval 'sleep 1; run install.sh --no-packages --reset --lang en && grep -qx -- "-- mine" "$C/hypr/custom/keybinds.lua"'
fi

echo "Update from the old folders"
# Leaves the home as a version with UserConfigs and configs would
old() { nhome; setup || return 1; local n; mkdir -p "$C/hypr/UserConfigs" "$C/hypr/configs" "$C/hypr/lua"
  for n in window_rules layer_rules keybinds settings decorations opencode; do echo "-- old $n" > "$C/hypr/UserConfigs/user_$n.lua"; done
  for n in defaults env startup laptops animations; do echo "-- old $n" > "$C/hypr/UserConfigs/user_$n.lua"; done
  echo '-- screens' > "$C/hypr/UserConfigs/monitors.lua"; for n in keybinds settings; do echo "-- old $n" > "$C/hypr/configs/system_$n.lua"; done
  echo '-- ws' > "$C/hypr/lua/workspaces.lua"; echo '-- old loader' > "$C/hypr/hyprland.lua"; rm -r "${C:?}/hypr/"{base,alejo,custom}
  (cd "$C" && grep -v 'hypr/\(base\|alejo\|hyprland.lua\)' "$H/.local/state/alejodots/files" > "$H/f"; find hypr/UserConfigs hypr/configs hypr/lua/workspaces.lua hypr/hyprland.lua -type f -print0 | xargs -0 sha256sum >> "$H/f"; sort -k2 "$H/f" > "$H/.local/state/alejodots/files"; rm "$H/f"); sleep 1; }
if old; then
  check "nothing edited: the new folders are used as they are" eval 'run install.sh --no-packages --lang en && test -e "$C/hypr/base/load.lua" && ! test -e "$C/hypr/custom/replace" && ! grep -q old "$C/hypr/custom/defaults.lua" && grep -q load.lua "$C/hypr/hyprland.lua"'
  check "the old folders go to the backup" eval '! test -e "$C/hypr/UserConfigs" && ! test -e "$C/hypr/configs" && one "$C/_alejodots_backup_*/replaced/UserConfigs/user_keybinds.lua"'
  check "uninstall still works" run uninstall.sh --yes
fi
if old; then
  for f in UserConfigs/user_keybinds UserConfigs/user_defaults UserConfigs/monitors configs/system_settings lua/workspaces; do echo '-- my line' >> "$C/hypr/$f.lua"; done
  printf '  kb_layout = "de",\n' >> "$C/hypr/UserConfigs/user_settings.lua"; s1="$(snap)"
  check "the dry run says what moves and changes nothing" eval 'run install.sh --dry-run --no-packages --lang en && grep -Eq "^  Move +hypr/custom/replace/alejo/keybinds.lua$" "$LOG" && grep -Eq "^  Move +hypr/custom/defaults.lua$" "$LOG" && ! grep -Eq "^  Copy +hypr/custom/defaults.lua$" "$LOG" && [[ "$(snap)" == "$s1" ]]'
  check "the update finishes" run install.sh --no-packages --lang en
  check "what I edited is in custom" eval 'for f in replace/alejo/keybinds defaults monitors replace/base/settings workspaces; do grep -qx -- "-- my line" "$C/hypr/custom/$f.lua" || exit 1; done'
  check "what I did not edit is not moved" eval '! test -e "$C/hypr/custom/replace/alejo/decorations.lua" && ! test -e "$C/hypr/custom/replace/base/keybinds.lua"'
  check "the keyboard I had set is kept" KB de ""
  check "my edits survive the next update" eval 'sleep 1; run install.sh --no-packages --lang en && grep -qx -- "-- my line" "$C/hypr/custom/replace/alejo/keybinds.lua" && grep -qx -- "-- my line" "$C/hypr/custom/defaults.lua"'
fi
if old; then
  echo '-- my loader' >> "$C/hypr/hyprland.lua"; echo '-- extra' > "$C/hypr/UserConfigs/extra.lua"
  check "an edited hyprland.lua is saved, replaced and announced" eval 'run install.sh --no-packages --lang en && grep -q load.lua "$C/hypr/hyprland.lua" && grep -qx -- "-- my loader" "$C/hypr/custom/old_hyprland.lua" && grep -q old_hyprland "$LOG"'
  check "old folders with files of mine stay" eval 'test -e "$C/hypr/UserConfigs/extra.lua" && grep -q "Left hypr/UserConfigs" "$LOG"'
fi
nhome; mkdir -p "$C/hypr/UserConfigs"; echo '-- other dots' > "$C/hypr/UserConfigs/user_keybinds.lua"
if setup; then check "folders of other dots are left alone" eval 'test -e "$C/hypr/UserConfigs/user_keybinds.lua" && ! test -e "$C/hypr/custom/replace"'; fi

echo "The remanso command"
A() { env -i HOME="$H" PROC="$W/proc" PATH="$W/bin:$PATH" LANG=C.UTF-8 USER=tester XDG_RUNTIME_DIR="$W/run" REMANSO_PYTHON="${RPY:-}" "$H/.local/bin/remanso" "$@" </dev/null >"$LOG" 2>&1; }
nhome; if setup; then
  check "it is installed and shows its help" eval 'A && grep -q "remanso check" "$LOG"'
  check "it speaks the chosen language" eval 'echo es > "$C/alejodots/language"; A && grep -q "remanso revisar" "$LOG"; echo en > "$C/alejodots/language"'
  check "the old name still works, with its arguments and exit code" eval 'V="$H/.local/bin/alejo"; env -i HOME="$H" PATH="$PATH" LANG=C.UTF-8 "$V" help >"$LOG" 2>&1 && grep -q "remanso check" "$LOG" && { env -i HOME="$H" PATH="$PATH" LANG=C.UTF-8 "$V" effects ultra >"$LOG" 2>&1; [[ $? == 2 ]]; } && grep -q "remanso effects" "$LOG"'
  check "nothing tells people to type the old name" eval '! grep -rnE "\balejo (revisar|check|atajos|keys|fondo|wallpaper|mundos|worlds|tema|theme|barra|bar|paleta|palette|personalizar|customize|ambiente|mode|efectos|effects|calor|heat|bateria|battery|profundidad|depth|nota|note|actualizar|update)\b|local/bin/alejo\b" "$W/repo/config" "$W/repo/bin" "$W/repo/README.md" "$W/repo/README.es.md" "$W/repo"/*.sh >"$LOG"'
  check "an unknown word is refused" eval '! A banana && grep -q "Unknown command" "$LOG"'
  check "without Hyprland, the shortcuts say so" eval '! A keys && grep -q "not running" "$LOG"'
  cat > "$H/.binds" <<'S'
[{"modmask":64,"key":"W","keycode":0,"description":"Wallpaper picker","submap":""},{"modmask":65,"key":"exclam","keycode":0,"description":"Move to workspace 1","submap":""},
 {"modmask":65,"key":"1","keycode":0,"description":"Move to workspace 1","submap":""},{"modmask":64,"key":"F9","keycode":0,"description":"Mine","submap":""}]
S
  check "the shortcuts are the loaded ones, without repeats" eval 'A keys && grep -q "SUPER + W .*Wallpaper picker" "$LOG" && grep -q "^3 shortcuts" "$LOG"'
  check "searching leaves only what matches" eval 'A keys picker && grep -q "^1 shortcuts" "$LOG"'
  check "in Spanish they are translated, and yours are left alone" eval 'echo es > "$C/alejodots/language"; A atajos && grep -q "Elegir fondo" "$LOG" && grep -q "Llevar la ventana al espacio 1" "$LOG" && grep -q "Mine" "$LOG"; echo en > "$C/alejodots/language"'
  s1="$(snap)"; check "check changes nothing" eval 'A check; [[ "$(snap)" == "$s1" ]] && grep -q "Nothing was changed" "$LOG"'
  check "all the scripts of the shortcuts exist" grep -q "scripts used by the shortcuts exist" "$LOG"
  echo 'alejo.bind("SUPER", "F8", alejo.exec_cmd("$HOME/.config/hypr/scripts/nope.sh"))' >> "$C/hypr/custom/keybinds.lua"
  check "check finds a shortcut whose script is missing" eval 'A check; grep -q "scripts/nope.sh does not exist (custom/keybinds.lua" "$LOG"'
  printf 'broken' > "$C/alejodots/colors.json"; check "check finds damaged colors and fails" eval '! A check && grep -q "colors are damaged" "$LOG"'
  check "heat shows the temperature rules" eval 'A heat && grep -q "At 88 °C for 2 minutes" "$LOG"'
  check "heat off is saved and check warns about it" eval 'A heat off && grep -qx off "$C/alejodots/heat-effects" && A check; grep -q "Heat care is off" "$LOG"'
  check "battery off and on are saved" eval 'A battery off && grep -qx off "$C/alejodots/battery-care" && A battery on && grep -qx on "$C/alejodots/battery-care"'
  check "battery with a wrong word shows how to use it" eval 'A battery nope; [[ $? == 2 ]] && grep -q "remanso battery \[off|on\]" "$LOG"'
  # The hour behind the character: its own environment, with a fake Python (no internet in the tests)
  mkdir -p "$W/prof"; RPY="$W/prof/python3"
  cat > "$W/prof/venvpy" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/venv.log"
case "$1 $2" in "-m pip") [[ ! -e "$HOME/sin-red" ]]; exit ;; esac
case "$2" in
  --preparar) [[ ! -e "$HOME/sin-red" ]]; exit ;;
  --recortar) python3 -c 'import sys; from PIL import Image; Image.new("L", (64, 36), 255).save(sys.argv[1], "PNG")' "$4"; exit ;;
esac
exit 1
S
  printf '#!/bin/bash\nif [[ "$1 $2" == "-m venv" ]]; then mkdir -p "$3/bin" && cp "%s/prof/venvpy" "$3/bin/python"; exit; fi\nexit 1\n' "$W" > "$RPY"; chmod +x "$RPY" "$W/prof/venvpy"
  PE="$H/.local/share/alejodots/profundidad"
  # shellcheck disable=SC2034  # se usa dentro de eval
  PM="$H/.cache/alejodots/profundidad"
  python3 -c 'import sys; from PIL import Image; Image.new("RGB", (64, 36), (9, 9, 9)).save(sys.argv[1])' "$H/fondo.png"; echo "$H/fondo.png" > "$H/.cache/alejodots/lock-eDP-1.src"
  check "depth without a word says it is off and how to turn it on" eval 'A depth && grep -q "off" "$LOG" && grep -q "remanso depth on" "$LOG"'
  check "depth on without internet says so and leaves nothing half done" eval 'touch "$H/sin-red"; ! A depth on; r=$?; rm -f "$H/sin-red"; grep -qi "internet" "$LOG" && ! test -e "$PE" && [[ "$(cat "$C/alejodots/profundidad" 2>/dev/null)" != on ]]'
  check "depth on says how much it downloads, installs its own environment and the model, and cuts the wallpaper on screen" eval 'rm -f "$H/venv.log"; A depth on && grep -q "MB" "$LOG" && grep -qx on "$C/alejodots/profundidad" && grep -q "^-m pip install .*rembg\[cpu\]==2.0.98" "$H/venv.log" && grep -q -- "--preparar$" "$H/venv.log" && grep -q -- "--recortar $H/fondo.png " "$H/venv.log" && compgen -G "$PM/*.png" >/dev/null'
  check "depth then lists the wallpaper and what happened with it" eval 'A depth && grep -q "on" "$LOG" && grep -q "fondo.png" "$LOG"'
  check "check is quiet about depth while it works" eval 'A check; ! grep -qi "depth" "$LOG"'
  check "check warns when depth is on but its environment is broken" eval 'mv "$PE" "$PE.x"; A check; mv "$PE.x" "$PE"; grep -q "remanso depth on" "$LOG"'
  check "depth off takes away the environment, the masks and the cutouts, and says how much it freed" eval 'echo x > "$H/.cache/alejodots/lock-eDP-1-recorte.png"; echo "{}" > "$H/.cache/alejodots/lock-eDP-1-hora.json"; A depth off && grep -qx off "$C/alejodots/profundidad" && ! test -e "$PE" && ! test -e "$PM" && ! test -e "$H/.cache/alejodots/lock-eDP-1-recorte.png" && ! test -e "$H/.cache/alejodots/lock-eDP-1-hora.json" && grep -q "MB" "$LOG"'
  check "depth with a wrong word shows how to use it" eval 'A depth nope; [[ $? == 2 ]] && grep -q "remanso depth \[on|off\]" "$LOG"'
  check "help lists depth" eval 'A help && grep -q "remanso depth" "$LOG"'
  unset RPY
  check "update without the downloaded folder says so" eval 'rm "$H/.local/state/alejodots/repo"; ! A update && grep -q "git clone" "$LOG"'
  if command -v lua >/dev/null; then
    cat > "$H/stub.lua" <<'S'
local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end }); hl = any
dofile(os.getenv("HOME") .. "/.config/hypr/hyprland.lua")
S
    L() { env -i HOME="$H" PROC="$W/proc" PATH="$PATH" XDG_RUNTIME_DIR="$W/run" lua "$H/stub.lua" >"$LOG" 2>&1; }
    check "the configuration loads without errors" eval 'L && [[ ! -s "$W/run/alejodots-errors" ]] || { cat "$W/run/alejodots-errors"; false; }'
    echo 'this is not lua' >> "$C/hypr/custom/keybinds.lua"
    check "an error in one file does not stop the rest, and check reports it" eval 'L && A check; grep -q "Could not load: custom/keybinds.lua" "$LOG"'
    rm -f "$W/run/alejodots-errors"
    cat > "$H/stub2.lua" <<'S'
local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end })
local blur, anim
hl = setmetatable({ config = function(t) local d = t.decoration
  if d and d.blur and d.blur.passes then blur = d.blur.passes end
  if d and d.blur and d.blur.enabled ~= nil then blur = d.blur.enabled and blur or "off" end
  if t.animations and t.animations.enabled ~= nil then anim = t.animations.enabled end end }, { __index = function() return any end })
dofile(os.getenv("HOME") .. "/.config/hypr/hyprland.lua")
print("blur", tostring(blur), "animations", tostring(anim))
S
    LV() { echo "$1" > "$C/alejodots/effects"; env -i HOME="$H" PROC="$W/proc" PATH="$PATH" XDG_RUNTIME_DIR="$W/run" lua "$H/stub2.lua" >"$LOG" 2>&1; }
    check "balanced level: the effects tuned for a Celeron" eval 'LV equilibrado && grep -qx "blur	1	animations	true" "$LOG"'
    check "full level: stronger blur" eval 'LV completo && grep -qx "blur	3	animations	true" "$LOG"'
    check "saver level: no blur and no animations" eval 'LV ahorro && grep -qx "blur	off	animations	false" "$LOG"'
    echo equilibrado > "$C/alejodots/effects"
  fi
fi

echo "Old animations file"
nhome; if setup; then
  cp "$W/repo/tests/old_custom_animations.lua" "$C/hypr/custom/animations.lua"
  check "the animations an older version left in custom are moved aside" eval 'run install.sh --no-packages --lang en && ! grep -q "^hl.animation" "$C/hypr/custom/animations.lua" && one "$C/_alejodots_backup_*/replaced/hypr/custom/animations.lua"'
  { cat "$W/repo/tests/old_custom_animations.lua"; echo "-- mine"; } > "$C/hypr/custom/animations.lua"
  check "but if the person edited them, they stay" eval 'run install.sh --no-packages --lang en && grep -qx -- "-- mine" "$C/hypr/custom/animations.lua"'
  # Un preset viejo de mentira: su huella entra en una copia de install.sh, en el lugar de una de verdad
  echo "-- preset viejo" > "$W/viejo.lua"; cp "$W/repo/install.sh" "$W/install.antes"
  sed -i "s/^  \[a48215ae[0-9a-f]*\]/  [$(sha256sum < "$W/viejo.lua" | cut -d" " -f1)]/" "$W/repo/install.sh"
  check "an old copied preset is swapped for one of Remanso, and kept in the backup" eval 'cp "$W/viejo.lua" "$C/hypr/custom/animations.lua" && run install.sh --no-packages --lang en && IGUAL "$C/hypr/custom/animations.lua" "$W/repo/config/hypr/animations/Brisa.lua" && IGUAL "$(ls -d "$C"/_alejodots_backup_*/replaced/hypr/custom/animations.lua | tail -1)" "$W/viejo.lua"'
  cp "$W/install.antes" "$W/repo/install.sh"
  check "install.sh knows the old copy of every preset that changed" eval 'n2=$(grep -cE "^  \[[0-9a-f]{64}\]=" "$W/repo/install.sh"); [[ $n2 -eq 17 ]] && while IFS= read -r nom; do [[ -f "$W/repo/config/hypr/animations/$nom.lua" ]] || exit 1; done < <(grep -oE "^  \[[0-9a-f]{64}\]=\"[^\"]+\"" "$W/repo/install.sh" | sed -E "s/.*=\"(.*)\"/\\1/")'
  check "the chosen level is kept on update" eval 'echo ahorro > "$C/alejodots/effects"; run install.sh --no-packages --lang en && grep -qx ahorro "$C/alejodots/effects"'
fi

echo "Old fonts file"
nhome; if setup; then
  mkdir -p "$C/fontconfig"; cp "$W/repo/tests/old_fonts_remanso.conf" "$C/fontconfig/fonts.conf"
  check "an untouched fonts.conf from an older Remanso is moved aside on update" eval 'run install.sh --no-packages --lang en && ! test -e "$C/fontconfig/fonts.conf" && one "$C/_alejodots_backup_*/replaced/fontconfig/fonts.conf"'
  check "serif text is not forced to Instrument Serif" python3 -c 'import sys, xml.etree.ElementTree as ET
r = ET.parse(sys.argv[1]).getroot()
sys.exit(any(m.find("test/string") is not None and m.find("test/string").text == "serif" for m in r.iter("match")))' "$C/fontconfig/conf.d/50-remanso.conf"
fi

echo "Effects that follow the heat"
# The power profile is faked too: the real one (Eco on this machine right now) must not change the result
mkdir -p "$W/hmbin"; printf '#!/bin/bash\necho balanced\n' > "$W/hmbin/powerprofilesctl"; chmod +x "$W/hmbin/powerprofilesctl"
HM() { env -i PYTHONDONTWRITEBYTECODE=1 HOME="$W/hm" PATH="$W/hmbin:$PATH" XDG_CONFIG_HOME="$W/hm/cfg" XDG_RUNTIME_DIR="$W/hm/run" python3 - "$W/repo/config/hypr/UserScripts/heat-monitor.py" "$@" >"$LOG" 2>&1 <<'S'
import importlib.machinery, os, sys
from pathlib import Path
m = importlib.machinery.SourceFileLoader("hm", sys.argv[1]).load_module()
on = {"blur": True, "shadow": True, "animations": True, "wobble": True}; rounding = [12]
m.opcion = lambda o, k="bool": rounding[0] if k == "int" else on[next(e for e, x in m.OPCION.items() if x == o)]
def poner(e, si): on[e] = si; return True
m.poner, m.avisa = poner, lambda *a: print("notice:", *a)
est = {"nivel": 0, "quitados": []}
paso = lambda temps: (m.cuidar(temps, est), print(sys.argv[2], sorted(e for e, v in on.items() if not v)))
if sys.argv[2] == "steps":
    paso([87] * 6); paso([88] * 4); paso([93] * 2); on["blur"] = True; paso([93] * 2); paso([84] * 6); paso([79] * 6)
elif sys.argv[2] == "manual":
    paso([93] * 2); Path(os.environ["XDG_RUNTIME_DIR"], "heavy-work-mode").touch(); paso([70] * 6)
elif sys.argv[2] == "light":
    paso([93] * 2); Path(os.environ["XDG_RUNTIME_DIR"], "alejodots-ambiente.json").write_text('{"ambiente": "ligero", "cambios": {}}'); paso([70] * 6)
    Path(os.environ["XDG_RUNTIME_DIR"], "alejodots-ambiente.json").write_text('{"ambiente": "normal", "cambios": {}}'); paso([70] * 6)
elif sys.argv[2] == "off":
    paso([93] * 2); Path(os.environ["XDG_CONFIG_HOME"], "alejodots").mkdir(parents=True); Path(os.environ["XDG_CONFIG_HOME"], "alejodots/heat-effects").write_text("off\n"); paso([93] * 2)
S
}
mkdir -p "$W/hm/run"
check "effects stay while the PC is only warm" eval 'HM steps && grep -qx "steps \[\]" <(head -1 "$LOG")'
check "hot: blur and shadows go, then animations and the wobble" eval 'grep -qx "steps \[.blur., .shadow.\]" "$LOG" && grep -qx "steps \[.animations., .blur., .shadow., .wobble.\]" "$LOG"'
check "they come back only when it cools down" eval '[[ "$(tail -1 "$LOG")" == "steps []" ]] && [[ "$(grep -c "^steps \[.animations" "$LOG")" == 3 ]]'
check "it tells you once each way" eval '[[ "$(grep -c "^notice:" "$LOG")" == 3 ]]'
rm -rf "$W/hm"; mkdir -p "$W/hm/run"
check "what you set by hand (SUPER+F3) is respected" eval 'HM manual && tail -1 "$LOG" | grep -qx "manual \[.animations., .blur., .shadow., .wobble.\]"'
rm -rf "$W/hm"; mkdir -p "$W/hm/run"
check "in Light mode they wait until you leave it" eval 'HM light && [[ "$(grep -c "^light \[.animations" "$LOG")" == 2 && "$(tail -1 "$LOG")" == "light []" ]]'
rm -rf "$W/hm"; mkdir -p "$W/hm/run"
check "remanso heat off brings everything back" eval 'HM off && [[ "$(tail -1 "$LOG")" == "off []" ]]'
rm -rf "$W/hm"

echo "Modes"
AM() { env -i PYTHONDONTWRITEBYTECODE=1 HOME="$W/am" PATH="$PATH" XDG_CONFIG_HOME="$W/am/cfg" XDG_RUNTIME_DIR="$W/am/run" LANG=C.UTF-8 python3 - "$W/repo/bin/remanso" "$@" >"$LOG" 2>&1 <<'S'
import importlib.machinery, json, os, sys
from pathlib import Path
m = importlib.machinery.SourceFileLoader("remanso", sys.argv[1]).load_module()
on = {o: True for o in m.EFECTOS.values()}; pc = {"perfil": "balanced", "brillo": 1000}
def corre(*a, limite=8):
    if a[:2] == ("hyprctl", "getoption"): return json.dumps({"bool": on[a[2]]})
    if a[:2] == ("hyprctl", "eval"):
        e = next(e for e in m.LUA if m.LUA[e].split(" = {")[0] in a[2] and (e != "blur" or "blur" in a[2]) and (e != "shadow" or "shadow" in a[2]) and (e != "wobble" or "wobble" in a[2]))
        on[m.EFECTOS[e]] = "true" in a[2]; return "ok"
    if a[0] == "powerprofilesctl":
        if a[1] == "set": pc["perfil"] = a[2]
        return pc["perfil"] + "\n"
    if a[0] == "brightnessctl":
        if "set" in a: pc["brillo"] = int(a[-1])
        return f"intel,backlight,{pc['brillo']},{pc['brillo'] // 10}%,1000\n"
    if a[0].endswith("Hyprsunset.sh"):
        m.SUNSET.parent.mkdir(parents=True, exist_ok=True); m.SUNSET.write_text("off" if m.luz() else "on"); return ""
    return ""
m.corre = corre
def ver(): print(sys.argv[2], "effects", sum(on.values()), pc["perfil"], pc["brillo"], "light" if m.luz() else "dark")
paso = lambda *a: (m.c_ambiente(list(a)), ver())
if sys.argv[2] == "cycle":
    paso("ligero"); paso("noche"); paso("normal")
elif sys.argv[2] == "manual":
    paso("ligero"); pc["perfil"] = "performance"; paso("noche"); pc["brillo"] = 700; paso("normal")
elif sys.argv[2] == "heavy":
    paso("ligero"); Path(os.environ["XDG_RUNTIME_DIR"], "heavy-work-mode").touch(); paso("normal")
elif sys.argv[2] == "json":
    paso("noche"); print(m.estado_json())
S
}
mk() { rm -rf "$W/am"; mkdir -p "$W/am/run" "$W/am/cfg"; }
mk; check "Light turns effects off and Eco on; Night dims and warms" eval 'AM cycle && grep -qx "cycle effects 0 power-saver 1000 dark" "$LOG" && grep -qx "cycle effects 4 balanced 400 light" "$LOG"'
check "Normal brings everything back" eval '[[ "$(tail -1 "$LOG")" == "cycle effects 4 balanced 1000 dark" ]]'
mk; check "what you change by hand is left alone" eval 'AM manual && [[ "$(tail -1 "$LOG")" == "manual effects 4 performance 700 dark" ]]'
mk; check "with SUPER+F3 on, effects stay off" eval 'AM heavy && [[ "$(tail -1 "$LOG")" == "heavy effects 0 balanced 1000 dark" ]]'
mk; check "the panel reads the mode" eval 'AM json && tail -1 "$LOG" | python3 -c "import json,sys; d=json.load(sys.stdin); sys.exit(not (d[\"ambiente\"] == \"noche\" and d[\"luz\"] is True))"'
mk; check "an unknown mode is refused" eval '! env -i PYTHONDONTWRITEBYTECODE=1 HOME="$W/am" PATH="$PATH" XDG_RUNTIME_DIR="$W/am/run" LANG=C.UTF-8 "$W/repo/bin/remanso" mode beach >"$LOG" 2>&1 && grep -q "Usage: remanso mode" "$LOG"'
rm -rf "$W/am"

echo "Effect levels"
EF() { env -i PYTHONDONTWRITEBYTECODE=1 HOME="$W/ef" PATH="$W/ef/bin:$PATH" XDG_CONFIG_HOME="$W/ef/cfg" XDG_RUNTIME_DIR="$W/ef/run" PROC="$W/ef/proc" LANG=C.UTF-8 HYPRLAND_INSTANCE_SIGNATURE=x "$W/repo/bin/remanso" "$@" </dev/null >"$LOG" 2>&1; }
equipo() { rm -rf "$W/ef"; mkdir -p "$W/ef/bin" "$W/ef/run" "$W/ef/cfg/alejodots" "$W/ef/proc"; : > "$W/ef/calls"
  for i in $(seq 1 "$1"); do echo "processor	: $((i - 1))"; done > "$W/ef/proc/cpuinfo"; echo "MemTotal:       $(( $2 * 1000 * 1024 )) kB" > "$W/ef/proc/meminfo"
  printf '#!/bin/bash\necho "$*" >> "$HOME/calls"; [[ $1 == getoption ]] && { echo "{\\"bool\\": true}"; exit; }; echo ok\n' > "$W/ef/bin/hyprctl"
  printf '#!/bin/bash\necho balanced\n' > "$W/ef/bin/powerprofilesctl"; chmod +x "$W/ef/bin"/*; }
lvl() { cat "$W/ef/cfg/alejodots/effects"; }
equipo 2 12; check "a 2-core Celeron with 12 GB gets balanced" eval 'EF effects auto && [[ $(lvl) == equilibrado ]] && grep -q "Effects: Balanced" "$LOG"'
equipo 8 16; check "8 cores and 16 GB get full" eval 'EF effects auto && [[ $(lvl) == completo ]]'
equipo 4 2; check "2 GB gets saver" eval 'EF effects auto && [[ $(lvl) == ahorro ]]'
check "auto keeps a level already chosen" eval 'echo completo > "$W/ef/cfg/alejodots/effects"; EF effects auto && [[ $(lvl) == completo ]]'
equipo 2 12; check "choosing a level saves it and reloads Hyprland" eval 'EF effects full && [[ $(lvl) == completo ]] && grep -qx reload "$W/ef/calls"'
check "in Spanish too" eval 'echo es > "$W/ef/cfg/alejodots/language"; EF efectos ahorro && [[ $(lvl) == ahorro ]] && grep -q "Efectos: Ahorro" "$LOG"; echo en > "$W/ef/cfg/alejodots/language"'
echo '{"nivel": 1, "quitados": ["blur", "shadow"]}' > "$W/ef/run/alejodots-heat.json"
check "what the heat turned off stays off after the change" eval ': > "$W/ef/calls"; EF effects balanced && grep -q "blur = { enabled = false }" "$W/ef/calls" && grep -q "shadow = { enabled = false }" "$W/ef/calls" && ! grep -q "animations = { enabled = false }" "$W/ef/calls"'
rm "$W/ef/run/alejodots-heat.json"; echo '{"ambiente": "ligero", "cambios": {"efectos": ["animations"]}}' > "$W/ef/run/alejodots-ambiente.json"
check "and so does what Light mode turned off" eval ': > "$W/ef/calls"; EF effects full && grep -q "animations = { enabled = false }" "$W/ef/calls"'
check "the panel reads the level" eval 'EF mode --json && grep -q "\"efectos\": \"completo\"" "$LOG"'
check "a wrong word shows how to use it" eval 'EF effects ultra; [[ $? == 2 ]] && grep -q "remanso effects \[saver|balanced|full\]" "$LOG"'
check "without a word it shows the level and the suggestion" eval 'EF effects && grep -q "Effects: Full" "$LOG" && grep -q "Suggested for this computer: Balanced" "$LOG"'
rm -rf "$W/ef"

echo "Terminal that follows the world"
KT="$W/kt"; LOG="$KT/log"; mkdir -p "$KT/cfg/hypr" "$KT/cfg/alejodots" "$KT/proc" "$KT/bin" "$KT/run"; ln -s "$W/repo/config/hypr/UserScripts" "$KT/cfg/hypr/UserScripts"
python3 -c "import sys; from PIL import Image; Image.new('RGB', (320, 180), (40, 80, 160)).save(sys.argv[1])" "$KT/mar.jpg"
KTE() { env -i HOME="$KT" PATH="$KT/bin:$PATH" XDG_CONFIG_HOME="$KT/cfg" XDG_RUNTIME_DIR="$KT/run" PROC="$KT/proc" LANG=C.UTF-8 PYTHONDONTWRITEBYTECODE=1 "$@" </dev/null >"$LOG" 2>&1; }
TEMA_KT() { KTE python3 "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" "$@"; }
KV() { sed -n "s/^$1 //p" "$KT/cfg/alejodots/kitty.conf"; }      # what the generated file says for one kitty option
KJ() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])' "$KT/cfg/alejodots/colors.json" "$1"; }
nivel() { if [[ $1 == ninguno ]]; then rm -f "$KT/cfg/alejodots/effects"; else echo "$1" > "$KT/cfg/alejodots/effects"; fi; TEMA_KT --terminal; }
TEMA_KT "$KT/mar.jpg" --no-apply || bad "the test wallpaper gets its colors"
check "saver: the terminal stays opaque and the cursor still" eval 'nivel ahorro && [[ "$(KV background_opacity)" == 1.0 && "$(KV cursor_trail)" == 0 ]]'
check "balanced: a little of the wallpaper shows through" eval 'nivel equilibrado && [[ "$(KV background_opacity)" == 0.86 && "$(KV cursor_trail)" == 0 ]]'
check "full: more see-through, and the cursor leaves a trail" eval 'nivel completo && [[ "$(KV background_opacity)" == 0.8 && "$(KV cursor_trail)" == 3 ]]'
check "an unknown level, or none, counts as balanced" eval 'nivel banana && [[ "$(KV background_opacity)" == 0.86 ]] && nivel ninguno && [[ "$(KV background_opacity)" == 0.86 ]]'
check "a new wallpaper keeps the level's transparency" eval 'echo completo > "$KT/cfg/alejodots/effects"; TEMA_KT "$KT/mar.jpg" --no-apply && [[ "$(KV background_opacity)" == 0.8 ]]'
check "a new terminal does not open maximized because the last one was" grep -qx "remember_window_size no" "$W/repo/config/kitty/alejo.conf"
check "without generated colors the terminal stays opaque" eval 'grep -qx "background_opacity 1.0" "$W/repo/config/kitty/kitty.conf" && grep -qx "cursor_trail 0" "$W/repo/config/kitty/kitty.conf" && ! grep -Eq "^(background_opacity|cursor_trail) " "$W/repo/config/kitty/alejo.conf"'
# A pretend kitty: a real process that notes the signal, listed in a pretend /proc as kitty listening to SIGUSR1
kitty_falsa() { rm -rf "${KT:?}/proc"/*; bash -c 'trap "echo releida >> \"$1\"" USR1; while :; do sleep 0.1; done' _ "$KT/senal" & KP=$!; sleep 0.3
  mkdir -p "$KT/proc/$KP"; echo kitty > "$KT/proc/$KP/comm"; printf 'SigBlk:\t0000000000000000\nSigCgt:\t0000000000000200\n' > "$KT/proc/$KP/status"; }
recibio() { local i; for i in $(seq 1 30); do [[ -s "$KT/senal" ]] && return 0; sleep 0.1; done; return 1; }
kitty_falsa
check "the open terminals reload their colors" eval ': > "$KT/senal"; nivel equilibrado && recibio'
check "changing the effects level changes the terminal too" eval ': > "$KT/senal"; KTE "$W/repo/bin/remanso" effects full && [[ "$(KV background_opacity)" == 0.8 ]] && recibio && KTE "$W/repo/bin/remanso" efectos ahorro && [[ "$(KV background_opacity)" == 1.0 ]]'
kill "$KP" 2>/dev/null; wait "$KP" 2>/dev/null; rm -rf "${KT:?}/proc"/*
pestanas() { local m; for m in oscuro claro; do
    echo "$m" > "$KT/cfg/alejodots/mode"; TEMA_KT "$KT/mar.jpg" --no-apply || return 1
    [[ "$(KV active_tab_background)" == "$(KJ acento)" && "$(KV active_tab_foreground)" == "$(KJ sobre_acento)" && "$(KV inactive_tab_background)" == "$(KJ fondo2)" \
       && "$(KV inactive_tab_foreground)" == "$(KJ texto2)" && "$(KV tab_bar_background)" == "$(KJ fondo)" ]] || return 1
  done; rm -f "$KT/cfg/alejodots/mode"; }
check "tabs wear the world color, in dark and in light" pestanas
check "tabs are slanted, numbered and the active one bold" eval 'A="$W/repo/config/kitty/alejo.conf"; grep -qx "tab_bar_style powerline" "$A" && grep -qx "tab_powerline_style slanted" "$A" && grep -qx "active_tab_font_style bold" "$A" && grep -qx "tab_title_template \"{index} {title}\"" "$A"'
check "Hyprland leaves kitty's transparency to kitty, so the text stays sharp" eval 'grep -A5 "name = \"alejo-kitty-own-opacity\"" "$W/repo/config/hypr/alejo/window_rules.lua" | grep -q "class = \"^(kitty|kitty-dropterm)\$\"" && grep -A5 "name = \"alejo-kitty-own-opacity\"" "$W/repo/config/hypr/alejo/window_rules.lua" | grep -q "opacity = \"1.0 1.0\""'
opacas() { local f n m; for f in config/hypr/alejo/opencode.lua config/hypr/scripts/opencode-capture.sh config/hypr/UserScripts/opencode-capture.sh config/hypr/scripts/QuickLook.sh; do
    n=$(grep -c "kitty --" "$W/repo/$f"); m=$(grep "kitty --" "$W/repo/$f" | grep -c -- "-o background_opacity=1"); (( n > 0 && n == m )) || { echo "$f $m/$n" > "$LOG"; return 1; }; done; }
check "previews and the opencode windows stay opaque" opacas
avisa_nivel() { local r=0; KTE "$W/repo/bin/remanso" effects full && grep -q "terminals you open from now on" "$LOG" && grep -q "drop-down one at your next login" "$LOG" || r=1
  echo es > "$KT/cfg/alejodots/language"; KTE "$W/repo/bin/remanso" efectos completo && grep -q "terminales que abras desde ahora" "$LOG" && grep -q "la desplegable al volver a entrar" "$LOG" || r=1
  rm -f "$KT/cfg/alejodots/language"; return $r; }
check "changing the level says when the terminals change" avisa_nivel
rm -rf "$KT"

echo "Languages"
nhome; if TL=es_CO.UTF-8 run install.sh --no-packages; then check "Spanish from the system" grep -qx es "$C/alejodots/language"; check "Spanish uninstall" eval 'run uninstall.sh --yes && grep -q Listo "$LOG"'; else bad "Spanish install"; fi

echo "Palettes from other projects"
nhome; mkdir -p "$C/alejodots"; echo nord > "$C/alejodots/palette"
check "the palette you had becomes the closest one of ours" eval 'setup && [[ "$(cat "$C/alejodots/palette")" == glaciar ]] && [[ "$(readlink "$C/waybar/config")" == "$C/waybar/configs/Remanso.jsonc" && -s "$C/waybar/config" && -s "$C/waybar/style.css" ]]'

echo "Update"
G() { git -c user.name=t -c user.email=t@t -c init.defaultBranch=main -c commit.gpgsign=false "$@" >/dev/null 2>&1; }
up() { env -i HOME="$H" PROC="$W/proc" PATH="$W/bin:$PATH" LANG=C.UTF-8 USER=tester XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" bash "$H/clone/update.sh" "$@" </dev/null >"$LOG" 2>&1; }
upno() { up "$@"; local r=$?; (( r == 1 || r == 2 )); }
backups() { find "$C" -maxdepth 1 -name '_alejodots_backup_*' | wc -l; }
if [[ ! -e "$W/origin" ]]; then cp -a "$W/repo" "$W/origin"; (cd "$W/origin" && G init && G add -A && G commit -m one); fi
publish() { (cd "$W/origin" && mkdir -p "$(dirname "$1")" && printf '%s\n' "$2" >> "$1" && G add -A && G commit -m "change $1"); }
nhome; own; before="$(snap)"; G clone "$W/origin" "$H/clone"
check "not installed: refuses" upno --yes
env -i HOME="$H" PROC="$W/proc" PATH="$W/bin:$PATH" LANG=C.UTF-8 XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" bash "$H/clone/install.sh" --no-packages </dev/null >"$LOG" 2>&1 || bad "install from a clone"
b="$(backups)"; K="$C/kitty/kitty.conf"; V="$C/hypr/hypridle.conf"
check "nothing new: says so and does nothing" eval 'up --yes --no-packages && grep -q "Nothing new" "$LOG" && [[ $(backups) == "$b" ]]'
echo '# my own line' >> "$K"; echo '# my own line' >> "$V"
publish config/hypr/hypridle.conf '# new upstream line'; publish config/kitty/kitty-themes/alejo-test.conf '# added upstream'
check "install dry run lists edits, new files, and conflicts" eval 'run ../origin/install.sh --dry-run --no-packages --lang en && grep -Eq "^  Keep +kitty/kitty.conf$" "$LOG" && grep -Eq "^  Save \.new +hypr/hypridle.conf\.new$" "$LOG" && grep -Eq "^  Copy +kitty/kitty-themes/alejo-test.conf$" "$LOG" && [[ ! -e "$V.new" && ! -e "$C/kitty/kitty-themes/alejo-test.conf" && $(backups) == "$b" ]]'
check "install dry run predicts replacement with --reset" eval 'run ../origin/install.sh --dry-run --no-packages --reset --lang en && grep -Eq "^  Replace +hypr/hypridle.conf$" "$LOG" && ! grep -Fq "Save .new" "$LOG" && grep -qx "# my own line" "$V"'
check "dry run: shows the change and does nothing" eval 'up --dry-run && grep -q "change config" "$LOG" && [[ $(backups) == "$b" ]] && ! test -e "$C/kitty/kitty-themes/alejo-test.conf"'
check "without a terminal it asks nothing and stops" eval 'upno && [[ $(backups) == "$b" ]]'
printf '# generated by wallpaper-theme.py, do not edit\nbackground #000000\n' > "$C/alejodots/kitty.conf"   # as an older version left it
sed -i 's/"fondo": "#[0-9a-f]*"/"fondo": "#123456"/' "$C/alejodots/colors.json"
sleep 1; check "update finishes" up --yes --no-packages
check "an older install gets terminal colors from its own palette" grep -qx 'background #123456' "$C/alejodots/kitty.conf"
check "an update gives an older terminal its transparency and tabs" eval 'grep -Eq "^background_opacity (1.0|0.86|0.8)$" "$C/alejodots/kitty.conf" && grep -q "^tab_bar_background " "$C/alejodots/kitty.conf"'
check "the new file arrives" test -e "$C/kitty/kitty-themes/alejo-test.conf"
check "a backup was made first" test "$(backups)" -gt "$b"
check "a file I edited is kept" grep -qx '# my own line' "$K"
check "edited by both: mine is kept" eval 'grep -qx "# my own line" "$V" && ! grep -qx "# new upstream line" "$V"'
check "edited by both: theirs is beside it" grep -qx '# new upstream line' "$V.new"
check "edited by both: I am told" grep -q 'hypridle.conf.new' "$LOG"
sleep 1; publish config/hypr/scripts/Volume.sh '# upstream again'
check "a file I did not edit is updated" eval 'up --yes --no-packages && grep -qx "# upstream again" "$C/hypr/scripts/Volume.sh"'
check "my edit survives a second update" grep -qx '# my own line' "$V"
# A new version whose configuration Hyprland rejects: the update goes back to what was there
mkdir -p "$W/hb"; printf '#!/bin/bash\nif [[ "$1" == --verify-config ]]; then ! grep -q ROMPE "$3" || { echo "error: line 1"; exit 1; }; fi\n' > "$W/hb/Hyprland"; chmod +x "$W/hb/Hyprland"
upr() { env -i HOME="$H" PROC="$W/proc" PATH="$W/hb:$W/bin:$PATH" LANG=C.UTF-8 USER=tester XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" bash "$H/clone/update.sh" "$@" </dev/null >"$LOG" 2>&1; }
# shellcheck disable=SC2034  # prev is read inside the eval checks below
prev="$(git -C "$H/clone" rev-parse HEAD)"; cp "$C/hypr/hyprland.lua" "$W/hl.before"; b="$(backups)"
rm -rf "$H/Pictures/wallpapers/verticales"
sleep 1; publish config/hypr/hyprland.lua '-- ROMPE'; publish config/kitty/kitty-themes/alejo-bad.conf '# came with the bad version'
check "broken new version: the update says it went back" eval 'upr --yes --no-packages; [[ $? == 3 ]] && grep -q "went back to the one you had" "$LOG"'
check "broken new version: my configuration is as it was" eval '[[ $(sha256sum < "$W/hl.before") == $(sha256sum < "$C/hypr/hyprland.lua") ]] && ! test -e "$C/kitty/kitty-themes/alejo-bad.conf"'
check "broken new version: it leaves no vertical wallpapers, which the version I had would list" not test -e "$H/Pictures/wallpapers/verticales"
check "broken new version: my edits are still there" eval 'grep -qx "# my own line" "$K" && grep -qx "# my own line" "$V"'
check "broken new version: it is kept aside, not deleted" eval 'grep -qx -- "-- ROMPE" "$C"/_alejodots_roto_*/hypr/hyprland.lua'
check "broken new version: the folder is back on the version I had" eval '[[ $(git -C "$H/clone" rev-parse HEAD) == "$prev" ]] && [[ -z $(git -C "$H/clone" status --porcelain --untracked-files=no) ]]'
check "broken new version: the backup made before it is still there" test "$(backups)" -gt "$b"
sleep 1; (cd "$W/origin" && sed -i '/^-- ROMPE$/d' config/hypr/hyprland.lua && G commit -am fixed)
check "once it is fixed, the next update installs it" eval 'upr --yes --no-packages && test -e "$C/kitty/kitty-themes/alejo-bad.conf" && ! grep -q ROMPE "$C/hypr/hyprland.lua"'
rm -rf "$W/hb"
check "--reset puts the original files" eval 'sleep 1; env -i HOME="$H" PROC="$W/proc" PATH="$W/bin:$PATH" LANG=C.UTF-8 XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" bash "$H/clone/install.sh" --no-packages --reset </dev/null >"$LOG" 2>&1 && ! grep -qx "# my own line" "$K"'
publish README.md x; echo mine >> "$H/clone/README.md"
check "changes in the clone: refuses and keeps them" eval 'upno --yes && grep -qx mine "$H/clone/README.md"'
(cd "$H/clone" && G commit -am mine); check "the clone went its own way: refuses" upno --yes
mv "$W/origin" "$W/gone"; (cd "$H/clone" && G reset --hard HEAD~1); check "no connection: refuses" upno --yes; mv "$W/gone" "$W/origin"
rm -rf "${H:?}/clone/.git"; check "not a git clone: refuses" upno --yes

echo "Password window"
# Two agents at login fight over the registration and the loser crashes: with the system service there must be only one
mkdir -p "$W/pk/bin"; LOG="$W/pk/log"
cat > "$W/pk/bin/systemctl" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/systemctl.log"
[[ $* != *is-enabled* || -e "$HOME/enabled" ]]
S
printf '#!/bin/bash\nexit 1\n' > "$W/pk/bin/pgrep"; chmod +x "$W/pk/bin"/*   # no agent running yet, as at login
PK() { env -i HOME="$W/pk" PATH="$W/pk/bin:$W/bin:$PATH" timeout 5 bash "$W/repo/config/hypr/scripts/Polkit.sh" </dev/null >"$LOG" 2>&1; }
touch "$W/pk/enabled"
check "with the system service, the system starts it" eval 'PK && grep -qxF -- "--user start hyprpolkitagent.service" "$W/pk/systemctl.log"'
check "with the system service, no second copy" not grep -q "Found:" "$LOG"

echo "Session"
# Todo falso: ni pkill ni hyprctl tocan el escritorio donde corren las pruebas
SE="$W/sesion"; LOG="$SE/log"; mkdir -p "$SE/bin" "$SE/cfg/alejodots" "$SE/run/hypr/x"; ln -sfn "$W/repo/config/hypr" "$SE/cfg/hypr"; ln -sfn "$W/repo/config/wlogout" "$SE/cfg/wlogout"
echo es > "$SE/cfg/alejodots/language"; echo ahorro > "$SE/cfg/alejodots/effects"
falso() { printf '#!/bin/bash\n%s\n' "$2" > "$SE/bin/$1"; chmod +x "$SE/bin/$1"; }
falso hyprctl 'echo "$*" >> "$HOME/hace"; case "$*" in "monitors -j") cat "$HOME/pantallas" ;; "dispatch hl.dsp.exit()") [[ -e "$HOME/sorda" ]] || kill "$(cat "$HOME/run/hypr/x/hyprland.lock")" ;; esac'
falso pkill 'echo "pkill $*" >> "$HOME/hace"; [[ "$*" == *hyprsunset && ( "$1" == -9 || ! -e "$HOME/colgada" ) ]] && rm "$HOME/luz" 2>/dev/null'; falso pgrep '[[ "$*" == *hyprsunset && -e "$HOME/luz" ]]'
falso uwsm 'exit 1'; falso hyprsunset 'echo "$*" > "$HOME/luz"'; falso wlogout 'echo "$*" > "$HOME/menu"'; falso notify-send 'printf "%s|" "$@" >> "$HOME/avisos"'
falso kitty '[[ ! -e "$HOME/sin-kitty" ]] || exit 1; printf "%s|" kitty "$@" > "$HOME/abierto"'; falso ghostty 'printf "%s|" ghostty "$@" > "$HOME/abierto"'
falso thunar 'exit 1'; falso dolphin 'echo dolphin > "$HOME/abierto"'
SES() { local g="$1"; shift; rm -f "$SE/abierto" "$SE/avisos" "$SE/menu"; env -i HOME="$SE" XDG_CONFIG_HOME="$SE/cfg" XDG_RUNTIME_DIR="$SE/run" HYPRLAND_INSTANCE_SIGNATURE=x PATH="$SE/bin:$PATH" bash "$W/repo/config/hypr/scripts/$g" "$@" > "$LOG" 2>&1; }
SALE() { rm -f "$SE/hace"; sleep 60 & local p=$!; echo "$p" > "$SE/run/hypr/x/hyprland.lock"; SES Logout.sh; ! kill -0 "$p" 2>/dev/null; }
check "logging out asks Hyprland to exit, in its own language" eval 'SALE && grep -qxF "dispatch hl.dsp.exit()" "$SE/hace"'
check "if Hyprland does not listen, it is closed anyway" eval 'touch "$SE/sorda"; SALE'
mkdir -p "$SE/.cache"
check "night light goes on with its tone, and stays noted" eval 'SES Hyprsunset.sh toggle; sleep 0.3; [[ "$(cat "$SE/luz")" == "-t 4500" && "$(cat "$SE/.cache/.hyprsunset_state")" == on ]] && grep -q "Luz nocturna encendida" "$SE/avisos"'
check "again goes off, and logging in leaves it off" eval 'SES Hyprsunset.sh toggle; SES Hyprsunset.sh init; sleep 0.3; [[ ! -e "$SE/luz" && "$(cat "$SE/.cache/.hyprsunset_state")" == off ]]'
check "a night light that hangs goes off too" eval 'touch "$SE/colgada"; SES Hyprsunset.sh toggle; sleep 0.3; [[ -e "$SE/luz" ]] && SES Hyprsunset.sh toggle && [[ ! -e "$SE/luz" ]]; r=$?; rm -f "$SE/colgada"; (( r == 0 ))'
check "logging in turns it on if it was left on" eval 'echo on > "$SE/.cache/.hyprsunset_state"; SES Hyprsunset.sh init; sleep 0.3; [[ -e "$SE/luz" ]] && SES Hyprsunset.sh status && jq -e ".class == \"on\"" "$LOG" >/dev/null'
echo '[{"focused":true,"width":1366,"height":768,"scale":1,"transform":0}]' > "$SE/pantallas"
check "the simple power menu: three by two, in the middle, in your language" eval 'SES Wlogout.sh && [[ "$(cat "$SE/menu")" == "-l $SE/cfg/wlogout/layout.es -p layer-shell -b 3 -L 299 -R 299 -T 128 -B 128" ]]'
echo '[{"focused":true,"width":1920,"height":1080,"scale":1.5,"transform":1}]' > "$SE/pantallas"
check "on a rotated screen, two by three" eval 'SES Wlogout.sh && grep -q -- "-b 2 -L 120 -R 120 -T 280 -B 280" "$SE/menu"'
check "the terminal opens with its options and what it has to run" eval 'SES LaunchTerminal.sh "kitty --title \"a b\"" yazi && [[ "$(cat "$SE/abierto")" == "kitty|--title|a b|-e|sh|-c|yazi|" && ! -e "$SE/avisos" ]]'
check "a terminal that is missing or does not start gives way to the next, and says so" eval 'touch "$SE/sin-kitty"; SES LaunchTerminal.sh no-existe && [[ "$(cat "$SE/abierto")" == "ghostty|" ]] && grep -q "No se pudo abrir no-existe" "$SE/avisos"'
check "the file manager too" eval 'SES LaunchFileManager.sh thunar kitty && grep -qx dolphin "$SE/abierto" && grep -q "Se abrió dolphin" "$SE/avisos"'
check "CTRL and SUPER are neighbours: ALT + L locks with either" eval 'ATAJO "CTRL ALT" L "/LockScreen.sh" && ATAJO "SUPER ALT" L "/LockScreen.sh"'
check "the screen comes back on after suspending" grep -qF "after_sleep_cmd = hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'" "$W/repo/config/hypr/hypridle.conf"

echo "Settings menu"
QH="$W/qs"; LOG="$QH/log"; mkdir -p "$QH/bin" "$QH/.config/hypr/UserScripts" "$QH/.config/hypr/custom" "$QH/.config/alejodots"
cp "$W/repo/config/hypr/UserScripts/"{lang,avisos,menu}.sh "$QH/.config/hypr/UserScripts/"
printf '#!/bin/bash\ncat > "$HOME/menu"; echo "$PICK"\n' > "$QH/bin/rofi"           # shows nothing: answers with option $PICK
printf '#!/bin/bash\necho "$1" > "$HOME/opened"\n' > "$QH/bin/editor"
printf '#!/bin/bash\nexit 1\n' > "$QH/bin/pidof"; chmod +x "$QH/bin"/*
echo "ALEJODOTS_DEFAULTS.visual = \"$QH/bin/editor\"" > "$QH/.config/hypr/custom/defaults.lua"
QS() { env -i HOME="$QH" PATH="$QH/bin:$W/bin:$PATH" PICK="${PICK:-}" bash "$W/repo/config/hypr/UserScripts/ajustes.sh" "$@" </dev/null >"$LOG" 2>&1; }
leads() { local tipo cosa; QS --list || return 1
  while IFS='|' read -r _ hace; do read -r tipo cosa <<< "$hace"; case "$tipo" in
    edita) [[ $cosa == *.lua ]] ;; script) test -x "$W/repo/config/hypr/scripts/$cosa" ;;
    programa) grep -qx "$cosa" < <(tr ' ' '\n' < "$W/repo/installer/packages.txt") ;; *) false ;; esac || { echo "broken: $hace"; return 1; }
  done < "$LOG"; }
check "every option leads to something that exists" leads
echo es > "$QH/.config/alejodots/language"; check "the options are in Spanish" eval 'QS --list && grep -q "^Editar: atajos|" "$LOG"'
echo en > "$QH/.config/alejodots/language"; check "and in English" eval 'QS --list && grep -q "^Edit: keybinds|" "$LOG"'
n=$(wc -l < "$LOG")
check "an edit option opens that file in custom" eval 'PICK=1 QS && grep -qx "$QH/.config/hypr/custom/keybinds.lua" "$QH/opened"'
check "the menu shows every option" test "$(wc -l < "$QH/menu")" -eq "$n"
check "closing the menu does nothing" eval 'rm -f "$QH/opened"; PICK= QS && test ! -e "$QH/opened"'

echo "Bar layouts"
mkdir -p "$QH/.config/waybar/configs"; cp "$W/repo/config/waybar/configs/"*.jsonc "$QH/.config/waybar/configs/"
ln -sfn "$QH/.config/waybar/configs/Remanso.jsonc" "$QH/.config/waybar/config"; LOG="$QH/log"
printf '#!/bin/bash\nexit 1\n' > "$QH/bin/pgrep"; chmod +x "$QH/bin/pgrep"   # never touch a real rofi
check "the layout menu only offers real bars" eval 'PICK= env -i HOME="$QH" PATH="$QH/bin:$W/bin:$PATH" bash "$W/repo/config/hypr/scripts/WaybarLayout.sh" </dev/null >"$LOG" 2>&1; grep -q "Remanso.jsonc" "$QH/menu" && ! grep -q "modules" "$QH/menu"'

echo "Pomodoro"
printf '#!/bin/bash\nprintf "%%s\\n" "$@" > "$HOME/rofi-args"; cat > /dev/null\n' > "$QH/bin/rofi"; chmod +x "$QH/bin/rofi"   # records what the menu shows, picks nothing
POMO() { echo "$1" > "$QH/.config/alejodots/language"; rm -f "$QH/rofi-args"; env -i HOME="$QH" PATH="$QH/bin:$W/bin:$PATH" bash "$W/repo/config/hypr/scripts/PomodoroTimer.sh" </dev/null >"$LOG" 2>&1; }
check "the Pomodoro menu says what it is (not the clipboard)" eval 'POMO es && grep -q "placeholder: \"🍅 " "$QH/rofi-args"'
check "and in English" eval 'POMO en && grep -q "placeholder: \"🍅 Pick\|placeholder: \"🍅 Pomodoro running" "$QH/rofi-args"'

echo "Clock: Pomodoro, timer and stopwatch"
RH="$W/reloj"; LOG="$RH/log"; RU="$RH/cfg/hypr/UserScripts"; RF="$RH/run/alejodots-reloj.json"
mkdir -p "$RH/bin" "$RH/run" "$RU" "$RH/cfg/alejodots" "$RH/cfg/hypr/scripts" "$RH/cfg/quickshell/alejo"
cp "$W/repo/config/hypr/UserScripts/lang.sh" "$RU/"; : > "$RH/cfg/quickshell/alejo/shell.qml"
printf '#!/bin/bash\necho "$*" >> "$HOME/avisos"\n' > "$RH/bin/notify-send"
printf '#!/bin/bash\necho "$*" >> "$HOME/pkill"\n' > "$RH/bin/pkill"          # never signals the real bar
printf '#!/bin/bash\nexit 0\n' > "$RH/bin/paplay"; printf '#!/bin/bash\nexit 0\n' > "$RH/bin/qs"
printf '#!/bin/bash\necho "$*" >> "$HOME/shell"\n' > "$RU/alejo-shell.sh"
chmod +x "$RH/bin"/* "$RU/alejo-shell.sh"
RELOJ() { env -i HOME="$RH" PATH="$RH/bin:$PATH" XDG_CONFIG_HOME="$RH/cfg" XDG_RUNTIME_DIR="$RH/run" LANG=C.UTF-8 RELOJ_PASO=0.2 \
    bash "$W/repo/config/hypr/UserScripts/reloj.sh" "$@" </dev/null >"$LOG" 2>&1; }
LIMPIO() { rm -f "${RH:?}/run"/* "${RH:?}/shell" "${RH:?}/avisos" "${RH:?}/pkill"; echo "${1:-equilibrado}" > "$RH/cfg/alejodots/effects"; }
CAMPO() { jq -r ".$1" "$RF" 2>/dev/null; }
ESPERA() { local i; for i in $(seq 1 30); do eval "$1" && return 0; sleep 0.2; done; return 1; }
check "a Pomodoro starts with its time and label" eval 'LIMPIO; RELOJ empezar pomodoro 25 Sprint && [[ $(CAMPO tipo) == pomodoro && $(CAMPO total) == 1500 && $(CAMPO etiqueta) == Sprint && $(CAMPO pausado) == false ]] && (( $(CAMPO fin) - $(date +%s) > 1490 ))'
check "pausing keeps the time left" eval 'RELOJ pausar && [[ $(CAMPO pausado) == true ]] && (( $(CAMPO restante) > 1490 && $(CAMPO restante) <= 1500 ))'
check "going on counts from where it stopped" eval 'RELOJ seguir && [[ $(CAMPO pausado) == false ]] && (( $(CAMPO fin) - $(date +%s) > 1490 ))'
check "the bar is told about each change" eval 'grep -q "RTMIN+10" "$RH/pkill"'
check "balanced level: the progress line opens" eval 'grep -qx "progreso abrir" "$RH/shell"'
check "stopping removes it and closes the line" eval 'RELOJ detener && test ! -e "$RF" && grep -qx "progreso cerrar" "$RH/shell"'
check "saver level: no progress line" eval 'LIMPIO ahorro; RELOJ empezar pomodoro 25 Sprint && ! grep -q "progreso abrir" "$RH/shell" 2>/dev/null; RELOJ detener'
check "saver level: the bar shows the minutes left" eval 'LIMPIO ahorro; RELOJ empezar temporizador 10; RELOJ barra; jq -e ".text | test(\"10 min\")" "$LOG" >/dev/null; r=$?; RELOJ detener; (( r == 0 ))'
check "balanced level: the bar stays empty (the line shows it)" eval 'LIMPIO; RELOJ empezar temporizador 10; RELOJ barra; jq -e ".text == \"\"" "$LOG" >/dev/null; r=$?; RELOJ detener; (( r == 0 ))'
check "nothing running: the bar stays empty" eval 'LIMPIO ahorro; RELOJ barra && jq -e ".text == \"\"" "$LOG" >/dev/null'
check "a timer ends by itself and says so" eval 'LIMPIO; RELOJ empezar temporizador 1s Té && ESPERA "test ! -e \"$RF\"" && ESPERA "grep -q Té \"$RH/avisos\"" && ESPERA "grep -qx \"progreso cerrar\" \"$RH/shell\""'
check "a paused timer does not end" eval 'LIMPIO; RELOJ empezar temporizador 1s; RELOJ pausar; sleep 2; test -e "$RF"; r=$?; RELOJ detener; (( r == 0 ))'
check "starting another one replaces it" eval 'LIMPIO; RELOJ empezar temporizador 1s; RELOJ empezar pomodoro 25 Sprint; sleep 2; [[ $(CAMPO tipo) == pomodoro ]]; r=$?; RELOJ detener; (( r == 0 ))'
check "the stopwatch adds up while it runs" eval 'LIMPIO; RELOJ cronometro && [[ $(CAMPO tipo) == cronometro && $(CAMPO acumulado) == 0 ]] && ! grep -q "progreso abrir" "$RH/shell" 2>/dev/null'
check "and keeps the time when paused" eval 'echo "{\"tipo\":\"cronometro\",\"etiqueta\":\"x\",\"inicio\":$(( $(date +%s) - 30 )),\"acumulado\":5,\"pausado\":false,\"id\":\"\"}" > "$RF"; RELOJ alternar && [[ $(CAMPO pausado) == true ]] && (( $(CAMPO acumulado) >= 35 )); r=$?; RELOJ detener; (( r == 0 ))'
check "a wrong word shows how to use it" eval 'not RELOJ volar && grep -q "reloj.sh empezar" "$LOG"'
cp "$W/repo/config/hypr/scripts/PomodoroTimer.sh" "$RH/cfg/hypr/scripts/"
check "SUPER + SHIFT + P opens the side tab" eval 'LIMPIO; env -i HOME="$RH" PATH="$RH/bin:$PATH" XDG_CONFIG_HOME="$RH/cfg" XDG_RUNTIME_DIR="$RH/run" bash "$RH/cfg/hypr/scripts/PomodoroTimer.sh" </dev/null >"$LOG" 2>&1; grep -qx pestana "$RH/shell"'

echo "Island"
# The clock above: starting a Pomodoro and its end go to the island when there is one
printf '#!/bin/bash\n[[ -e "$HOME/sin-isla" ]] && exit 1\n(IFS="|"; echo "$*") >> "$HOME/isla"\n' > "$RU/isla.sh"; chmod +x "$RU/isla.sh"
check "a Pomodoro that starts shows in the island, not as a notification" eval 'LIMPIO; rm -f "$RH/isla"; RELOJ empezar pomodoro 25 Sprint && grep -q "^reloj|.*Sprint" "$RH/isla" && ! grep -q Sprint "$RH/avisos" 2>/dev/null; r=$?; RELOJ detener; (( r == 0 ))'
check "when it ends: the island and the notification that stays" eval 'LIMPIO; rm -f "$RH/isla"; RELOJ empezar temporizador 1s Té && ESPERA "grep -q \"^reloj|.*Té\" \"$RH/isla\"" && ESPERA "grep -q Té \"$RH/avisos\""'
check "without the island the start is a notification, as before" eval 'LIMPIO; touch "$RH/sin-isla"; RELOJ empezar pomodoro 25 Sprint && grep -q Sprint "$RH/avisos"; r=$?; RELOJ detener; rm -f "$RH/sin-isla"; (( r == 0 ))'
rm -f "$RU/isla.sh"

# isla.sh itself
IH="$W/isla"; LOG="$IH/log"; IU="$IH/cfg/hypr/UserScripts"; IQ="$IH/cfg/quickshell/alejo"
mkdir -p "$IH/bin" "$IU" "$IH/cfg/alejodots" "$IQ"
cp "$W/repo/config/hypr/UserScripts/isla.sh" "$IU/" 2>/dev/null
cat > "$IH/bin/qs" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/qs"; if [[ -n "${ALEJO_ISLA:-}" ]]; then printf '%s %s\n' "$ALEJO_ABRIR" "$ALEJO_ISLA" >> "$HOME/qs-env"; fi
S
printf '#!/bin/bash\n[[ -e "$HOME/corre" ]]\n' > "$IH/bin/pgrep"
printf '#!/bin/bash\n[[ $1 == -f ]] && shift\nexec "$@"\n' > "$IH/bin/setsid"
printf '#!/bin/bash\necho %s\n' "'[{\"name\":\"eDP-1\",\"focused\":true}]'" > "$IH/bin/hyprctl"
chmod +x "$IH/bin"/*
ISLA() { env -i HOME="$IH" PATH="$IH/bin:$PATH" XDG_CONFIG_HOME="$IH/cfg" LANG=C.UTF-8 bash "$IU/isla.sh" "$@" </dev/null >"$LOG" 2>&1; }
ILIMPIO() { rm -f "$IH/qs" "$IH/qs-env" "$IH/corre"; echo "${1:-equilibrado}" > "$IH/cfg/alejodots/effects"; }
check "saver level: no island (whoever called it notifies)" eval 'ILIMPIO ahorro; not ISLA volumen 50 && test ! -e "$IH/qs"'
check "closed interface: it starts with the island and the volume" eval 'ILIMPIO; ISLA volumen 62 && grep -qx -- "-p $IQ" "$IH/qs" && jq -e ".tipo == \"volumen\" and .valor == \"62\"" <<<"$(sed -n "s/^isla //p" "$IH/qs-env")" >/dev/null'
check "open interface: it only gets the news, on the screen in use" eval 'ILIMPIO; touch "$IH/corre"; ISLA brillo 40 && grep -q -- "^-p $IQ ipc call alejo isla {.*\"tipo\":\"brillo\".*} eDP-1$" "$IH/qs"'
check "music carries status, title, artist and cover" eval 'ILIMPIO; touch "$IH/corre"; ISLA musica Playing "Canción" "Artista" file:///x.png && grep -q "\"titulo\":\"Canción\"" "$IH/qs" && grep -q "\"imagen\":\"file:///x.png\"" "$IH/qs" && grep -q "\"estado\":\"Playing\"" "$IH/qs"'
check "an unknown kind is refused" eval 'ILIMPIO; ISLA volar; [[ $? == 2 ]] && test ! -e "$IH/qs"'

# The keys: volume, brightness and music go to the island; without it, the notification as before
HH="$W/islah"; HS="$HH/cfg/hypr/scripts"; HU="$HH/cfg/hypr/UserScripts"
mkdir -p "$HH/bin" "$HS" "$HU"
cp "$W/repo/config/hypr/UserScripts/"{lang,avisos}.sh "$HU/"; printf '#!/bin/bash\necho "$*" >> "$HOME/avisos"\n' > "$HH/bin/notify-send"
printf '#!/bin/bash\n[[ -e "$HOME/sin-isla" ]] && exit 1\n(IFS="|"; echo "$*") >> "$HOME/isla"\n' > "$HU/isla.sh"
printf '#!/bin/bash\nexit 0\n' > "$HS/Sounds.sh"
cat > "$HH/bin/pamixer" <<'S'
#!/bin/bash
case "$*" in
  *--get-mute*) [[ -e "$HOME/mudo" ]] && echo true || echo false ;;
  *--get-volume*) echo 62 ;;
  -m) touch "$HOME/mudo" ;;
  -u) rm -f "$HOME/mudo" ;;
esac
exit 0
S
printf '#!/bin/bash\n[[ $1 == -m ]] && echo "intel_backlight,backlight,400,40%%,1000"\nexit 0\n' > "$HH/bin/brightnessctl"
cat > "$HH/bin/playerctl" <<'S'
#!/bin/bash
case "$*" in
  status) echo Playing ;;
  "metadata title") echo Canción ;;
  "metadata artist") echo Artista ;;
  --follow*|*--follow*) cat "$HOME/lineas" 2>/dev/null ;;
esac
exit 0
S
chmod +x "$HH/bin"/* "$HS/Sounds.sh" "$HU/isla.sh"
TECLA() { local s="$1"; shift; env -i HOME="$HH" PATH="$HH/bin:$PATH" XDG_CONFIG_HOME="$HH/cfg" LANG=C.UTF-8 ISLA_MUSICA_REINTENTAR=0 bash "$W/repo/config/hypr/$s" "$@" </dev/null >"$HH/log" 2>&1; }
HLIMPIO() { rm -f "$HH/isla" "$HH/avisos" "$HH/mudo" "$HH/sin-isla"; }
check "volume keys show the island" eval 'HLIMPIO; TECLA scripts/Volume.sh --inc && grep -qx "volumen|62" "$HH/isla" && test ! -e "$HH/avisos"'
check "muting shows it too" eval 'HLIMPIO; TECLA scripts/Volume.sh --toggle && grep -qx "volumen|mudo" "$HH/isla"'
check "without the island: the volume notification as before" eval 'HLIMPIO; touch "$HH/sin-isla"; TECLA scripts/Volume.sh --inc && grep -q "62%" "$HH/avisos"'
check "brightness keys show the island" eval 'HLIMPIO; TECLA scripts/Brightness.sh --inc && grep -qx "brillo|50" "$HH/isla" && test ! -e "$HH/avisos"'
check "brightness keeps between 5 and 100, and the keys of a laptop reach it" eval 'HLIMPIO; printf "#!/bin/bash\n[[ \$1 == -m ]] && echo a,backlight,1,96%%,1000 || echo \"\$*\" >> \"\$HOME/luz\"\n" > "$HH/bin/brightnessctl"; TECLA scripts/Brightness.sh --inc; sed -i "s/96%/8%/" "$HH/bin/brightnessctl"; TECLA scripts/Brightness.sh --dec
  [[ "$(paste -sd" " "$HH/luz")" == *"set 100%"*"set 5%" ]] && [[ "$(paste -sd" " "$HH/isla")" == "brillo|100 brillo|5" ]] && grep -q XF86MonBrightnessUp "$W/repo/config/hypr/alejo/keybinds.lua"'
check "a screen without brightness says so and shows nothing" eval 'HLIMPIO; printf "#!/bin/bash\nexit 1\n" > "$HH/bin/brightnessctl"; not TECLA scripts/Brightness.sh --inc && test ! -e "$HH/isla" && test ! -e "$HH/avisos" && grep -q "cannot be changed" "$HH/log"'
check "with the sound muted, a volume key only brings it back" eval 'HLIMPIO; touch "$HH/mudo"; TECLA scripts/Volume.sh --inc && test ! -e "$HH/mudo" && [[ "$(cat "$HH/isla")" == "volumen|62" ]]'
check "the microphone has its own notice" eval 'HLIMPIO; TECLA scripts/Volume.sh --mic-inc && grep -q "Microphone 62%" "$HH/avisos" && test ! -e "$HH/isla"'
check "airplane mode turns the Wi-Fi off, and back on" eval 'HLIMPIO; printf "#!/bin/bash\ncase \"\$*\" in *list*) cat \"\$HOME/wifi\" ;; *) echo \"\$1\" >> \"\$HOME/rf\" ;; esac\n" > "$HH/bin/rfkill"; chmod +x "$HH/bin/rfkill"; echo unblocked > "$HH/wifi"; TECLA scripts/AirplaneMode.sh; echo blocked > "$HH/wifi"; TECLA scripts/AirplaneMode.sh; [[ "$(paste -sd" " "$HH/rf")" == "block unblock" ]] && [[ "$(wc -l < "$HH/avisos")" == 2 ]]'
check "music without the island: the song in a notification, and stopping says so" eval 'HLIMPIO; touch "$HH/sin-isla"; TECLA scripts/MediaCtrl.sh --info && grep -q "Canción Artista" "$HH/avisos" && TECLA scripts/MediaCtrl.sh --stop && grep -q "Music stopped" "$HH/avisos"'
check "an unknown option is refused by every key script" eval '(for s in Volume Brightness BrightnessKbd Sounds MediaCtrl ScreenShot; do printf "#!/bin/bash\necho a,backlight,1,40%%,1000\n" > "$HH/bin/brightnessctl"; TECLA scripts/$s.sh --volar; [[ $? == 2 ]] || exit 1; done)'
check "next track shows the song in the island" eval 'HLIMPIO; TECLA scripts/MediaCtrl.sh --nxt && grep -qx "musica|Playing|Canción|Artista|" "$HH/isla" && test ! -e "$HH/avisos"'
printf '%s\n' 'Playing|A|X|' 'Playing|A|X|' 'Paused|A|X|' 'Playing|B|Y|file:///b.png' > "$HH/lineas"
check "a new song shows by itself; the first one and repeats do not" eval 'HLIMPIO; TECLA UserScripts/isla-musica.sh && [[ $(cat "$HH/isla") == "musica|Playing|B|Y|file:///b.png" ]]'
check "the song watcher starts with Hyprland" grep -q "UserScripts/isla-musica.sh" "$W/repo/config/hypr/base/startup.lua"
check "the interface knows the island" eval 'grep -q "\"isla\"" "$W/repo/config/quickshell/alejo/shell.qml" && test -s "$W/repo/config/quickshell/alejo/isla/Isla.qml"'

echo "Wallpaper transitions"
FH="$W/fondo"; LOG="$FH/log"; FU="$FH/cfg/hypr/UserScripts"
mkdir -p "$FH/bin" "$FH/run" "$FU" "$FH/cfg/alejodots" "$FH/cfg/rofi" "$FH/cfg/hypr/wallpaper_effects" "$FH/Pictures/wallpapers"
cp "$W/repo/config/hypr/UserScripts/lang.sh" "$FU/"; : > "$FH/Pictures/wallpapers/a.jpg"
printf '#!/bin/bash\n[[ $2 == --create ]] || printf "%%s\\t%%s\\n" "$HOME/.cache/alejodots/thumbs-wide/a.jpg" "$1/a.jpg"\n' > "$FU/thumbnails.py"
printf '#!/bin/bash\necho "$*" >> "$HOME/tema"\n' > "$FU/wallpaper-theme.py"
printf '#!/bin/bash\n[[ $1 == img && -e "$HOME/awww-falla" && $* == */verticales/* ]] && exit 1\n[[ $1 == query ]] && { [[ -e "$HOME/sin-demonio" ]] && exit 1; cat "$HOME/mostrando" 2>/dev/null; }\n[[ $1 == img ]] && echo "$*" > "$HOME/awww"; exit 0\n' > "$FH/bin/awww"
printf '#!/bin/bash\necho %s\n' "'[{\"name\":\"eDP-1\",\"focused\":true,\"width\":1366,\"height\":768,\"scale\":1,\"transform\":0}]'" > "$FH/bin/hyprctl"
printf '#!/bin/bash\necho "$HOME/Pictures"\n' > "$FH/bin/xdg-user-dir"
printf '#!/bin/bash\nexit 1\n' > "$FH/bin/pidof"; printf '#!/bin/bash\nexit 0\n' > "$FH/bin/notify-send"
chmod +x "$FH/bin"/* "$FU"/*.py
FONDO() { rm -f "${FH:?}/awww" "${FH:?}/run"/*; [[ -n "$1" ]] && echo "$1" > "$FH/cfg/alejodots/effects" || rm -f "$FH/cfg/alejodots/effects"
  env -i HOME="$FH" PATH="$FH/bin:$PATH" XDG_CONFIG_HOME="$FH/cfg" XDG_RUNTIME_DIR="$FH/run" LANG=C.UTF-8 "${@:2}" \
    bash "$W/repo/config/hypr/UserScripts/wallpaper-picker.sh" random </dev/null >"$LOG" 2>&1; }
check "balanced level: the old wallpaper dissolves slowly, at 30 fps" eval 'FONDO equilibrado && grep -q -- "--transition-type fade --transition-duration 1.5 --transition-fps 30 --transition-bezier .4,0,.2,1" "$FH/awww"'
check "no level file yet: the same as balanced" eval 'FONDO "" && grep -q -- "--transition-type fade --transition-duration 1.5" "$FH/awww"'
check "saver level: a quick fade" eval 'FONDO ahorro && grep -q -- "--transition-type fade" "$FH/awww" && grep -q -- "--transition-fps 20" "$FH/awww"'
check "full level: a longer dissolve, at 60 fps" eval 'FONDO completo && grep -q -- "--transition-type fade --transition-duration 2 --transition-fps 60" "$FH/awww"'
check "a hot PC gets the quick fade even on full" eval 'FONDO completo env; echo "{\"nivel\": \"alto\", \"quitados\": [\"blur\"]}" > "$FH/run/alejodots-heat.json"; env -i HOME="$FH" PATH="$FH/bin:$PATH" XDG_CONFIG_HOME="$FH/cfg" XDG_RUNTIME_DIR="$FH/run" LANG=C.UTF-8 bash "$W/repo/config/hypr/UserScripts/wallpaper-picker.sh" random </dev/null >"$LOG" 2>&1; grep -q -- "--transition-type fade --transition-duration 0.4 --transition-fps 20" "$FH/awww"'
check "heavy work mode gets the quick fade too" eval 'FONDO completo env; : > "$FH/run/heavy-work-mode"; env -i HOME="$FH" PATH="$FH/bin:$PATH" XDG_CONFIG_HOME="$FH/cfg" XDG_RUNTIME_DIR="$FH/run" LANG=C.UTF-8 bash "$W/repo/config/hypr/UserScripts/wallpaper-picker.sh" random </dev/null >"$LOG" 2>&1; grep -q -- "--transition-type fade --transition-duration 0.4 --transition-fps 20" "$FH/awww"'

printf '#!/bin/bash\necho "$*" >> "$HOME/abre"\n' > "$FU/alejo-shell.sh"; chmod +x "$FU/alejo-shell.sh"
printf '#!/bin/bash\necho rofi >> "$HOME/abre"; cat > /dev/null\n' > "$FH/bin/rofi"; printf '#!/bin/bash\nexit 0\n' > "$FH/bin/qs"; chmod +x "$FH/bin"/*
PICKER() { rm -f "$FH/abre" "$FH/awww"; env -i HOME="$FH" PATH="$FH/bin:$PATH" XDG_CONFIG_HOME="$FH/cfg" XDG_RUNTIME_DIR="$FH/run" LANG=C.UTF-8 \
    bash "$W/repo/config/hypr/UserScripts/wallpaper-picker.sh" "$@" </dev/null >"$LOG" 2>&1; }
mkdir -p "$FH/cfg/quickshell/alejo"; : > "$FH/cfg/quickshell/alejo/shell.qml"
check "SUPER + W opens the new picker" eval 'PICKER && grep -qx fondos "$FH/abre"'
check "without the new picker it opens the rofi one" eval 'mv "$FH/cfg/quickshell/alejo/shell.qml" "$FH/x.qml"; PICKER; r=$?; mv "$FH/x.qml" "$FH/cfg/quickshell/alejo/shell.qml"; [[ $r == 0 ]] && grep -qx rofi "$FH/abre"'
check "the picker applies the wallpaper it is given" eval 'PICKER pon "$FH/Pictures/wallpapers/a.jpg" && grep -q " $FH/Pictures/wallpapers/a.jpg$" "$FH/awww" && test "$(readlink "$FH/cfg/rofi/.current_wallpaper")" = "$FH/Pictures/wallpapers/a.jpg"'
check "a wallpaper that does not exist is not applied" eval 'not PICKER pon "$FH/Pictures/wallpapers/no.jpg" && test ! -e "$FH/awww"'

# A screen turned upright shows the wallpaper's vertical version, when it has one
printf '#!/bin/bash\ncat "$HOME/monitores" 2>/dev/null || echo %s\n' "'[{\"name\":\"eDP-1\",\"focused\":true,\"width\":1366,\"height\":768,\"scale\":1,\"transform\":0}]'" > "$FH/bin/hyprctl"; chmod +x "$FH/bin/hyprctl"
cp "$W/repo/config/hypr/UserScripts/fondo-pantalla.sh" "$FU/" 2>/dev/null; chmod +x "$FU/fondo-pantalla.sh" 2>/dev/null
# shellcheck disable=SC2034  # se usa dentro de eval
VERT='[{"name":"HDMI-A-1","focused":true,"width":1920,"height":1080,"scale":1,"transform":1}]'
# shellcheck disable=SC2034  # se usa dentro de eval
FV="$FH/Pictures/wallpapers/verticales"
check "on an upright screen the picker shows the vertical version, and the wallpaper stays the same one" eval 'echo "$VERT" > "$FH/monitores"; mkdir -p "$FV"; echo vertical > "$FV/a.jpg"; PICKER pon "$FH/Pictures/wallpapers/a.jpg"; r=$?; rm -f "$FH/monitores"; (( r == 0 )) && grep -q " $FV/a.jpg$" "$FH/awww" && test "$(readlink "$FH/cfg/rofi/.current_wallpaper_HDMI-A-1")" = "$FH/Pictures/wallpapers/a.jpg" && [[ "$(cat "$FH/cfg/hypr/wallpaper_effects/.wallpaper_base_HDMI-A-1")" == vertical ]]'
check "a vertical version saved as png is found too" eval 'echo "$VERT" > "$FH/monitores"; rm -f "$FV"/*; echo v > "$FV/a.png"; PICKER pon "$FH/Pictures/wallpapers/a.jpg"; rm -f "$FH/monitores" "$FV"/*; grep -q " $FV/a.png$" "$FH/awww"'
check "an upright screen without a vertical version shows the wallpaper as before" eval 'echo "$VERT" > "$FH/monitores"; rm -f "$FV"/*; PICKER pon "$FH/Pictures/wallpapers/a.jpg"; rm -f "$FH/monitores"; grep -q " $FH/Pictures/wallpapers/a.jpg$" "$FH/awww"'
check "a wide screen keeps the wallpaper even if it has a vertical version" eval 'echo vertical > "$FV/a.jpg"; PICKER pon "$FH/Pictures/wallpapers/a.jpg"; grep -q " $FH/Pictures/wallpapers/a.jpg$" "$FH/awww"'
# shellcheck disable=SC2034  # se usa dentro de eval
A="$FH/Pictures/wallpapers/a.jpg"
FP() { env -i HOME="$FH" PATH="$FH/bin:$PATH" bash "$FU/fondo-pantalla.sh" "$A" HDMI-A-1; }
check "every way of turning a screen counts, and a panel that is tall by itself too" eval 'echo v > "$FV/a.jpg"; ok=1
  for t in 1 3 5 7; do echo "${VERT/\"transform\":1/\"transform\":$t}" > "$FH/monitores"; [[ "$(FP)" == "$FV/a.jpg" ]] || ok=0; done
  for t in 0 2 4 6; do echo "${VERT/\"transform\":1/\"transform\":$t}" > "$FH/monitores"; [[ "$(FP)" == "$A" ]] || ok=0; done
  echo "[{\"name\":\"HDMI-A-1\",\"width\":1080,\"height\":1920,\"scale\":1,\"transform\":0}]" > "$FH/monitores"; [[ "$(FP)" == "$FV/a.jpg" ]] || ok=0
  rm -f "$FH/monitores"; (( ok ))'
check "a damaged vertical version does not stop the wallpaper: the wallpaper itself is shown" eval 'echo "$VERT" > "$FH/monitores"; touch "$FH/awww-falla"; PICKER pon "$A"; r=$?; rm -f "$FH/monitores" "$FH/awww-falla"; (( r == 0 )) && grep -q " $A$" "$FH/awww" && IGUAL "$A" "$FH/cfg/hypr/wallpaper_effects/.wallpaper_base_HDMI-A-1"'
mkdir -p "$FH/cfg/hypr/scripts" "$FH/.cache/alejodots"; cp "$W/repo/config/hypr/scripts/WallpaperDaemon.sh" "$W/repo/config/hypr/scripts/WallpaperCmd.sh" "$FH/cfg/hypr/scripts/"; ln -sfn "$FH/Pictures/wallpapers/a.jpg" "$FH/cfg/rofi/.current_wallpaper_HDMI-A-1"
ENTRA() { rm -f "$FH/awww" "$FH/tema"; echo "$1" > "$FH/monitores"; echo "$2" > "$FH/.cache/alejodots/lock-HDMI-A-1.src"
  env -i HOME="$FH" PATH="$FH/bin:$PATH" XDG_CONFIG_HOME="$FH/cfg" XDG_RUNTIME_DIR="$FH/run" LANG=C.UTF-8 bash "$FH/cfg/hypr/scripts/WallpaperDaemon.sh" </dev/null >"$LOG" 2>&1; sleep 1; rm -f "$FH/monitores"; }
check "logging in, an upright screen gets the vertical version back" eval 'ENTRA "$VERT" "$FV/a.jpg"; grep -q " $FV/a.jpg$" "$FH/awww" && test ! -e "$FH/tema"'
check "logging in after turning the screen, its lock picture is made again" eval 'ENTRA "$VERT" "$A"; grep -qx -- "--lock-photo $A HDMI-A-1" "$FH/tema"'
check "logging in after turning it back, too" eval 'ENTRA "${VERT/\"transform\":1/\"transform\":0}" "$FV/a.jpg"; grep -q " $A$" "$FH/awww" && grep -qx -- "--lock-photo $A HDMI-A-1" "$FH/tema"'
check "logging in with a damaged vertical version, the wallpaper itself is shown" eval 'touch "$FH/awww-falla"; ENTRA "$VERT" "$FV/a.jpg"; rm -f "$FH/awww-falla"; grep -q " $A$" "$FH/awww"'
# Turning a screen with the session open: GIRA <monitors> <picture it shows now>
GIRA() { rm -f "$FH/awww" "$FH/tema" "$FH/cfg/hypr/wallpaper_effects/.wallpaper_base_HDMI-A-1"; echo "$1" > "$FH/monitores"; echo "$2" > "$FH/.cache/alejodots/lock-HDMI-A-1.src"
  echo ": HDMI-A-1: 1080x1920, scale: 1, currently displaying: image: $2" > "$FH/mostrando"
  env -i HOME="$FH" PATH="$FH/bin:$PATH" XDG_CONFIG_HOME="$FH/cfg" XDG_RUNTIME_DIR="$FH/run" LANG=C.UTF-8 timeout 20 bash "$FH/cfg/hypr/scripts/WallpaperDaemon.sh" giro </dev/null >"$LOG" 2>&1; local r=$?; sleep 0.5; rm -f "$FH/monitores" "$FH/mostrando"; return "$r"; }
# shellcheck disable=SC2034  # se usa dentro de eval
ANCHA="${VERT/\"transform\":1/\"transform\":0}"
check "turning a screen upright changes to the vertical version at once, lock picture included" eval 'GIRA "$VERT" "$A" && grep -q " $FV/a.jpg$" "$FH/awww" && grep -qx -- "--lock-photo $A HDMI-A-1" "$FH/tema"'
check "turning it, the effects menu starts from the picture it shows now" eval 'GIRA "$VERT" "$A" && IGUAL "$FV/a.jpg" "$FH/cfg/hypr/wallpaper_effects/.wallpaper_base_HDMI-A-1"'
check "turning it back brings the wide wallpaper" eval 'GIRA "$ANCHA" "$FV/a.jpg" && grep -q " $A$" "$FH/awww"'
check "a screen change that turns nothing leaves the wallpaper alone" eval 'GIRA "$VERT" "$FV/a.jpg" && GIRA "$ANCHA" "$A" && test ! -e "$FH/awww"'
check "turning a screen keeps an effect put on its wallpaper" eval 'GIRA "$VERT" "$FH/cfg/hypr/wallpaper_effects/.wallpaper_modified" && test ! -e "$FH/awww"'
check "turning a screen before the wallpaper program starts does nothing" eval 'touch "$FH/sin-demonio"; GIRA "$VERT" "$A"; r=$?; rm -f "$FH/sin-demonio"; (( r == 0 )) && test ! -e "$FH/awww"'
check "a screen that never got a wallpaper of its own turns and comes back too" eval 'L="$FH/cfg/rofi/.current_wallpaper"; E="$FH/cfg/hypr/wallpaper_effects/.wallpaper_current_HDMI-A-1"; mv "${L}_HDMI-A-1" "$FH/enlace"; ln -sfn "$A" "$L"; rm -f "$E"
  GIRA "$VERT" "$A"; grep -q " $FV/a.jpg$" "$FH/awww"; r=$?; GIRA "$ANCHA" "$FV/a.jpg"; grep -q " $A$" "$FH/awww"; q=$?; mv "$FH/enlace" "${L}_HDMI-A-1"; (( r == 0 && q == 0 ))'
# The same wallpaper on every screen (worlds by the hour)
# shellcheck disable=SC2034  # se usa dentro de eval
DOS='[{"name":"eDP-1","focused":true,"width":1366,"height":768,"scale":1,"transform":0},{"name":"HDMI-A-1","focused":false,"width":1920,"height":1080,"scale":1,"transform":1}]'
sed -i 's|echo "$\*" > "$HOME/awww"|echo "$*" >> "$HOME/awww"|' "$FH/bin/awww"
check "a wallpaper can go to every screen at once, each with its own version, and the colors change once" eval 'echo "$DOS" > "$FH/monitores"; echo v > "$FV/a.jpg"; rm -f "$FH/tema"; PICKER pon "$A" --todas; r=$?; rm -f "$FH/monitores"; (( r == 0 )) && grep -q -- "-o eDP-1 .* $A$" "$FH/awww" && grep -q -- "-o HDMI-A-1 .* $FV/a.jpg$" "$FH/awww" && grep -qx -- "--lock-photo $A HDMI-A-1" "$FH/tema" && [[ "$(grep -c -- "--monitor=" "$FH/tema")" == 1 ]] && test "$(readlink "$FH/cfg/rofi/.current_wallpaper_HDMI-A-1")" = "$A"'
check "without --todas only the screen in use changes" eval 'echo "$DOS" > "$FH/monitores"; PICKER pon "$A"; rm -f "$FH/monitores"; ! grep -q HDMI-A-1 "$FH/awww"'
check "Hyprland tells the wallpaper when the screens change" eval 'grep "monitor.layout_changed" "$W/repo/config/hypr/base/startup.lua" | grep -q "scripts/WallpaperDaemon.sh giro"'

check "a screen without a wallpaper of its own gets everyone's when logging in" eval 'mv "$FH/cfg/rofi/.current_wallpaper_HDMI-A-1" "$FH/enlace"; rm -f "$FH/cfg/hypr/wallpaper_effects/.wallpaper_current_HDMI-A-1"; ln -sfn "$A" "$FH/cfg/rofi/.current_wallpaper"; ENTRA "$ANCHA" ""; mv "$FH/enlace" "$FH/cfg/rofi/.current_wallpaper_HDMI-A-1"; grep -q -- "-o HDMI-A-1 --resize crop $A$" "$FH/awww"'

echo "Refresh and game mode"
GM="$W/juego"; LOG="$GM/log"; mkdir -p "$GM/bin" "$GM/run" "$GM/.local/bin" "$GM/.config/hypr"; cp -R "$W/repo/config/hypr/"{scripts,UserScripts} "$GM/.config/hypr/"
for c in pkill setsid notify-send awww systemctl dbus-update-activation-environment; do printf '#!/bin/bash\necho "%s $*" >> "$HOME/hace"\n' "$c" > "$GM/bin/$c"; done
printf '#!/bin/bash\nexit 1\n' > "$GM/bin/pgrep"; printf '#!/bin/bash\necho "remanso $*" >> "$HOME/hace"\n' > "$GM/.local/bin/remanso"
printf '#!/bin/bash\ncase "$1" in getoption) cat "$HOME/redondo" ;; monitors) echo "[]" ;; eval) echo "$2" >> "$HOME/lua" ;; esac\n' > "$GM/bin/hyprctl"
for s in barra isla; do printf '#!/bin/bash\necho "%s $*" >> "$HOME/hace"\n' "$s" > "$GM/.config/hypr/UserScripts/$s.sh"; done
chmod +x "$GM/bin"/* "$GM/.local/bin/remanso"
HACE() { rm -f "$GM/hace" "$GM/lua"; env -i HOME="$GM" PATH="$GM/bin:$PATH" XDG_RUNTIME_DIR="$GM/run" LANG=es_CO.UTF-8 bash "$GM/.config/hypr/scripts/$1" </dev/null >"$LOG" 2>&1; }
check "refreshing restarts the bar you use, and closes no other Quickshell window" eval 'HACE Refresh.sh && grep -qx "barra reiniciar" "$GM/hace" && grep -q "setsid .*notificaciones.sh" "$GM/hace" && ! grep "^pkill" "$GM/hace" | grep -q qs'
check "logging in starts the bar after the portals" eval 'HACE WaybarStartup.sh && [[ "$(tail -n 1 "$GM/hace")" == "barra iniciar" ]] && grep -q "start xdg-desktop-portal" "$GM/hace"'
check "game mode turns effects and the wallpaper off" eval 'echo "{\"int\": 12}" > "$GM/redondo"; HACE GameMode.sh && grep -qx "awww kill" "$GM/hace" && grep -q "rounding = 0" "$GM/lua" && grep "^notify-send" "$GM/hace" | grep -q "Modo juego Encendido"'
check "and brings them back with your effects level" eval 'echo "{\"int\": 0}" > "$GM/redondo"; HACE GameMode.sh && grep -qx "remanso efectos reaplicar" "$GM/hace" && [[ ! -e "$GM/lua" ]] && grep -q "awww-daemon" "$GM/hace" && grep "^notify-send" "$GM/hace" | grep -q "Modo juego Apagado"'
printf '#!/bin/bash\nexit 1\n' > "$GM/.local/bin/remanso"
check "every program the lua files call exists" eval 'faltan=$(grep -rhoE "hypr/(scripts|UserScripts)/[A-Za-z0-9_-]+\.(sh|py)" "$W/repo/config/hypr" "$W/repo/config/quickshell" "$W/repo/config/waybar" "$W/repo/config/swaync" "$W/repo/config/wlogout" --include="*.lua" --include="*.qml" --include="*.json*" --include="layout*" | sort -u | while read -r p; do [[ -e "$W/repo/config/$p" ]] || echo "$p"; done); [[ -z "$faltan" ]] || { echo "$faltan" > "$LOG"; false; }'

echo "Windows"
VT() { LOG="$W/vt.log"; env -i PATH="$PATH" XDG_RUNTIME_DIR="$W/run" HYPRLAND_INSTANCE_SIGNATURE=prueba lua "$W/repo/tests/ventanas.lua" "$W/repo/config/hypr" "$1" > "$LOG" 2>&1; }
check "the arrows move to the window on that side, and in one-at-a-time they go through them" VT foco
check "the way windows are arranged changes, and a reload does not forget it" VT forma
check "every Hyprland order the shortcuts use does its job" VT ordenes
check "an unknown order does nothing and is reported" VT desconocida
check "number, media and own-program keys" VT teclas
check "float all: with one tiled they all float, then they all go back" VT flotar
check "the dropdown terminal waits hidden, opens at its size also on a rotated screen, and fades away without sliding" VT desplegable
check "keyboard language: everywhere, or remembered by each window" VT teclado
check "blur, zoom, column width and ending a program" VT pantalla
# Hyprland 0.57 responde "ok" a exec_raw y "unknown request" a keyword, y no hace nada
check "nothing asks Hyprland in ways it no longer understands" eval '! grep -rnE "exec_raw|hyprctl keyword|hyprctl dispatch [a-z]+( |$)" "$W/repo/config/hypr" "$W/repo/config/quickshell" "$W/repo/config/waybar" "$W/repo/bin" --include="*.lua" --include="*.conf" --include="*.sh" --include="*.py" --include="*.qml" --include="*.json*" --include=remanso --exclude=hl.meta.lua --exclude=Logout.sh --exclude-dir=LegacyConfigs > "$W/vt.log"'
check "every order in the shortcuts is known" eval 'faltan=$(grep -rhoE "dispatch\(\"[a-z]+\"" "$W/repo/config/hypr/base" "$W/repo/config/hypr/alejo" | sort -u | sed "s/.*(\"//; s/\"//" | while read -r o; do grep -qE "^  $o = function" "$W/repo/config/hypr/base/helpers/keybinds.lua" || echo "$o"; done); [[ -z "$faltan" ]] || { echo "$faltan" > "$LOG"; false; }'
# El sonido de una ventana: pactl, ps y hyprctl falsos. 10 es la ventana y 12, un proceso nieto
AV="$W/audio"; LOG="$AV/log"; mkdir -p "$AV/bin"
printf '#!/bin/bash\necho "{\\"pid\\": 10, \\"class\\": \\"Navegador\\"}"\n' > "$AV/bin/hyprctl"; printf '#!/bin/bash\nprintf "10 1\\n11 10\\n12 11\\n20 1\\n"\n' > "$AV/bin/ps"
printf '#!/bin/bash\n[[ $1 == -f ]] && cat "$HOME/suena" || echo "$*" >> "$HOME/hace"\n' > "$AV/bin/pactl"; printf '#!/bin/bash\necho "$*" >> "$HOME/avisos"\n' > "$AV/bin/notify-send"; chmod +x "$AV/bin"/*
CALLA() { rm -f "$AV/hace" "$AV/avisos"; echo "$1" > "$AV/suena"; env -i HOME="$AV" XDG_CONFIG_HOME="$W/repo/config" PATH="$AV/bin:$PATH" LANG=es_CO.UTF-8 bash "$W/repo/config/hypr/scripts/Toggle-Active-Window-Audio.sh" > "$LOG" 2>&1; }
check "muting a window finds the process that plays, and leaves the others" eval 'CALLA "[{\"index\":7,\"mute\":false,\"properties\":{\"application.process.id\":\"12\"}},{\"index\":8,\"mute\":false,\"properties\":{\"application.process.id\":\"20\"}}]" && [[ "$(cat "$AV/hace")" == "set-sink-input-mute 7 1" ]] && grep -q Silenciada "$AV/avisos"'
check "again gives the sound back, and by name when the process is hidden" eval 'CALLA "[{\"index\":9,\"mute\":true,\"properties\":{\"application.name\":\"navegador\"}}]" && [[ "$(cat "$AV/hace")" == "set-sink-input-mute 9 0" ]]'
check "a silent window only says so" eval 'CALLA "[]" && [[ ! -e "$AV/hace" ]] && grep -q "no está sonando" "$AV/avisos"'
# La recarga automática, con un Hyprland falso: un enchufe que escucha y un hyprctl que anota
RC="$W/recarga"; LOG="$RC/log"; mkdir -p "$RC/bin" "$RC/cfg/hypr/custom" "$RC/run/hypr/x"; printf '#!/bin/bash\necho "$*" >> "$HOME/hace"\n' > "$RC/bin/hyprctl"; chmod +x "$RC/bin/hyprctl"
RECARGA() { python3 - "$RC/run/hypr/x/.socket2.sock" <<'P' & local S=$!
import socket, sys, time
s = socket.socket(socket.AF_UNIX); s.bind(sys.argv[1]); s.listen(); s.settimeout(5); c = s.accept()[0]; time.sleep(3)
P
  sleep 0.5; env -i HOME="$RC" XDG_CONFIG_HOME="$RC/cfg" XDG_RUNTIME_DIR="$RC/run" HYPRLAND_INSTANCE_SIGNATURE=x PATH="$RC/bin:$PATH" bash "$W/repo/config/hypr/scripts/LuaAutoReload.sh" > "$LOG" 2>&1 & local P=$!
  sleep 1; echo a > "$RC/cfg/hypr/nota.txt"; echo a > "$RC/cfg/hypr/custom/a.lua"; echo b > "$RC/cfg/hypr/custom/b.lua"; wait "$S"; wait "$P"; }
check "saving Lua files reloads once, and the watcher ends with Hyprland" eval 'RECARGA && [[ "$(cat "$RC/hace")" == reload ]]'

echo "Base configuration"
# Carga la configuración entera con un hl falso y anota reglas, arranque y errores
BC="$W/base"; LOG="$BC/log"; mkdir -p "$BC/cfg" "$BC/run"; cp -R "$W/repo/config/hypr" "$BC/cfg/hypr"
CARGA() { env -i HOME="$BC" PATH="$PATH" XDG_CONFIG_HOME="$BC/cfg" XDG_RUNTIME_DIR="$BC/run" lua "$W/repo/tests/configuracion.lua" "$@" > "$LOG" 2>&1; }
ABRE() { CARGA ventana "$1" "$2"; shift 2; local x; for x in "$@"; do grep -qxF -- "$x" "$LOG" || return 1; done; }   # clase, título y lo que debe cumplir
check "the whole configuration loads without errors" eval 'CARGA carga && [[ ! -s "$BC/run/alejodots-errors" ]]'
check "what opens at login opens once: loading again does not repeat it" CARGA arranque
check "settings windows float in the middle; your work windows do not" eval 'ABRE pavucontrol x "float=true" "center=true" && ABRE firefox x "opacity=0.99 0.8" && ! grep -q float "$LOG"'
check "Steam games are recognized, and video and photos keep their colors" eval 'ABRE steam_app_440 x "no_blur=true" && ABRE mpv x "opacity=1.0 1.0" && ABRE org.gnome.Loupe x "opacity=1.0 1.0"'
check "the cheat sheet keeps its own size" eval 'ABRE yad "Remanso - Guía Rápida de Atajos" "float=true" && ! grep -q "^size=" "$LOG"'
check "secondary windows float, the main one does not" eval 'ABRE thunar "Renombrar" "float=true" && ABRE thunar "Docs - Thunar" "opacity=0.9 0.8" && ! grep -q float "$LOG" && ABRE jetbrains-idea win12 "no_initial_focus=true" && ABRE jetbrains-idea proyecto "opacity=0.9 0.8" && ! grep -q no_initial "$LOG"'
check "a broken screens file is reported, and the rest still loads" eval 'echo "esto no es lua (" > "$BC/cfg/hypr/monitors.lua"; CARGA carga && grep -q "monitors.lua" "$BC/run/alejodots-errors"; r=$?; cp "$W/repo/config/hypr/monitors.lua" "$BC/cfg/hypr/monitors.lua"; (( r == 0 ))'
check "SUPER + Enter opens the terminal you chose" eval 'echo "ALEJODOTS_DEFAULTS.term = \"ghostty\"" > "$BC/cfg/hypr/custom/defaults.lua"; CARGA tecla "SUPER + Return" && grep -q "LaunchTerminal.sh \"ghostty\"" "$LOG"'
check "every shortcut has its Spanish name" eval ': > "$BC/cfg/hypr/custom/keybinds.lua"; CARGA descripciones && python3 -c "import json,re,sys; t=json.load(open(sys.argv[1])); f=[l for l in open(sys.argv[2]).read().splitlines() if l and re.sub(r\"\d+$\", \"#\", l) not in t and l not in t]; print(f); sys.exit(bool(f))" "$W/repo/config/hypr/UserScripts/shortcuts.es.json" "$LOG"'

echo "Worlds by the hour"
MH="$W/horas"; MS="$W/repo/config/hypr/UserScripts/mundos-hora.py"
mkdir -p "$MH/bin" "$MH/run" "$MH/cfg/alejodots" "$MH/cfg/hypr/UserScripts" "$MH/Pictures/wallpapers"
for f in 04-lavender 07-sea 01-sunset 02-night mio; do echo x > "$MH/Pictures/wallpapers/$f.jpg"; done
printf '#!/bin/bash\necho "$HOME/Pictures"\n' > "$MH/bin/xdg-user-dir"
printf '#!/bin/bash\ncase "$*" in *clients*) cat "$HOME/clientes" 2>/dev/null || echo "[]" ;; *monitors*) echo "[{\\"activeWorkspace\\":{\\"id\\":1},\\"specialWorkspace\\":{\\"id\\":0}}]" ;; esac\n' > "$MH/bin/hyprctl"
for c in systemd-run systemctl notify-send; do printf '#!/bin/bash\necho "%s $*" >> "$HOME/llamadas"\n' "$c" > "$MH/bin/$c"; done
printf '#!/bin/bash\necho "$*" >> "$HOME/puestos"\n[[ ! -e "$HOME/falla" ]]\n' > "$MH/cfg/hypr/UserScripts/wallpaper-picker.sh"
chmod +x "$MH/bin"/* "$MH/cfg/hypr/UserScripts"/*
# HORA <YYYY-MM-DDTHH:MM> <args>: the real script, with that time on its clock
HORA() { env -i HOME="$MH" PATH="$MH/bin:$PATH" XDG_CONFIG_HOME="$MH/cfg" XDG_RUNTIME_DIR="$MH/run" LANG=C.UTF-8 python3 -B -c "
import importlib.util, sys, datetime
s = importlib.util.spec_from_file_location('mh', sys.argv[1]); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
m.ahora = lambda: datetime.datetime.fromisoformat(sys.argv[2])
def pausa(_):
    (m.Path.home() / 'clientes').unlink(missing_ok=True); m.ahora = lambda: datetime.datetime.fromisoformat('2026-12-27T19:45')
m.pausa = pausa
sys.exit(m.main(sys.argv[3:]))" "$MS" "$@" </dev/null >"$LOG" 2>&1; }
HNUEVO() { rm -rf "${MH:?}/cfg/alejodots/mundos-hora.json" "$MH/.local" "$MH/puestos" "$MH/llamadas" "$MH/clientes" "$MH/falla"; }
PUESTO() { [[ "$(tail -1 "$MH/puestos" 2>/dev/null)" == "pon $MH/Pictures/wallpapers/$1.jpg --todas" ]]; }
check "it comes turned off: nothing changes by itself" eval 'HNUEVO; HORA 2026-12-27T12:00 iniciar && HORA 2026-12-27T12:00 aplicar && test ! -e "$MH/puestos" && ! grep -q systemd-run "$MH/llamadas"'
check "turning it on sets the world of this moment on every screen" eval 'HNUEVO; HORA 2026-12-27T12:00 encender && PUESTO 07-sea'
check "each moment has its world, and after midnight it is still night" eval 'ok=1; for x in 06:00=04-lavender 10:59=04-lavender 11:00=07-sea 17:00=01-sunset 19:30=02-night 03:00=02-night; do HNUEVO; HORA "2026-12-27T${x%=*}" encender; PUESTO "${x#*=}" || ok=0; done; (( ok ))'
check "turning it on sets one clock with the four times" eval 'HNUEVO; HORA 2026-12-27T12:00 encender; l="$(grep "^systemd-run" "$MH/llamadas")"; ok=1; [[ "$(wc -l <<< "$l")" == 1 ]] || ok=0; for h in 06:00 11:00 17:00 19:30; do grep -q -- "--on-calendar=\*-\*-\* $h:00" <<< "$l" || ok=0; done; (( ok ))'
check "a wallpaper set by hand stays until the next moment, also after logging in again" eval 'HNUEVO; HORA 2026-12-27T12:00 encender; rm "$MH/puestos"; HORA 2026-12-27T16:00 iniciar; HORA 2026-12-27T16:00 aplicar; test ! -e "$MH/puestos" && HORA 2026-12-27T17:00 aplicar && PUESTO 01-sunset'
check "the night does not start over at midnight" eval 'HNUEVO; HORA 2026-12-27T20:00 encender; rm "$MH/puestos"; HORA 2026-12-28T00:30 aplicar; test ! -e "$MH/puestos"'
check "the same moment of the next day counts as new" eval 'HNUEVO; HORA 2026-12-27T12:00 encender; rm "$MH/puestos"; HORA 2026-12-28T12:00 iniciar; PUESTO 07-sea'
check "with something in full screen it waits, and then sets the moment it is by then" eval 'HNUEVO; HORA 2026-12-27T12:00 encender; rm "$MH/puestos"; echo "[{\"fullscreen\":2,\"workspace\":{\"id\":1}}]" > "$MH/clientes"; HORA 2026-12-27T17:00 aplicar; [[ "$(wc -l < "$MH/puestos")" == 1 ]] && PUESTO 02-night'
check "a maximized window or one full screen in a hidden workspace does not make it wait" eval 'HNUEVO; HORA 2026-12-27T12:00 encender; echo "[{\"fullscreen\":1,\"workspace\":{\"id\":1}},{\"fullscreen\":2,\"workspace\":{\"id\":7}}]" > "$MH/clientes"; HORA 2026-12-27T17:00 aplicar; PUESTO 01-sunset'
check "turning it off stops the clock and leaves the wallpaper" eval 'HNUEVO; HORA 2026-12-27T12:00 encender; rm "$MH/puestos" "$MH/llamadas"; HORA 2026-12-27T12:01 apagar && grep -q "^systemctl --user stop remanso-mundos.timer" "$MH/llamadas" && HORA 2026-12-27T17:00 aplicar && test ! -e "$MH/puestos"'
check "a moment takes a wallpaper of yours, by name or by path, and shows it if it is on now" eval 'HNUEVO; HORA 2026-12-27T17:30 encender; HORA 2026-12-27T17:30 tarde mio.jpg && PUESTO mio && HORA 2026-12-27T17:30 evening "$MH/Pictures/wallpapers/07-sea.jpg" && PUESTO 07-sea'
check "changing another moment does not touch the wallpaper you have now" eval 'HNUEVO; HORA 2026-12-27T17:30 encender; rm "$MH/puestos"; HORA 2026-12-27T17:30 noche mio && test ! -e "$MH/puestos"'
check "a moment can start at another time, and the clock follows" eval 'HNUEVO; HORA 2026-12-27T12:00 encender; HORA 2026-12-27T12:00 tarde 16:15 && tail -1 "$MH/llamadas" | grep -q "16:15:00" && HORA 2026-12-27T16:20 aplicar && PUESTO 01-sunset'
check "times out of order, impossible times and unknown wallpapers are refused and change nothing" eval 'HNUEVO; HORA 2026-12-27T12:00 tarde 17:10; cp "$MH/cfg/alejodots/mundos-hora.json" "$MH/antes"; ok=1; for a in "tarde 20:00" "tarde 25:00" "tarde 11:00" "noche noexiste.jpg" "siesta 15:00"; do HORA 2026-12-27T12:00 $a; (( $? == 2 )) || ok=0; done; (( ok )) && IGUAL "$MH/antes" "$MH/cfg/alejodots/mundos-hora.json"'
check "a wallpaper that was deleted is skipped, and it says so" eval 'HNUEVO; HORA 2026-12-27T12:00 noche mio; HORA 2026-12-27T12:00 encender; rm "$MH/puestos"; mv "$MH/Pictures/wallpapers/mio.jpg" "$MH/x"; HORA 2026-12-27T20:00 aplicar; HORA 2026-12-27T20:00; mv "$MH/x" "$MH/Pictures/wallpapers/mio.jpg"; test ! -e "$MH/puestos" && grep -q "mio.jpg.*missing" "$LOG"'
check "if the wallpaper could not be set, it is tried again next time" eval 'HNUEVO; touch "$MH/falla"; HORA 2026-12-27T12:00 encender; rm -f "$MH/falla" "$MH/puestos"; HORA 2026-12-27T12:30 iniciar; PUESTO 07-sea'
check "a damaged settings file falls back to the usual worlds, turned off" eval 'HNUEVO; echo "{rota" > "$MH/cfg/alejodots/mundos-hora.json"; HORA 2026-12-27T12:00 iniciar && test ! -e "$MH/puestos" && HORA 2026-12-27T12:00 --json && python3 -c "import json,sys; d=json.load(open(sys.argv[1])); sys.exit(not (d[\"encendido\"] is False and [m[\"hora\"] for m in d[\"momentos\"]]==[\"06:00\",\"11:00\",\"17:00\",\"19:30\"] and d[\"ahora\"]==\"dia\"))" "$LOG"'
check "Customize has its view: the switch, and each moment with its wallpaper and time" eval 'q="$W/repo/config/quickshell/alejo/personalizar/Personalizar.qml"; grep -q "per.mundosHora, \"--json\"" "$q" && grep -q "Según la hora" "$q" && grep -q "id: horasCol" "$q"'
check "remanso worlds reaches it, and Hyprland starts it when you log in" eval 'grep -q "\"mundos\": c_mundos, \"worlds\": c_mundos" "$W/repo/bin/remanso" && grep -q "UserScripts/mundos-hora.py.* iniciar" "$W/repo/config/hypr/base/startup.lua" && test -x "$MS"'

echo "Wallpaper colors"
TH="$W/miniaturas"; mkdir -p "$TH/fondos/sub"; LOG="$TH/log"
python3 - "$TH/fondos" <<'PY'
import sys; from PIL import Image
d = sys.argv[1]
Image.new("RGB", (320, 180), (200, 30, 40)).save(f"{d}/rojo.jpg")
Image.new("RGB", (320, 180), (40, 80, 220)).save(f"{d}/sub/azul.png")
Image.new("RGB", (320, 180), (120, 120, 120)).save(f"{d}/gris.jpg")
open(f"{d}/roto.jpg", "w").write("no es una imagen")
PY
MIN() { env -i HOME="$TH" PATH="$PATH" LANG=C.UTF-8 python3 "$W/repo/config/hypr/UserScripts/thumbnails.py" "$TH/fondos" "$@" 2>>"$LOG"; }
grupo() { MIN --json | python3 -c "import json,sys; print(next(x['grupo'] for x in json.load(sys.stdin) if x['nombre'] == sys.argv[1]))" "$1"; }
check "making thumbnails also saves each wallpaper's colors" eval 'MIN --create && MIN --json | python3 -c "import json,sys,re; l=json.load(sys.stdin); ok=[x for x in l if x[\"colores\"]]; sys.exit(not (len(ok) == 3 and all(len(x[\"colores\"]) == 5 and all(re.fullmatch(\"#[0-9a-f]{6}\", c) for c in x[\"colores\"]) for x in ok)))"'
check "a red wallpaper is in the red group" test "$(grupo rojo)" = rojo
check "a blue one in the blue group" test "$(grupo azul)" = azul
check "a gray one in the gray group" test "$(grupo gris)" = gris
check "a broken file is listed without colors and nothing crashes" eval 'MIN --json | python3 -c "import json,sys; l=json.load(sys.stdin); sys.exit(not any(x[\"nombre\"] == \"roto\" and x[\"colores\"] is None for x in l))"'
check "the colors shown are the ones the desktop gets" eval 'MIN --json | python3 -c "
import json,sys,importlib.util as u
s=u.spec_from_file_location(\"t\", sys.argv[1]); m=u.module_from_spec(s); s.loader.exec_module(m)
x=next(x for x in json.load(sys.stdin) if x[\"nombre\"] == \"azul\"); p=m.paleta(x[\"ruta\"])
sys.exit(x[\"colores\"] != [p[k] for k in (\"fondo\", \"fondo2\", \"acento\", \"acento2\", \"texto\")])" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py"'
check "the vertical versions are not listed as wallpapers of their own" eval 'mkdir -p "$TH/fondos/verticales"; cp "$TH/fondos/rojo.jpg" "$TH/fondos/verticales/rojo.jpg"; MIN --create; l="$(MIN --json)"; m="$(MIN)"; rm -r "$TH/fondos/verticales"; [[ $l != */verticales/* && $m != */verticales/* ]]'
check "a picture in a folder called verticales that belongs to no wallpaper is still listed" eval 'mkdir -p "$TH/fondos/verticales"; cp "$TH/fondos/rojo.jpg" "$TH/fondos/verticales/suelto.jpg"; l="$(MIN --json)"; rm -r "$TH/fondos/verticales"; [[ $l == */verticales/suelto.jpg* ]]'
check "the old list (thumbnail and path) still works" eval 'MIN | grep -q "thumbs-wide/.*\.jpg	$TH/fondos/rojo.jpg$"'

echo "Laptop install"
# A laptop: its charger has its own name (ACAD here, not ADP1)
LS="$W/laptop-sys"; mkdir -p "$LS/class/power_supply/ACAD" "$LS/class/power_supply/BAT0"
echo Mains > "$LS/class/power_supply/ACAD/type"; echo Battery > "$LS/class/power_supply/BAT0/type"
nhome
check "it installs on a laptop, whatever its charger is called" eval 'env -i HOME="$H" PROC="$W/proc" PATH="$W/bin:$PATH" LANG=C.UTF-8 USER=tester XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$LS" VCONSOLE="$H/.vconsole" bash "$W/repo/install.sh" --no-packages --lang en </dev/null >"$LOG" 2>&1 && [[ -f "$C/hypr/scripts/AutoPowerProfile.sh" ]]'

echo "One-line installer (curl | bash)"
# A fake git: "clone" makes a folder with an install.sh that only writes down how it was called
mkdir -p "$W/ib"; cat > "$W/ib/git" <<'S'
#!/bin/bash
echo "git $*" >> "$HOME/calls"
if [[ $1 == clone ]]; then d="${@: -1}"; mkdir -p "$d/.git"; printf '#!/bin/bash\necho "install${*:+ $*}" >> "$HOME/calls"\n' > "$d/install.sh"; exit 0; fi
if [[ $1 == -C && $3 == remote ]]; then echo "https://github.com/Alejandro11R/remanso.git"; exit 0; fi
exit 0
S
chmod +x "$W/ib/git"
IN() { local tty="$1"; shift; env -i HOME="$H" PROC="$W/proc" PATH="$W/ib:$W/bin:$PATH" LANG=C.UTF-8 REMANSO_TTY="$tty" bash -c 'bash -s -- "$@" < "$0"' "$W/repo/instalar.sh" "$@" >"$LOG" 2>&1; }
nhome; echo s > "$H/yes"
check "it downloads Remanso to ~/remanso, shows the changes and installs after a yes" eval 'IN "$H/yes" && grep -q "^git clone .*remanso.git $H/remanso$" "$H/calls" && grep -qx "install --dry-run" "$H/calls" && grep -qx "install" "$H/calls"'
nhome; echo n > "$H/no"
check "a no installs nothing" eval 'IN "$H/no" && grep -qx "install --dry-run" "$H/calls" && ! grep -qx "install" "$H/calls"'
nhome
check "without a keyboard it only shows the changes and says how to go on" eval 'IN /nonexistent/tty && grep -qx "install --dry-run" "$H/calls" && ! grep -qx "install" "$H/calls" && grep -q "install.sh" "$LOG"'
nhome
check "--yes does not ask, and its options reach install.sh" eval 'IN /nonexistent/tty --yes --lang en --no-packages && grep -qx "install --lang en --no-packages" "$H/calls"'
nhome; mkdir -p "$H/remanso"; echo mine > "$H/remanso/notes.txt"
check "a ~/remanso folder that is not Remanso is never touched" eval '! IN "$H/yes" && [[ "$(cat "$H/remanso/notes.txt")" == mine ]] && ! grep -q "^git clone" "$H/calls" 2>/dev/null && grep -q "remanso" "$LOG"'
nhome; mkdir -p "$H/remanso/.git"; printf '#!/bin/bash\necho "install${*:+ $*}" >> "$HOME/calls"\n' > "$H/remanso/install.sh"
check "an earlier download is brought up to date instead of cloned again" eval 'IN "$H/yes" && grep -q "pull --ff-only" "$H/calls" && ! grep -q "^git clone" "$H/calls"'
nhome; mkdir -p "$C/alejodots"
check "if Remanso is already installed it points to remanso update" eval 'IN "$H/yes" && ! grep -q "^git clone" "$H/calls" 2>/dev/null && grep -q "remanso update" "$LOG"'
check "a cut download runs nothing: the last line calls the main function" eval '[[ "$(grep -v "^\s*$" "$W/repo/instalar.sh" | tail -1)" == "principal \"\$@\"" ]]'

echo "Lock screen music"
LH="$W/bloqueo"; LU="$LH/cfg/hypr/UserScripts"; mkdir -p "$LH/bin" "$LU" "$LH/arte"
cp "$W/repo/config/hypr/UserScripts/lockscreen-info.sh" "$W/repo/config/hypr/UserScripts/lang.sh" "$LU/"
cp "$W/repo/assets/wallpapers/07-sea.jpg" "$LH/arte/tapa.jpg"
cat > "$LH/bin/playerctl" <<'S'
#!/bin/bash
[[ -e "$HOME/sin-musica" ]] && { echo "No players found" >&2; exit 1; }
case "$*" in
  status) cat "$HOME/estado" 2>/dev/null || echo Playing ;;
  "metadata title") echo "Olas de la tarde" ;;
  "metadata artist") echo "Remanso Trío" ;;
  "metadata mpris:artUrl") cat "$HOME/arte-url" 2>/dev/null ;;
esac
S
printf '#!/bin/bash\nwhile (( $# )); do [[ $1 == -o ]] && { cp "$HOME/arte/tapa.jpg" "$2"; exit 0; }; shift; done\nexit 1\n' > "$LH/bin/curl"
chmod +x "$LH/bin"/*
LOCK() { env -i HOME="$LH" PATH="$LH/bin:$PATH" XDG_CONFIG_HOME="$LH/cfg" LANG=C.UTF-8 SYSFS="$LH/sys" bash "$LU/lockscreen-info.sh" "$@" </dev/null 2>/dev/null; }
LLIMPIO() { rm -rf "$LH/sin-musica" "$LH/estado" "$LH/arte-url" "$LH/.cache"; }
check "lock screen: the song that plays, with title and artist" eval 'LLIMPIO; [[ $(LOCK music) == *"Olas de la tarde"*"Remanso Trío"* ]]'
check "lock screen: paused shows it is paused" eval 'LLIMPIO; echo Paused > "$LH/estado"; m="$(LOCK music)"; [[ $m == *"Olas de la tarde"* && $m != "$(LLIMPIO; LOCK music)" ]]'
check "lock screen: no music, no line" eval 'LLIMPIO; touch "$LH/sin-musica"; [[ -z $(LOCK music) ]]'
check "lock screen: a cover on disk is used as it is" eval 'LLIMPIO; echo "file://$LH/arte/tapa.jpg" > "$LH/arte-url"; [[ $(LOCK cover) == "$LH/arte/tapa.jpg" ]]'
check "lock screen: a cover from the internet is saved once" eval 'LLIMPIO; echo "https://example.com/a.jpg" > "$LH/arte-url"; c="$(LOCK cover)"; [[ $c == "$LH/.cache/alejodots/"* && -s $c ]]'
check "lock screen: no music, an empty picture (not the last cover)" eval 'LLIMPIO; touch "$LH/sin-musica"; c="$(LOCK cover)"; [[ -s $c && $c != *tapa* ]]'
# A 1x1 picture stretched by hyprlock shows a blue square: the empty one is big and fully transparent
vacia() { python3 -c "import sys; from PIL import Image; im=Image.open(sys.argv[1]).convert('RGBA'); sys.exit(not (im.width >= 44 and im.height >= 44 and im.getchannel('A').getextrema()[1] == 0))" "$1"; }
check "lock screen: the empty picture shows nothing (no square)" vacia "$W/repo/config/hypr/bloqueo-vacia.png"
check "lock screen: the empty picture made on the spot shows nothing either" eval 'LLIMPIO; touch "$LH/sin-musica"; rm -f "$LH/cfg/hypr/bloqueo-vacia.png"; vacia "$(LOCK cover)"'
check "the lock screen shows the music" eval 'grep -q "\$s music" "$W/repo/config/hypr/hyprlock.conf" && grep -q "reload_cmd = \$s cover" "$W/repo/config/hypr/hyprlock.conf" && test -s "$W/repo/config/hypr/bloqueo-vacia.png"'
# Battery: only when it is low and not charging
LB="$LH/sys/class/power_supply/BAT0"; mkdir -p "$LB"
check "lock screen: a low battery is shown" eval 'echo 15 > "$LB/capacity"; echo Discharging > "$LB/status"; [[ $(LOCK battery-low) == *"15 %"* ]]'
check "lock screen: a battery above 20 % says nothing" eval 'echo 21 > "$LB/capacity"; echo Discharging > "$LB/status"; [[ -z $(LOCK battery-low) ]]'
check "lock screen: a low battery that is charging says nothing" eval 'echo 10 > "$LB/capacity"; echo Charging > "$LB/status"; [[ -z $(LOCK battery-low) ]]'
check "lock screen: no battery, no line" eval 'mv "$LB" "$LB.x"; o="$(LOCK battery-low)"; mv "$LB.x" "$LB"; [[ -z $o ]]'
check "lock screen: the world and its phrase for the fallback" eval 'mkdir -p "$LH/cfg/alejodots"; echo es > "$LH/cfg/alejodots/language"; echo "{\"mundo\": {\"es\": {\"nombre\": \"El mar\", \"frase\": \"Sal & sol\"}, \"en\": {\"nombre\": \"The sea\", \"frase\": \"x\"}}}" > "$LH/cfg/alejodots/colors.json"; [[ $(LOCK mundo) == "El mar" && $(LOCK frase) == "Sal &amp; sol" ]]'
check "lock screen: an own wallpaper has no world for the fallback" eval 'echo "{\"mundo\": null}" > "$LH/cfg/alejodots/colors.json"; [[ -z $(LOCK mundo) && -z $(LOCK frase) ]]'

echo "Lock screen"
# Picture: the world sharp, a fog of the theme colour rising from the bottom
LKD="$W/lk"; mkdir -p "$LKD/cfg/alejodots" "$LKD/cache"
python3 - "$LKD" <<'PY'
import sys; from PIL import Image
d = sys.argv[1]
Image.new("RGB", (320, 180), (128, 128, 128)).save(f"{d}/gris.jpg")
im = Image.new("RGB", (320, 180), (0, 0, 0)); im.paste((255, 255, 255), (0, 0, 160, 180)); im.save(f"{d}/borde.png")
PY
LK() { env -i HOME="$LKD" XDG_CONFIG_HOME="$LKD/cfg" XDG_CACHE_HOME="$LKD/cache" PYTHONDONTWRITEBYTECODE=1 python3 -I -c "
import importlib.util as u, re, sys; from PIL import Image
s = u.spec_from_file_location('t', sys.argv[1]); t = u.module_from_spec(s); s.loader.exec_module(t); d = sys.argv[2]
$1" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" "$LKD" >>"$LKD/log" 2>&1; }
check "lock picture: the world stays sharp at the top" LK "
t.foto_bloqueo(d+'/borde.png', ['lock'], 'oscuro', '#000000'); im=Image.open(t.CACHE/'lock.jpg').convert('L'); w,h=im.size
sys.exit(not (im.getpixel((w//2-3, h//5)) > 200 and im.getpixel((w//2+3, h//5)) < 30))"
check "lock picture: only a little darker at the top (not 38 %)" LK "
t.foto_bloqueo(d+'/gris.jpg', ['lock'], 'oscuro', '#000000'); im=Image.open(t.CACHE/'lock.jpg').convert('L'); w,h=im.size
sys.exit(abs(im.getpixel((w//2, h//10)) - 113) > 6)"
check "lock picture: the fog at the bottom is the theme colour" LK "
t.foto_bloqueo(d+'/gris.jpg', ['lock'], 'oscuro', '#0a1418'); im=Image.open(t.CACHE/'lock.jpg').convert('RGB'); w,h=im.size
r,g,b=im.getpixel((w//2, h-2)); sys.exit(not (abs(r-(.88*10+.12*113))<8 and abs(b-(.88*24+.12*113))<8))"
check "lock picture: in light mode the fog is light" LK "
t.foto_bloqueo(d+'/gris.jpg', ['lock'], 'claro', '#f2f0ec'); im=Image.open(t.CACHE/'lock.jpg').convert('L'); w,h=im.size
sys.exit(not (im.getpixel((w//2, h-2)) > 215 and im.getpixel((w//2, h//10)) >= 128))"
check "lock screen colours carry the glass" LK "
t.bloqueo(t.paleta(d+'/gris.jpg'), d+'/gris.jpg', 'eDP-1'); c=(t.TEMA/'lockscreen.conf').read_text()
sys.exit(not (re.search(r'^\\\$vidrio = rgba\([0-9a-f]{6}8c\)$', c, re.M) and '\$bordeVidrio = rgba(' in c))"

# The hour behind the character: where the big hour goes, from a mask of the character (white = character)
PF() { env -i HOME="$LKD" XDG_CONFIG_HOME="$LKD/cfg" XDG_CACHE_HOME="$LKD/cache" XDG_DATA_HOME="$LKD/datos" PATH="${PFPATH:-$PATH}" PYTHONDONTWRITEBYTECODE=1 python3 -I -c "
import importlib.util as u, json, os, sys; from PIL import Image, ImageFont
s = u.spec_from_file_location('p', sys.argv[1]); p = u.module_from_spec(s); s.loader.exec_module(p); d = sys.argv[2]; F = sys.argv[3]
def tinta(r):   # arriba y abajo de los trazos de 12:59, en píxeles desde arriba de la pantalla
    b = ImageFont.truetype(F, r['pt'] * 4 / 3).getbbox('12:59'); return r['y'] + b[1], r['y'] + b[3], b[2] - b[0]
def figura(an, al, desde, ancho=0.3):   # un personaje en el centro, desde esa altura hasta abajo
    m = Image.new('L', (an, al), 0); m.paste(255, (int(an * (0.5 - ancho / 2)), int(al * desde), int(an * (0.5 + ancho / 2)), al)); return m
$1" "$W/repo/config/hypr/UserScripts/profundidad.py" "$LKD" "$W/repo/assets/fonts/InstrumentSerif-Regular.ttf" >>"$LKD/log" 2>&1; }
check "depth: with a character from the middle down, the big hour goes behind its head and its top half stays free" PF "
r = p.lugar_hora(figura(1366, 768, 0.45), 1366, 768, F); a, b, _ = tinta(r)
sys.exit(not (r['an'] == 1366 and r['al'] == 768 and b - a >= 0.2 * 768 and a + (b - a) / 2 <= 0.45 * 768 < b))"
check "depth: a character that fills the screen gives no effect" PF "sys.exit(p.lugar_hora(Image.new('L', (1366, 768), 255), 1366, 768, F) is not None)"
check "depth: a landscape (nobody in the mask) gives no effect" PF "sys.exit(p.lugar_hora(Image.new('L', (1366, 768), 0), 1366, 768, F) is not None)"
check "depth: a character that stays low on the screen gives no effect (the hour does not go down to the password)" PF "sys.exit(p.lugar_hora(figura(1366, 768, 0.8), 1366, 768, F) is not None)"
check "depth: a vertical screen uses its own size and the hour fits its width" PF "
r = p.lugar_hora(figura(1080, 1920, 0.45), 1080, 1920, F); a, b, w = tinta(r)
sys.exit(not (r['an'] == 1080 and r['al'] == 1920 and w <= 0.9 * 1080 and a + (b - a) / 2 <= 0.45 * 1920 < b))"
# The cutout for each screen, made from the lock picture the screen shows (with its fog and its mode)
mkdir -p "$LKD/bin"; printf '#!/bin/bash\n[[ "$*" == "monitors -j" ]] && cat "$HOME/monitores.json"\n' > "$LKD/bin/hyprctl"; chmod +x "$LKD/bin/hyprctl"
echo '[{"name":"eDP-1","width":1366,"height":768,"scale":1,"transform":0}]' > "$LKD/monitores.json"
python3 - "$LKD" <<'PY'
import sys; from PIL import Image
d = sys.argv[1]
im = Image.new("RGB", (640, 360), (200, 30, 30)); im.paste((30, 30, 200), (320, 0, 640, 360)); im.save(f"{d}/dos.png")
PY
PFPATH="$LKD/bin:$PATH"; mkdir -p "$LKD/datos/fonts/remanso"; cp "$W/repo/assets/fonts/InstrumentSerif-Regular.ttf" "$LKD/datos/fonts/remanso/"
MASC="
def con_mascara(img, desde=0.45):
    m = figura(*Image.open(img).size, desde); p.MASCARAS.mkdir(parents=True, exist_ok=True); m.save(p.mascara(img))
def wt():
    s = u.spec_from_file_location('t', os.path.dirname(sys.argv[1]) + '/wallpaper-theme.py'); t = u.module_from_spec(s); s.loader.exec_module(t); return t
"
check "depth: the cutout has the screen's size, the lock picture where the character is and nothing elsewhere" PF "$MASC
t = wt(); con_mascara(d+'/dos.png'); t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1')
r = Image.open(p.CACHE/'lock-eDP-1-recorte.png'); h = json.loads((p.CACHE/'lock-eDP-1-hora.json').read_text()); f = Image.open(p.CACHE/'lock-eDP-1.jpg').convert('RGB').resize((1366, 768))
x, y = 600, 700; c = r.getpixel((x, y)); o = f.getpixel((x, y))
sys.exit(not (r.size == (1366, 768) and r.mode == 'RGBA' and c[3] == 255 and max(abs(c[i] - o[i]) for i in range(3)) < 12 and r.getpixel((40, 40))[3] == 0 and h['an'] == 1366 and h['pt'] > 0))"
check "an upright screen's lock picture comes from the vertical version, the others from the wallpaper" PF "$MASC
os.makedirs(d+'/verticales', exist_ok=True); Image.new('RGB', (360, 640), (30, 200, 30)).save(d+'/verticales/dos.png')
open(d+'/monitores.json', 'w').write(json.dumps([{'name': 'eDP-1', 'width': 1366, 'height': 768, 'scale': 1, 'transform': 0}, {'name': 'HDMI-A-1', 'width': 1920, 'height': 1080, 'scale': 1, 'transform': 1}]))
t = wt(); t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'HDMI-A-1')
src = (p.CACHE/'lock-HDMI-A-1.src').read_text().strip(); v = Image.open(p.CACHE/'lock-HDMI-A-1.jpg'); g = Image.open(p.CACHE/'lock.jpg')
t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1'); e = (p.CACHE/'lock-eDP-1.src').read_text().strip()
open(d+'/monitores.json', 'w').write(json.dumps([{'name': 'eDP-1', 'width': 1366, 'height': 768, 'scale': 1, 'transform': 0}]))
for f in p.CACHE.glob('lock-HDMI-A-1*'): f.unlink()
import shutil; shutil.rmtree(d+'/verticales')
sys.exit(not (src == d+'/verticales/dos.png' and v.height > v.width and v.convert('RGB').getpixel((10, 10))[1] > 60 and g.width > g.height and e == d+'/dos.png'))"
VERTPY="$MASC
def monitor(an, al, tr): open(d+'/monitores.json', 'w').write(json.dumps([{'name': 'HDMI-A-1', 'width': an, 'height': al, 'scale': 1, 'transform': tr}]))
def fin(bien):
    import shutil
    open(d+'/monitores.json', 'w').write(json.dumps([{'name': 'eDP-1', 'width': 1366, 'height': 768, 'scale': 1, 'transform': 0}]))
    for f in p.CACHE.glob('lock-HDMI-A-1*'): f.unlink()
    shutil.rmtree(d+'/verticales'); sys.exit(not bien)
os.makedirs(d+'/verticales', exist_ok=True); v = d+'/verticales/dos.png'; o = d+'/dos.png'; Image.new('RGB', (360, 640), (30, 200, 30)).save(v); t = wt()
def src(): return (p.CACHE/'lock-HDMI-A-1.src').read_text().strip()
def alta(): i = Image.open(p.CACHE/'lock-HDMI-A-1.jpg'); return i.height > i.width
"
check "the lock picture and the desktop agree on which screens are upright" PF "$VERTPY
bien = True
for an, al, tr, q in [(1920, 1080, x, v if x % 2 else o) for x in range(8)] + [(1080, 1920, 0, v), (1080, 1920, 1, o)]:
    monitor(an, al, tr); bien = bien and t.para_pantalla(o, 'HDMI-A-1') == q
fin(bien)"
check "a damaged vertical version: the lock picture comes from the wallpaper, not from the one before" PF "$VERTPY
monitor(1920, 1080, 1); open(v, 'w').write('roto'); r = t.bloqueo(t.paleta(o), o, 'HDMI-A-1'); fin(r == o and src() == o and not alta())"
check "turning the screen: its lock picture is made again without touching the colours" PF "$VERTPY
monitor(1920, 1080, 0); t.bloqueo(t.paleta(o), o, 'HDMI-A-1'); a = src() == o and not alta()
antes = (p.CACHE/'lock.jpg').stat().st_mtime_ns; monitor(1920, 1080, 1); t.generar = t.correr = None
sys.argv = ['x', '--lock-photo', o, 'HDMI-A-1']; t.main(); b = src() == v and alta()
monitor(1920, 1080, 0); t.main(); fin(a and b and src() == o and not alta() and (p.CACHE/'lock.jpg').stat().st_mtime_ns == antes)"
check "the picture to cut for the depth is the one that screen shows" PF "$VERTPY
monitor(1920, 1080, 1); r = t.bloqueo(t.paleta(o), o, 'HDMI-A-1'); fin(r == v and t.bloqueo(t.paleta(o), o, '') == o)"
check "depth: the cutout follows light mode (it comes from the light lock picture)" PF "$MASC
t = wt(); t.bloqueo(t.paleta(d+'/dos.png', 'claro'), d+'/dos.png', 'eDP-1', 'claro')
c = Image.open(p.CACHE/'lock-eDP-1-recorte.png').getpixel((600, 740)); o = Image.open(p.CACHE/'lock-eDP-1.jpg').convert('RGB').resize((1366, 768)).getpixel((600, 740))
sys.exit(not (sum(c[:3]) > 300 and max(abs(c[i] - o[i]) for i in range(3)) < 12))"
check "depth: a screen the hour does not fit keeps no cutout" PF "$MASC
t = wt(); con_mascara(d+'/dos.png', 0.0); t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1')
sys.exit((p.CACHE/'lock-eDP-1-recorte.png').exists() or (p.CACHE/'lock-eDP-1-hora.json').exists())"
check "depth: without a mask for the wallpaper there is no cutout" PF "$MASC
t = wt(); con_mascara(d+'/dos.png'); t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1'); p.mascara(d+'/dos.png').unlink()
t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1'); sys.exit((p.CACHE/'lock-eDP-1-recorte.png').exists())"
check "depth: a screen with a scale other than 1 keeps no cutout" PF "$MASC
t = wt(); con_mascara(d+'/dos.png'); open(d+'/monitores.json', 'w').write(json.dumps([{'name': 'eDP-1', 'width': 2732, 'height': 1536, 'scale': 2, 'transform': 0}]))
t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1'); open(d+'/monitores.json', 'w').write(json.dumps([{'name': 'eDP-1', 'width': 1366, 'height': 768, 'scale': 1, 'transform': 0}]))
sys.exit((p.CACHE/'lock-eDP-1-recorte.png').exists())"
check "depth: switching light/dark remakes the cutout of each screen" PF "$MASC
t = wt(); con_mascara(d+'/dos.png'); t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1'); a = Image.open(p.CACHE/'lock-eDP-1-recorte.png').getpixel((600, 740))
(t.TEMA).mkdir(parents=True, exist_ok=True); (t.TEMA/'mode').write_text('oscuro'); (t.TEMA/'colors.json').write_text(json.dumps({'image': d+'/dos.png'})); t.correr = lambda *c: None; t.aplicar = lambda *a, **k: None; t.cambiar_modo()
b = Image.open(p.CACHE/'lock-eDP-1-recorte.png').getpixel((600, 740)); sys.exit(not (sum(b[:3]) > sum(a[:3]) + 150))"
# Cutting the character out, in the background: a fake rembg that writes down each call
PV="$LKD/datos/alejodots/profundidad/venv/bin"; mkdir -p "$PV"
cat > "$PV/python" <<'S'
#!/bin/bash
echo "inicio $3" >> "$HOME/recortes.log"; sleep "$(cat "$HOME/duerme" 2>/dev/null || echo 0)"
if [[ -e "$HOME/falla" ]]; then echo "fin $3" >> "$HOME/recortes.log"; exit 1; fi
cp "$HOME/masc.png" "$4"; echo "fin $3" >> "$HOME/recortes.log"
S
chmod +x "$PV/python"
python3 - "$LKD" <<'PY'
import sys; from PIL import Image
d = sys.argv[1]; m = Image.new("L", (640, 360), 0); m.paste(255, (224, 162, 416, 360)); m.save(f"{d}/masc.png")
for i, c in enumerate([(10, 120, 40), (90, 20, 90), (200, 200, 30), (40, 40, 40)]): Image.new("RGB", (640, 360), c).save(f"{d}/f{i}.png")
PY
FONDO="
import time
def esperar(cond, s=20):
    t = time.time()
    while time.time() - t < s:
        if cond(): return True
        time.sleep(0.2)
    return cond()
def llamadas(): return open(d+'/recortes.log').read().split('\n')[:-1] if os.path.exists(d+'/recortes.log') else []
def limpio(estado='on', efectos='equilibrado'):
    for f in ('recortes.log', 'falla', 'duerme'):
        if os.path.exists(d+'/'+f): os.remove(d+'/'+f)
    (p.TEMA).mkdir(parents=True, exist_ok=True); (p.TEMA/'profundidad').write_text(estado + '\n'); (p.TEMA/'effects').write_text(efectos + '\n')
    import shutil; shutil.rmtree(p.MASCARAS, ignore_errors=True)
    for f in p.CACHE.glob('lock-*.src'): f.unlink()
"
check "depth off: a new wallpaper cuts nothing" PF "$FONDO
limpio('off'); p.lanzar(d+'/f0.png'); time.sleep(1.5); sys.exit(llamadas() != [])"
check "depth on: a new wallpaper is cut once, in the background, and its screen gets the hour behind" PF "$MASC$FONDO
limpio(); t = wt(); t.bloqueo(t.paleta(d+'/f0.png'), d+'/f0.png', 'eDP-1'); (p.CACHE/'lock-eDP-1-recorte.png').unlink(missing_ok=True)
p.lanzar(d+'/f0.png'); ok = esperar(lambda: (p.CACHE/'lock-eDP-1-recorte.png').exists())
sys.exit(not (ok and llamadas() == ['inicio ' + d + '/f0.png', 'fin ' + d + '/f0.png'] and p.mascara(d+'/f0.png').exists()))"
check "depth on: a wallpaper already cut is not cut again" PF "$FONDO
limpio(); p.lanzar(d+'/f1.png'); esperar(lambda: len(llamadas()) == 2); p.lanzar(d+'/f1.png'); time.sleep(1.5); sys.exit(len(llamadas()) != 2)"
check "depth on, in Ahorro: no new cuts" PF "$FONDO
limpio('on', 'ahorro'); p.lanzar(d+'/f2.png'); time.sleep(1.5); sys.exit(llamadas() != [])"
check "depth on: never two cuts at a time, and the last wallpaper is the one that gets cut" PF "$FONDO
limpio(); open(d+'/duerme', 'w').write('1'); [p.lanzar(d+'/f%d.png' % i) for i in (0, 1, 2)]
esperar(lambda: p.mascara(d+'/f2.png').exists() and len(llamadas()) % 2 == 0, 30); l = llamadas()
pares = all(l[i].startswith('inicio ') and l[i + 1] == 'fin ' + l[i][7:] for i in range(0, len(l), 2))
sys.exit(not (pares and p.mascara(d+'/f2.png').exists() and len(l) <= 4))"
check "depth on: a wallpaper still on a screen gets cut even if a newer one took its turn in line" PF "$FONDO
limpio(); open(d+'/duerme', 'w').write('1'); p.CACHE.mkdir(parents=True, exist_ok=True)
(p.CACHE/'lock-eDP-1.src').write_text(d+'/f1.png\\n'); (p.CACHE/'lock-HDMI-A-1.src').write_text(d+'/f2.png\\n')
p.lanzar(d+'/f0.png'); esperar(lambda: len(llamadas()) == 1); p.lanzar(d+'/f1.png'); p.lanzar(d+'/f2.png')
esperar(lambda: p.mascara(d+'/f1.png').exists() and p.mascara(d+'/f2.png').exists() and len(llamadas()) % 2 == 0, 30)
sys.exit(not (p.mascara(d+'/f1.png').exists() and p.mascara(d+'/f2.png').exists()))"
check "depth: two processes making the cutouts take turns (one cannot leave the other's half-written picture)" PF "$MASC$FONDO
import fcntl, threading
limpio(); t = wt(); con_mascara(d+'/dos.png'); t.bloqueo(t.paleta(d+'/dos.png'), d+'/dos.png', 'eDP-1'); r = p.CACHE/'lock-eDP-1-recorte.png'; r.unlink(missing_ok=True)
turno = open(p.CACHE/'.componer', 'w'); fcntl.flock(turno, fcntl.LOCK_EX)
h = threading.Thread(target=p.rehacer); h.start(); time.sleep(1.5); antes = r.exists()
fcntl.flock(turno, fcntl.LOCK_UN); h.join(20); sys.exit(not (not antes and r.exists()))"
check "depth on: a screen showing another picture of the wallpaper (its vertical version) gets it cut too" PF "$FONDO
limpio(); p.lanzar(d+'/f0.png'); esperar(lambda: p.mascara(d+'/f0.png').exists() and len(llamadas()) == 2)
p.CACHE.mkdir(parents=True, exist_ok=True); (p.CACHE/'lock-HDMI-A-1.src').write_text(d+'/f3.png\\n')
(p.MASCARAS/'pendiente').unlink(missing_ok=True); p.lanzar(d+'/f0.png'); esperar(lambda: p.mascara(d+'/f3.png').exists(), 20); sys.exit(not p.mascara(d+'/f3.png').exists())"
check "depth on: a cut that failed is not tried again on every wallpaper change" PF "$FONDO
limpio(); open(d+'/falla', 'w').write('1'); p.lanzar(d+'/f3.png'); esperar(lambda: len(llamadas()) == 2); time.sleep(0.5)
p.lanzar(d+'/f3.png'); time.sleep(1.5); sys.exit(not (len(llamadas()) == 2 and not p.mascara(d+'/f3.png').exists()))"
check "wallpaper-theme asks for the cut when the wallpaper changes" eval 'grep -q "^def aplicar" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" && sed -n "/^def aplicar/,/^def /p" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" | grep -q "profundidad(bloqueo("'

# The script that locks: the password on the main screen, the world on the others
BH="$W/bloquear"; LC="$BH/.cache/alejodots"; BU="$BH/cfg/hypr/UserScripts"
mkdir -p "$BH/bin" "$BU" "$BH/cfg/alejodots" "$LC" "$BH/vacio" "$BH/solo-hyprlock"; mkdir -m 700 "$BH/run"
cp "$W/repo/config/hypr/UserScripts/bloquear.sh" "$W/repo/config/hypr/UserScripts/lockscreen-info.sh" "$W/repo/config/hypr/UserScripts/lang.sh" "$BU/" 2>/dev/null
cp "$W/repo/config/alejodots/mundos.json" "$BH/cfg/alejodots/"; echo es > "$BH/cfg/alejodots/language"; echo equilibrado > "$BH/cfg/alejodots/effects"
printf '#!/bin/bash\n[[ "$*" == "monitors -j" ]] && cat "$HOME/monitores.json"\n' > "$BH/bin/hyprctl"
printf '#!/bin/bash\necho "$*" > "$HOME/hyprlock.log"\n' > "$BH/bin/hyprlock"
cp "$BH/bin/hyprlock" "$BH/solo-hyprlock/"; ln -s "$(command -v bash)" "$BH/solo-hyprlock/bash"; chmod +x "$BH/bin"/* "$BH/solo-hyprlock/hyprlock"
BLQ() { env -i HOME="$BH" XDG_CONFIG_HOME="$BH/cfg" XDG_RUNTIME_DIR="$BH/run" PATH="$BH/bin:$PATH" LANG=C.UTF-8 bash "$BU/bloquear.sh" "$@" 2>>"$BH/log"; }
GEN() { BLQ --generar "$BH/g.conf" && cat "$BH/g.conf"; }
bloque() { awk -v m="monitor = $1" 'BEGIN{RS=""} index($0, m)' "$BH/g.conf"; }
fs() { bloque "$1" | grep -A12 "^# $2$" | grep -m1 -o "font_size = [0-9]*" | grep -o "[0-9]*$"; }
# shellcheck disable=SC2034  # se usa dentro de eval
MON2='[{"name":"eDP-1","width":1366,"height":768,"scale":1,"transform":0,"focused":false},{"name":"HDMI-A-1","width":1920,"height":1080,"scale":1,"transform":1,"focused":true}]'
echo /x/07-sea.jpg > "$LC/lock-eDP-1.src"; echo /x/02-night.jpg > "$LC/lock-HDMI-A-1.src"
check "lock: the password only on the laptop screen" eval 'echo "$MON2" > "$BH/monitores.json"; g="$(GEN)"; [[ $(grep -c "^input-field" <<<"$g") == 1 ]] && bloque eDP-1 | grep -q "^input-field" && ! bloque HDMI-A-1 | grep -qE "^input-field|TIME"'
# shellcheck disable=SC2034  # se usa dentro de eval
MIO='{"mio.jpg":{"es":{"nombre":"Mi lugar","frase":"Silencio."},"en":{"nombre":"My place","frase":"Silence."}},"07-sea.jpg":{"es":{"nombre":"Mi mar","frase":"Otro."},"en":{"nombre":"My sea","frase":"Other."}}}'
check "lock: the names of your own wallpapers (mundos.custom.json) show too, and win" eval 'echo "$MIO" > "$BH/cfg/alejodots/mundos.custom.json"; echo /x/verticales/mio.png > "$LC/lock-HDMI-A-1.src"; GEN >/dev/null; r=1; bloque HDMI-A-1 | grep "Mi lugar" >/dev/null && bloque eDP-1 | grep "Mi mar" >/dev/null && r=0; echo /x/02-night.jpg > "$LC/lock-HDMI-A-1.src"; rm "$BH/cfg/alejodots/mundos.custom.json"; (( r == 0 ))'
check "lock: a broken mundos.custom.json does not hide the worlds of Remanso" eval 'echo "{roto" > "$BH/cfg/alejodots/mundos.custom.json"; GEN >/dev/null; rm "$BH/cfg/alejodots/mundos.custom.json"; bloque HDMI-A-1 | grep "La noche" >/dev/null'
check "lock: a vertical version in another format keeps the name of its world" eval 'echo /x/verticales/02-night.png > "$LC/lock-HDMI-A-1.src"; GEN >/dev/null; echo /x/02-night.jpg > "$LC/lock-HDMI-A-1.src"; bloque HDMI-A-1 | grep -q "La noche"'
check "lock: a wallpaper of yours in another format does not take the name of a world" eval 'echo /x/02-night.png > "$LC/lock-HDMI-A-1.src"; GEN >/dev/null; echo /x/02-night.jpg > "$LC/lock-HDMI-A-1.src"; ! bloque HDMI-A-1 | grep -q "La noche"'
check "lock: each screen shows its own world" eval 'GEN >/dev/null; bloque eDP-1 | grep -q "El mar" && bloque HDMI-A-1 | grep -q "La noche" && bloque HDMI-A-1 | grep -q "El silencio también tiene movimiento."'
check "lock: in English" eval 'echo en > "$BH/cfg/alejodots/language"; g="$(GEN)"; echo es > "$BH/cfg/alejodots/language"; grep -q "The sea" <<<"$g" && grep -q "placeholder_text = Password" <<<"$g"'
check "lock: without an inside screen the password goes where the focus is" eval 'echo "[{\"name\":\"DP-1\",\"width\":1920,\"height\":1080,\"scale\":1,\"transform\":0,\"focused\":false},{\"name\":\"HDMI-A-1\",\"width\":1920,\"height\":1080,\"scale\":1,\"transform\":0,\"focused\":true}]" > "$BH/monitores.json"; GEN >/dev/null; bloque HDMI-A-1 | grep -q "^input-field" && ! bloque DP-1 | grep -q "^input-field"'
# Lid closed with a monitor plugged in: the laptop screen stays on but nobody sees it
mkdir -p "$BH/tapa/LID0"; echo "state:      closed" > "$BH/tapa/LID0/state"
GENT() { env -i HOME="$BH" XDG_CONFIG_HOME="$BH/cfg" XDG_RUNTIME_DIR="$BH/run" PATH="$BH/bin:$PATH" LANG=C.UTF-8 REMANSO_TAPA="$BH/tapa" bash "$BU/bloquear.sh" --generar "$BH/g.conf" 2>>"$BH/log"; }
check "lock: with the lid closed the password goes to the monitor, even if the laptop had the focus" eval 'echo "[{\"name\":\"eDP-1\",\"width\":1366,\"height\":768,\"scale\":1,\"transform\":0,\"focused\":true},{\"name\":\"HDMI-A-1\",\"width\":1920,\"height\":1080,\"scale\":1,\"transform\":1,\"focused\":false}]" > "$BH/monitores.json"; GENT; bloque HDMI-A-1 | grep -q "^input-field" && ! bloque eDP-1 | grep -q "^input-field"'
check "lock: with the lid closed and no other screen, the laptop keeps the password" eval 'echo "[{\"name\":\"eDP-1\",\"width\":1366,\"height\":768,\"scale\":1,\"transform\":0,\"focused\":true}]" > "$BH/monitores.json"; GENT; bloque eDP-1 | grep -q "^input-field"'
check "lock: with the lid open the laptop keeps the password" eval 'echo "state:      open" > "$BH/tapa/LID0/state"; echo "$MON2" > "$BH/monitores.json"; GENT; bloque eDP-1 | grep -q "^input-field"'
# The hour behind the character: only with a cutout made for this screen as it is now
pieza() { awk -v m="monitor = $1" -v p="# $2" 'BEGIN{RS=""} index($0, m) && index($0, p "\n") == 1' "$BH/g.conf"; }
HORAJ() { printf '{"an": %s, "al": %s, "pt": 150, "y": 80}\n' "$1" "$2" > "$LC/lock-$3-hora.json"; echo png > "$LC/lock-$3-recorte.png"; }
SINPROF() { rm -f "$LC"/lock-*-hora.json "$LC"/lock-*-recorte.png; }
check "lock with depth: the big hour (zindex 1), the character over it covering the screen (zindex 2), the rest on top (zindex 3)" eval 'echo "$MON2" > "$BH/monitores.json"; HORAJ 1366 768 eDP-1; GEN >/dev/null; SINPROF
  h="$(pieza eDP-1 hora)"; r="$(pieza eDP-1 recorte)"; z=0; for p in fecha contraseña caratula musica bateria mundo frase; do pieza eDP-1 "$p" | grep -qx "    zindex = 3" || z=1; done
  grep -qx "    font_size = 150" <<<"$h" && grep -qx "    position = 0, -80" <<<"$h" && grep -qx "    halign = center" <<<"$h" && grep -qx "    valign = top" <<<"$h" && grep -qx "    zindex = 1" <<<"$h" &&
  grep -qx "    path = $LC/lock-eDP-1-recorte.png" <<<"$r" && grep -qx "    size = 768" <<<"$r" && grep -qx "    rounding = 0" <<<"$r" && grep -qx "    border_size = 0" <<<"$r" && grep -qx "    halign = center" <<<"$r" && grep -qx "    valign = center" <<<"$r" && grep -qx "    zindex = 2" <<<"$r" && (( z == 0 ))'
check "lock with depth: the big hour and the date keep a halo of the theme colour (at the top there is no fog, readable in light mode)" eval 'echo "$MON2" > "$BH/monitores.json"; HORAJ 1366 768 eDP-1; GEN >/dev/null; SINPROF; pieza eDP-1 hora | grep -qx "    shadow_color = \$fondo" && pieza eDP-1 fecha | grep -qx "    shadow_color = \$fondo"'
check "lock with depth: a cutout made for another screen size is not used" eval 'echo "$MON2" > "$BH/monitores.json"; HORAJ 1920 1080 eDP-1; GEN >/dev/null; SINPROF; [[ -z "$(pieza eDP-1 recorte)" ]] && pieza eDP-1 hora | grep -qx "    halign = left"'
check "lock with depth: a screen with a scale other than 1 does not use it" eval 'echo "[{\"name\":\"eDP-1\",\"width\":2732,\"height\":1536,\"scale\":2,\"transform\":0,\"focused\":true}]" > "$BH/monitores.json"; HORAJ 1366 768 eDP-1; GEN >/dev/null; SINPROF; echo "$MON2" > "$BH/monitores.json"; [[ -z "$(pieza eDP-1 recorte)" ]] && pieza eDP-1 hora | grep -qx "    halign = left"'
check "lock with depth: without the cutout picture, the usual layout" eval 'echo "$MON2" > "$BH/monitores.json"; HORAJ 1366 768 eDP-1; rm -f "$LC/lock-eDP-1-recorte.png"; GEN >/dev/null; SINPROF; [[ -z "$(pieza eDP-1 recorte)" ]] && pieza eDP-1 hora | grep -qx "    halign = left"'
check "lock with depth: a broken hour file gives the usual layout and still locks" eval 'echo "$MON2" > "$BH/monitores.json"; HORAJ 1366 768 eDP-1; echo "{roto" > "$LC/lock-eDP-1-hora.json"; rm -f "$BH/hyprlock.log"; BLQ; SINPROF; cp "$BH/run/remanso-bloqueo.conf" "$BH/g.conf"; [[ -z "$(pieza eDP-1 recorte)" ]] && pieza eDP-1 hora | grep -qx "    halign = left" && grep -q -- "-c " "$BH/hyprlock.log"'
check "lock with depth: the other screens keep only their world" eval 'echo "$MON2" > "$BH/monitores.json"; HORAJ 1080 1920 HDMI-A-1; HORAJ 1366 768 eDP-1; GEN >/dev/null; SINPROF; [[ -z "$(pieza HDMI-A-1 recorte)" && -z "$(pieza HDMI-A-1 hora)" && -n "$(pieza eDP-1 recorte)" ]]'
check "lock: an own wallpaper shows no world, the laptop keeps the password" eval 'echo "$MON2" > "$BH/monitores.json"; echo /x/mio.png > "$LC/lock-eDP-1.src"; GEN >/dev/null; r=0; bloque eDP-1 | grep -q "^# mundo" && r=1; echo /x/07-sea.jpg > "$LC/lock-eDP-1.src"; (( r == 0 )) && bloque eDP-1 | grep -q "^input-field"'
check "lock: a screen without its picture keeps lock.jpg and no world" eval 'rm -f "$LC/lock-HDMI-A-1.src"; GEN >/dev/null; r=0; bloque HDMI-A-1 | grep -q "^# mundo" && r=1; echo /x/02-night.jpg > "$LC/lock-HDMI-A-1.src"; (( r == 0 )) && bloque eDP-1 | grep -q "^input-field"'
check "lock: the hour in 12 h without AM/PM, on time every second" eval 'GEN >/dev/null; h="$(bloque eDP-1 | grep -A3 "^# hora$")"; grep -q "text = cmd\[update:1000\] date +%-I:%M$" <<<"$h" && ! grep -rq "TIME12" "$BH/g.conf" "$W/repo/config/hypr/hyprlock.conf"'
check "lock: sizes follow the screen" eval 'GEN >/dev/null; (( $(fs HDMI-A-1 mundo) > $(fs eDP-1 mundo) ))'
check "lock: the song and the battery keep a halo of the theme colour (readable on any sky)" eval 'GEN >/dev/null; r=0; for p in musica bateria; do bloque eDP-1 | grep -A16 "^# $p$" | grep -q "shadow_color = \$fondo" || r=1; done; (( r == 0 )) && ! bloque eDP-1 | grep -A16 "^# bateria$" | grep -q "color = \$aviso"'
check "lock: phrases cannot break the config" eval 'cp "$BH/cfg/alejodots/mundos.json" "$BH/m.bak"; jq ".\"07-sea.jpg\".es.frase = \"Sal & <sol> #1\"" "$BH/m.bak" > "$BH/cfg/alejodots/mundos.json"; g="$(GEN)"; mv "$BH/m.bak" "$BH/cfg/alejodots/mundos.json"; grep -q "Sal &amp; &lt;sol&gt; ##1" <<<"$g"'
check "lock: with everything fine it opens the generated config" eval 'rm -f "$BH/hyprlock.log"; BLQ; [[ $(cat "$BH/hyprlock.log") == "-c $BH/run/remanso-bloqueo.conf" ]] && grep -q "^source = .*hyprlock-base.conf" "$BH/run/remanso-bloqueo.conf"'
check "lock: Ahorro opens without the fade" eval 'rm -f "$BH/hyprlock.log"; echo ahorro > "$BH/cfg/alejodots/effects"; BLQ; echo equilibrado > "$BH/cfg/alejodots/effects"; grep -q -- "--no-fade-in" "$BH/hyprlock.log"'
check "lock: always opens hyprlock, even when everything fails" eval 'rm -f "$BH/vacio/hyprlock.log"; env -i HOME="$BH/vacio" PATH="$BH/solo-hyprlock" bash "$BU/bloquear.sh" 2>/dev/null; [[ -e "$BH/vacio/hyprlock.log" ]]'
check "lock: without a runtime folder the config stays in the own cache, not in /tmp" eval 'rm -f "$BH/hyprlock.log"; env -i HOME="$BH" XDG_CONFIG_HOME="$BH/cfg" PATH="$BH/bin:$PATH" LANG=C.UTF-8 bash "$BU/bloquear.sh" 2>/dev/null; [[ $(cat "$BH/hyprlock.log") == "-c $LC/remanso-bloqueo.conf" ]]'
check "lock: the fallback in hyprlock.conf is the one the script knows" eval 'r="$(BLQ --respaldo)"; grep -q "^input-field" <<<"$r" && [[ "$(sed "1,/^source = .*hyprlock-base.conf/d" "$W/repo/config/hypr/hyprlock.conf")" == "$r" ]]'
check "hypridle locks through the script, and with plain hyprlock if the script cannot run" grep -q "^ *lock_cmd = pidof hyprlock || bash \$HOME/.config/hypr/UserScripts/bloquear.sh || hyprlock" "$W/repo/config/hypr/hypridle.conf"
check "the lock screen writes in Remanso's letters" eval '! grep -qi "JetBrains" "$W/repo/config/hypr/hyprlock.conf" "$W/repo/config/hypr/hyprlock-base.conf" && grep -q "Instrument Serif" "$W/repo/config/hypr/hyprlock-base.conf"'
nhome
check "install brings the lock script" eval 'setup && test -x "$C/hypr/UserScripts/bloquear.sh" && test -x "$C/hypr/UserScripts/profundidad.py" && test -s "$C/hypr/hyprlock-base.conf"'

echo "Desktop widgets"
EH="$W/escritorio"; EU="$EH/cfg/hypr/UserScripts"; mkdir -p "$EH/bin" "$EU" "$EH/cfg/alejodots" "$EH/run"
cp "$W/repo/config/hypr/UserScripts/escritorio-vigia.sh" "$EU/" 2>/dev/null
printf '#!/bin/bash\necho "$*" >> "$HOME/shell"\n' > "$EU/alejo-shell.sh"
cat > "$EH/bin/hyprctl" <<'S'
#!/bin/bash
case "$1" in monitors) cat "$HOME/monitors.json" ;; workspaces) cat "$HOME/workspaces.json" ;; esac
S
printf '#!/bin/bash\n[[ -e "$HOME/qs-corre" ]]\n' > "$EH/bin/pgrep"
printf '#!/bin/bash\ncat "$HOME/eventos" 2>/dev/null\n' > "$EH/bin/socat"
chmod +x "$EH/bin"/* "$EU/alejo-shell.sh"
ESPACIO() {   # ventanas en el espacio visible; $2 = special abierto
  printf '[{"name":"eDP-1","focused":true,"activeWorkspace":{"id":2,"name":"2"},"specialWorkspace":{"name":"%s"}}]\n' "${2:-}" > "$EH/monitors.json"
  printf '[{"id":2,"name":"2","windows":%s,"monitor":"eDP-1"}]\n' "$1" > "$EH/workspaces.json"; }
VIGIA() { env -i HOME="$EH" PATH="$EH/bin:$PATH" XDG_CONFIG_HOME="$EH/cfg" XDG_RUNTIME_DIR="$EH/run" HYPRLAND_INSTANCE_SIGNATURE=x LANG=C.UTF-8 ESCRITORIO_REINTENTAR=0 bash "$EU/escritorio-vigia.sh" "$@" </dev/null >"$EH/log" 2>&1; }
ELIMPIO() { rm -f "$EH/shell" "$EH/qs-corre" "$EH/run"/alejodots-escritorio "$EH/cfg/alejodots/widgets"; echo "${1:-equilibrado}" > "$EH/cfg/alejodots/effects"; }
check "empty desktop: the widgets open" eval 'ELIMPIO; ESPACIO 0; VIGIA revisar && grep -qx "escritorio abrir" "$EH/shell"'
check "a window opens: they close" eval 'touch "$EH/qs-corre"; ESPACIO 1; VIGIA revisar && grep -qx "escritorio cerrar" "$EH/shell"'
check "nothing changed: nothing is called again" eval 'ELIMPIO; ESPACIO 0; touch "$EH/qs-corre"; VIGIA revisar; VIGIA revisar; [[ $(grep -c "escritorio abrir" "$EH/shell") == 1 ]]'
check "if the interface closed, they open again" eval 'rm -f "$EH/qs-corre"; VIGIA revisar; [[ $(grep -c "escritorio abrir" "$EH/shell") == 2 ]]'
check "the drop-down terminal on top: they close" eval 'ELIMPIO; ESPACIO 0 special:scratchpad; VIGIA revisar; ! grep -q "escritorio abrir" "$EH/shell" 2>/dev/null'
check "saver level: no widgets" eval 'ELIMPIO ahorro; ESPACIO 0; VIGIA revisar; ! grep -q "escritorio abrir" "$EH/shell" 2>/dev/null'
check "turned off by the person: no widgets" eval 'ELIMPIO; echo no > "$EH/cfg/alejodots/widgets"; ESPACIO 0; VIGIA revisar; ! grep -q "escritorio abrir" "$EH/shell" 2>/dev/null'
printf '%s\n' 'activewindow>>x,y' 'openwindow>>a,2,kitty,t' 'workspace>>2' > "$EH/eventos"
check "it follows Hyprland: one check after the events, not one per event" eval 'ELIMPIO; ESPACIO 0; touch "$EH/qs-corre"; VIGIA && [[ $(grep -c "escritorio abrir" "$EH/shell") == 1 ]] && ! grep -q cerrar "$EH/shell"'
check "the desktop watcher starts with Hyprland" grep -q "UserScripts/escritorio-vigia.sh" "$W/repo/config/hypr/base/startup.lua"
check "the interface knows the widgets" eval 'grep -q "\"escritorio\"" "$W/repo/config/quickshell/alejo/shell.qml" && test -s "$W/repo/config/quickshell/alejo/escritorio/Escritorio.qml"'

echo "Panel effect samples"
check "each effects level is drawn as what it changes" eval 'q="$W/repo/config/quickshell/panel/shell.qml"; grep -q "component Muestra" "$q" && [[ $(grep -c "Muestra {" "$q") -ge 1 ]] && grep -q "\"ahorro\", raiz.t(\"Ahorro\"" "$q"'

echo "Bar"
# The bar itself
# shellcheck disable=SC2034  # se usan dentro de eval
WC="$W/repo/config/waybar/configs/Remanso.jsonc"
# shellcheck disable=SC2034
WS="$W/repo/config/waybar/style/Remanso.css"
check "two islands: the center and the right, nothing on the left" eval '[[ $(grep -c "\"modules-center\": \[\"group/isla-centro\"\]" "$WC") == 2 && $(grep -c "\"modules-right\": \[\"group/isla-der\"\]" "$WC") == 2 && $(grep -c "\"modules-left\": \[\]" "$WC") == 2 ]]'
check "the center island: workspaces, hour, date, song and timer" eval '[[ $(grep -c "\"group/isla-centro\": { \"orientation\": \"horizontal\", \"modules\": \[\"hyprland/workspaces\", \"clock\", \"custom/fecha\", \"mpris\", \"custom/reloj\"\] }" "$WC") == 2 ]]'
check "the right island ends with the power button" eval '[[ $(grep -cE "\"group/isla-der\": \{ \"orientation\": \"horizontal\", \"modules\": \[.*\"custom/notification\", \"custom/power\"\] \}" "$WC") == 2 ]]'
check "no window title and no logo in the bar" eval '! grep -qE "\"(hyprland/window|custom/arch)\"" "$WC"'
check "the islands float a little below the edge" eval '[[ $(grep -c "\"margin-top\": 6" "$WC") == 2 ]]'
# shellcheck disable=SC2034  # se usa dentro de eval
WM="$W/repo/config/waybar/configs/Remanso.modules.jsonc"
check "the hour in the serif, without AM/PM" eval 'grep -A3 "^  \"clock\": {" "$WM" | grep -q "font_family=.Instrument Serif" && ! grep -A3 "^  \"clock\": {" "$WM" | grep -qE "%p|%A"'
check "the short date comes from Remanso, in its language" eval 'grep -A3 "^  \"custom/fecha\": {" "$WM" | grep -q "lockscreen-info.sh fecha-corta"'
FC() { mkdir -p "$W/fc/hypr/UserScripts" "$W/fc/alejodots"; cp "$W/repo/config/hypr/UserScripts/lang.sh" "$W/fc/hypr/UserScripts/"; echo "$1" > "$W/fc/alejodots/language"
  env -i HOME="$W/fc" PATH="$PATH" XDG_CONFIG_HOME="$W/fc" LC_ALL=en_US.UTF-8 bash "$W/repo/config/hypr/UserScripts/lockscreen-info.sh" fecha-corta; }
check "the short date is Spanish when Remanso speaks Spanish, whatever LC_ALL says" eval '[[ "$(FC es)" =~ ^(domingo|lunes|martes|miércoles|jueves|viernes|sábado)\ [0-9]{1,2}$ ]]'
check "and English in English" eval '[[ "$(FC en)" =~ ^(Sunday|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday)\ [0-9]{1,2}$ ]]'
check "every clock format uses the one time Waybar gives it" python3 -c "
import re, sys
fs = [m for p in sys.argv[1:] for m in re.findall(r'\"format\": \"(.*?)\",', open(p).read()) if '%I' in m or '%A' in m or '%H' in m]
sys.exit(not fs or any(len(re.findall(r'\{(\d*):', f)) > 1 and set(re.findall(r'\{(\d*):', f)) != {'0'} for f in fs))" "$WC" "$WM"
check "the heat shows only when it is hot" eval 'grep -A10 "^  \"temperature\": {" "$WM" | grep -q "\"format\": \"\"," && grep -A10 "^  \"temperature\": {" "$WM" | grep -q "\"format-warning\": \".*{temperatureC}"'
check "the CPU shows only when it is busy (vertical monitor)" eval 'b="$(grep -A12 "^  \"cpu\": {" "$WM")"; grep -q "\"format\": \"\"," <<< "$b" && grep -q "\"warning\": 70" <<< "$b" && grep -q "\"critical\": 90" <<< "$b" && grep -q "\"format-warning\": \".*{usage}%\"" <<< "$b" && grep -q "\"format-critical\": \".*{usage}%\"" <<< "$b"'
check "a busy CPU wears the same capsule as the heat" eval 'grep -q "#hardware #cpu.warning { background: @aviso;" "$WS" && grep -q "#hardware #cpu.critical { background: @alerta;" "$WS"'
check "the numbers keep their width when they change" python3 -c "import re,sys; q=open(sys.argv[1]).read(); b=re.search(r'#vitales > widget > \*,\s*#hardware > widget > \* \{([^}]*)\}', q); sys.exit(not (b and 'font-feature-settings: \"tnum\"' in b[1]))" "$WS"
check "fake glass, no blur" python3 -c "import re,sys; q=open(sys.argv[1]).read(); b=re.search(r'#isla-centro,\s*#isla-der \{([^}]*)\}', q); sys.exit(not (b and 'background-color: @vidrio;' in b[1] and 'border: 1px solid alpha(@texto, 0.' in b[1] and 'box-shadow: inset 0 1px' in b[1] and 'border-radius' in b[1]) or 'blur' in q or 'backdrop' in q)" "$WS"
check "the islands use only palette colors" python3 -c "import re,sys; q=open(sys.argv[1]).read(); sys.exit(bool(re.search(r'#[0-9a-fA-F]{6}\b|rgba?\(', q)))" "$WS"
check "workspaces are dots, the active one longer and without number" eval 'grep -q "#workspaces button label { font-size: 1px; color: transparent;" "$WS" && grep -q "#workspaces button.active { background: @acento; min-width: 2" "$WS" && ! grep -q "#workspaces button.active label" "$WS"'
check "heat and battery share their own capsule" eval 'grep -q "\"group/vitales\"" "$W/repo/config/waybar/configs/Remanso.modules.jsonc" && grep -q "#vitales #temperature.warning" "$WS"'
check "the bar answers the pointer, with nothing running on its own" eval 'grep -q "transition: background-color 180ms" "$WS" && grep -q "#custom-power:hover" "$WS" && ! grep -q "animation:" "$WS"'
check "the logo opens one launcher: a second click closes it" eval 'grep -qF "\"on-click\": \"pkill -x rofi || \$HOME/.config/hypr/UserScripts/lanzador.sh\"" "$W/repo/config/waybar/configs/Remanso.modules.jsonc" && grep -qF "pkill -x rofi || exec" "$W/repo/config/quickshell/barra/shell.qml" && test -x "$W/repo/config/hypr/UserScripts/lanzador.sh"'

echo "Name"
check "the old name is gone from what people see (only the changelog tells the story)" eval '! grep -rIil "alejo dots" --exclude-dir=LegacyConfigs --exclude="CHANGELOG*.md" --exclude="test_install.sh" "$W/repo"'
check "links go to the new repository and page" eval '! grep -rIE "github\.com/Alejandro11R/alejo[dD]ots|github\.io/alejodots" --exclude-dir=LegacyConfigs --exclude="CHANGELOG*.md" --exclude="test_install.sh" "$W/repo" >/dev/null'

check "the logo files are in the repository" eval '(for f in remanso remanso-claro remanso-icono; do grep -q "<svg" "$W/repo/assets/logo/$f.svg" || exit 1; done)'
check "both READMEs open with the cover" eval '(test -s "$W/repo/assets/portada/portada.webp" && grep -q "<svg\\|remanso-icono" "$W/repo/assets/portada/portada.html" || exit 1; for r in README.md README.es.md; do grep -m1 . "$W/repo/$r" | grep -q "assets/portada/portada.webp" || exit 1; done)'

echo "Battery"
BH="$W/bat"; LOG="$BH/log"; P="$BH/sys/class/power_supply"
mkdir -p "$BH/bin" "$BH/run" "$BH/cfg/hypr/UserScripts" "$BH/cfg/alejodots" "$BH/.local/bin" "$P/AC" "$P/BAT1" "$P/hidpp_battery_0"
cp "$W/repo/config/hypr/UserScripts/lang.sh" "$BH/cfg/hypr/UserScripts/"
echo Mains > "$P/AC/type"; echo Battery > "$P/BAT1/type"; echo System > "$P/BAT1/scope"
echo Battery > "$P/hidpp_battery_0/type"; echo Device > "$P/hidpp_battery_0/scope"; echo 5 > "$P/hidpp_battery_0/capacity"   # a mouse: it does not count
cat > "$BH/bin/powerprofilesctl" <<'S'
#!/bin/bash
f="$HOME/profile"; [[ $1 == get ]] && { cat "$f" 2>/dev/null || echo balanced; exit; }; echo "$2" > "$f"; echo "profile $2" >> "$HOME/calls"
S
cat > "$BH/bin/hyprctl" <<'S'
#!/bin/bash
echo "hypr $*" >> "$HOME/calls"; echo ok
S
printf '#!/bin/bash\necho "notify $*" >> "$HOME/calls"\n' > "$BH/bin/notify-send"
cat > "$BH/.local/bin/remanso" <<'S'
#!/bin/bash
echo "remanso $*" >> "$HOME/calls"; printf '{"ambiente": "%s", "cambios": {}}' "$2" > "$XDG_RUNTIME_DIR/alejodots-ambiente.json"
S
chmod +x "$BH/bin"/* "$BH/.local/bin/remanso"
BA() { echo "$1" > "$P/AC/online"; echo "$2" > "$P/BAT1/capacity"; : > "$BH/calls"
  env -i HOME="$BH" PATH="$BH/bin:$PATH" XDG_RUNTIME_DIR="$BH/run" XDG_CONFIG_HOME="$BH/cfg" SYSFS="$BH/sys" LANG=C.UTF-8 \
    bash "$W/repo/config/hypr/scripts/AutoPowerProfile.sh" --check </dev/null >"$LOG" 2>&1; }
calls() { grep -c "$1" "$BH/calls"; }
check "plugged in at login: balanced" eval 'BA 1 80 && grep -qx "profile balanced" "$BH/calls"'
check "the battery percent changes: nothing is touched" eval 'BA 1 81 && test ! -s "$BH/calls"'
check "unplugged: eco" eval 'BA 0 60 && grep -qx "profile power-saver" "$BH/calls" && test "$(calls remanso)" = 0'
check "the battery goes down but not low yet: nothing" eval 'BA 0 21 && test ! -s "$BH/calls"'
check "low battery: light mode and a notice" eval 'BA 0 20 && grep -qx "remanso ambiente ligero" "$BH/calls" && grep -q "notify.*20 %" "$BH/calls"'
check "lower still: only once" eval 'BA 0 19 && test ! -s "$BH/calls"'
check "plugged in: light mode ends and balanced returns" eval 'BA 1 19 && grep -qx "remanso ambiente normal" "$BH/calls" && grep -qx "profile balanced" "$BH/calls"'
echo '{"ambiente": "ligero", "cambios": {}}' > "$BH/run/alejodots-ambiente.json"
check "light chosen by hand: unplugging leaves it alone" eval 'BA 0 50 && test ! -s "$BH/calls"'
check "light chosen by hand: plugging in leaves it alone" eval 'BA 1 50 && test ! -s "$BH/calls"'
rm "$BH/run/alejodots-ambiente.json"; echo off > "$BH/cfg/alejodots/battery-care"
check "battery care off: low battery only goes eco" eval 'BA 0 10 && test "$(calls remanso)" = 0 && grep -qx "profile power-saver" "$BH/calls"'
rm "$BH/cfg/alejodots/battery-care"; echo '{"nivel": 1, "quitados": ["blur", "shadow"]}' > "$BH/run/alejodots-heat.json"
check "blur turned off for heat stays off when plugging in" eval 'BA 1 10 && grep -q "blur = { enabled = false }" "$BH/calls"'
rm "$BH/run/alejodots-heat.json"; echo ahorro > "$BH/cfg/alejodots/effects"
check "saver level: plugging in leaves blur off" eval 'BA 0 50; BA 1 50 && grep -q "blur = { enabled = false }" "$BH/calls"'
echo completo > "$BH/cfg/alejodots/effects"
check "full level: windows in the background keep 30 fps" eval 'BA 0 50; BA 1 50 && grep -q "render_unfocused_fps = 30" "$BH/calls"'
printf '#!/bin/bash\nexit 0\n' > "$BH/bin/systemctl"; chmod +x "$BH/bin/systemctl"
HW() { : > "$BH/calls"; env -i HOME="$BH" PATH="$BH/bin:$PATH" XDG_RUNTIME_DIR="$BH/run" XDG_CONFIG_HOME="$BH/cfg" LANG=C.UTF-8 bash "$W/repo/config/hypr/UserScripts/heavy-work-mode.sh" </dev/null >"$LOG" 2>&1; }
echo ahorro > "$BH/cfg/alejodots/effects"
check "saver level: leaving heavy work mode keeps effects off" eval 'HW; HW && grep -q "animations = { enabled = false }.*blur = { enabled = false }" "$BH/calls"'
echo equilibrado > "$BH/cfg/alejodots/effects"
check "balanced level: leaving heavy work mode brings them back" eval 'HW; HW && grep -q "animations = { enabled = true }.*blur = { enabled = true }" "$BH/calls"'
cp "$BH/bin/hyprctl" "$BH/hyprctl.antes"
printf '#!/bin/bash\n[[ $1 == getoption ]] && { echo "{\\"bool\\": $(cat "$HOME/gelatina")}"; exit; }\necho "$*" >> "$HOME/calls"; echo ok\n' > "$BH/bin/hyprctl"
check "heavy work mode takes the wobble away and gives it back" eval 'echo true > "$BH/gelatina"; HW && grep -q "wobble = { enabled = false }" "$BH/calls" && HW && grep -q "wobble = { enabled = true }" "$BH/calls"'
check "if you had no wobble, heavy work mode does not turn it on" eval 'echo false > "$BH/gelatina"; HW; HW && ! grep -q "wobble" "$BH/calls"'
mv "$BH/hyprctl.antes" "$BH/bin/hyprctl"

echo "Light mode"
LM="$W/lm"; mkdir -p "$LM/alejodots"
TM() { XDG_CONFIG_HOME="$LM" python3 -I -c "
import importlib.util as u, sys, json, hashlib
s = u.spec_from_file_location('t', sys.argv[1]); t = u.module_from_spec(s); s.loader.exec_module(t)
def lum(x):
    v = [int(x[i:i+2], 16) / 255 for i in (1, 3, 5)]
    v = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in v]
    return .2126 * v[0] + .7152 * v[1] + .0722 * v[2]
def con(a, b):
    a, b = sorted((lum(a), lum(b))); return (b + .05) / (a + .05)
PARES = ((20, .05), (145, .11), (285, .09), (60, .015))
$1" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py"; }
check "dark colors are exactly the ones from before" TM "
h = hashlib.sha256(''.join(json.dumps((p := t.paleta_hc(a, c)), sort_keys=True) + t.terminal(p) for a, c in PARES).encode()).hexdigest()
sys.exit(h != '4cc7c1d52b2339705b581e53597430e303580a0d716b196eb9913c423f396cc1')"   # changed on 2026-12-26 on purpose: deeper nocturnal obsidian dark tones
check "light text reads on the light background" TM "
ok = True
for a, c in PARES:
    p = t.paleta_hc(a, c, 'claro')
    ok &= lum(p['fondo']) > lum(p['texto'])
    ok &= all(con(p[k], p[f]) >= 4.5 for k in ('texto', 'texto2') for f in ('fondo', 'fondo2', 'fondo3'))
    ok &= con(p['sobre_acento'], p['acento']) >= 4.5
    ok &= all(con(p[k], p['fondo']) >= 3 for k in ('acento', 'tenue', 'alerta', 'aviso', 'bien'))
sys.exit(not ok)"
check "the light terminal reads too" TM "
ok = True
for a, c in PARES:
    k = dict(l.split(' ', 1) for l in t.terminal(t.paleta_hc(a, c, 'claro'), 'claro').splitlines())
    ok &= all(con(k[x], k['background']) >= 3 for x in ('foreground', 'color1', 'color2', 'color3', 'color4', 'color5', 'color6', 'color0'))
    ok &= lum(k['background']) > lum(k['foreground'])
sys.exit(not ok)"
check "the saved mode is read, and an unknown one counts as dark" eval 'echo claro > "$LM/alejodots/mode"; TM "sys.exit(t.modo() != \"claro\")" && echo xyz > "$LM/alejodots/mode" && TM "sys.exit(t.modo() != \"oscuro\")" && rm "$LM/alejodots/mode" && TM "sys.exit(t.modo() != \"oscuro\")"'

echo "Light mode switch"
nhome; for b in Dark Light; do
  mkdir -p "$H/.themes/Flat-Remix-GTK-Blue-$b/gtk-3.0/assets" "$H/.icons/Flat-Remix-Blue-$b/places/scalable"
  echo "a { color: #2777ff; } /* base $b */" > "$H/.themes/Flat-Remix-GTK-Blue-$b/gtk-3.0/gtk.css"
  echo "<svg fill=\"#367bf0\"/><!-- base $b -->" > "$H/.icons/Flat-Remix-Blue-$b/places/scalable/folder.svg"
done
SB="$W/lmbin"; mkdir -p "$SB"; for x in pkill swaync-client notify-send; do printf '#!/bin/bash\necho "%s $*" >> "$HOME/calls"\n' "$x" > "$SB/$x"; chmod +x "$SB/$x"; done
MODO() { env -i HOME="$H" PROC="$W/proc" PATH="$SB:$W/bin:$PATH" LANG=C.UTF-8 XDG_RUNTIME_DIR="$W/run" python3 "$C/hypr/UserScripts/wallpaper-theme.py" "$@" </dev/null >"$LOG" 2>&1; }
claro() { [[ "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["fondo"][1])' "$C/alejodots/colors.json")" == [d-f] ]]; }
GN="$H/.local/share/themes/alejo-dots/gtk-3.0/gtk.css"
# shellcheck disable=SC2034  # used inside eval
IN="$H/.local/share/icons/alejo-dots"
if setup; then
  check "the shortcut switches to light" eval 'MODO --toggle && grep -qx claro "$C/alejodots/mode" && claro && grep -q prefer-light "$H/gsettings.color-scheme"'
  check "the light terminal colors are written" eval 'grep -qx "background $(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))[\"fondo\"])" "$C/alejodots/colors.json")" "$C/alejodots/kitty.conf"'
  check "light windows come from the light window theme" grep -q 'base Light' "$GN"
  check "light folders come from the light icons" eval 'grep -q "Inherits=Flat-Remix-Blue-Light" "$IN/index.theme" && grep -q "base Light" "$IN/places/scalable/folder.svg"'
  check "a new wallpaper keeps light mode" eval 'MODO "$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))[\"image\"])" "$C/alejodots/colors.json")" --no-apply && claro'
  brillo() { python3 -c 'import sys; from PIL import Image, ImageStat; print(int(ImageStat.Stat(Image.open(sys.argv[1]).convert("L")).mean[0]))' "$H/.cache/alejodots/$1.jpg"; }
  check "the light lock screen is light, so its dark text reads" eval 'MODO "$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))[\"image\"])" "$C/alejodots/colors.json")" --monitor=PRUEBA --no-apply && (( $(brillo lock-PRUEBA) > 150 ))'
  check "an update keeps light mode" eval 'sleep 1; run install.sh --no-packages --lang en && grep -q prefer-light "$H/gsettings.color-scheme" && claro && grep -q "base Light" "$GN"'
  check "the shortcut switches back to dark" eval 'MODO --toggle && grep -qx oscuro "$C/alejodots/mode" && ! claro && grep -q prefer-dark "$H/gsettings.color-scheme" && grep -q "base Dark" "$GN" && grep -q "Inherits=Flat-Remix-Blue-Dark" "$IN/index.theme"'
  check "every screen's lock picture follows the switch" eval '(( $(brillo lock-PRUEBA) < 100 ))'
  printf '#!/bin/bash\n[[ $1 == query ]] && echo ": OTRA: 1920x1080, scale: 1, currently displaying: image: %s"\n' "$(python3 -c "import json,sys; print(json.load(open(sys.argv[1]))[\"image\"])" "$C/alejodots/colors.json")" > "$SB/awww"; chmod +x "$SB/awww"
  cp "$H/.cache/alejodots/lock-PRUEBA.jpg" "$H/.cache/alejodots/lock-OTRA.jpg"
  check "a screen whose wallpaper was set before this version also switches" eval 'MODO --toggle && (( $(brillo lock-OTRA) > 150 )) && MODO --toggle && (( $(brillo lock-OTRA) < 100 ))'
  rm "$SB/awww"
  echo "'Adwaita'" > "$H/gsettings.gtk-theme"
  check "a window theme the user chose survives the switch" eval 'MODO --toggle && grep -q Adwaita "$H/gsettings.gtk-theme" && MODO --toggle'
  check "switching with no wallpaper yet only saves the mode" eval 'python3 -c "import json,sys; p=json.load(open(sys.argv[1])); p.pop(\"image\"); json.dump(p, open(sys.argv[1], \"w\"))" "$C/alejodots/colors.json"; antes="$(cat "$C/alejodots/colors.json")"; MODO --toggle && grep -qx claro "$C/alejodots/mode" && [[ "$(cat "$C/alejodots/colors.json")" == "$antes" ]] && grep -q notify-send "$H/calls"'
fi

echo "Light mode shortcut"
KB="$W/repo/config/hypr/alejo/keybinds.lua"
check "SUPER + SHIFT + T switches light and dark mode" grep -Eq '^bind\("SUPER SHIFT", "T", exec_cmd\("\$HOME/\.config/hypr/UserScripts/wallpaper-theme\.py --toggle"\), \{ description = "[^"]+" \}\)' "$KB"
check "the light mode shortcut has a Spanish name" eval 'd="$(grep -o "\"T\", exec_cmd(\"[^)]*--toggle\"), { description = \"[^\"]*\"" "$KB" | sed "s/.*description = \"\(.*\)\"/\1/")"; [[ -n "$d" ]] && python3 -c "import json,sys; sys.exit(sys.argv[2] not in json.load(open(sys.argv[1])))" "$W/repo/config/hypr/UserScripts/shortcuts.es.json" "$d"'
TL2="$W/tl2"; LOG="$W/tl2.log"; mkdir -p "$TL2/.config/alejodots" "$TL2/fondos"; python3 -c "from PIL import Image; Image.new('RGB', (64, 36), (40, 90, 200)).save('$TL2/fondos/azul.jpg')"
TN() { env -i HOME="$TL2" PATH="$PATH" LANG=C.UTF-8 python3 "$W/repo/config/hypr/UserScripts/thumbnails.py" "$TL2/fondos" "$@" 2>>"$LOG"; }
check "wallpaper previews show the colors of the current mode" eval 'echo claro > "$TL2/.config/alejodots/mode"; TN --create >/dev/null; TN --json | python3 -c "
import json,sys,importlib.util as u
s=u.spec_from_file_location(\"t\", sys.argv[1]); m=u.module_from_spec(s); s.loader.exec_module(m)
x=json.load(sys.stdin)[0]; p=m.paleta(x[\"ruta\"], \"claro\")
sys.exit(x[\"colores\"] != [p[k] for k in (\"fondo\", \"fondo2\", \"acento\", \"acento2\", \"texto\")])" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py"'

echo "Light mode apps"
NC="$W/repo/config/swaync/style.css"
check "notifications have no fixed white text, which would vanish in light mode" not grep -Eq 'color: *#fff(fff)?\b' "$NC"
check "the do-not-disturb label takes the palette text color, not the window theme's" python3 -c "import re,sys; b=re.search(r'\.widget-dnd > label \{([^}]*)\}', open(sys.argv[1]).read()); sys.exit(not b or 'color: @texto;' not in b[1])" "$NC"

echo "Calendar notes"
NH="$W/notas"; mkdir -p "$NH/cfg/alejodots"; NF="$NH/cfg/alejodots/notes.json"; LOG="$NH/log"
NOTA() { env -i HOME="$NH" XDG_CONFIG_HOME="$NH/cfg" PATH="$PATH" LANG=C.UTF-8 python3 "$W/repo/bin/remanso" nota "$@" 2>>"$LOG"; }
nota_es() { python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(d.get(sys.argv[2]) != (sys.argv[3] if len(sys.argv) > 3 else None))' "$NF" "$@"; }
check "a note is saved for its day" eval 'NOTA 2026-12-24 Cumple de mamá && nota_es 2026-12-24 "Cumple de mamá"'
check "a second day keeps the first" eval 'NOTA 2026-12-31 Fin de año && nota_es 2026-12-24 "Cumple de mamá" && nota_es 2026-12-31 "Fin de año"'
check "quotes, accents and emoji survive" eval 'NOTA 2026-12-25 "Cena \"en casa\" 🎄 ñandú" && [[ "$(NOTA 2026-12-25)" == "Cena \"en casa\" 🎄 ñandú" ]]'
check "long notes are cut to 80 characters" eval 'NOTA 2026-12-26 "$(printf "a%.0s" {1..100})" && nota_es 2026-12-26 "$(printf "a%.0s" {1..80})"'
check "empty text deletes the note" eval 'NOTA 2026-12-24 "" && nota_es 2026-12-24 && nota_es 2026-12-31 "Fin de año"'
check "a date that does not exist is refused" eval 'antes="$(cat "$NF")"; NOTA 2026-02-30 hola; r1=$?; NOTA mañana hola; r2=$?; (( r1 == 2 && r2 == 2 )) && [[ "$(cat "$NF")" == "$antes" ]]'
check "a broken notes file is kept aside, not lost" eval 'printf "{roto" > "$NF"; NOTA 2026-12-24 Otra vez && [[ "$(cat "$NF.roto")" == "{roto" ]] && nota_es 2026-12-24 "Otra vez"'

PQ="$W/repo/config/quickshell/panel/shell.qml"
check "the calendar reads the notes file and follows its changes" python3 -c "import re,sys; q=open(sys.argv[1]).read(); sys.exit(not re.search(r'FileView \{[^}]*alejodots/notes\.json[^}]*watchChanges: true', q, re.S))" "$PQ"
check "a note is saved through remanso nota" python3 -c "import re,sys; q=open(sys.argv[1]).read(); sys.exit(not re.search(r'command: \[[^\]]*\.local/bin/remanso\"?, \"nota\"', q))" "$PQ"
check "days with a note get a dot" python3 -c "import re,sys; q=open(sys.argv[1]).read(); c=q[q.index('component Calendario'):]; sys.exit(not re.search(r'visible: [^\n]*raiz\.notas\[', c))" "$PQ"
check "the note line is a text field limited to 80 characters" python3 -c "import re,sys; q=open(sys.argv[1]).read(); c=q[q.index('component Calendario'):]; sys.exit(not re.search(r'(TextInput|TextField) \{[^}]*maximumLength: 80', c, re.S))" "$PQ"


echo "Clock panel"
PQ="$W/repo/config/quickshell/panel/shell.qml"; TQ="$W/repo/config/quickshell/alejo/comunes/Tema.qml"
PQY() { python3 -c "import re,sys; q=open(sys.argv[1]).read(); t=open(sys.argv[2]).read(); $1" "$PQ" "$TQ"; }
check "the panel writes in Inter, its titles in the serif, nothing in Cantarell" PQY "sys.exit(not ('Cantarell' not in q and re.search(r'component Txt: Text \{[^\n]*font\.family: raiz\.letra', q) and 'serif: \"Instrument Serif\"' in q and 'letra: \"Inter\"' in q))"
check "the panel card is the dense glass, the same as the theme's" PQY "v=lambda s: re.search(r'vidrioDenso: ([^\n]+)', s); sys.exit(not (v(q) and v(t) and v(q).group(1) == v(t).group(1) and '\"#eb\"' in v(t).group(1) and '\"#f0\"' in v(t).group(1) and re.search(r'id: tarjeta[^}]*color: raiz\.vidrioDenso', q, re.S)))"
check "the panel glass border is the theme's" PQY "b=lambda s: re.search(r'bordeVidrio: ([^\n]+)', s); sys.exit(not (b(q) and b(t) and b(q).group(1) == b(t).group(1)))"
check "an old palette keeps the panel's warning colors" PQY "sys.exit(not (re.search(r'Object\.assign\(\{\}, raiz\.c, JSON\.parse', q) and re.search(r'alerta: \"#f38ba8\"', t) and re.search(r'aviso: \"#f9c77e\"', t)))"
check "Esc and a click outside, on any screen, still close the panel" PQY "sys.exit(not (re.search(r'sequence: \"Escape\"[^\n]*raiz\.cerrar', q) and len(re.findall(r'onPressed: raiz\.cerrar\(\"clic\"\)', q)) >= 2))"

check "the panel has no big clock and no rings" PQY "sys.exit(not ('component Anillo' not in q and 'Anillo {' not in q and '\" am\"' not in q and 'pixelSize: 50' not in q))"
check "the header shows the date in the serif and the weather without the city" PQY "sys.exit(not ('clima?.ciudad' not in q and re.search(r'id: encabezado[\s\S]{0,600}font\.family: raiz\.serif', q) and re.search(r'id: encabezado[\s\S]{0,900}clima\?\.estado', q)))"
check "the panel reads the world of the wallpaper" PQY "sys.exit(not re.search(r'readonly property var mundo: \(c\.mundo && c\.mundo\[es \? \"es\" : \"en\"\]\) \|\| null', q))"
check "without music the panel shows the world and its phrase" PQY "c=q[q.index('component Lugar'):]; sys.exit(not (re.search(r'raiz\.mundo\?\.nombre', c) and re.search(r'raiz\.mundo\?\.frase', c) and re.search(r'Lugar \{[^\n}]*visible: !raiz\.player', q)))"
check "without music or world it says nothing is playing" PQY "c=q[q.index('component Lugar'):]; sys.exit(not re.search(r'raiz\.t\(\"No suena nada\", \"Nothing playing\"\)', c))"
check "the note field invites to write when the day has none" PQY "c=q[q.index('component Calendario'):]; sys.exit(not re.search(r'raiz\.t\(\"Escribe una nota para \"', c))"
check "the four modes are still one click away" PQY "c=q[q.index('component Ambiente'):]; sys.exit(not all(re.search(r'\[\"%s\",' % m, c) for m in ('normal', 'estudio', 'noche', 'ligero')))"
check "heat turns yellow at 80 and red at 90" PQY "sys.exit(not re.search(r'raiz\.temp >= 90 \? raiz\.c\.alerta : raiz\.temp >= 80 \? raiz\.c\.aviso', q))"
check "battery turns red under 20 percent" PQY "sys.exit(not re.search(r'raiz\.bateria < \.2 \? raiz\.c\.alerta', q))"
check "processor and memory turn yellow at 85 percent" PQY "sys.exit(not (re.search(r'raiz\.cpu >= \.85 \? raiz\.c\.aviso', q) and re.search(r'raiz\.ram >= \.85 \? raiz\.c\.aviso', q)))"
check "opening the panel, the battery does not show until it is read" PQY "sys.exit(not re.search(r'property real bateria: -1\b', q))"
check "no battery or no heat sensor: that part does not show" PQY "c=q[q.index('component Estado'):]; sys.exit(not (re.search(r'visible: raiz\.bateria >= 0', c) and re.search(r'visible: raiz\.temp > 0', c)))"
check "the quick buttons say their name" PQY "c=q[q.index('component Botoncito'):]; sys.exit(not (re.search(r'ToolTip', c) and all(re.search(r'nombre: raiz\.t\(\"%s\"' % n, q) for n in ('Luz cálida', 'No molestar', 'Cuidar calor', 'Efectos'))))"
check "the effects row starts closed and opens with the gear" PQY "sys.exit(not (re.search(r'property bool verEfectos: false', q) and re.search(r'raiz\.verEfectos = !raiz\.verEfectos', q) and re.search(r'visible: raiz\.verEfectos', q) and 'Muestra {' in q))"
check "memory in Spanish uses a decimal comma" PQY "sys.exit(not re.search(r'ramTxt = [^\n]*raiz\.es \? [^\n]*replace\(\"\.\", \",\"\)', q))"
check "the music-only card is 440 wide on the same glass, title in the serif" PQY "sys.exit(not (re.search(r'width: raiz\.soloMusica \? 440 : 700', q) and re.search(r'component Musica[\s\S]*?font\.family: raiz\.serif', q)))"
check "the music-only card shows the elapsed and total time" PQY "c=q[q.index('component Musica'):]; sys.exit(not (re.search(r'function mmss\(', q) and re.search(r'raiz\.mmss\(mu\.p\.position\)', c) and re.search(r'raiz\.mmss\(mu\.p\.length\)', c) and re.search(r'visible: raiz\.soloMusica && mu\.conTiempo', c)))"
check "the calendar weekday letters follow the language" PQY "c=q[q.index('component Calendario'):]; sys.exit(not re.search(r'model: raiz\.es \? \[\"L\",\"M\",\"M\",\"J\",\"V\",\"S\",\"D\"\] : \[\"M\",\"T\",\"W\",\"T\",\"F\",\"S\",\"S\"\]', c))"
check "the music-only title keeps to one line, so the controls stay inside the card" PQY "sys.exit(not re.search(r'maximumLineCount: raiz\.soloMusica \? 1 : 2', q))"
check "a note saved with Enter survives closing the panel at once" PQY "sys.exit(not (re.search(r'guardaNota\.startDetached\(\)', q) and 'guardaNota.running = true' not in q))"

echo "Pools overview"
OQ="$W/repo/config/quickshell/pozas"; OT="$W/repo/config/hypr/scripts/OverviewToggle.sh"
# pozas.js empieza con ".pragma library" (QML); para node se quita esa línea
POZ() { node -e "$(sed 1d "$OQ/pozas.js"); const sale=x=>process.exit(x?0:1), ids=p=>JSON.stringify(p.map(x=>x.id)); $1"; }
OQY() { python3 -c "import re,sys; q=open(sys.argv[1]).read(); $2" "$OQ/$1"; }
M2='[{"name":"eDP-1","width":1366,"height":768,"scale":1,"transform":0,"focused":true,"activeWorkspace":{"id":1}},{"name":"HDMI-A-1","width":1920,"height":1080,"scale":1,"transform":1,"focused":false,"activeWorkspace":{"id":3}}]'
E2='[{"id":1,"monitor":"eDP-1","windows":1},{"id":3,"monitor":"HDMI-A-1","windows":3},{"id":-98,"monitor":"eDP-1","windows":2}]'
check "node can run the pools logic" eval 'command -v node >/dev/null'
check "there is a pool for each desktop in use, and a new one" POZ "const p=pozas($E2,$M2); sale(ids(p)==='[1,3,2]' && p[2].nueva && !p[0].nueva)"
check "the empty desktop shown on the other screen is not offered as new" POZ "const m=$M2; m[1].activeWorkspace.id=2; const e=[{id:1,monitor:'eDP-1',windows:1},{id:2,monitor:'HDMI-A-1',windows:0}]; sale(ids(pozas(e,m))==='[1,2,3]' && libre(e,m)===3)"
check "special desktops (scratchpads) get no pool" POZ "sale(!pozas($E2,$M2).some(x=>x.id<0))"
check "a pool that empties keeps its place while the view is open" POZ "const fijas=pozas($E2,$M2), e=$E2.filter(x=>x.id!==3), m=$M2; m[1].activeWorkspace.id=4; sale(ids(pozas(e,m,fijas))==='[1,3,4,2]')"
check "a vertical screen has a tall shape" POZ "const m=$M2, l=lienzo(m[1]); sale(l.w===1080 && l.h===1920 && lienzo(m[0]).w===1366)"
check "windows scrolled off the screen still fit in the pool" POZ "const c=encuadre([{at:[-500,0],size:[400,700]},{at:[1300,0],size:[800,768]}], {x:0,y:0,width:1366,height:768,scale:1,transform:0}); sale(c.x===-500 && c.w===2600 && c.h===768)"
check "yours is the biggest, in the middle, and no pool overlaps another or leaves the screen" POZ "
let bien=true;
for (const [W,H,a] of [[1366,768,16/9],[1920,1080,16/9],[1080,1920,9/16],[3440,1440,21/9]])
  for (let n=1;n<=10;n++) { const l=colocar(Array(n).fill(a), Math.min(1,n-1), W, H), c=l[Math.min(1,n-1)];
    l.forEach((p,i)=>{ if (p.x-p.w/2<0||p.y-p.h/2<0||p.x+p.w/2>W||p.y+p.h/2>H||(p!==c&&p.w>=c.w)) bien=false;
      l.forEach((q,j)=>{ if (j>i && Math.abs(p.x-q.x)<(p.w+q.w)/2 && Math.abs(p.y-q.y)<(p.h+q.h)/2) bien=false; }); }); }
sale(bien)"
check "the arrows reach every pool" POZ "
let bien=true;
for (const [W,H] of [[1366,768],[1080,1920]]) for (let n=2;n<=10;n++) { const l=colocar(Array(n).fill(W/H),0,W,H), v=new Set([0]), c=[0];
  while (c.length) { const i=c.pop(); for (const [x,y] of [[1,0],[-1,0],[0,1],[0,-1]]) { const j=vecina(l,i,x,y); if (!v.has(j)) { v.add(j); c.push(j); } } }
  if (v.size!==n) bien=false; }
sale(bien)"
check "labels speak both languages" POZ "sale(etiqueta({aqui:true,ventanas:3},true)==='aquí estás · 3 ventanas' && etiqueta({ventanas:1},false)==='1 window' && etiqueta({ventanas:1,programa:'Spotify'},true)==='Spotify' && etiqueta({ventanas:0,otraPantalla:true,monitor:'eDP-1'},true)==='en calma · laptop' && etiqueta({nueva:true},false)==='new pool' && etiqueta({nueva:true,cae:true},true)==='aquí cae')"
check "a web app shows its title, not its internal name" POZ "const n='brave-127.0.0.1__-Default'; sale(nombre(n,'Nexo','')==='Nexo' && nombre(n,'','')==='127.0.0.1' && nombre('chrome-abc-Profile_1','Notas','Agenda')==='Agenda')"
check "other programs keep their name" POZ "sale(nombre('brave-origin-nightly','YouTube','')==='brave-origin-nightly' && nombre('kitty','zsh','kitty')==='kitty' && nombre('','zsh','')==='' && nombre('org.gnome.Nautilus','x','')==='Nautilus')"
check "your windows use most of your pool, and no corner touches the shore" POZ "
const c=colocar([16/9,16/9,16/9],0,1366,768)[0]; let bien=c.w*DENTRO.w>=0.40*1366;
for (const [w,h] of [[c.w,c.h],[280,172],[90,210]]) for (let s=1;s<=20;s++) {
  const p=orilla(w,h,s,0).slice(1,-1).split('L').map(q=>q.split(' ').map(Number)), X=w*DENTRO.w/2, Y=h*DENTRO.h/2;
  for (const [x,y] of p) if (Math.abs(x-w/2)<=X && Math.abs(y-h/2)<=Y) bien=false; }
sale(bien)"
check "the wheel goes through every pool and around" POZ "sale(rueda(0,3,-120)===1 && rueda(2,3,-120)===0 && rueda(0,3,120)===2 && rueda(1,3,0)===1 && rueda(0,0,120)===0)"
check "the tests machine installs node" grep -q 'pacman -Syu --noconfirm --needed .*nodejs' "$W/repo/.github/workflows/tests.yml"
OB="$W/ovbin"; mkdir -p "$OB"; OL="$W/ov.log"
printf '#!/bin/sh\necho "[{\\"name\\":\\"HDMI-A-1\\",\\"focused\\":true}]"\n' > "$OB/hyprctl"
printf '#!/bin/sh\necho "qs $* MON=$POZAS_MON" >> "%s"\n' "$OL" > "$OB/qs"
printf '#!/bin/sh\n[ "$1" = -f ] && shift; exec "$@"\n' > "$OB/setsid"
printf '#!/bin/sh\n[ -n "$OVPID" ] && echo "$OVCMD" | grep -qE "$2" && kill "$OVPID"\n' > "$OB/pkill"   # cierra OVPID si OVCMD, su orden, es la que se busca
chmod +x "$OB"/*
OVT() { env -i HOME="$W" PATH="$OB:/usr/bin:/bin" OVPID="${1:-}" OVCMD="${2:-}" bash "$OT" >/dev/null 2>&1; }
check "SUPER+A opens the pools on the focused screen" eval ': > "$OL"; OVT && grep -q "^qs -p .*/quickshell/pozas MON=HDMI-A-1$" "$OL"'
check "SUPER+A again closes it, and does not open a second one" eval ': > "$OL"; sleep 30 & sp=$!; OVT "$sp" "qs -p $W/.config/quickshell/pozas"; sleep 0.3; ! kill -0 $sp 2>/dev/null && [[ ! -s "$OL" ]]'
check "SUPER+A also closes the overview an older Remanso left running" eval ': > "$OL"; sleep 30 & sp=$!; OVT "$sp" "qs -c overview"; sleep 0.3; ! kill -0 $sp 2>/dev/null && [[ ! -s "$OL" ]]'
check "SUPER+A leaves other Quickshell windows alone" eval ': > "$OL"; sleep 30 & sp=$!; OVT "$sp" "qs -c panel"; kill $sp && [[ -s "$OL" ]]'
check "installing closes the overview an older Remanso left running" grep -qE "pkill -u \"\\\$\(id -u\)\" -f '\^qs -c overview\\\$'" "$W/repo/install.sh"
check "closing the pools ends the process" OQY shell.qml "sys.exit(not (re.search(r'Key_Escape\) Qt\.quit\(\)', q) and re.search(r'onPressed: Qt\.quit\(\)', q)))"
check "no blur behind the pools" eval '! grep -A6 "remanso-pozas" "$W/repo/config/hypr/base/layer_rules.lua" "$W/repo/config/hypr/alejo/layer_rules.lua" | grep -q "blur = true"'
check "the pools speak to Hyprland in Lua, not the old way" eval 'r=1; grep -rqE "dispatch\(\`?\"?(workspace |movetoworkspace|focuswindow|closewindow)" "$OQ" && r=0; for f in "hl.dsp.focus({ workspace" "hl.dsp.window.move({ workspace" "hl.dsp.focus({ window" "hl.dsp.window.close({ window"; do grep -rqF "$f" "$OQ" || r=0; done; (( r ))'
check "dropping a window outside a pool moves nothing" OQY shell.qml "sys.exit(not re.search(r'vista\.destino !== -1 && vista\.destino !== vista\.origen\) Hypr\.mover', q))"
check "clicking a window focuses it once the pools are gone" OQY Hypr.qml "f=re.search(r'function enfocar\(dir\) \{(.*?)\n    \}', q, re.S); sys.exit(not (f and 'sleep' in f.group(1) and 'hl.dsp.focus({ window' in f.group(1)))"
check "the pools take their colors from the wallpaper palette" eval '! grep -rhE "#[0-9a-fA-F]{6}" "$OQ" --include=*.qml | grep -v "property var c:" | grep -q . && grep -q "alejodots/colors.json" "$OQ/Tema.qml"'
check "in Saver the windows are a still picture and nothing moves" eval 'grep -q "live: v.enVivo && !Tema.ahorro" "$OQ/Ventana.qml" && grep -q "running: !v.enVivo && !Tema.ahorro" "$OQ/Ventana.qml" && grep -q "nace: Tema.ahorro ? 1 : 0" "$OQ/shell.qml"'
check "only the pools you look at are copied live" grep -q "enVivo: poza.aqui || poza.viva" "$OQ/Poza.qml"
check "the overview from other projects is gone" eval '[[ ! -e "$W/repo/config/quickshell/overview" ]] && ! grep -qiE "end-4|Shanu" "$W/repo/CREDITS.md"'

echo "Fog transitions"
HA="$W/repo/config/hypr/alejo"
# Corre animations.lua y effects.lua con un hl falso y escribe lo que quedó: "anim hoja estilo velocidad curva" y "curve nombre x1 y1 x2 y2"
cat > "$W/an.lua" <<'S'
local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end })
local A, C = {}, {}
hl = setmetatable({ animation = function(t) A[t.leaf] = t end, curve = function(n, t) C[n] = t end, config = function() end },
  { __index = function() return any end })
dofile(arg[1]); dofile(arg[2])
for l, t in pairs(A) do print("anim", l, tostring(t.style), tostring(t.speed), tostring(t.bezier)) end
for n, t in pairs(C) do print("curve", n, t.points[1][1], t.points[1][2], t.points[2][1], t.points[2][2]) end
S
AN() { mkdir -p "$W/an/alejodots"; echo "$1" > "$W/an/alejodots/effects"; env -i XDG_CONFIG_HOME="$W/an" PATH="$PATH" lua "$W/an.lua" "$HA/animations.lua" "$HA/effects.lua" > "$W/an.out" 2>&1; }
ANI() { grep -qP "^anim\t$1\t$2\t$3\t$4$" "$W/an.out"; }   # ANI hoja estilo velocidad curva
check "balanced: windows fade in softly, barely growing" eval 'AN equilibrado && ANI windowsIn "popin 98%" 4 niebla && ANI windowsOut "popin 98%" 3.5 nieblaSale'
check "balanced: one desktop fades into the other" eval 'AN equilibrado && ANI workspacesIn fade 4 niebla && ANI workspacesOut fade 4 nieblaSale && ANI specialWorkspace fade 4 niebla'
check "balanced: menus, notifications and panels fade" eval 'AN equilibrado && ANI layersIn fade 3 niebla && ANI layersOut fade 2.5 nieblaSale'
check "balanced: windows still slide into place when they move" eval 'AN equilibrado && ANI windowsMove slide 4 niebla'
check "the fog curves stay inside 0 and 1" eval 'AN equilibrado && grep -qP "^curve\tniebla\t0.22\t0.61\t0.36\t1" "$W/an.out" && ! awk -F"\t" "\$1==\"curve\" && (\$4>1 || \$6>1 || \$4<0 || \$6<0)" "$W/an.out" | grep -q .'
check "full: the same fog, slower, with no bounce" eval 'AN completo && ANI windowsIn "popin 98%" 6 niebla && ANI workspacesIn fade 6 niebla && ANI layersIn fade 4.5 niebla && ! grep -qP "^curve\trebote" "$W/an.out" && ! awk -F"\t" "\$1==\"curve\" && (\$4>1 || \$6>1)" "$W/an.out" | grep -q .'
nivel_sucio() { local v; for v in "completo " $'completo\r' "  completo"; do AN "$v" && ANI windowsIn "popin 98%" 6 niebla || return 1; done; }
check "a level written with stray spaces or a Windows line end still counts" nivel_sucio
cat > "$W/gel.lua" <<'S'
local e; local any; any = setmetatable({}, { __index = function() return any end, __call = function() return any end })
hl = setmetatable({ config = function(t) local w = t.decoration and t.decoration.wobble; if w then e = w.enabled end end }, { __index = function() return any end })
dofile(arg[1]); dofile(arg[2]); print(e)
S
GEL() { env -i HOME="$W/an" XDG_CONFIG_HOME="$W/an" PATH="$PATH" lua "$W/gel.lua" "$HA/decorations.lua" "$HA/effects.lua" 2>&1; }
check "windows wobble in balanced and full, never in saver" eval 'AN equilibrado && [[ "$(GEL)" == true ]] && AN completo && [[ "$(GEL)" == true ]] && AN ahorro && [[ "$(GEL)" == false ]]'
check "game mode turns the wobble off too" grep -qF "wobble = { enabled = false }" "$W/repo/config/hypr/scripts/GameMode.sh"
check "nothing slides sideways or pops anymore" eval 'AN completo && ! grep -qE "slidefade|popin (8|9[0-7])" "$W/an.out"'
check "menus and notifications fade in, the bar keeps its slide" python3 -c "import re,sys; t=open(sys.argv[1]).read()+open(sys.argv[2]).read(); r=re.findall(r'namespace = \"([^\"]+)\"[^}]*\}[^)]*?animation = \"([^\"]+)\"', t, re.S); sys.exit(not (r and all(a == ('slide' if n == 'waybar' else 'fade') for n, a in r)))" "$W/repo/config/hypr/base/layer_rules.lua" "$HA/layer_rules.lua"
# Cada corrida copia la config a una carpeta nueva y le pregunta a Hyprland si la acepta con cada nivel
VC() { VCH="$(mktemp -d "$W/vc.XXXXXX")"; mkdir -p "$VCH/home/.config/alejodots" "$VCH/run"; chmod 700 "$VCH/run"; cp -R "${1:-$W/repo/config/hypr}" "$VCH/home/.config/hypr"; }
VOK() { local nv; for nv in completo equilibrado ahorro; do echo "$nv" > "$VCH/home/.config/alejodots/effects"; grep -q "config ok" < <(env -i HOME="$VCH/home" PATH="$PATH" XDG_RUNTIME_DIR="$VCH/run" Hyprland --verify-config --config "$VCH/home/.config/hypr/hyprland.lua" 2>&1) || return 1; done; }
check "Hyprland accepts what game mode asks for" eval 'VC && { sed -n "/eval \"hl/,/>\/dev\/null/p" "$W/repo/config/hypr/scripts/GameMode.sh" | sed "s/^ *hyprctl eval \"//; s/\" >\/dev\/null//" > "$VCH/home/.config/hypr/custom/settings.lua"; } && grep -q modo-juego "$VCH/home/.config/hypr/custom/settings.lua" && VOK'
check "Hyprland accepts the fog on every effects level" eval 'VC && VOK'
check "nobody promises bouncy animations anymore" eval '! grep -rqiE "con rebote|bouncy" "$W/repo/README.md" "$W/repo/README.es.md" "$W/repo/bin/remanso" && grep -qF "animaciones suaves y largas" "$W/repo/bin/remanso" && grep -qF "long, soft animations" "$W/repo/README.md"'
check "the full level preview in the panel does not bounce either" eval '! grep -q "Easing.OutBack" "$W/repo/config/quickshell/panel/shell.qml"'
check "balanced: menus fade out with the leaving curve" eval 'AN equilibrado && ANI fadeLayersIn nil 3 niebla && ANI fadeLayersOut nil 2.5 nieblaSale'
check "full: windows and menus also fade slower" eval 'AN completo && ANI fadeIn nil 6 niebla && ANI fadeOut nil 5.5 nieblaSale && ANI fadeLayersIn nil 4.5 niebla && ANI fadeLayersOut nil 4 nieblaSale'
check "full still loads when you replaced the alejo animations file with your own" eval 'VC && mkdir -p "$VCH/home/.config/hypr/custom/replace/alejo" && echo "hl.config({ animations = { enabled = true } })" > "$VCH/home/.config/hypr/custom/replace/alejo/animations.lua" && VOK'
check "your own custom animations still win" python3 -c "import re,sys; t=open(sys.argv[1]).read(); a=re.search(r'ipairs\(\{[^}]*\"effects\"[^}]*\}\) do\s*load\(\"alejo\"', t); c=re.search(r'ipairs\(\{[^}]*\"animations\"[^}]*\}\) do\s*load\(\"custom\"', t); sys.exit(not (a and c and c.start() > a.start()))" "$W/repo/config/hypr/base/load.lua"

echo "Rofi speaks Remanso"
# Una copia de la config, un rofi falso que anota lo que muestra y responde lo que haya en picks, y avisos falsos
RM="$W/rm"; mkdir -p "$RM/bin" "$RM/cfg/alejodots" "$RM/home" "$RM/run"; chmod 700 "$RM/run"
for d in hypr rofi swaync; do cp -R "$W/repo/config/$d" "$RM/cfg/$d"; done
cat > "$RM/bin/rofi" <<'S'
#!/bin/bash
{ echo "--- rofi"; printf '%s\n' "$@"; } >> "$HOME/rofi-args"
prev=""; for a in "$@"; do [[ $prev == -theme-str ]] && printf '%s\n' "$a" >> "$HOME/theme-strs"; prev="$a"; done
# Un menú sin título propio muestra "dmenu" (o "window"): SIN_INGLES lo cuenta como resto en inglés
[[ " $* " == *" -dmenu "* && " $* " != *" -p "* ]] && echo "SIN-TITULO dmenu" >> "$HOME/rofi-args"
[[ " $* " == *" -show window "* && " $* " != *" -display-window "* ]] && echo "SIN-TITULO window" >> "$HOME/rofi-args"
cat > "$HOME/rofi-in"
[[ -s "$HOME/picks" ]] || exit 1
e="$(head -n 1 "$HOME/picks")"; sed -i 1d "$HOME/picks"
if [[ "$e" == tecla:* ]]; then IFS=: read -r _ n e <<< "$e"; echo "$e"; exit "$n"; fi   # tecla:10:0 = la tecla propia 1 en la fila 0
echo "$e"
S
printf '#!/bin/bash\necho "$*" >> "$HOME/avisos"\n' > "$RM/bin/notify-send"
printf '#!/bin/bash\nexit 1\n' > "$RM/bin/pidof"; printf '#!/bin/bash\necho "$*" >> "$HOME/pkill"\n' > "$RM/bin/pkill"
printf '#!/bin/bash\nexit 1\n' > "$RM/bin/pgrep"; printf '#!/bin/bash\necho "$*" >> "$HOME/mpv"\n' > "$RM/bin/mpv"   # nunca la música de verdad
printf '#!/bin/bash\ncat > "$HOME/copiado"\n' > "$RM/bin/wl-copy"
printf '#!/bin/bash\ncase $1 in list) cat "$HOME/clips" 2>/dev/null ;; decode) sed "s/^[0-9]*\\t/copia de /" ;; delete) cat >> "$HOME/borrados"; : > "$HOME/clips" ;; wipe) : > "$HOME/clips" ;; esac; exit 0\n' > "$RM/bin/cliphist"
printf '#!/bin/bash\necho 4\n' > "$RM/bin/qalc"; printf '#!/bin/bash\necho "$HOME/Canciones"\n' > "$RM/bin/xdg-user-dir"
printf '#!/bin/bash\nprintf "%%s\\n" "$@" > "$HOME/terminal"\n' > "$RM/bin/kitty"
cat > "$RM/bin/hyprctl" <<'S'
#!/bin/bash
case "$1" in
  binds) cat "$HOME/.binds" ;;
  monitors) echo '[{"name":"eDP-1","focused":true,"width":1366,"height":768,"scale":1,"transform":0}]' ;;
esac
S
for c in awww swww; do printf '#!/bin/bash\necho "$*" >> "$HOME/fondo"\n' > "$RM/bin/$c"; done   # nunca el fondo de verdad
printf '#!/bin/bash\necho "$*" >> "$HOME/killall"\n' > "$RM/bin/killall"
printf '#!/bin/bash\nexit 127\n' > "$RM/bin/cmp"   # como un Arch sin diffutils: los menús no pueden depender de cmp   # nunca swaybg ni mpvpaper de verdad
# magick falso: anota sus argumentos y copia la imagen de entrada a la salida (el CI no trae ImageMagick)
printf '#!/bin/bash\necho "$*" >> "$HOME/magick"\nfor a in "$@"; do [[ -f $a ]] && { cp "$a" "${@: -1}"; break; }; done\n' > "$RM/bin/magick"
chmod +x "$RM/bin"/*
# Los menús de ajustes recargan la barra al terminar: en la copia, eso no hace nada
printf '#!/bin/bash\nexit 0\n' > "$RM/cfg/hypr/scripts/Refresh.sh"
# MENU idioma ruta [args…] [-- elecciones…]: la ruta es relativa a $RM/cfg (o "remanso" para bin/remanso)
MENU() { local idioma="$1" ruta="$2"; shift 2; local args=() picks=()
  while (( $# )); do [[ $1 == -- ]] && { shift; picks=("$@"); break; }; args+=("$1"); shift; done
  if [[ -n "$idioma" ]]; then echo "$idioma" > "$RM/cfg/alejodots/language"; else rm -f "$RM/cfg/alejodots/language"; fi
  rm -f "$RM/home/rofi-args" "$RM/home/rofi-in" "$RM/home/avisos" "$RM/home/picks"; (( ${#picks[@]} )) && printf '%s\n' "${picks[@]}" > "$RM/home/picks"
  local cmd=(bash "$RM/cfg/$ruta"); [[ $ruta == remanso ]] && cmd=(python3 "$W/repo/bin/remanso")
  env -i HOME="$RM/home" PATH="$RM/bin:$PATH" XDG_CONFIG_HOME="$RM/cfg" XDG_RUNTIME_DIR="$RM/run" LANG="${MLANG:-C.UTF-8}" USER=tester timeout 10 "${cmd[@]}" "${args[@]}" </dev/null >"$RM/log" 2>&1; return 0; }
# Cada menú dice su nombre arriba, en tu idioma
TITULO() { grep -qxF "$1" <<<"$(grep -A1 -x -- "${2:--p}" "$RM/home/rofi-args")"; }
# Sin restos de KooL en ningún idioma (emojis, "Search / Choose", "NOTE"); en español, además, sin palabras en inglés
SIN_INGLES() { local todo; todo="$(cat "$RM/home/rofi-args" "$RM/home/avisos" 2>/dev/null)"
  ! grep -qE "Search /|NOTE|Choose which|Select Which|desired|SIN-TITULO" <<<"$todo" && ! grep -qP "[\x{1F300}-\x{1FAFF}\x{2600}-\x{27BF}\x{2B00}-\x{2BFF}\x{FE0F}]" <<<"$todo" &&
  { [[ "$(cat "$RM/cfg/alejodots/language" 2>/dev/null)" != es ]] || ! grep -qE "Search|Choose|Select|Enter Music|Online|Applied|Loaded|found" <<<"$todo"; }; }
PIDE() { grep -qxF "entry { placeholder: \"$1\"; }" "$RM/home/rofi-args"; }
DICE() { grep -qF -- "$1" "$RM/home/rofi-args"; }
AVISA() { grep -qF -- "$1" "$RM/home/avisos"; }
check "the emoji menu searches in your language" eval 'MENU es hypr/scripts/RofiEmoji.sh && PIDE "Buscar emoji…" && SIN_INGLES && MENU en hypr/scripts/RofiEmoji.sh && PIDE "Search emoji…" && SIN_INGLES'
check "the clipboard searches in your language, and explains its keys" eval 'MENU es hypr/scripts/ClipManager.sh && PIDE "Buscar en lo copiado…" && DICE "Ctrl+Supr borra una entrada" && SIN_INGLES && MENU en hypr/scripts/ClipManager.sh && PIDE "Search what you copied…" && DICE "Ctrl+Del removes an entry" && SIN_INGLES'
check "a copied picture is labelled in your language" eval 'printf "7\t[[ binary data 2 KiB png 10x10 ]]\n" > "$RM/home/clips"; MENU es hypr/scripts/ClipManager.sh && grep -q "\[Imagen\]" "$RM/home/rofi-in" && MENU en hypr/scripts/ClipManager.sh && grep -q "\[Image\]" "$RM/home/rofi-in" && ! grep -qP "[\x{1F300}-\x{1FAFF}\x{FE0F}]" "$RM/home/rofi-in"'
rm -f "$RM/home/clips"
check "the calculator asks for a sum" eval 'MENU es hypr/UserScripts/RofiCalc.sh && PIDE "Escribe una cuenta…" && SIN_INGLES && MENU en hypr/UserScripts/RofiCalc.sh && PIDE "Type a sum…" && SIN_INGLES'
BUSCA() { rm -f "$RM/home/abierto"; MENU es hypr/scripts/RofiSearch.sh -- "$1"; for _ in {1..20}; do [[ -s "$RM/home/abierto" ]] && break; sleep 0.05; done; [[ "$(cat "$RM/home/abierto" 2>/dev/null)" == "$2" ]]; }
printf '#!/bin/sh\necho "$1" > "$HOME/abierto"\n' > "$RM/bin/xdg-open"; chmod +x "$RM/bin/xdg-open"
check "the web search opens addresses, sites by prefix, and searches the rest" eval 'BUSCA "archlinux.org/news" "https://archlinux.org/news" && BUSCA "http://localhost:3000" "http://localhost:3000" && BUSCA "yt jazz & café" "https://www.youtube.com/results?search_query=jazz%20%26%20caf%C3%A9" && BUSCA "yt" "https://www.google.com/search?q=yt" && BUSCA "hola mundo" "https://www.google.com/search?q=hola%20mundo"'
check "the web search uses the engine you chose" eval 'mkdir -p "$RM/cfg/hypr/custom"; cp "$RM/cfg/hypr/custom/defaults.lua" "$W/def.antes"; echo "ALEJODOTS_DEFAULTS.search_engine = \"https://ejemplo.test/?q={}\"" >> "$RM/cfg/hypr/custom/defaults.lua"; BUSCA "luna" "https://ejemplo.test/?q=luna"; r=$?; cp "$W/def.antes" "$RM/cfg/hypr/custom/defaults.lua"; (( r == 0 ))'
check "the web search asks in your language, without emojis" eval 'MENU es hypr/scripts/RofiSearch.sh && PIDE "Buscar en la web…" && grep -qx "Búsqueda web" "$RM/home/rofi-args" && SIN_INGLES && MENU en hypr/scripts/RofiSearch.sh && PIDE "Search the web…" && grep -qx "Web search" "$RM/home/rofi-args" && SIN_INGLES'
check "the window switcher asks in your language" eval 'MENU es hypr/UserScripts/lanzador.sh ventanas && grep -qx -- "-show" "$RM/home/rofi-args" && grep -qx "window" "$RM/home/rofi-args" && PIDE "Buscar una ventana…" && MENU en hypr/UserScripts/lanzador.sh ventanas && PIDE "Search a window…"'
check "SUPER + Ctrl + S opens the window switcher in your language" ATAJO "SUPER CTRL" S "/lanzador.sh ventanas"
cat > "$RM/home/.binds" <<'S'
[{"modmask":64,"key":"W","keycode":0,"description":"Wallpaper picker","submap":""}]
S
check "the shortcut finder searches in your language" eval 'MENU es remanso atajos --menu && PIDE "Buscar un atajo…" && MENU en remanso atajos --menu && PIDE "Search a shortcut…"'
check "without a language file, the menus follow LANG" eval 'MLANG=es_CO.UTF-8 MENU "" hypr/scripts/RofiEmoji.sh && PIDE "Buscar emoji…"'
# Los menús de ajustes
mkdir -p "$RM/cfg/hypr/wallpaper_effects" "$RM/home/.oh-my-zsh/themes"
cp "$W/repo/assets/wallpapers/07-sea.jpg" "$RM/cfg/hypr/wallpaper_effects/.wallpaper_base"; cp "$W/repo/assets/wallpapers/07-sea.jpg" "$RM/cfg/hypr/wallpaper_effects/.wallpaper_current"
: > "$RM/home/.oh-my-zsh/themes/calma.zsh-theme"
check "the wallpaper effects ask in your language" eval 'MENU es hypr/scripts/WallpaperEffects.sh && PIDE "Elige un efecto…" && grep -qx "Sin efectos" "$RM/home/rofi-in" && SIN_INGLES && MENU es hypr/scripts/WallpaperEffects.sh -- "Sin efectos" && AVISA "Fondo sin efectos" && SIN_INGLES && MENU en hypr/scripts/WallpaperEffects.sh -- "No effects" && PIDE "Choose an effect…" && AVISA "Wallpaper without effects" && SIN_INGLES'
check "the waybar styles and layouts ask in your language" eval 'MENU es hypr/scripts/WaybarStyles.sh && PIDE "Elige un estilo…" && DICE "Algunos estilos no combinan con todas las disposiciones" && SIN_INGLES && MENU es hypr/scripts/WaybarLayout.sh && PIDE "Elige una disposición…" && DICE "Algunas disposiciones no combinan con todos los estilos" && SIN_INGLES && MENU en hypr/scripts/WaybarStyles.sh && PIDE "Choose a style…" && DICE "Some styles don'"'"'t suit every layout" && MENU en hypr/scripts/WaybarLayout.sh && PIDE "Choose a layout…" && SIN_INGLES'
check "the current waybar style is marked without an emoji" eval '! grep -qP "[\x{1F300}-\x{1FAFF}]" "$W/repo/config/hypr/scripts/WaybarStyles.sh" "$W/repo/config/hypr/scripts/WaybarLayout.sh"'
check "the animations menu says what it will replace" eval 'MENU es hypr/scripts/Animations.sh && PIDE "Elige animaciones…" && DICE "Se copian a custom/animations.lua · «Niebla» vuelve a la de Remanso" && SIN_INGLES && MENU es hypr/scripts/Animations.sh -- "Chispa" && AVISA "Animaciones cargadas" && SIN_INGLES && MENU en hypr/scripts/Animations.sh -- "• Chispa" && PIDE "Choose animations…" && DICE "Copied to custom/animations.lua · “Fog” brings Remanso'"'"'s back" && AVISA "Animations loaded" && SIN_INGLES'
mv "$RM/cfg/hypr/animations" "$RM/cfg/hypr/animations.aparte"
check "with no animation presets, it says so in your language" eval 'MENU es hypr/scripts/Animations.sh && AVISA "No hay presets de animaciones" && SIN_INGLES && MENU en hypr/scripts/Animations.sh && AVISA "No animation presets"'
mv "$RM/cfg/hypr/animations.aparte" "$RM/cfg/hypr/animations"
check "the zsh theme menu asks in your language, and Random still picks at random" eval 'MENU es hypr/scripts/ZshChangeTheme.sh && PIDE "Elige un tema de zsh…" && grep -qx "Al azar" "$RM/home/rofi-in" && SIN_INGLES && MENU es hypr/scripts/ZshChangeTheme.sh -- "Al azar" && AVISA "Tema al azar calma" && AVISA "No encontré ~/.zshrc" && SIN_INGLES && MENU en hypr/scripts/ZshChangeTheme.sh -- "Random" && PIDE "Choose a zsh theme…" && AVISA "Random theme calma" && AVISA "Couldn'"'"'t find ~/.zshrc" && SIN_INGLES'
check "the SSH menu explains itself in your language" eval 'rm -rf "$RM/home/.ssh"; MENU es hypr/scripts/rofi-ssh-menu.sh && AVISA "SSH No encontré la configuración de SSH" && SIN_INGLES && mkdir -p "$RM/home/.ssh" && printf "Host calma\n  HostName 10.0.0.9\n" > "$RM/home/.ssh/config" && MENU es hypr/scripts/rofi-ssh-menu.sh && DICE "Elige un equipo para conectarte por SSH" && SIN_INGLES && MENU en hypr/scripts/rofi-ssh-menu.sh && DICE "Choose a host to connect to over SSH" && SIN_INGLES'
mv "$RM/cfg/hypr/Monitor_Profiles" "$RM/cfg/hypr/Monitor_Profiles.aparte"; mkdir -p "$RM/cfg/hypr/Monitor_Profiles"
check "with no monitor profiles, it says so in your language" eval 'MENU es hypr/scripts/MonitorProfiles.sh && AVISA "No hay perfiles .lua en" && SIN_INGLES && MENU en hypr/scripts/MonitorProfiles.sh && AVISA "No .lua profiles in"'
rmdir "$RM/cfg/hypr/Monitor_Profiles"; mv "$RM/cfg/hypr/Monitor_Profiles.aparte" "$RM/cfg/hypr/Monitor_Profiles"
check "the monitor profiles ask in your language" eval 'MENU es hypr/scripts/MonitorProfiles.sh && PIDE "Elige un perfil de monitor…" && DICE "Reemplaza custom/monitors.lua" && SIN_INGLES && MENU en hypr/scripts/MonitorProfiles.sh && PIDE "Choose a monitor profile…" && DICE "It replaces custom/monitors.lua" && SIN_INGLES'
# La música: la lista de emisoras vive en la copia de la config
# shellcheck disable=SC2034  # se usa dentro de eval
ML="$RM/cfg/rofi/online_music.list"
check "the music menu asks what is playing" eval ': > "$ML"; MENU es hypr/UserScripts/RofiBeats.sh && PIDE "¿Qué suena?" && grep -qx "Emisoras en línea" "$RM/home/rofi-in" && grep -qx "Música de tu carpeta" "$RM/home/rofi-in" && grep -qx "Tu carpeta, al azar" "$RM/home/rofi-in" && grep -qx "Detener la música" "$RM/home/rofi-in" && grep -qx "Ordenar tu lista" "$RM/home/rofi-in" && SIN_INGLES && MENU en hypr/UserScripts/RofiBeats.sh && PIDE "What'"'"'s playing?" && grep -qx "Online stations" "$RM/home/rofi-in" && SIN_INGLES'
check "the music menu shows all five options at once" eval 'MENU es hypr/UserScripts/RofiBeats.sh && [[ $(grep -c . "$RM/home/rofi-in") -eq 5 ]] && grep -qE "^\s*lines:\s*5;" "$W/repo/config/rofi/config-rofi-Beats-menu.rasi"'
check "each music option still does its job, in both languages" eval 'printf "Radio calma|http://ejemplo.test/calma\n" > "$ML"; MENU es hypr/UserScripts/RofiBeats.sh -- "Ordenar tu lista" "Ver la lista" && PIDE "Tu lista" && SIN_INGLES && MENU en hypr/UserScripts/RofiBeats.sh -- "Edit your list" "See the list" && PIDE "Your list" && SIN_INGLES'
check "with no stations yet, it says so in your language" eval ': > "$ML"; MENU es hypr/UserScripts/RofiBeats.sh -- "Emisoras en línea" && AVISA "Aún no hay emisoras" && SIN_INGLES && MENU en hypr/UserScripts/RofiBeats.sh -- "Online stations" && AVISA "No stations yet" && SIN_INGLES'
check "adding a station tells you in your language" eval ': > "$ML"; MENU es hypr/UserScripts/RofiBeats.sh -- "Ordenar tu lista" "Agregar" "Radio calma" "http://ejemplo.test/calma" && AVISA "Agregada Radio calma" && grep -qx "Radio calma|http://ejemplo.test/calma" "$ML" && PIDE "Nombre de la canción o emisora…" && PIDE "Su dirección (URL)…" && SIN_INGLES'

check "each menu shows its name in your language" eval 'MENU es hypr/scripts/RofiEmoji.sh && TITULO "emojis" && MENU es hypr/scripts/ClipManager.sh && TITULO "portapapeles" && MENU es hypr/UserScripts/RofiCalc.sh && TITULO "calculadora" && MENU es hypr/UserScripts/lanzador.sh ventanas && TITULO "ventanas" -display-window && MENU es remanso atajos --menu && TITULO "atajos" && MENU es hypr/UserScripts/RofiBeats.sh && TITULO "música" && MENU es hypr/scripts/WallpaperEffects.sh && TITULO "efectos" && MENU es hypr/scripts/WaybarStyles.sh && TITULO "estilos" && MENU es hypr/scripts/WaybarLayout.sh && TITULO "disposición" && MENU es hypr/scripts/Animations.sh && TITULO "animaciones" && MENU es hypr/scripts/ZshChangeTheme.sh && TITULO "zsh" && MENU es hypr/scripts/MonitorProfiles.sh && TITULO "monitores" && MENU en hypr/scripts/ClipManager.sh && TITULO "clipboard" && MENU en hypr/UserScripts/lanzador.sh ventanas && TITULO "windows" -display-window && MENU en hypr/scripts/WallpaperEffects.sh && TITULO "effects"'
check "the wallpaper effects are named in your language" eval 'MENU es hypr/scripts/WallpaperEffects.sh && grep -qx "Blanco y negro" "$RM/home/rofi-in" && grep -qx "Desenfocado" "$RM/home/rofi-in" && ! grep -qx "Black & White" "$RM/home/rofi-in" && MENU es hypr/scripts/WallpaperEffects.sh -- "Desenfocado" && AVISA "Efecto aplicado Desenfocado" && MENU en hypr/scripts/WallpaperEffects.sh && grep -qx "Black & White" "$RM/home/rofi-in" && ! grep -qx "Blanco y negro" "$RM/home/rofi-in"'
# Lo que el revisor final encontró
check "a wallpaper effect runs its picture tool and leaves the real wallpapers alone" eval 'rm -f "$RM/home/magick" "$RM/home/killall"; MENU es hypr/scripts/WallpaperEffects.sh -- "Desenfocado" && grep -q -- "-blur 0x10" "$RM/home/magick" && grep -q -- "-SIGUSR1" "$RM/home/killall" && AVISA "Efecto aplicado Desenfocado"'
check "SSH searches in your language" eval 'mkdir -p "$RM/home/.ssh" && printf "Host calma\n" > "$RM/home/.ssh/config" && MENU es hypr/scripts/rofi-ssh-menu.sh && PIDE "Elige un equipo…" && MENU en hypr/scripts/rofi-ssh-menu.sh && PIDE "Choose a host…"'
check "the clipboard pictures are cleaned where they live" eval 'd="\${XDG_CACHE_HOME:-\$HOME/.cache}/cliphist_thumbs"; grep -qF "cache_dir=\"$d\"" "$W/repo/config/hypr/scripts/ClipManager.sh" && grep -qF "$d" "$W/repo/config/hypr/scripts/SystemClean.sh" && ! grep -q "/tmp/cliphist_thumbs" "$W/repo/config/hypr/scripts/SystemClean.sh"'
check "the window switcher only switches windows" eval 'MENU es hypr/UserScripts/lanzador.sh ventanas && TITULO window -modi'
# El menú de Animaciones: la Niebla primero, la marca de la puesta y tu versión a salvo
AC="$RM/cfg/hypr/custom/animations.lua"; APL="$W/repo/config/hypr/custom/animations.lua"
# shellcheck disable=SC2034  # APR se usa dentro de eval
APR="$RM/cfg/hypr/animations"
APLANTILLA() { mkdir -p "$(dirname "$AC")"; cp "$APL" "$AC"; rm -f "$AC.antes"; }
APLANTILLA
check "Fog comes first and is marked when nothing else is chosen" eval 'APLANTILLA; MENU es hypr/scripts/Animations.sh && [[ "$(head -n 1 "$RM/home/rofi-in")" == "• Niebla (la de Remanso)" ]] && TITULO 0 -selected-row && DICE "Se copian a custom/animations.lua · «Niebla» vuelve a la de Remanso" && SIN_INGLES && MENU en hypr/scripts/Animations.sh && [[ "$(head -n 1 "$RM/home/rofi-in")" == "• Fog (Remanso'"'"'s own)" ]] && SIN_INGLES'
check "choosing a preset copies it and marks it next time" eval 'APLANTILLA; MENU es hypr/scripts/Animations.sh -- "Chispa" && IGUAL "$AC" "$APR/Chispa.lua" && AVISA "Chispa Animaciones cargadas" && MENU es hypr/scripts/Animations.sh && grep -qx "• Chispa" "$RM/home/rofi-in" && grep -qx "Niebla (la de Remanso)" "$RM/home/rofi-in" && ! grep -qx "• Niebla (la de Remanso)" "$RM/home/rofi-in" && [[ ! -e "$AC.antes" ]]'
check "choosing a marked preset copies that preset" eval 'APLANTILLA; cp "$APR/Chispa.lua" "$AC"; MENU es hypr/scripts/Animations.sh -- "• Chispa" && IGUAL "$AC" "$APR/Chispa.lua" && AVISA "Chispa Animaciones cargadas" && ! grep -q "•" "$RM/home/avisos" && [[ ! -e "$AC.antes" ]]'
check "Fog brings Remanso's animation back" eval 'APLANTILLA; cp "$APR/Marea.lua" "$AC"; MENU es hypr/scripts/Animations.sh -- "Niebla (la de Remanso)" && IGUAL "$AC" "$APL" && AVISA "Niebla Volvió la animación de Remanso" && [[ ! -e "$AC.antes" ]] && SIN_INGLES && cp "$APR/Marea.lua" "$AC" && MENU en hypr/scripts/Animations.sh -- "Fog (Remanso'"'"'s own)" && IGUAL "$AC" "$APL" && AVISA "Fog Remanso'"'"'s animation is back"'
check "with no custom file, Fog is marked and can be chosen" eval 'rm -rf "$RM/cfg/hypr/custom"; MENU es hypr/scripts/Animations.sh && [[ "$(head -n 1 "$RM/home/rofi-in")" == "• Niebla (la de Remanso)" ]] && MENU es hypr/scripts/Animations.sh -- "• Niebla (la de Remanso)" && IGUAL "$AC" "$APL"'
check "your own animations are saved before they are replaced" eval 'APLANTILLA; mio="hl.animation({ leaf = \"fade\", enabled = true, speed = 9, bezier = \"default\" })"; echo "$mio" > "$AC"; MENU es hypr/scripts/Animations.sh && ! grep -q "^• " "$RM/home/rofi-in" && MENU es hypr/scripts/Animations.sh -- "Marea" && grep -qxF "$mio" "$AC.antes" && IGUAL "$AC" "$APR/Marea.lua" && AVISA "Tu versión quedó en custom/animations.lua.antes" && rm -f "$AC.antes" && echo "$mio" > "$AC" && MENU en hypr/scripts/Animations.sh -- "Fog (Remanso'"'"'s own)" && grep -qxF "$mio" "$AC.antes" && IGUAL "$AC" "$APL" && AVISA "Your version was saved as custom/animations.lua.antes"'
check "a second backup keeps the first one" eval 'APLANTILLA; echo "-- A" > "$AC"; echo "hl.animation({ leaf = \"fade\", enabled = true, speed = 4, bezier = \"default\" })" >> "$AC"; MENU es hypr/scripts/Animations.sh -- "Marea" && grep -qx -- "-- A" "$AC.antes" && { cat "$APR/Marea.lua"; echo "-- B"; } > "$AC" && MENU es hypr/scripts/Animations.sh -- "Niebla (la de Remanso)" && grep -qx -- "-- B" "$AC.antes" && ls "$AC".antes.* >/dev/null 2>&1 && grep -qx -- "-- A" "$AC".antes.* && rm -f "$AC".antes.*'
check "a file with only comments counts as Fog" eval 'APLANTILLA; printf -- "-- algo\n-- otra cosa\n\n" > "$AC"; MENU es hypr/scripts/Animations.sh && [[ "$(head -n 1 "$RM/home/rofi-in")" == "• Niebla (la de Remanso)" ]] && MENU es hypr/scripts/Animations.sh -- "Marea" && [[ ! -e "$AC.antes" ]] && IGUAL "$AC" "$APR/Marea.lua"'
check "closing the menu changes nothing" eval 'APLANTILLA; cp "$APR/Marea.lua" "$AC"; MENU es hypr/scripts/Animations.sh && IGUAL "$AC" "$APR/Marea.lua" && [[ ! -e "$AC.antes" ]] && ! grep -q . "$RM/home/avisos" 2>/dev/null'
APLANTILLA
# Los presets de Animaciones respetan el nivel: ninguno vuelve a prender las animaciones (Ahorro las apaga)
check "no animation preset turns animations back on" python3 -c "import re,sys,glob; fs=glob.glob(sys.argv[1]+'/*.lua'); bad=[f for f in fs if re.search(r'hl\.config\(\{\s*animations\s*=\s*\{[^}]*enabled\s*=\s*true', open(f).read())]; off=re.search(r'animations\s*=\s*\{[^}]*enabled\s*=\s*false', open(sys.argv[1]+'/Quieta.lua').read()); sys.exit(len(fs) < 5 or bool(bad) or not off)" "$W/repo/config/hypr/animations"
PRESETS_OK() { local pr; for pr in "$W/repo/config/hypr/animations/"*.lua; do VC; cp "$pr" "$VCH/home/.config/hypr/custom/animations.lua"; VOK || { echo "no carga: $pr" > "$W/preset-malo"; return 1; }; done; }
check "every preset loads on every effects level" PRESETS_OK
# Los programas de los menús hacen lo que dicen
check "an emoji is copied alone, and is found by words you don't see" eval 'MENU es hypr/scripts/RofiEmoji.sh -- "😀  cara sonriendo" && [[ "$(cat "$RM/home/copiado")" == "😀" ]] && grep -qa "^😀  cara sonriendo.*meta.*feliz.*happy" "$RM/home/rofi-in"'
check "both emoji lists have the same emojis, in the same order" eval '[[ "$(cut -d" " -f1 "$W/repo/config/rofi/emojis-es.txt")" == "$(cut -d" " -f1 "$W/repo/config/rofi/emojis-en.txt")" ]] && (( $(wc -l < "$W/repo/config/rofi/emojis-es.txt") > 1800 ))'
check "the clipboard copies the entry you choose" eval 'printf "9\thola\n7\tadiós\n" > "$RM/home/clips"; MENU es hypr/scripts/ClipManager.sh -- 1 && [[ "$(cat "$RM/home/copiado")" == "copia de adiós" ]]'
check "Ctrl+Del removes only that entry, and Alt+Del all of them" eval 'rm -f "$RM/home/borrados"; printf "9\thola\n7\tadiós\n" > "$RM/home/clips"; MENU es hypr/scripts/ClipManager.sh -- tecla:10:0 && [[ "$(cat "$RM/home/borrados")" == "9	hola" ]] && printf "9\thola\n" > "$RM/home/clips" && MENU es hypr/scripts/ClipManager.sh -- tecla:11:0 && [[ ! -s "$RM/home/clips" ]]'
check "the calculator copies the result and shows it" eval 'MENU es hypr/UserScripts/RofiCalc.sh -- "2<3" && [[ "$(cat "$RM/home/copiado")" == 4 ]] && DICE "2&lt;3 = 4"'
printf 'Include extra.d/*\nHost calma mar # nota\n  HostName 10.0.0.9\n  User ana\nHost *\n  User nadie\n' > "$RM/home/.ssh/config"
mkdir -p "$RM/home/.ssh/extra.d"; printf 'host nube\n  hostname nube.test\n' > "$RM/home/.ssh/extra.d/a"
check "SSH lists your hosts, also from included files, and never the rules" eval 'MENU es hypr/scripts/rofi-ssh-menu.sh && [[ "$(sort "$RM/home/rofi-in")" == "$(printf "%s\n" "calma   ana@10.0.0.9" "mar   ana@10.0.0.9" "nube   tester@nube.test")" ]]'
check "SSH opens the chosen host in your terminal" eval 'MENU es hypr/scripts/rofi-ssh-menu.sh -- "nube   tester@nube.test" && grep -qx "SSH nube" "$RM/home/terminal" && grep -qx nube "$RM/home/terminal"'
printf '# mio\nZSH_THEME="viejo"\nalias a=b\n' > "$RM/home/.zshrc"
check "a zsh theme changes only its line" eval 'MENU es hypr/scripts/ZshChangeTheme.sh -- calma && [[ "$(cat "$RM/home/.zshrc")" == "$(printf "# mio\nZSH_THEME=\"calma\"\nalias a=b")" ]] && AVISA "Tema elegido calma"'
rm -f "$RM/home/.zshrc"
check "choosing animations never closes the bar" eval 'rm -f "$RM/home/pkill"; MENU es hypr/scripts/Animations.sh -- "Marea" && ! grep -q qs "$RM/home/pkill" 2>/dev/null && ! git -C "$REPO" grep -q RefreshNoWaybar -- config bin'
APLANTILLA
MC="$RM/cfg/hypr/custom/monitors.lua"
# shellcheck disable=SC2034  # se usa dentro de eval
MP="$RM/cfg/hypr/Monitor_Profiles"
check "a monitor profile stays if you say it looks right" eval 'rm -f "$MC"; MENU es hypr/scripts/MonitorProfiles.sh -- Hz-max "Sí, dejarlo así" && IGUAL "$MC" "$MP/Hz-max.lua" && MENU es hypr/scripts/MonitorProfiles.sh && grep -qx "• Hz-max" "$RM/home/rofi-in"'
check "without an answer, your monitors come back" eval 'echo "hl.monitor({ output = \"mio\" })" > "$MC"; MENU es hypr/scripts/MonitorProfiles.sh -- Solo-HDMI && grep -q mio "$MC" && AVISA "Volví a los monitores de antes" && rm -f "$MC" && MENU en hypr/scripts/MonitorProfiles.sh -- Auto && [[ ! -e "$MC" ]]'
check "your own monitors are saved before a profile replaces them" eval 'echo "hl.monitor({ output = \"mio\" })" > "$MC"; MENU es hypr/scripts/MonitorProfiles.sh -- Auto "Sí, dejarlo así" && grep -q mio "$MC.antes" && IGUAL "$MC" "$MP/Auto.lua" && AVISA "custom/monitors.lua.antes"'
rm -f "$MC" "$MC.antes"
check "a new install starts with stations, and your list is never replaced" eval 'rm -f "$ML"; MENU es hypr/UserScripts/RofiBeats.sh -- "Emisoras en línea" "Radio Paradise" && IGUAL "$ML" "$W/repo/config/rofi/emisoras.list" && tail -n 1 "$RM/home/mpv" | grep -qF "http://stream.radioparadise.com/aac-128" && [[ ! -e "$W/repo/config/rofi/online_music.list" ]]'
check "removing a station leaves the ones with a similar name" eval 'printf "FIP|http://a\nFIP Jazz|http://b\n" > "$ML"; MENU es hypr/UserScripts/RofiBeats.sh -- "Ordenar tu lista" "Quitar" "FIP" && [[ "$(cat "$ML")" == "FIP Jazz|http://b" ]]'
check "songs come from your music folder, whatever its name" eval 'mkdir -p "$RM/home/Canciones/x" && : > "$RM/home/Canciones/x/a.mp3" && : > "$RM/home/Canciones/b.txt"; MENU es hypr/UserScripts/RofiBeats.sh -- "Música de tu carpeta" 0 && [[ "$(cat "$RM/home/rofi-in")" == a.mp3 ]] && AVISA "Sonando a.mp3" && tail -n 1 "$RM/home/mpv" | grep -q -- "--playlist-start=0"'
cp "$(command -v sleep)" "$RM/home/mpv-real" && mkdir -p "$RM/otro" && mv "$RM/home/mpv-real" "$RM/otro/mpv"
"$RM/otro/mpv" 60 & video=$!; "$RM/otro/mpv" 60 & cancion=$!; echo "$cancion" > "$RM/run/remanso-musica.pid"
check "stopping the music leaves your videos playing" eval 'MENU es hypr/UserScripts/RofiBeats.sh -- "Detener la música" && AVISA "Música detenida" && kill -0 "$video" && ! kill -0 "$cancion" 2>/dev/null && MENU es hypr/UserScripts/RofiBeats.sh -- "Detener la música" && AVISA "No hay nada sonando"'
kill "$video" 2>/dev/null
# Los respaldos de los temas: en inglés calmo y sin emoji, por si alguien abre el menú sin su script
RESPALDO() { local f="$W/repo/config/rofi/config-$1.rasi" l; l="$(grep "placeholder:" "$f")"
  grep -qF "placeholder: \"$2\";" <<<"$l" && ! grep -qE "Search /|Choose which|Choose Music|Choose Media|Select Which|desired|Google" <<<"$l" && ! grep -qP "[\x{1F300}-\x{1FAFF}\x{2600}-\x{27BF}\x{2B00}-\x{2BFF}\x{FE0F}]" <<<"$l"; }
check "no rofi menu falls back to Search / Choose or emojis" eval 'RESPALDO emoji "Search emoji…" && RESPALDO clipboard "Search what you copied…" && RESPALDO keybinds "Search a shortcut…" && RESPALDO calc "Type a sum…" && RESPALDO search "Search the web…" && RESPALDO rofi-Beats "Choose a song…" && RESPALDO rofi-Beats-menu "What'"'"'s playing?" && RESPALDO wallpaper-effect "Choose an effect…" && RESPALDO waybar-style "Choose a style…" && RESPALDO waybar-layout "Choose a layout…" && RESPALDO Animations "Choose animations…" && RESPALDO zsh-theme "Choose a zsh theme…" && RESPALDO Monitors "Choose a monitor profile…"'
# Cada -theme-str que los menús le pasaron a rofi en esta sección, leído por el rofi de verdad
check "rofi reads every theme string the menus pass" eval '[[ $(sort -u "$RM/home/theme-strs" | wc -l) -ge 20 ]] && { r="$(type -P rofi)"; if [[ -z "$r" || "$r" == "$W/bin/"* || "$r" == "$RM/bin/"* ]]; then echo "skipped: no real rofi" > "$RM/log"; else sort -u "$RM/home/theme-strs" | while IFS= read -r ts; do env -i HOME="$RM/home" PATH="$PATH" XDG_CONFIG_HOME="$RM/cfg" "$r" -theme-str "$ts" -dump-theme; done > "$RM/log" 2>&1; fi; } && ! grep -qiE "failed to parse|error" "$RM/log"'
AGUA() { node -e "$(sed 1d "$W/repo/config/quickshell/alejo/comunes/agua.js"); const sale = x => process.exit(x ? 0 : 1); $1"; }
check "the menus are drawn with the same shore as the pools" eval '[[ "$(AGUA "process.stdout.write(orilla(300, 200, 2, 14) + orilla(90, 60, 5, 0)); sale(1)")" == "$(node -e "$(sed 1d "$W/repo/config/quickshell/pozas/pozas.js"); process.stdout.write(orilla(300, 200, 2, 14) + orilla(90, 60, 5, 0))")" ]]'
check "searching takes every word, in any order, without accents or case" AGUA "const c=['Canción de cuna','Luna llena mar','ÑANDÚ'].map(llano), f=b=>filtra(c,b).join(); sale(f('CUNA cancion')==='0' && f('lu ma')==='1' && f('nandu')==='2' && f('  ')==='0,1,2' && f('luna zz')==='')"
# Fuera de Ahorro los menús salen en la poza. El puente de mentira anota que lo llamaron y contesta como el rofi falso
check "the menu bridge behaves like rofi: answers, keys, odd text, one menu at a time" eval 'python3 "$W/repo/tests/test_menu.py" >"$W/menu.log" 2>&1 || { tail -30 "$W/menu.log"; false; }'
mkdir -p "$RM/cfg/quickshell/alejo/menu"; : > "$RM/cfg/quickshell/alejo/menu/Menu.qml"; printf '#!/bin/bash\nexit 0\n' > "$RM/bin/qs"
printf '#!/bin/bash\nexit 0\n' > "$RM/bin/wl-paste"; printf '#!/bin/bash\necho "$HOME/nota.txt"\n' > "$RM/bin/fd"; printf '#!/bin/bash\necho "$*" >> "$HOME/pactl"\n' > "$RM/bin/pactl"
cp "$RM/cfg/hypr/UserScripts/menu-remanso.py" "$W/puente-real.py"
printf '#!/bin/bash\necho si >> "$HOME/puente"\nexec rofi "$@"\n' > "$RM/cfg/hypr/UserScripts/menu-remanso.py"; chmod +x "$RM/bin"/* "$RM/cfg/hypr/UserScripts/menu-remanso.py"
PORPOZA() { rm -f "$RM/home/puente"; MENU es "$@"; [[ -s "$RM/home/puente" && -s "$RM/home/rofi-args" ]]; }
# shellcheck disable=SC2034  # se usa dentro de eval
MENUS_PROPIOS=(hypr/scripts/{ClipManager,RofiEmoji,RofiSearch,MonitorProfiles,Animations,WallpaperEffects,WaybarStyles,WaybarLayout,ZshChangeTheme,AudioSelect,QuickLook,rofi-ssh-menu}.sh hypr/UserScripts/{RofiCalc,RofiBeats,ajustes}.sh)
check "every menu opens in the pool" eval 'for m in "${MENUS_PROPIOS[@]}"; do PORPOZA "$m" || { echo "        $m"; false; break; }; done && PORPOZA remanso atajos --menu'
check "and every option they use is one the pool understands" eval 'sed -i "s/^exec rofi/\"\$HOME\/prueba.py\" \"\$@\" || echo MAL >> \"\$HOME\/mal\"; exec rofi/" "$RM/cfg/hypr/UserScripts/menu-remanso.py"
  printf "#!/usr/bin/env python3\nimport importlib.util as u, sys\ns = u.spec_from_file_location(\"p\", \"%s\"); m = u.module_from_spec(s); s.loader.exec_module(m); m.leer(sys.argv[1:], b\"\")\n" "$W/puente-real.py" > "$RM/home/prueba.py"; chmod +x "$RM/home/prueba.py"
  rm -f "$RM/home/mal"; for m in "${MENUS_PROPIOS[@]}"; do PORPOZA "$m"; done; PORPOZA remanso atajos --menu; PORPOZA hypr/UserScripts/RofiBeats.sh -- "Ordenar tu lista" "Agregar"; test ! -e "$RM/home/mal"'
check "in Saver they stay in rofi, which opens at once" eval 'echo ahorro > "$RM/cfg/alejodots/effects"; r=0; for m in "${MENUS_PROPIOS[@]}"; do if PORPOZA "$m" || [[ ! -s "$RM/home/rofi-args" ]]; then echo "        $m"; r=1; fi; done; PORPOZA remanso atajos --menu && r=1; rm -f "$RM/cfg/alejodots/effects"; (( r == 0 ))'
check "the monitor question also asks in the pool, and undoes the change without an answer" eval 'rm -f "$RM/home/puente" "$RM/cfg/hypr/custom/monitors.lua"; p="$(ls "$RM/cfg/hypr/Monitor_Profiles" | sed -n "s/\.lua$//p" | head -1)"; MENU es hypr/scripts/MonitorProfiles.sh -- "$p"; [[ "$(wc -l < "$RM/home/puente")" == 2 && ! -e "$RM/cfg/hypr/custom/monitors.lua" ]]'
cp "$W/puente-real.py" "$RM/cfg/hypr/UserScripts/menu-remanso.py"; rm -rf "$RM/cfg/quickshell"

echo "Light bar"
LB() { python3 -I -c "
import importlib.util as u, sys
s = u.spec_from_file_location('t', sys.argv[1]); t = u.module_from_spec(s); s.loader.exec_module(t)
cr = lambda x: t.oklch([int(x[i:i+2], 16) for i in (1, 3, 5)])[1]
$1" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py"; }
check "a grey wallpaper still gets a colored accent in light mode" LB "sys.exit(not (cr(t.paleta_hc(267, .02, 'claro')['acento']) >= .07 and cr(t.paleta_hc(267, .02, 'claro')['acento2']) >= .06))"
check "a grey wallpaper keeps its grey accent in dark mode" LB "sys.exit(not cr(t.paleta_hc(267, .02)['acento']) < .03)"
check "a colorful wallpaper keeps its own light accent" LB "sys.exit(t.paleta_hc(145, .11, 'claro')['acento'] != t.rgb(.50, .11, 145))"
WB="$W/repo/config/waybar/style/Remanso.css"
check "the heat and battery capsule is soft and its text dark" python3 -c "import re,sys; q=open(sys.argv[1]).read(); sys.exit(not (re.search(r'#isla-der #vitales \{[^}]*background: alpha\(@acento, 0\.1\d\)', q) and re.search(r'#vitales #temperature, #vitales #battery \{ color: @texto; \}', q)))" "$WB"
check "empty workspace dots can be seen" python3 -c "import re,sys; q=open(sys.argv[1]).read(); sys.exit(not re.search(r'#workspaces button\.empty \{ background: alpha\(@texto2, 0\.\d+\); \}', q))" "$WB"


echo "Remanso look"
NH=600   # "Calendar notes" reuses NH as a folder: nhome needs a number again
# Letters: they travel with Remanso (Arch and Fedora have no package) and live in the home
# shellcheck disable=SC2034  # se usa dentro de eval
FT1="$W/repo/assets/fonts"
check "the fonts travel with Remanso, with their licence" eval 'v=1; for f in InstrumentSerif-Regular.ttf InstrumentSerif-Italic.ttf InterVariable.ttf OFL-InstrumentSerif.txt OFL-Inter.txt; do test -s "$FT1/$f" || v=0; done; (( v ))'
check "the interface knows the serif" grep -q 'serif: "Instrument Serif"' "$W/repo/config/quickshell/alejo/comunes/Tema.qml"
check "the interface writes in Inter" grep -q 'letra: "Inter"' "$W/repo/config/quickshell/alejo/comunes/Tema.qml"
nhome
check "install puts the fonts in the home folder" eval 'setup && [[ $(find "$H/.local/share/fonts/remanso" -name "*.ttf" | wc -l) == 3 ]]'
check "fonts are installed once" eval 'setup && [[ $(find "$H/.local/share/fonts" -name "*.ttf" | wc -l) == 3 ]]'
check "uninstall puts the fonts aside" eval 'run uninstall.sh --yes && [[ ! -e "$H/.local/share/fonts/remanso" ]] && one "$C/_alejodots_removed_*/fonts/InterVariable.ttf"'
check "uninstall puts the depth environment aside (the hour behind the character)" eval 'setup && mkdir -p "$H/.local/share/alejodots/profundidad/venv/bin" && run uninstall.sh --yes && [[ ! -e "$H/.local/share/alejodots/profundidad" ]] && one "$C/_alejodots_removed_*/profundidad/venv/bin"'
# Windows: air and a thin border of light also with one window; they appear softly
HA="$W/repo/config/hypr/alejo"
check "one window keeps its air and its border" eval '! grep -q "w\[tv1\]" "$HA/workspaces.lua" && grep -q "workspace = \"f\[1\]\"" "$HA/workspaces.lua"'
check "a thin border of light" grep -q "border_size = 1," "$HA/decorations.lua"
check "windows appear softly" eval '[[ $(grep -cE "leaf = \"windows(In|Out)\".*style = \"popin 98%\"" "$HA/animations.lua") == 2 ]]'
nhome
check "the Lua config still loads" eval 'setup && env -i HOME="$H" PROC="$W/proc" PATH="$W/bin:$PATH" XDG_RUNTIME_DIR="$W/run" Hyprland --verify-config --config "$C/hypr/hyprland.lua" >"$LOG" 2>&1 && ! grep -qi "error" "$LOG"'
# Worlds: each Remanso wallpaper has a name and a phrase, in both languages
MT="$W/repo/config/alejodots/mundos.json"
MU() { env -i HOME="$W/mu" XDG_CONFIG_HOME="$W/mu/cfg" XDG_CACHE_HOME="$W/mu/cache" PYTHONDONTWRITEBYTECODE=1 python3 -I -c "
import importlib.util as u, json, sys; from pathlib import Path
s = u.spec_from_file_location('t', sys.argv[1]); t = u.module_from_spec(s); s.loader.exec_module(t)
$1" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" "$MT" "$W/repo/assets/wallpapers"; }
mkdir -p "$W/mu/cfg/alejodots" "$W/mu/cache"
check "every Remanso wallpaper has a world in both languages" MU "
tabla = json.load(open(sys.argv[2])); fondos = sorted(p.name for p in Path(sys.argv[3]).glob('*.jpg'))
sys.exit(not (fondos and all(f in tabla and all(tabla[f][l]['nombre'].strip() and 0 < len(tabla[f][l]['frase']) <= 60 for l in ('es', 'en')) for f in fondos)))"
check "the world of a known wallpaper" MU "sys.exit(t.mundo('/x/y/01-sunset.jpg', Path(sys.argv[2]))['es']['nombre'] != json.load(open(sys.argv[2]))['01-sunset.jpg']['es']['nombre'])"
check "an unknown wallpaper has no world" MU "sys.exit(t.mundo('/x/mio.png', Path(sys.argv[2])) is not None)"
check "a broken or missing table gives no world" eval 'echo "{ roto" > "$W/mu/roto.json"; MU "sys.exit(not (t.mundo(\"/x/01-sunset.jpg\", Path(\"$W/mu/roto.json\")) is None and t.mundo(\"/x/01-sunset.jpg\", Path(\"$W/mu/no-existe.json\")) is None))"'
check "colors.json always says the world, also when there is none" MU "
t.generar(t.paleta_hc(267, .05), '/x/mio.png'); j = json.load(open(t.TEMA / 'colors.json'))
sys.exit(not ('mundo' in j and j['mundo'] is None))"
check "colors.json carries the world of a Remanso wallpaper" MU "
import shutil; shutil.copy(sys.argv[2], t.TEMA / 'mundos.json'); t.generar(t.paleta_hc(267, .05), '/x/07-sea.jpg')
sys.exit(json.load(open(t.TEMA / 'colors.json'))['mundo']['en']['nombre'] != json.load(open(sys.argv[2]))['07-sea.jpg']['en']['nombre'])"
# shellcheck disable=SC2034  # se usa dentro de eval
QE="$W/repo/config/quickshell/alejo/escritorio/Escritorio.qml"
check "the desktop shows the world, not the clock" eval 'grep -q "mundo" "$QE" && grep -q "Tema.serif" "$QE" && ! grep -q "horaGrande" "$QE" && ! grep -q "weather.json" "$QE"'
check "the island wears the glass" eval 'grep -q "Tema.vidrio" "$W/repo/config/quickshell/alejo/isla/Isla.qml" && grep -q "Tema.bordeVidrio" "$W/repo/config/quickshell/alejo/isla/Isla.qml"'
check "the glass is 55% in dark mode and 82% in light mode" MU "
t.generar(t.paleta_hc(267, .05), '/x/mio.png', 'oscuro'); o = (t.TEMA / 'colors.css').read_text()
t.generar(t.paleta_hc(267, .05, 'claro'), '/x/mio.png', 'claro'); c = (t.TEMA / 'colors.css').read_text()
sys.exit(not ('@define-color vidrio alpha(@fondo, 0.55);' in o and '@define-color vidrio alpha(@fondo, 0.82);' in c))"
check "the colors that ship with Remanso already have the glass" grep -q "^@define-color vidrio alpha(@fondo, 0.55);$" "$W/repo/config/alejodots/colors.css"
check "the interface glass follows the mode too" eval 'grep -q "c.mode === \"claro\" ? \"#d1\" : \"#8c\"" "$W/repo/config/quickshell/alejo/comunes/Tema.qml"'
# Rofi: the same glass as the bar, already with the alpha of the mode (rofi does not know the mode)
check "rofi gets the glass of the mode" MU "
import re
t.generar(t.paleta_hc(267, .05), '/x/mio.png', 'oscuro'); o = (t.CFG / 'rofi/wallust/colors-rofi.rasi').read_text()
t.generar(t.paleta_hc(267, .05, 'claro'), '/x/mio.png', 'claro'); c = (t.CFG / 'rofi/wallust/colors-rofi.rasi').read_text()
v = lambda q, a: re.search(r'^vidrio: rgba\(\d+, \d+, \d+, ' + a + r'\);$', q, re.M) and re.search(r'^vidrio-borde: rgba\(\d+, \d+, \d+, 0\.\d+\);$', q, re.M)
sys.exit(not (v(o, '0.55') and v(c, '0.82')))"
check "the rofi colors that ship already have the glass" eval 'grep -q "^vidrio: rgba(" "$W/repo/config/rofi/wallust/colors-rofi.rasi" && grep -q "^vidrio-borde: rgba(" "$W/repo/config/rofi/wallust/colors-rofi.rasi"'
# shellcheck disable=SC2034  # se usa dentro de eval
RT="$W/repo/config/rofi/themes/Remanso.rasi"
check "every rofi menu wears the Remanso style: there is no other" eval '[[ "$(ls "$W/repo/config/rofi/themes")" == Remanso.rasi ]] && for f in "$W/repo/config/rofi/config-"*.rasi; do grep -qE "@import \"~/.config/rofi/(config|config-lista|wallust/colors-rofi).rasi\"" "$f" || { echo "$f" > "$LOG"; false; break; }; done && ! grep -rniqE "kool|LinuxBeginnings" "$W/repo/config/rofi"'
check "Remanso is the default rofi theme" eval '[[ $(grep -c "^@theme " "$W/repo/config/rofi/config.rasi") == 1 ]] && grep -qx "@theme \"~/.config/rofi/themes/Remanso.rasi\"" "$W/repo/config/rofi/config.rasi"'
check "the rofi theme uses only palette colors" eval 'test -s "$RT" && ! grep -qE "#[0-9a-fA-F]{6}\b|rgba?\(" "$RT" && grep -q "@vidrio;" "$RT" && grep -q "@vidrio-borde;" "$RT" && grep -q "@acento-suave;" "$RT"'
check "one list in the middle, no boxes inside boxes" eval 'grep -qE "^mainbox \{ *children: *\[ inputbar, message, listview \];" "$RT" && ! grep -q "custombox" "$RT"'
check "the search in the serif, the list in Inter" eval 'grep -q "font: *\"Instrument Serif Italic" "$RT" && grep -q "font: \"Inter" "$W/repo/config/rofi/0-shared-fonts.rasi" && ! grep -q "JetBrainsMono" "$W/repo/config/rofi/0-shared-fonts.rasi"'
check "Tab changes mode and nothing else uses it" eval 'grep -q "kb-mode-next: *\"Tab\";" "$RT" && grep -q "kb-element-next: *\"\";" "$RT" && grep -q "kb-mode-previous: *\"ISO_Left_Tab\";" "$RT"'
nhome
check "rofi accepts the theme" eval 'setup && { r="$(type -P rofi)"; [[ -z "$r" || "$r" == "$W/bin/"* ]] && echo "skipped: no real rofi" > "$LOG" || env -i HOME="$H" PROC="$W/proc" PATH="$PATH" "$r" -theme "$C/rofi/themes/Remanso.rasi" -dump-theme >"$LOG" 2>&1; } && ! grep -qiE "failed to parse|error" "$LOG"'
# The launcher speaks the language of Remanso
LZ="$W/lz"; mkdir -p "$LZ/bin" "$LZ/cfg/hypr/UserScripts" "$LZ/cfg/alejodots"
cp "$W/repo/config/hypr/UserScripts/lang.sh" "$LZ/cfg/hypr/UserScripts/"
printf '#!/bin/bash\nprintf "%%s\\n" "$@" > "$HOME/rofi-args"\n' > "$LZ/bin/rofi"
printf '#!/bin/bash\necho "$*" >> "$HOME/pkill"\n' > "$LZ/bin/pkill"; chmod +x "$LZ/bin"/*
LANZ() { echo "$1" > "$LZ/cfg/alejodots/language"; rm -f "$LZ/rofi-args" "$LZ/pkill"; env -i HOME="$LZ" PATH="$LZ/bin:$PATH" XDG_CONFIG_HOME="$LZ/cfg" bash "$W/repo/config/hypr/UserScripts/lanzador.sh" </dev/null >"$LZ/log" 2>&1; }
check "the launcher asks in Spanish" eval 'LANZ es && grep -q "placeholder: \"¿Qué abrimos?\"" "$LZ/rofi-args" && grep -qx "archivos" "$LZ/rofi-args" && grep -qx "ventanas" "$LZ/rofi-args" && grep -qx "drun" "$LZ/rofi-args"'
check "and in English" eval 'LANZ en && grep -q "placeholder: \"What shall we open?\"" "$LZ/rofi-args" && grep -qx "files" "$LZ/rofi-args" && grep -qx "windows" "$LZ/rofi-args"'
check "the shortcut closes any open menu and opens the launcher, as before" eval 'LANZ es && grep -qx "rofi" "$LZ/pkill" && test -s "$LZ/rofi-args"'
mkdir -p "$LZ/cfg/quickshell/alejo/lanzador" "$LZ/cfg/hypr/UserScripts"; : > "$LZ/cfg/quickshell/alejo/lanzador/Lanzador.qml"; printf '#!/bin/bash\nexit 0\n' > "$LZ/bin/qs"
printf '#!/bin/bash\necho "$*" > "$HOME/pieza"\n' > "$LZ/cfg/hypr/UserScripts/alejo-shell.sh"; cp "$W/repo/config/hypr/UserScripts/lanzador.sh" "$LZ/cfg/hypr/UserScripts/"; chmod +x "$LZ/bin/qs" "$LZ/cfg/hypr/UserScripts"/*.sh
ORILLA() { rm -f "$LZ/pieza" "$LZ/rofi-args"; env -i HOME="$LZ" PATH="$LZ/bin:$PATH" XDG_CONFIG_HOME="$LZ/cfg" bash "$W/repo/config/hypr/$1" "${@:2}" </dev/null >"$LZ/log" 2>&1; cat "$LZ/pieza" 2>/dev/null || echo rofi; }
check "outside Saver, SUPER + D, SUPER + Space and SUPER + Ctrl + S open Remanso's own launcher" eval '[[ "$(ORILLA UserScripts/lanzador.sh)" == "lanzador alternar" && "$(ORILLA scripts/Spotlight.sh)" == "lanzador alternar" && "$(ORILLA UserScripts/lanzador.sh ventanas)" == "ventanas alternar" ]]'
check "the launcher lists only apps; open windows have their own tab" python3 -c "import sys; q=open(sys.argv[1]).read(); apps=q.split('if (m === \"ventanas\")')[1].split('const out = [], otras')[1].split('return out;')[0]; sys.exit('ventana' in apps or '[\"apps\", \"ventanas\", \"clip\", \"calc\", \"acciones\"]' not in q)" "$W/repo/config/quickshell/alejo/lanzador/Lanzador.qml"
check "in Saver the three open rofi" eval 'echo ahorro > "$LZ/cfg/alejodots/effects"; [[ "$(ORILLA UserScripts/lanzador.sh)" == rofi && "$(ORILLA scripts/Spotlight.sh)" == rofi && "$(ORILLA UserScripts/lanzador.sh ventanas)" == rofi && -s "$LZ/rofi-args" ]]'
check "SUPER + D opens the Remanso launcher" ATAJO SUPER D "/UserScripts/lanzador.sh"
check "the finder (SUPER + Space) wears the same glass" eval 'q="$W/repo/config/rofi/config-spotlight.rasi"; grep -qF "@import \"~/.config/rofi/config.rasi\"" "$q" && ! grep -qE "font|color|rgba?\(" "$q"'
# Notifications: the same glass, letters and language as the bar
# shellcheck disable=SC2034  # se usa dentro de eval
NS="$W/repo/config/swaync/style.css"
check "notifications wear the glass, with palette colors only" eval '[[ $(grep -c "background: alpha(@fondo, 0.92);" "$NS") == 2 ]] && grep -q "inset 0 1px alpha(@texto, 0.22)" "$NS" && ! grep -qE "#[0-9a-fA-F]{3,6}\b|rgba?\(" "$NS"'
check "notifications write in Inter, the panel title in the serif" eval 'grep -q "font-family: \"Inter\", \"JetBrainsMono Nerd Font\", sans-serif;" "$NS" && grep -q "Instrument Serif" "$NS" && ! grep -q "JetBrains Mono Nerd Font" "$NS"'
check "notifications only take the Remanso colors" eval '[[ $(grep -c "^@import" "$NS") == 1 ]] && grep -q "^@import .*alejodots/colors.css" "$NS"'
nhome
check "GTK reads the notification style without errors" eval 'setup && python3 -c "
import sys
try:
    import gi; gi.require_version(\"Gtk\", \"4.0\"); from gi.repository import Gtk; p = Gtk.CssProvider()
except Exception: print(\"skipped: no GTK 4\"); sys.exit(0)
e = []; p.connect(\"parsing-error\", lambda a, s, x: e.append(x.message)); p.load_from_path(sys.argv[1]); print(e); sys.exit(bool(e))" "$C/swaync/style.css" >"$LOG" 2>&1'
NJ() { python3 -c "import json, sys; c = json.load(open(sys.argv[1])); $1" "$W/repo/config/swaync/config.json"; }
check "a notification comes out on the top-right without covering the Dynamic Island" NJ "sys.exit(not (c['positionX'] == 'right' and c['positionY'] == 'top' and c['notification-window-width'] == 380))"
check "the panel opens on the right, under the bell" NJ "sys.exit(not (c['control-center-positionX'] == 'right' and c['fit-to-screen'] is True))"
check "the panel holds only what arrived, with a thin row" NJ "sys.exit(c['widgets'] != ['title', 'dnd', 'volume', 'backlight', 'buttons-grid', 'notifications'])"
check "four small buttons: lock, airplane, mute, Bluetooth" NJ "
a = [b['command'] for b in c['widget-config']['buttons-grid']['actions']]
sys.exit(not (len(a) == 4 and 'LockScreen.sh' in a[0] and 'AirplaneMode.sh' in a[1] and 'set-mute @DEFAULT_AUDIO_SINK@ toggle' in a[2] and 'blueman-manager' in a[3]))"
check "the base texts stay in English" NJ "w = c['widget-config']; sys.exit((c['text-empty'], w['title']['text'], w['title']['button-text'], w['dnd']['text']) != ('All is calm.', 'Notifications', 'Clear', 'Do not disturb'))"
check "notifications do not show an English \"Now\" or a raw date" eval 'grep -qE "^\.time \{[^}]*font-size: 0;" "$NS"'
check "the notification config follows the rules of swaync" NJ "
try:
    import jsonschema; jsonschema.validate(c, json.load(open('/etc/xdg/swaync/configSchema.json')))
except (ImportError, FileNotFoundError): print('skipped: no swaync schema')"
# The notifications speak the language of Remanso: a small script translates a copy of the config
NT="$W/nt"; mkdir -p "$NT/bin" "$NT/cfg/hypr/UserScripts" "$NT/cfg/alejodots" "$NT/cfg/swaync"
cp "$W/repo/config/hypr/UserScripts/lang.sh" "$NT/cfg/hypr/UserScripts/"; cp "$W/repo/config/swaync/config.json" "$W/repo/config/swaync/style.css" "$NT/cfg/swaync/"
cat > "$NT/bin/swaync" <<'S'
#!/bin/bash
printf '%s\n' "$@" > "$HOME/swaync-args"
while (( $# )); do [[ $1 == -c ]] && cp "$2" "$HOME/swaync-config.json"; shift; done
S
chmod +x "$NT/bin/swaync"
NOTI() { echo "$1" > "$NT/cfg/alejodots/language"; rm -f "$NT/swaync-args" "$NT/swaync-config.json"; env -i HOME="$NT" PATH="$NT/bin:$PATH" XDG_CONFIG_HOME="$NT/cfg" bash "$W/repo/config/hypr/UserScripts/notificaciones.sh" </dev/null >"$NT/log" 2>&1; }
NTX() { python3 -c "import json, sys; c = json.load(open(sys.argv[1])); w = c['widget-config']; sys.exit((c['text-empty'], w['title']['text'], w['title']['button-text'], w['dnd']['text']) != tuple(sys.argv[2:]))" "$NT/swaync-config.json" "$@"; }
check "the notifications speak Spanish" eval 'NOTI es && NTX "Todo en calma." Notificaciones Limpiar "No molestar"'
check "and English" eval 'NOTI en && NTX "All is calm." Notifications Clear "Do not disturb"'
check "the rest of the panel stays as it is" eval 'NOTI es && python3 -c "import json,sys; a,b=(json.load(open(f)) for f in sys.argv[1:]); sys.exit(a[\"widgets\"] != b[\"widgets\"] or a[\"positionX\"] != b[\"positionX\"])" "$NT/swaync-config.json" "$NT/cfg/swaync/config.json"'
check "swaync gets the Remanso style" eval 'NOTI es && grep -qx -- "-s" "$NT/swaync-args" && grep -qx "$NT/cfg/swaync/style.css" "$NT/swaync-args"'
check "a broken config still starts the notifications" eval 'cp "$NT/cfg/swaync/config.json" "$NT/bueno"; echo "{ roto" > "$NT/cfg/swaync/config.json"; NOTI es; r=$?; mv "$NT/bueno" "$NT/cfg/swaync/config.json"; (( r == 0 )) && grep -qx "$NT/cfg/swaync/config.json" "$NT/swaync-args"'
check "Hyprland starts the notifications in the system language" eval 'grep -q "UserScripts/notificaciones.sh\"," "$W/repo/config/hypr/base/startup.lua" && ! grep -qE "^ *\"swaync\",$" "$W/repo/config/hypr/base/startup.lua"'
check "the doctor says how to start them" grep -q '"~/.config/hypr/UserScripts/notificaciones.sh &"' "$W/repo/bin/remanso"
check "refreshing the bar brings the notifications back in the system language" eval 'grep -q "/notificaciones.sh" "$W/repo/config/hypr/scripts/Refresh.sh" && ! grep -qE "^ *swaync( |$)" "$W/repo/config/hypr/scripts/Refresh.sh"'
# The bar's bell can wake swaync up through D-Bus (systemd starts swaync.service): that one speaks the language too
# shellcheck disable=SC2034  # se usa dentro de eval
NU="$W/repo/config/systemd/user/swaync.service"
check "notifications woken up by the bar also speak the system language" eval 'grep -qx "ExecStart=%h/.config/hypr/UserScripts/notificaciones.sh" "$NU" && grep -qx "Type=dbus" "$NU" && grep -qx "BusName=org.freedesktop.Notifications" "$NU"'
nhome
check "install brings the notifications service, without turning it on by hand" eval 'setup && test -s "$C/systemd/user/swaync.service" && ! grep -q "enable.*swaync" "$W/repo/install.sh"'
nhome
check "install brings the world table" eval 'setup && test -s "$C/alejodots/mundos.json"'
nhome
check "a dry run installs no fonts" eval 'run install.sh --dry-run --no-packages --lang en && [[ ! -e "$H/.local/share/fonts" ]]'

echo "Fedora"
NH=500   # "Calendar notes" reuses NH as a folder: nhome needs a number again
FT="$W/repo/installer/packages-fedora.txt"
check "every program has a Fedora name" eval 'ok=1; for p in $(grep -v "^#" "$W/repo/installer/packages.txt") intel-media-driver bibata-cursor-theme-bin flat-remix flat-remix-gtk; do
  [[ "$(grep -v "^#" "$FT" | awk -v p="$p" "\$1 == p" | wc -l)" == 1 ]] || { echo "sin nombre: $p" >> "$W/fedora-nombres.log"; ok=0; }; done; (( ok ))'
# A Fedora: the real programs without pacman (nor dnf, rpm, rpm-ostree), the fakes of $W/bin, and
# $W/fd with a dnf and an rpm that only know the packages listed in $HOME/.rpm. Its sudo says yes.
mkdir -p "$W/fb" "$W/fd" "$W/fs" "$W/fo" "$W/fa" "$W/fw"
IFS=: read -ra _dirs <<< "$PATH"
for d in "${_dirs[@]}"; do for x in "$d"/*; do n="${x##*/}"
  [[ -x "$x" && ! -e "$W/fb/$n" && $n != pacman* && $n != dnf* && $n != rpm* && $n != yay && $n != paru && $n != powerprofilesctl ]] && ln -s "$x" "$W/fb/$n"; done; done
for x in "$W/bin"/*; do [[ ${x##*/} == pacman ]] || ln -sf "$x" "$W/fb/"; done
printf '#!/bin/bash\necho "$*" >> "$HOME/sudo.log"\n' > "$W/fs/sudo"
cat > "$W/fd/rpm" <<'S'
#!/bin/bash
[[ $1 == -q ]] || exit 0; shift; r=0
for p in "$@"; do [[ $p == -* ]] && continue; grep -qx -- "$p" "$HOME/.rpm" 2>/dev/null || { echo "package $p is not installed"; r=1; }; done; exit $r
S
printf '#!/bin/bash\necho "$*" >> "$HOME/dnf.log"\n[[ $1 == copr && -e "$HOME/.sin-copr" ]] && exit 1\nexit 0\n' > "$W/fd/dnf"
printf '#!/bin/bash\nexit 0\n' > "$W/fo/rpm-ostree"; printf '#!/bin/bash\nexit 0\n' > "$W/fw/sway"
cat > "$W/fa/pacman" <<'S'
#!/bin/bash
case "$1" in -T) [[ $2 == swaync ]] && { echo swaync; exit 127; }; exit 0 ;; *) exit 0 ;; esac
S
chmod +x "$W/fd"/* "$W/fs"/* "$W/fo"/* "$W/fw"/* "$W/fa"/*
# shellcheck disable=SC2034  # used inside the eval strings below
FEDPATH="$W/fs:$W/fd:$W/fb"
# Downloads: small archives in $W/dl served by a fake curl (no network), with their own table
mkdir -p "$W/dl/src/jb" "$W/dl/src/fq" "$W/dl/src/bi/Bibata-Modern-Ice" "$W/dl/src/fr/flat-remix-1/Flat-Remix-Blue-Dark" "$W/dl/src/fr/flat-remix-1/Flat-Remix-Blue-Light" \
  "$W/dl/src/gt/flat-remix-gtk-1/themes/Flat-Remix-GTK-Blue-Dark" "$W/dl/src/gt/flat-remix-gtk-1/themes/Flat-Remix-GTK-Blue-Light"
echo f > "$W/dl/src/jb/JetBrainsMonoNerdFont-Regular.ttf"; echo f > "$W/dl/src/fq/FantasqueSansMNerdFontMono-Regular.ttf"
for d in bi/Bibata-Modern-Ice fr/flat-remix-1/Flat-Remix-Blue-Dark fr/flat-remix-1/Flat-Remix-Blue-Light gt/flat-remix-gtk-1/themes/Flat-Remix-GTK-Blue-Dark gt/flat-remix-gtk-1/themes/Flat-Remix-GTK-Blue-Light; do echo t > "$W/dl/src/$d/index.theme"; done
tar -cJf "$W/dl/jb.tar.xz" -C "$W/dl/src/jb" .; tar -cJf "$W/dl/fq.tar.xz" -C "$W/dl/src/fq" .; tar -cJf "$W/dl/bi.tar.xz" -C "$W/dl/src/bi" .
tar -czf "$W/dl/fr.tar.gz" -C "$W/dl/src/fr" .; tar -czf "$W/dl/gt.tar.gz" -C "$W/dl/src/gt" .
sm() { sha256sum "$W/dl/$1" | cut -c1-64; }
{ echo "ttf-jetbrains-mono-nerd https://x.invalid/jb.tar.xz $(sm jb.tar.xz) fonts JetBrainsMonoNerdFont*.ttf"
  echo "ttf-fantasque-nerd https://x.invalid/fq.tar.xz $(sm fq.tar.xz) fonts FantasqueSansMNerdFont*.ttf"
  echo "bibata-cursor-theme-bin https://x.invalid/bi.tar.xz $(sm bi.tar.xz) icons Bibata-Modern-Ice"
  echo "flat-remix https://x.invalid/fr.tar.gz $(sm fr.tar.gz) icons Flat-Remix-Blue-Dark Flat-Remix-Blue-Light"
  echo "flat-remix-gtk https://x.invalid/gt.tar.gz $(sm gt.tar.gz) themes Flat-Remix-GTK-Blue-Dark Flat-Remix-GTK-Blue-Light"; } > "$W/dl/tabla.txt"
sed "s/^bibata-cursor-theme-bin \(\S*\) \S*/bibata-cursor-theme-bin \1 $(printf '0%.0s' {1..64})/" "$W/dl/tabla.txt" > "$W/dl/tabla-mala.txt"
cat > "$W/fd/curl" <<S
#!/bin/bash
echo "\$*" >> "\$HOME/curl.log"; [[ -e "\$HOME/sin-red" ]] && exit 6
o=""; while (( \$# )); do [[ \$1 == -o ]] && { o="\$2"; shift; }; u="\$1"; shift; done
[[ -n "\$o" && -f "$W/dl/\${u##*/}" ]] && cp "$W/dl/\${u##*/}" "\$o"
S
printf '#!/bin/bash\nexit 0\n' > "$W/fd/fc-list"; printf '#!/bin/bash\nexit 0\n' > "$W/fd/fc-cache"; chmod +x "$W/fd/curl" "$W/fd/fc-list" "$W/fd/fc-cache"
DESC() { local tabla="$1"; shift; env -i HOME="$H" PROC="$W/proc" PATH="$FEDPATH" LANG=C.UTF-8 DESCARGAS_FEDORA="$tabla" bash -c 'set -euo pipefail; AQUI="$1"; shift; source "$AQUI/installer/fedora.sh"
  t() { printf "%s" "$2"; }; paso() { :; }; ojo() { echo "! $*"; }; desc=("$@"); fedora_descargas' _ "$W/repo" "$@" >"$LOG" 2>&1; }
fed()  { local p="$1"; shift; env -i HOME="$H" PROC="$W/proc" PATH="$p" LANG=C.UTF-8 USER=tester XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="${FSYS:-$W/sys}" DESCARGAS_FEDORA="$W/dl/tabla.txt" VCONSOLE="$H/.vconsole" bash "$W/repo/install.sh" "$@" </dev/null >"$LOG" 2>&1; }
fedt() { local w="$1" p="$2"; shift 2; printf '%s\n' "$w" | env -i HOME="$H" PROC="$W/proc" PATH="$p" LANG=C.UTF-8 USER=tester TERM=dumb SHELL=/bin/bash XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="${FSYS:-$W/sys}" DESCARGAS_FEDORA="$W/dl/tabla.txt" script -qec "bash $W/repo/install.sh $*" /dev/null >"$LOG" 2>&1; }
todos() { grep -v '^#' "$FT" | awk 'NF > 1 { for (i = 2; i <= NF; i++) print $i }' | grep -v '^[-@]' | cut -d'|' -f1; }
linea() { grep -m1 "^dnf install" "$H/sudo.log" 2>/dev/null; }
nhome
check "Fedora asks for the Fedora names of what is missing" eval 'fedt s "$FEDPATH" --lang en; l="$(linea)"; c=1; for r in sdegler/hyprland alebastr/sway-extras yselkowitz/nwg-shell; do grep -qx "dnf copr enable -y $r" "$H/sudo.log" 2>/dev/null || c=0; done
  (( c )) && [[ " $l " == *" python3-pillow "* && " $l " == *" SwayNotificationCenter "* && " $l " != *" python-pillow "* && " $l " != *" swaync "* && $l != *@* ]]'
nhome; touch "$H/.sin-copr"
check "a Fedora without the COPR plugin gets it before the repos" eval 'fedt s "$FEDPATH" --lang en; [[ "$(grep -nE "^dnf (install dnf5-plugins|copr enable)" "$H/sudo.log" | head -2 | cut -d: -f2 | tr "\n" "|")" == "dnf install dnf5-plugins|dnf copr enable -y sdegler/hyprland|" ]]'
nhome; todos | grep -vx SwayNotificationCenter > "$H/.rpm"
check "Fedora only asks for what is missing" eval 'fed "$FEDPATH" --lang en; [[ "$(linea)" == "dnf install SwayNotificationCenter" ]] && ! grep -q copr "$H/sudo.log"'
nhome; todos | grep -vxE "ffmpeg-free|power-profiles-daemon" > "$H/.rpm"; printf 'ffmpeg\ntuned-ppd\n' >> "$H/.rpm"
check "an installed alternative counts (RPM Fusion's ffmpeg, Fedora's tuned-ppd)" eval 'fed "$FEDPATH" --lang en; [[ -z "$(linea)" ]] && [[ -f "$C/hypr/hyprland.lua" ]]'
mkdir -p "$W/fsv"; printf '#!/bin/bash\necho "$*" >> "$HOME/systemctl.log"\n[[ $1 == is-enabled || $1 == is-active || $2 == is-enabled || $2 == is-active ]] && exit 1\nexit 0\n' > "$W/fsv/systemctl"; chmod +x "$W/fsv/systemctl"
nhome; todos | grep -vx power-profiles-daemon > "$H/.rpm"; echo tuned-ppd >> "$H/.rpm"
check "Fedora with tuned-ppd turns tuned-ppd on, not power-profiles-daemon" eval 'fed "$W/fsv:$FEDPATH" --lang en; grep -qx "systemctl enable --now tuned-ppd" "$H/sudo.log" && ! grep -q power-profiles-daemon "$H/sudo.log"'
nhome; todos > "$H/.rpm"
check "Fedora with power-profiles-daemon keeps turning it on" eval 'fed "$W/fsv:$FEDPATH" --lang en; grep -qx "systemctl enable --now power-profiles-daemon" "$H/sudo.log" && ! grep -q tuned-ppd "$H/sudo.log"'
nhome
check "Fedora gets mate-polkit, not the COPR password window that needs an old Qt" eval 'fedt s "$FEDPATH" --lang en; l="$(linea)"; [[ " $l " == *" mate-polkit "* && " $l " != *" hyprpolkitagent "* ]]'
AGP() { env -i PYTHONDONTWRITEBYTECODE=1 HOME="$W/am" PATH="$PATH" LANG=C.UTF-8 python3 - "$W/repo/bin/remanso" "$1" >"$LOG" 2>&1 <<'S'
import importlib.machinery, sys
m = importlib.machinery.SourceFileLoader("remanso", sys.argv[1]).load_module()
m.corre = lambda *a, limite=8: "" if a[0] == "pgrep" and a[-1] == sys.argv[2][:15] else None
sys.exit(0 if m.agente_polkit() else 1)
S
}
check "remanso doctor sees Fedora's password window running" AGP polkit-mate-authentication-agent-1
check "remanso doctor still sees hyprpolkitagent" AGP hyprpolkitagent
check "remanso doctor says so when no password window runs" eval '! AGP nada'
nhome
check "nothing installed asks for the first alternative" eval 'fedt s "$FEDPATH" --lang en; l="$(linea)"; [[ " $l " == *" ffmpeg-free "* && " $l " == *" power-profiles-daemon "* && $l != *"|"* ]]'
nhome; todos > "$H/.rpm"
check "Fedora with everything installed asks nothing and installs" eval 'fed "$FEDPATH" --lang en && ! grep -q "^dnf" "$H/sudo.log" 2>/dev/null && [[ -f "$C/hypr/hyprland.lua" ]]'
check "Fedora does not upgrade the whole system" eval '! grep -qE "^(dnf (upgrade|update)|pacman)" "$H/sudo.log" 2>/dev/null'
nhome
check "saying no to the extra repos stops before touching home" eval 'fedt n "$FEDPATH" --lang en; [[ ! -s "$H/sudo.log" ]] && grep -q "sdegler/hyprland" "$LOG" && [[ ! -e "$C/hypr" ]]'
nhome
check "without a terminal the extra repos are not enabled" eval '! fed "$FEDPATH" --lang en && ! grep -q copr "$H/sudo.log" 2>/dev/null && [[ ! -e "$C/hypr" ]]'
nhome
check "Fedora dry run calls no sudo" eval 'fed "$FEDPATH" --dry-run --lang en; [[ ! -e "$H/sudo.log" ]] && grep -q SwayNotificationCenter "$LOG"'
FSYS="$W/intel-sys"; mkdir -p "$FSYS/class/drm/card0/device"; echo 0x8086 > "$FSYS/class/drm/card0/device/vendor"
nhome; todos > "$H/.rpm"
check "RPM Fusion only after its own yes" eval 'fedt "" "$FEDPATH" --lang en; ! grep -q rpmfusion "$H/sudo.log" 2>/dev/null && grep -q "RPM Fusion" "$LOG"'
nhome; todos > "$H/.rpm"
check "a yes to RPM Fusion installs the Intel video driver" eval 'fedt s "$FEDPATH" --lang en; grep -q "rpmfusion-nonfree-release" "$H/sudo.log" && grep -qx "dnf install intel-media-driver" "$H/sudo.log"'
unset FSYS
nhome
check "Fedora Atomic is refused clearly" eval '! fed "$W/fo:$FEDPATH" --lang en && grep -q rpm-ostree "$LOG" && [[ ! -e "$H/sudo.log" && ! -e "$C/hypr" ]]'
DESCTTY() { local tabla="$1"; shift; printf -v q ' %q' "$W/repo" "$@"; env -i HOME="$H" PROC="$W/proc" PATH="$FEDPATH" LANG=C.UTF-8 DESCARGAS_FEDORA="$tabla" script -qec "bash -c 'set -euo pipefail; AQUI=\"\$1\"; shift; source \"\$AQUI/installer/fedora.sh\"; t() { printf \"%s\" \"\$2\"; }; paso() { :; }; ojo() { echo \"! \$*\"; }; desc=(\"\$@\"); fedora_descargas' _$q" /dev/null >"$LOG" 2>&1; }
nhome
check "an unknown distribution is refused, naming the ones that work" eval '! fed "$W/fs:$W/fb" --lang en && grep -q Fedora "$LOG" && grep -q CachyOS "$LOG" && [[ ! -e "$C/hypr" ]]'
nhome
check "--no-packages works on any distribution" eval 'fed "$W/fs:$W/fb" --no-packages --lang en && [[ -f "$C/hypr/hyprland.lua" ]]'
nhome; todos > "$H/.rpm"
check "Fedora Sway users are told about the bar" eval 'fed "$W/fw:$FEDPATH" --lang en && grep -qi "sway" "$LOG" && grep -q waybar "$LOG"'
nhome
check "downloads land in the home folder" eval 'DESC "$W/dl/tabla.txt" ttf-jetbrains-mono-nerd ttf-fantasque-nerd bibata-cursor-theme-bin flat-remix flat-remix-gtk &&
  [[ -f "$H/.icons/Bibata-Modern-Ice/index.theme" && -f "$H/.icons/Flat-Remix-Blue-Light/index.theme" && -f "$H/.themes/Flat-Remix-GTK-Blue-Dark/index.theme" ]] &&
  [[ -f "$H/.local/share/fonts/JetBrainsMonoNerdFont-Regular.ttf" && -f "$H/.local/share/fonts/FantasqueSansMNerdFontMono-Regular.ttf" ]]'
nhome
check "a wrong checksum installs nothing of it" eval 'DESC "$W/dl/tabla-mala.txt" bibata-cursor-theme-bin flat-remix && [[ ! -e "$H/.icons/Bibata-Modern-Ice" && -d "$H/.icons/Flat-Remix-Blue-Dark" ]] && grep -q "bibata-cursor-theme-bin" "$LOG"'
nhome; touch "$H/sin-red"
check "no network warns and goes on" eval 'DESC "$W/dl/tabla.txt" bibata-cursor-theme-bin flat-remix && [[ ! -e "$H/.icons" || -z "$(ls -A "$H/.icons")" ]] && [[ $(grep -c "^!" "$LOG") == 2 ]]'
nhome; mkdir -p "$H/.local/share/fonts"; echo mia > "$H/.local/share/fonts/JetBrainsMonoNerdFont-Bold.ttf"
check "fonts already there are not downloaded again" eval 'DESC "$W/dl/tabla.txt" ttf-jetbrains-mono-nerd && [[ ! -e "$H/curl.log" ]]'
nhome
check "each download says what it brings and how many are left" eval 'mkdir -p "$H/.local/share/fonts"; : > "$H/.local/share/fonts/JetBrainsMonoNerdFont-Regular.ttf"; DESC "$W/dl/tabla.txt" ttf-jetbrains-mono-nerd bibata-cursor-theme-bin flat-remix && grep -q "(1/2) bibata-cursor-theme-bin" "$LOG" && grep -q "(2/2) flat-remix" "$LOG" && ! grep -q "ttf-jetbrains" "$LOG"'
nhome
check "downloads show a progress bar in a terminal" eval 'DESCTTY "$W/dl/tabla.txt" bibata-cursor-theme-bin && grep -q -- "--progress-bar" "$H/curl.log"'
nhome
check "without a terminal downloads stay quiet" eval 'DESC "$W/dl/tabla.txt" bibata-cursor-theme-bin && grep -q -- "-fsSL" "$H/curl.log" && ! grep -q -- "--progress-bar" "$H/curl.log"'
# One-line installer on Fedora: no git yet, so it asks dnf for it
mkdir -p "$W/fbn"; for x in "$W/fb"/*; do [[ ${x##*/} == git ]] || ln -s "$(readlink "$x")" "$W/fbn/${x##*/}"; done
nhome; echo s > "$H/yes"
check "the one-line installer runs on Fedora" eval 'env -i HOME="$H" PROC="$W/proc" PATH="$W/fs:$W/fd:$W/fbn" LANG=C.UTF-8 REMANSO_TTY="$H/yes" bash -c "bash -s < \"\$0\"" "$W/repo/instalar.sh" >"$LOG" 2>&1
  grep -qx "dnf install -y git" "$H/sudo.log" && ! grep -q "pacman" "$LOG"'
nhome
check "the one-line installer refuses Fedora Atomic" eval '! env -i HOME="$H" PROC="$W/proc" PATH="$W/fo:$W/ib:$W/fs:$W/fd:$W/fb" LANG=C.UTF-8 REMANSO_TTY="$H/yes" bash -c "bash -s < \"\$0\"" "$W/repo/instalar.sh" >"$LOG" 2>&1 && grep -q rpm-ostree "$LOG" && [[ ! -e "$H/calls" ]]'
check "cleaning on Fedora uses dnf without asking a password, and pacman's cleaner stays" eval 'grep -q "sudo -n dnf clean packages" "$W/repo/config/hypr/scripts/SystemClean.sh" && grep -q "paccache -r -k2" "$W/repo/config/hypr/scripts/SystemClean.sh"'
check "the shortcut help does not say pacman" not grep -qi pacman "$W/repo/config/hypr/scripts/KeyHints.sh"
OH="$W/ocr"; mkdir -p "$OH/cfg/hypr/UserScripts" "$OH/arch" "$OH/fed"; cp "$W/repo/config/hypr/UserScripts/lang.sh" "$OH/cfg/hypr/UserScripts/"
for d in arch fed; do printf '#!/bin/bash\nexit 0\n' > "$OH/$d/notify-send"; printf '#!/bin/bash\nread -r l; printf "%%s" "$l" > "$HOME/copiado"\n' > "$OH/$d/wl-copy"; ln -s "$(command -v rm)" "$OH/$d/rm"; done
printf '#!/bin/bash\n' > "$OH/arch/pacman"; printf '#!/bin/bash\n' > "$OH/fed/dnf"; chmod +x "$OH"/*/*
OCR() { rm -f "$OH/copiado"; env -i HOME="$OH" XDG_CONFIG_HOME="$OH/cfg" PATH="$OH/$1" LANG=C.UTF-8 "$BASH" "$W/repo/config/hypr/scripts/ScreenOCR.sh" </dev/null >"$LOG" 2>&1; cat "$OH/copiado" 2>/dev/null; }
check "the OCR hint gives the dnf command on Fedora" eval '[[ "$(OCR fed)" == "sudo dnf install tesseract tesseract-langpack-eng tesseract-langpack-spa" ]]'
check "the OCR hint keeps the pacman command on Arch" eval '[[ "$(OCR arch)" == "sudo pacman -S tesseract tesseract-data-eng tesseract-data-spa" ]]'
# Power profile: powerprofilesctl when there is one, the same D-Bus interface (tuned-ppd) when not
PE="$W/pe"; mkdir -p "$PE/con" "$PE/sin" "$PE/h"
printf '#!/bin/bash\necho "$*" >> "$HOME/ppc.log"; [[ $1 == get ]] && echo balanced; exit 0\n' > "$PE/con/powerprofilesctl"
cat > "$PE/sin/busctl" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/busctl.log"; [[ -e "$HOME/sin-dbus" ]] && exit 1
[[ $1 == get-property ]] && echo 's "power-saver"'; exit 0
S
chmod +x "$PE"/*/*
PERF() { local d="$1"; shift; env -i HOME="$PE/h" PATH="$PE/$d:$W/fb" LANG=C.UTF-8 bash "$W/repo/config/hypr/UserScripts/perfil-energia.sh" "$@" 2>>"$LOG"; }
check "power profile: powerprofilesctl is used when there is one" eval 'rm -f "$PE/h/"*.log; [[ "$(PERF con get)" == balanced ]] && PERF con set power-saver && grep -qx "set power-saver" "$PE/h/ppc.log"'
check "power profile: without it, tuned-ppd is read and set over D-Bus" eval 'rm -f "$PE/h/"*.log; [[ "$(PERF sin get)" == power-saver ]] && PERF sin set balanced &&
  grep -qx "set-property org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles ActiveProfile s balanced" "$PE/h/busctl.log"'
check "power profile: no service gives no answer and an error" eval 'touch "$PE/h/sin-dbus"; o="$(PERF sin get)"; r=$?; rm -f "$PE/h/sin-dbus"; [[ -z "$o" && $r != 0 ]]'
check "the four that use the power profile go through perfil-energia.sh" eval 'c=1; for f in config/hypr/scripts/AutoPowerProfile.sh config/hypr/UserScripts/heavy-work-mode.sh config/hypr/UserScripts/heat-monitor.py bin/remanso; do grep -q "perfil-energia.sh" "$W/repo/$f" || c=0; done
  (( ${c:-1} )) && ! grep -qE "^[^#]*powerprofilesctl (get|set)" "$W/repo/config/hypr/scripts/AutoPowerProfile.sh" "$W/repo/config/hypr/UserScripts/heavy-work-mode.sh"'
nhome
check "Arch asks the same as before" eval 'env -i HOME="$H" PROC="$W/proc" PATH="$W/fa:$W/fs:$W/bin:$PATH" LANG=C.UTF-8 USER=tester XDG_RUNTIME_DIR="$W/run" PERFIL=generico SYSFS="$W/sys" VCONSOLE="$H/.vconsole" bash "$W/repo/install.sh" --lang en </dev/null >"$LOG" 2>&1
  [[ "$(grep pacman "$H/sudo.log" | tr "\n" "|")" == "pacman -Syu|pacman -S --needed swaync|" ]]'

# Polish & personalization additions: remanso tema, mundos.custom.json, btop theme, wlogout glass, Pestana, Fondos, panel toggle
nhome; if setup; then
  check "remanso theme shows current mode" eval 'A theme && grep -q "Theme: Dark" "$LOG" && grep -q "remanso theme \[light|dark|toggle\]" "$LOG"'
  check "remanso theme rejects an invalid word" eval 'A theme sepia; [[ $? == 2 ]] && grep -q "Usage: remanso theme" "$LOG"'
  check "remanso theme dark stays calm when already dark" eval 'echo oscuro > "$C/alejodots/mode"; A theme dark && grep -q "Already in dark mode." "$LOG"'
  check "remanso theme light toggles mode via wallpaper-theme.py" eval 'echo oscuro > "$C/alejodots/mode"; echo "{\"image\": \"\"}" > "$C/alejodots/colors.json"; A theme light && grep -qx claro "$C/alejodots/mode" && grep -q "Theme: Light" "$LOG"'
  check "remanso tema alternar toggles back to dark" eval 'echo claro > "$C/alejodots/mode"; echo es > "$C/alejodots/language"; A tema alternar && grep -qx oscuro "$C/alejodots/mode" && grep -q "Tema: Oscuro" "$LOG"; echo en > "$C/alejodots/language"'
fi
MU2() { env -i HOME="$W/mu2" XDG_CONFIG_HOME="$W/mu2/cfg" XDG_CACHE_HOME="$W/mu2/cache" PYTHONDONTWRITEBYTECODE=1 python3 -I -c "
import importlib.util as u, json, sys; from pathlib import Path
s = u.spec_from_file_location('t', sys.argv[1]); t = u.module_from_spec(s); s.loader.exec_module(t)
$1" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" "$MT"; }
mkdir -p "$W/mu2/cfg/alejodots" "$W/mu2/cache"
cp "$MT" "$W/mu2/cfg/alejodots/mundos.json"
check "mundos.custom.json merges and overrides mundos.json" eval 'printf "{\"mio.jpg\":{\"es\":{\"nombre\":\"Mi lugar\",\"frase\":\"Silencio.\"},\"en\":{\"nombre\":\"My place\",\"frase\":\"Silence.\"}},\"01-sunset.jpg\":{\"es\":{\"nombre\":\"Otro\",\"frase\":\"Otro.\"},\"en\":{\"nombre\":\"Other\",\"frase\":\"Other.\"}}}" > "$W/mu2/cfg/alejodots/mundos.custom.json"; MU2 "
m1 = t.mundo(\"/x/mio.jpg\", t.TEMA / \"mundos.json\")
m2 = t.mundo(\"/x/01-sunset.jpg\", t.TEMA / \"mundos.json\")
m3 = t.mundo(\"/x/07-sea.jpg\", t.TEMA / \"mundos.json\")
sys.exit(not (m1[\"es\"][\"nombre\"] == \"Mi lugar\" and m2[\"es\"][\"nombre\"] == \"Otro\" and m3 is not None))"'
check "broken mundos.custom.json is ignored safely" eval 'echo "{ roto" > "$W/mu2/cfg/alejodots/mundos.custom.json"; MU2 "sys.exit(t.mundo(\"/x/07-sea.jpg\", t.TEMA / \"mundos.json\") is None)"'
check "wallpaper-theme.py generates btop/themes/remanso.theme with hex colors" MU2 "
import re
t.generar(t.paleta_hc(210, .06), '/x/07-sea.jpg', 'oscuro')
txt = (t.CFG / 'btop/themes/remanso.theme').read_text()
vals = re.findall(r'^theme\[[a-z_]+\]=\"(#[0-9a-fA-F]{6})\"$', txt, re.M)
sys.exit(not ('theme[main_bg]=' in txt and 'theme[cpu_box]=' in txt and 'theme[process_end]=' in txt and len(vals) >= 30))"
check "wlogout Spanish layout has 6 entries and style uses Inter and glass" eval '[[ $(grep -c "\"label\"" "$W/repo/config/wlogout/layout.es") -eq 6 ]] && grep -q "font-family: \"Inter\"" "$W/repo/config/wlogout/style.css" && grep -q "@vidrio" "$W/repo/config/wlogout/style.css"'
check "Pestana uses dense glass and Instrument Serif" eval 'q="$W/repo/config/quickshell/alejo/pestana/Pestana.qml"; grep -q "Tema.vidrioDenso" "$q" && grep -q "Tema.bordeVidrio" "$q" && grep -q "Tema.serif" "$q"'
check "Fondos shows localized world and panel has light/dark toggle" eval 'grep -q "elegidoMundo" "$W/repo/config/quickshell/alejo/fondos/Fondos.qml" && grep -q "wallpaper-theme.py" "$W/repo/config/quickshell/panel/shell.qml" && grep -q "Modo claro" "$W/repo/config/quickshell/panel/shell.qml"'
# Dynamic Island upgrades & Personalizar.qml
IH2="$W/isla2"; IU2="$IH2/cfg/hypr/UserScripts"; IQ2="$IH2/cfg/quickshell/alejo"
mkdir -p "$IH2/bin" "$IU2" "$IH2/cfg/alejodots" "$IQ2"
cp "$W/repo/config/hypr/UserScripts/isla.sh" "$IU2/"
cat > "$IH2/bin/qs" <<'S'
#!/bin/bash
echo "$*" >> "$HOME/qs"
S
printf '#!/bin/bash\n[[ -e "$HOME/corre" ]]\n' > "$IH2/bin/pgrep"
printf '#!/bin/bash\n[[ $1 == -f ]] && shift\nexec "$@"\n' > "$IH2/bin/setsid"
printf '#!/bin/bash\necho %s\n' "'[{\"name\":\"eDP-1\",\"focused\":true}]'" > "$IH2/bin/hyprctl"
chmod +x "$IH2/bin"/*
ISLA2() { env -i HOME="$IH2" PATH="$IH2/bin:$PATH" XDG_CONFIG_HOME="$IH2/cfg" LANG=C.UTF-8 bash "$IU2/isla.sh" "$@" </dev/null >"$LOG" 2>&1; }
check "isla estado sends valid JSON with title, text and icon" eval 'rm -f "$IH2/qs"; echo equilibrado > "$IH2/cfg/alejodots/effects"; touch "$IH2/corre"; ISLA2 estado "Ambiente: Noche" "Luz cálida" "X" && grep -q "\"tipo\":\"estado\"" "$IH2/qs" && grep -q "\"titulo\":\"Ambiente: Noche\"" "$IH2/qs" && grep -q "\"texto\":\"Luz cálida\"" "$IH2/qs" && grep -q "\"icono\":\"X\"" "$IH2/qs"'
check "isla grabacion sends valid JSON and refuses Saver" eval 'rm -f "$IH2/qs"; echo equilibrado > "$IH2/cfg/alejodots/effects"; touch "$IH2/corre"; ISLA2 grabacion fin "rec.mp4" && grep -q "\"tipo\":\"grabacion\"" "$IH2/qs" && grep -q "\"estado\":\"fin\"" "$IH2/qs" && grep -q "\"archivo\":\"rec.mp4\"" "$IH2/qs" && rm -f "$IH2/qs" && echo ahorro > "$IH2/cfg/alejodots/effects" && not ISLA2 grabacion inicio && test ! -e "$IH2/qs"'
check "Isla.qml is interactive, expandable, and keeps Remanso glass" eval 'q="$W/repo/config/quickshell/alejo/isla/Isla.qml"; grep -q "mask: Region { item: pildora }" "$q" && grep -q "expandida" "$q" && grep -q "grabacion" "$q" && grep -q "estado" "$q" && grep -q "Tema.vidrio" "$q" && grep -q "Tema.bordeVidrio" "$q"'
check "Personalizar.qml exists, uses glass + serif, and alejo lists customize" eval 'q="$W/repo/config/quickshell/alejo/personalizar/Personalizar.qml"; test -s "$q" && grep -q "Tema.vidrioDenso" "$q" && grep -q "Tema.serif" "$q" && grep -q "\"personalizar\"" "$W/repo/config/quickshell/alejo/shell.qml" && A && grep -q "remanso customize" "$LOG"'
# Fastfetch preset, SUPER + comma shortcut, and first-boot welcome
check "Fastfetch Remanso preset is valid JSON and logo exists" eval 'python3 -m json.tool "$W/repo/config/fastfetch/config.jsonc" >/dev/null && test -s "$W/repo/config/fastfetch/remanso-logo.txt" && grep -q "remanso-logo.txt" "$W/repo/config/fastfetch/config.jsonc"'
check "fastfetch-mundo.sh is executable and reports effects" eval 'test -x "$W/repo/config/hypr/UserScripts/fastfetch-mundo.sh" && [[ -n "$(env -i HOME="$W/ef" XDG_CONFIG_HOME="$W/ef/cfg" bash "$W/repo/config/hypr/UserScripts/fastfetch-mundo.sh" efectos)" ]]'
check "SUPER + comma opens remanso personalizar and is translated" eval 'grep -q "bind(\"SUPER\", \"comma\", exec_cmd(\"\$HOME/.local/bin/remanso personalizar\")" "$W/repo/config/hypr/alejo/keybinds.lua" && grep -q "\"Customize Remanso\": \"Personalizar Remanso\"" "$W/repo/config/hypr/UserScripts/shortcuts.es.json"'
check "bienvenida.sh creates its marker once and stays quiet on second run" eval 'BV="$W/bv"; mkdir -p "$BV/state"; env -i HOME="$BV" XDG_CONFIG_HOME="$BV/cfg" XDG_STATE_HOME="$BV/state" PATH="$W/bin:$PATH" bash "$W/repo/config/hypr/UserScripts/bienvenida.sh" && test -e "$BV/state/alejodots/bienvenida" && env -i HOME="$BV" XDG_CONFIG_HOME="$BV/cfg" XDG_STATE_HOME="$BV/state" PATH="$W/bin:$PATH" bash "$W/repo/config/hypr/UserScripts/bienvenida.sh"'
# Unified Quickshell bar + Dynamic Island
check "quickshell/barra files exist without blur, infinite animations, or OutBack" eval 'BD="$W/repo/config/quickshell/barra"; for f in qmldir TemaBarra.qml EstadoSistema.qml EspejoCam.qml shell.qml; do test -s "$BD/$f" || exit 1; done; ! grep -rqE "backdrop|FastBlur|MultiEffect|Animation\.Infinite|Easing\.OutBack" "$BD"'
check "barra.sh picks waybar on Saver and isla on Balanced when qs exists" eval 'BR="$W/barra"; mkdir -p "$BR/bin" "$BR/cfg/alejodots" "$BR/cfg/hypr/UserScripts" "$BR/cfg/quickshell/barra"; cp "$W/repo/config/hypr/UserScripts/barra.sh" "$BR/cfg/hypr/UserScripts/"; cp "$W/repo/config/hypr/UserScripts/lang.sh" "$BR/cfg/hypr/UserScripts/"; : > "$BR/cfg/quickshell/barra/shell.qml"; printf "#!/bin/bash\nexit 0\n" > "$BR/bin/qs"; chmod +x "$BR/bin/qs" "$BR/cfg/hypr/UserScripts/barra.sh"; BSH() { env -i HOME="$BR" XDG_CONFIG_HOME="$BR/cfg" PATH="$BR/bin:$PATH" LANG=C.UTF-8 bash "$BR/cfg/hypr/UserScripts/barra.sh" "$@"; }; echo ahorro > "$BR/cfg/alejodots/effects"; [[ "$(BSH modo)" == waybar ]] && echo equilibrado > "$BR/cfg/alejodots/effects"; [[ "$(BSH modo)" == isla ]] && echo waybar > "$BR/cfg/alejodots/bar"; [[ "$(BSH modo)" == waybar ]]'
check "remanso barra/bar reports status, writes preference, and rejects unknown args" eval 'BH="$W/barcli"; mkdir -p "$BH/cfg/alejodots" "$BH/bin"; env -i HOME="$BH" XDG_CONFIG_HOME="$BH/cfg" PATH="$BH/bin:$PATH" LANG=en_US.UTF-8 python3 "$W/repo/bin/remanso" bar waybar >/dev/null && [[ "$(cat "$BH/cfg/alejodots/bar")" == waybar ]] && env -i HOME="$BH" XDG_CONFIG_HOME="$BH/cfg" PATH="$BH/bin:$PATH" LANG=en_US.UTF-8 python3 "$W/repo/bin/remanso" bar island >/dev/null && [[ "$(cat "$BH/cfg/alejodots/bar")" == isla ]] && env -i HOME="$BH" XDG_CONFIG_HOME="$BH/cfg" PATH="$BH/bin:$PATH" LANG=en_US.UTF-8 python3 "$W/repo/bin/remanso" bar >/dev/null && ! env -i HOME="$BH" XDG_CONFIG_HOME="$BH/cfg" PATH="$BH/bin:$PATH" LANG=en_US.UTF-8 python3 "$W/repo/bin/remanso" bar invalid >/dev/null 2>&1'
check "quickshell/barra has all 4 Hub tabs, DropArea, keyboard OSD, and panel.sh/keybinds integration" eval 'q="$W/repo/config/quickshell/barra/shell.qml"; grep -q "\"ahora\"" "$q" && grep -q "\"bandeja\"" "$q" && grep -q "\"control\"" "$q" && grep -q "\"calendario\"" "$q" && grep -q "DropArea" "$q" && grep -q "activelayout" "$q" && grep -q "quickshell/barra" "$W/repo/config/hypr/UserScripts/panel.sh" && grep -q "bind(\"SUPER SHIFT\", \"I\", exec_cmd(\"\$HOME/.config/hypr/UserScripts/isla.sh abrir bandeja\")" "$W/repo/config/hypr/alejo/keybinds.lua" && grep -q "\"Open Dynamic Island shelf\"" "$W/repo/config/hypr/UserScripts/shortcuts.es.json"'
check "quickshell/barra v2 supports Notch styles, on-demand mirror, and URI-list copy" eval 'BD="$W/repo/config/quickshell/barra"; grep -q "QtMultimedia" "$BD/EspejoCam.qml" && grep -q "bar-style" "$BD/TemaBarra.qml" && grep -q "notch-vidrio" "$BD/TemaBarra.qml" && grep -q "bar-weather" "$BD/TemaBarra.qml" && grep -q "bar-hover" "$BD/TemaBarra.qml" && grep -q "text/uri-list" "$BD/EstadoSistema.qml" && grep -q "bar-style" "$W/repo/config/quickshell/alejo/personalizar/Personalizar.qml"'
# Desktop cohesion: fontconfig, unified launcher, native power menu, color picker, synced lyrics, palettes, opacity, SDDM
check "fontconfig/conf.d/50-remanso.conf is valid XML and maps Remanso fonts" eval 'f="$W/repo/config/fontconfig/conf.d/50-remanso.conf"; python3 -c "import xml.etree.ElementTree as ET, sys; ET.parse(sys.argv[1])" "$f" && grep -q "Inter" "$f" && grep -q "JetBrainsMono Nerd Font" "$f" && ! test -e "$W/repo/config/fontconfig/fonts.conf"'
check "Lanzador, Sesion, and Cuentagotas exist, are wired in alejo/shell.qml, and use no forbidden effects" eval 'AD="$W/repo/config/quickshell/alejo"; for f in lanzador/Lanzador.qml sesion/Sesion.qml cuentagotas/Cuentagotas.qml; do test -s "$AD/$f" || exit 1; done; grep -q "\"lanzador\"" "$AD/agua.qml" && grep -q "\"sesion\"" "$AD/shell.qml" && grep -q "\"cuentagotas\"" "$AD/shell.qml" && ! grep -rqE "backdrop|FastBlur|MultiEffect|QtQuick\.Effects|Animation\.Infinite|Easing\.OutBack" "$AD"'
check "opacidad-ventana.sh is executable and SUPER+O / SUPER ALT+K are bound and translated" eval 'test -x "$W/repo/config/hypr/UserScripts/opacidad-ventana.sh" && grep -q "window.set_prop" "$W/repo/config/hypr/UserScripts/opacidad-ventana.sh" && grep -q "bind(\"SUPER\", \"O\"" "$W/repo/config/hypr/alejo/keybinds.lua" && grep -q "bind(\"SUPER ALT\", \"K\"" "$W/repo/config/hypr/alejo/keybinds.lua" && grep -q "\"Toggle active window opacity step\"" "$W/repo/config/hypr/UserScripts/shortcuts.es.json" && grep -q "\"Color picker with loupe\"" "$W/repo/config/hypr/UserScripts/shortcuts.es.json"'
check "remanso paleta/palette reports status, sets palette, and rejects invalid args" eval 'PL="$W/palcli"; mkdir -p "$PL/cfg/alejodots" "$PL/bin"; env -i HOME="$PL" XDG_CONFIG_HOME="$PL/cfg" PATH="$PL/bin:$PATH" LANG=en_US.UTF-8 python3 "$W/repo/bin/remanso" palette glacier >/dev/null && [[ "$(tr -d "[:space:]" < "$PL/cfg/alejodots/palette")" == glaciar ]] && [[ "$(env -i HOME="$PL" XDG_CONFIG_HOME="$PL/cfg" PATH="$PL/bin:$PATH" LANG=en_US.UTF-8 python3 "$W/repo/bin/remanso" palette)" == glaciar ]] && ! env -i HOME="$PL" XDG_CONFIG_HOME="$PL/cfg" PATH="$PL/bin:$PATH" LANG=en_US.UTF-8 python3 "$W/repo/bin/remanso" palette invalid >/dev/null 2>&1'
check "wallpaper-theme.py applies curated palette and restores wallpaper mode" eval 'PT="$W/pal"; mkdir -p "$PT/cfg/alejodots" "$PT/cfg/hypr/UserScripts" "$PT/cfg/waybar/wallust" "$PT/cfg/rofi/wallust" "$PT/cfg/swaync" "$PT/cfg/kitty" "$PT/cfg/btop/themes"; env -i HOME="$PT" XDG_CONFIG_HOME="$PT/cfg" PATH="$W/bin:$PATH" python3 "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" --palette ciruela && [[ "$(tr -d "[:space:]" < "$PT/cfg/alejodots/palette")" == ciruela ]] && grep -q "\"fondo\": \"$(grep -A3 "\"ciruela\": {" "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" | grep -om1 "#[0-9a-f]\{6\}")\"" "$PT/cfg/alejodots/colors.json" && env -i HOME="$PT" XDG_CONFIG_HOME="$PT/cfg" PATH="$W/bin:$PATH" python3 "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" --palette fondo && [[ "$(tr -d "[:space:]" < "$PT/cfg/alejodots/palette")" == fondo ]]'
check "every palette reads well: contrast 4.5 or more, in dark and light" python3 - "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" <<'S'
import importlib.machinery, sys
sys.dont_write_bytecode = True
m = importlib.machinery.SourceFileLoader("wt", sys.argv[1]).load_module()
def luz(x):
    v = [int(x[i:i+2], 16) / 255 for i in (1, 3, 5)]
    v = [c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in v]
    return .2126*v[0] + .7152*v[1] + .0722*v[2]
def contraste(a, b):
    a, b = sorted((luz(a), luz(b)), reverse=True)
    return (a + .05) / (b + .05)
malas = [(n, modo, k) for n, q in m.PALETAS.items() for modo, p in q.items()
         for k, f in [(k, "fondo") for k in ("texto", "texto2", "acento", "acento2", "alerta", "aviso", "bien")] + [("sobre_acento", "acento")]
         if contraste(p[k], p[f]) < 4.5]
print(malas)
sys.exit(bool(malas) or set(m.PALETA_NOMBRES) != set(m.PALETAS) | {"fondo"})
S
check "no palette from other projects is left" eval '! grep -rqiE "catppuccin|gruvbox|everforest|rose-pine|tokyo" "$W/repo/config/hypr" "$W/repo/config/waybar" "$W/repo/config/quickshell" "$W/repo/bin" "$W/repo/CREDITS.md"'
check "quickshell/barra supports on-demand synced lyrics via lrclib.net" eval 'grep -q "lrclib.net" "$W/repo/config/quickshell/barra/EstadoSistema.qml" && grep -q "toggleLetras" "$W/repo/config/quickshell/barra/shell.qml"'
check "SDDM Remanso theme and installer exist without blur or personal leaks" eval 'SD="$W/repo/sddm/remanso"; for f in Main.qml metadata.desktop theme.conf background.png; do test -s "$SD/$f" || exit 1; done; test -x "$W/repo/installer/sddm-remanso.sh" && bash -n "$W/repo/installer/sddm-remanso.sh" && ! grep -rqE "backdrop|FastBlur|MultiEffect|QtQuick\.Effects|Animation\.Infinite|Easing\.OutBack" "$SD"'
check "behavior polish: swaync right, layer rules, snap, workspace tracking, kitty sync" eval 'python3 -c "import json,sys; c=json.load(open(sys.argv[1])); sys.exit(c[\"positionX\"]!=\"right\" or c[\"control-center-height\"]>680)" "$W/repo/config/swaync/config.json" && grep -q "alejo-cuentagotas" "$W/repo/config/hypr/alejo/layer_rules.lua" && grep -q "initial_workspace_tracking = 2" "$W/repo/config/hypr/alejo/settings.lua" && grep -q "snap = {" "$W/repo/config/hypr/alejo/settings.lua" && grep -qx "sync_to_monitor yes" "$W/repo/config/kitty/alejo.conf" && ! grep -Eq "^(background_opacity|cursor_trail) " "$W/repo/config/kitty/alejo.conf"'
check "the Island lets a paused song go, seeks once on release, and takes you to the window that plays" eval 'q="$W/repo/config/quickshell/barra"; grep -q "EstadoSistema.player && EstadoSistema.musicaViva" "$q/shell.qml" && grep -q "id: pausaLarga; interval: 8000" "$q/EstadoSistema.qml" && [[ "$(grep -c "p.seek(" "$q/shell.qml")" == 1 ]] && grep -A3 "onReleased: e => {" "$q/shell.qml" | grep -q "p.seek(" && grep -q "ventanas: ToplevelManager.toplevels" "$q/EstadoSistema.qml" && grep -q "irAlReproductor()" "$q/shell.qml"'
check "a screenshot shows its thumbnail and skips the old notice; without the thumbnail, the notice is still there" eval 'CT="$W/captura"; mkdir -p "$CT/bin" "$CT/cfg/hypr" "$CT/cfg/quickshell"; cp -r "$W/repo/config/hypr/scripts" "$W/repo/config/hypr/UserScripts" "$CT/cfg/hypr/"; cp -r "$W/repo/config/quickshell/alejo" "$CT/cfg/quickshell/"
  for c in hyprctl wl-copy slurp pw-play paplay xdg-user-dir pgrep; do printf "#!/bin/sh\nexit 1\n" > "$CT/bin/$c"; done; printf "#!/bin/sh\necho foto\n" > "$CT/bin/grim"; printf "#!/bin/sh\ncat > /dev/null\n" > "$CT/bin/wl-copy"
  printf "#!/bin/sh\necho \"\$ALEJO_ABRIR \$ALEJO_CAPTURA\" >> \"\$HOME/qs.log\"\n" > "$CT/bin/qs"; printf "#!/bin/sh\necho aviso >> \"\$HOME/aviso.log\"\n" > "$CT/bin/notify-send"; chmod +x "$CT/bin"/*
  CAP() { env -i HOME="$CT" XDG_CONFIG_HOME="$CT/cfg" XDG_RUNTIME_DIR="$W/run" PATH="$CT/bin:/usr/bin:/bin" bash "$CT/cfg/hypr/scripts/ScreenShot.sh" --now >/dev/null 2>&1; }
  CAP; for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s "$CT/qs.log" ]] && break; sleep 0.2; done
  grep -q "^captura $CT/.*\.png$" "$CT/qs.log" && [[ ! -e "$CT/aviso.log" ]] && rm -r "$CT/cfg/quickshell/alejo/captura" && CAP && grep -q aviso "$CT/aviso.log"'
check "screenshots: Esc leaves nothing, the active window keeps its name, and the quick one is not saved" eval '(cp -r "$W/repo/config/quickshell/alejo/captura" "$CT/cfg/quickshell/alejo/"; SH() { env -i HOME="$CT" XDG_CONFIG_HOME="$CT/cfg" XDG_RUNTIME_DIR="$W/run" PATH="$CT/bin:/usr/bin:/bin" TMPDIR="$CT/tmp" bash "$CT/cfg/hypr/scripts/ScreenShot.sh" "$@" >/dev/null 2>&1; }; SS="$CT/Pictures/Screenshots"; mkdir -p "$CT/tmp"; ANTES="$(ls "$SS" | wc -l)"
  SH --area && [[ "$(ls "$SS" | wc -l)" == "$ANTES" ]] || exit 1
  printf "#!/bin/sh\necho \"1,2 3x4\"\n" > "$CT/bin/slurp"; SH --swappy; [[ "$(ls "$SS" | wc -l)" == "$ANTES" && "$(ls "$CT/tmp" | wc -l)" == 1 ]] || exit 1
  SH --active; [[ $? == 1 && "$(ls "$SS" | wc -l)" == "$ANTES" ]] || exit 1
  jq -nc "{at: [5, 6], size: [70, 80], class: \"org.kde/x y\"}" > "$CT/ventana"; printf "#!/bin/sh\ncat \"\$HOME/ventana\"\n" > "$CT/bin/hyprctl"; SH --active; ls "$SS" | grep -q "_org.kdexy.png$")'
check "to the phone: the thumbnail offers it only with LocalSend, which opens with the file" eval 'AC="$W/celular"; mkdir -p "$AC/bin" "$AC/no"; SC="$W/repo/config/hypr/UserScripts/al-celular.sh"; echo foto > "$AC/una foto.png"
  for c in bash setsid; do ln -sf "$(command -v $c)" "$AC/no/$c"; ln -sf "$(command -v $c)" "$AC/bin/$c"; done; printf "#!/bin/bash\necho \"\$#:\$1\" >> \"\$HOME/ls.log\"\n" > "$AC/bin/localsend"; chmod +x "$AC/bin/localsend"
  CEL() { env -i HOME="$AC" PATH="$1" "$BASH" "$SC" "${@:2}" >/dev/null 2>&1; }
  ! CEL "$AC/no" --hay && CEL "$AC/bin" --hay && ! CEL "$AC/bin" "$AC/no-existe.png" && [[ ! -e "$AC/ls.log" ]] && CEL "$AC/bin" "$AC/una foto.png" || exit 1
  for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s "$AC/ls.log" ]] && break; sleep 0.2; done; grep -qx "1:$AC/una foto.png" "$AC/ls.log" && grep -q "visible: cap.hayCelular" "$W/repo/config/quickshell/alejo/captura/Captura.qml"'
check "to the phone: if LocalSend was open on another workspace, it takes you to its window" eval 'AC="$W/celular2"; mkdir -p "$AC/bin"; echo foto > "$AC/f.png"
  for c in bash setsid jq sleep; do ln -sf "$(command -v $c)" "$AC/bin/$c"; done; printf "#!/bin/bash\nexit 0\n" > "$AC/bin/localsend"
  echo "[{\"address\":\"0xaaa\",\"class\":\"kitty\"},{\"address\":\"0xbbb\",\"class\":\"org.localsend.localsend_app\"}]" > "$AC/ventanas.json"
  printf "%s\n" "#!/bin/bash" "if [[ \$1 == clients ]]; then echo \"\$(<\"\$HOME/ventanas.json\")\"; else echo \"\$*\" >> \"\$HOME/foco.log\"; fi" > "$AC/bin/hyprctl"; chmod +x "$AC/bin/localsend" "$AC/bin/hyprctl"
  env -i HOME="$AC" PATH="$AC/bin" "$BASH" "$W/repo/config/hypr/UserScripts/al-celular.sh" "$AC/f.png" >/dev/null 2>&1
  [[ "$(cat "$AC/foco.log")" == "dispatch hl.dsp.focus({ window = \"address:0xbbb\" })" ]]'
check "the rhythm bars next to the song move in steps, so a song does not redraw the bar on every frame" eval 'b="$(sed -n "/id: eqBars/,/^            }/p" "$W/repo/config/quickshell/barra/shell.qml")"; grep -q "interval: 260" <<<"$b" && ! grep -qE "Behavior|Animation" <<<"$b"'
check "the charger notice waits for every charger to be read, and UPower only nudges it" eval 'q="$W/repo/config/quickshell/barra"; grep -q "acs.every(a => a in sys._acs)" "$q/EstadoSistema.qml" && grep -q "on_EnBateriaChanged: refrescar()" "$q/EstadoSistema.qml" && grep -q "UPower.onBattery" "$q/PiezaCargador.qml"'
check "minimize stack and Dynamic Island submap OSD are wired and translated" eval 'test -x "$W/repo/config/hypr/UserScripts/minimizar-ventana.sh" && grep -q "bind(\"SUPER CTRL\", \"M\"" "$W/repo/config/hypr/alejo/keybinds.lua" && grep -q "bind(\"SUPER CTRL SHIFT\", \"M\"" "$W/repo/config/hypr/alejo/keybinds.lua" && grep -q "\"Minimize window to stack\"" "$W/repo/config/hypr/UserScripts/shortcuts.es.json" && grep -q "ev.name === \"submap\"" "$W/repo/config/quickshell/barra/shell.qml"'
check "video-inspired features: per-app mixer, clipboard filters, QuickNotes QML, optional UI sounds" eval 'grep -q "sink-inputs" "$W/repo/config/quickshell/barra/EstadoSistema.qml" && grep -q "cargarMixer" "$W/repo/config/quickshell/barra/shell.qml" && grep -q "clipFiltro" "$W/repo/config/quickshell/alejo/lanzador/Lanzador.qml" && test -s "$W/repo/config/quickshell/alejo/notas/Notas.qml" && grep -q "\"notas\"" "$W/repo/config/quickshell/alejo/shell.qml" && grep -q "Notas.qml" "$W/repo/config/hypr/scripts/QuickNotes.sh" && test -x "$W/repo/config/hypr/UserScripts/sonido-ui.sh" && grep -q "ui-sounds" "$W/repo/config/quickshell/alejo/personalizar/Personalizar.qml"'
check "shell-theme.zsh, yazi/theme.toml, and cava/themes/remanso are generated dynamically" eval 'SH="$W/sh"; mkdir -p "$SH/cfg/alejodots" "$SH/cfg/yazi" "$SH/cfg/cava/themes" "$SH/cfg/waybar/wallust" "$SH/cfg/rofi/wallust" "$SH/cfg/swaync" "$SH/cfg/kitty" "$SH/cfg/btop/themes"; env -i HOME="$SH" XDG_CONFIG_HOME="$SH/cfg" PATH="$W/bin:$PATH" python3 "$W/repo/config/hypr/UserScripts/wallpaper-theme.py" --palette nocturno && grep -q "FZF_DEFAULT_OPTS=" "$SH/cfg/alejodots/shell-theme.zsh" && python3 -c "import tomllib,sys; tomllib.load(open(sys.argv[1],\"rb\"))" "$SH/cfg/yazi/theme.toml" && grep -q "gradient_count = 6" "$SH/cfg/cava/themes/remanso"'
check "obsidian cursor script, Island rhythm bars, and Plymouth Remanso theme exist and are valid" eval 'test -x "$W/repo/config/hypr/UserScripts/cursor.sh" && bash -n "$W/repo/config/hypr/UserScripts/cursor.sh" && grep -q "cursorOscuroOn" "$W/repo/config/quickshell/alejo/personalizar/Personalizar.qml" && grep -q "eqBars" "$W/repo/config/quickshell/barra/shell.qml" && test -s "$W/repo/plymouth/remanso/remanso.plymouth" && test -s "$W/repo/plymouth/remanso/remanso.script" && test -s "$W/repo/plymouth/remanso/wordmark.png" && test -s "$W/repo/plymouth/remanso/dot.png" && test -x "$W/repo/installer/plymouth-remanso.sh" && bash -n "$W/repo/installer/plymouth-remanso.sh"'

echo "Bar probe"
# Los planes B de la barra y su búsqueda de archivos, sacados tal cual de SondaPartes.js y corridos con sh, sin Quickshell
SD="$W/sonda"; mkdir -p "$SD/bin" "$SD/sys/class/video4linux/video0/device/driver" "$SD/sys/module/uvcvideo" "$SD/sys/bus/usb/drivers/uvcvideo" \
  "$SD/sys/class/video4linux/video2" "$SD/sys/class/hwmon/hwmon1" "$SD/sys/class/hwmon/hwmon2" "$SD/sys/class/power_supply/BAT0" \
  "$SD/sys/class/power_supply/ADP1" "$SD/sys/class/power_supply/hidpp_battery_0" "$SD/sys/class/backlight/intel" "$SD/sys/class/net/wlan0" \
  "$SD/sys/class/net/lo" "$SD/proc/asound/card0/pcm0c/sub0"
ln -s "$SD/sys/module/uvcvideo" "$SD/sys/bus/usb/drivers/uvcvideo/module"; rmdir "$SD/sys/class/video4linux/video0/device/driver"
ln -s "$SD/sys/bus/usb/drivers/uvcvideo" "$SD/sys/class/video4linux/video0/device/driver"; echo 0 > "$SD/sys/module/uvcvideo/refcnt"
echo acpitz > "$SD/sys/class/hwmon/hwmon1/name"; echo coretemp > "$SD/sys/class/hwmon/hwmon2/name"
echo Battery > "$SD/sys/class/power_supply/BAT0/type"; echo Mains > "$SD/sys/class/power_supply/ADP1/type"
echo Battery > "$SD/sys/class/power_supply/hidpp_battery_0/type"; echo Device > "$SD/sys/class/power_supply/hidpp_battery_0/scope"   # la del mouse no cuenta
echo 10 > "$SD/sys/class/backlight/intel/brightness"; echo up > "$SD/sys/class/net/wlan0/operstate"; echo unknown > "$SD/sys/class/net/lo/operstate"
echo 'state: CLOSED' > "$SD/proc/asound/card0/pcm0c/sub0/status"
falso_sd() { printf '#!/bin/sh\necho "%s $*" >> "%s/llamadas"\n%s\n' "$1" "$SD" "$2" > "$SD/bin/$1"; chmod +x "$SD/bin/$1"; }
falso_sd fuser 'exit 1'
node -e 'const fs = require("fs"), vm = require("vm"), d = process.argv[2];
  const p = vm.runInNewContext(fs.readFileSync(process.argv[1], "utf8").replace(/^\.pragma library\n/, "") + ";({ sonido, red, bluetooth, descubre, camaras: camarasSinContador([\"/dev/video2\"]) })");
  for (const [k, v] of Object.entries(p)) fs.writeFileSync(`${d}/${k}.sh`, v);' "$W/repo/config/quickshell/barra/SondaPartes.js" "$SD"
PARTE() { rm -f "$SD/llamadas"; env -i HOME="$SD" PATH="${RUTA:-$SD/bin:/usr/bin:/bin}" SYSFS="$SD/sys" PROCFS="$SD/proc" LANG=C.UTF-8 timeout 20 sh "$SD/$1.sh" 2>/dev/null; }
check "the bar finds which files to read: temperature, battery, charger, brightness, mic and each camera" eval 'o="$(PARTE descubre)"
  grep -qx "temp=$SD/sys/class/hwmon/hwmon2/temp1_input" <<<"$o" && grep -qx "bat=$SD/sys/class/power_supply/BAT0/capacity" <<<"$o" \
  && grep -qx "ac=$SD/sys/class/power_supply/ADP1/online" <<<"$o" && ! grep -q hidpp <<<"$o" && grep -qx "bri=$SD/sys/class/backlight/intel" <<<"$o" \
  && grep -qx "mic=$SD/proc/asound/card0/pcm0c/sub0/status" <<<"$o" && grep -qx "cam=$SD/sys/class/video4linux/video0/device/driver/module/refcnt" <<<"$o" \
  && grep -qx "camf=/dev/video2" <<<"$o" && ! test -e "$SD/llamadas"'
mkdir -p "$SD/sys/class/net/enp3s0/device" "$SD/sys/class/net/virbr0" "$SD/sys/class/net/wlan0/device"
check "it also finds the cables, not the virtual ones nor Wi-Fi" eval 'o="$(PARTE descubre)"; [[ "$(grep "^cable=" <<<"$o")" == "cable=$SD/sys/class/net/enp3s0/operstate" ]]'
check "a camera whose driver has no count is checked with fuser, only that one" eval '[[ "$(PARTE camaras)" == cam_fuser=0 && "$(cat "$SD/llamadas")" == "fuser /dev/video2" ]]'
falso_sd pamixer 'case "$1" in --get-volume) echo 37;; --get-mute) echo true;; esac'
falso_sd pactl 'case "$1" in get-default-sink) echo falsa.salida;; list) printf "Sink #1\n\tName: falsa.salida\n\tDescription: Altavoz falso\n";; esac'
check "without PipeWire behind its piece, the sound is asked with pamixer and pactl, description included" \
  eval '[[ "$(PARTE sonido)" == $'"'"'vol=37\nmute=1\nsink_nom=falsa.salida\nsink_desc=Altavoz falso'"'"' ]]'
falso_sd nmcli 'case "$*" in "radio wifi") echo enabled;; *TYPE,STATE*) printf "ethernet:unavailable:\nwifi:connected:RedFalsa\n";; *ACTIVE,SIGNAL*) printf "no:30\nyes:71\n";; esac'
check "without NetworkManager behind its piece, the network is asked with nmcli" \
  eval '[[ "$(PARTE red)" == $'"'"'net_tipo=wifi\nnet_nom=RedFalsa\nnet_sig=71\nwifi_on=1'"'"' ]]'
# Sin nmcli de verdad: solo lo que ese trozo usa, en una carpeta aparte
mkdir -p "$SD/minimo"; for c in sh timeout basename dirname cat tr awk; do ln -sf "$(command -v "$c")" "$SD/minimo/$c"; done
check "and without nmcli, from /sys/class/net" eval 'rm "$SD/bin/nmcli"; [[ "$(RUTA="$SD/minimo" PARTE red)" == $'"'"'net_tipo=wifi\nnet_nom=wlan0\nnet_sig=0\nwifi_on=1'"'"' ]]'
falso_sd bluetoothctl 'printf "Controller 00:00 falso\n\tPowered: yes\n"'
check "without BlueZ behind its piece, Bluetooth is asked with bluetoothctl" eval '[[ "$(PARTE bluetooth)" == bt_on=1 ]]'
falso_sd bluetoothctl 'exec sleep 1000'   # sin bluetoothd no responde nunca
check "a bluetoothctl that never answers is cut in a few seconds" eval 'a=$SECONDS; o="$(PARTE bluetooth)"; [[ "$o" == bt_on=0 ]] && (( SECONDS - a <= 5 ))'
check "every word the bar shows follows your language (no text fixed in Spanish or English)" \
  eval '! grep -nE "text: *\"[^\"]*[a-zA-Záéíóúñ]{3,}[^\"]*\"" "$W/repo/config/quickshell/barra/"*.qml | grep -v "\"CPU \"" | grep -vF "\"\u"'   # los íconos son \u…

echo "Cursor, login and boot screens"
CU="$W/cursor"; mkdir -p "$CU/bin" "$CU/cfg/alejodots" "$CU/.icons/Bibata-Modern-Classic/cursors"
printf '#!/bin/sh\necho "$*" >> "%s/hyprctl.log"\n' "$CU" > "$CU/bin/hyprctl"; printf '#!/bin/sh\nexit 0\n' > "$CU/bin/gsettings"; chmod +x "$CU/bin/hyprctl" "$CU/bin/gsettings"
CUR() { rm -f "$CU/hyprctl.log"; env -i HOME="$CU" XDG_CONFIG_HOME="$CU/cfg" PATH="$CU/bin:$PATH" LANG=C.UTF-8 "$@" bash "$W/repo/config/hypr/UserScripts/cursor.sh" aplicar </dev/null >"$LOG" 2>&1; }
check "the dark cursor you chose comes back when you log in again" eval 'echo oscuro > "$CU/cfg/alejodots/cursor"; CUR && grep -qx "setcursor Bibata-Modern-Classic 24" "$CU/hyprctl.log"'
check "without a choice, login keeps the cursor from the environment" eval 'rm -f "$CU/cfg/alejodots/cursor"; CUR HYPRCURSOR_THEME=Mio && grep -qx "setcursor Mio 24" "$CU/hyprctl.log"'
check "Hyprland applies the saved cursor at login" eval 'grep -q "UserScripts/cursor.sh.* aplicar" "$W/repo/config/hypr/base/startup.lua" && ! grep -q "hyprctl setcursor" "$W/repo/config/hypr/base/startup.lua"'

SR="$W/sddm-raiz"; mkdir -p "$SR/etc"; printf '[General]\nNumlock=on\n[Theme]\nCurrent=breeze\n' > "$SR/etc/sddm.conf"
# shellcheck disable=SC2120  # los argumentos (--quitar…) llegan dentro de eval
SDDM() { env -i HOME="$W" PATH="$PATH" LANG=C.UTF-8 REMANSO_RAIZ="$SR" REMANSO_MONITORES="${SMON:-$W/sddm-monitors.lua}" bash "$W/repo/installer/sddm-remanso.sh" "$@" </dev/null >"$LOG" 2>&1; }
# The screens of the login screen, as on the desktop: an Xsetup made from monitors.lua (X starts them all at 1280x720, one over the other)
cat > "$W/sddm-monitors.lua" <<'S'
-- Generated by nwg-displays. Do not edit manually.
hl.monitor({
    output = "eDP-1",
    mode = "1366x768@60.06",
    position = "3286x0",
    scale = 1.0,
    vrr = 0
})
hl.monitor({
    output = "HDMI-A-1",
    mode = "1920x1080@60.0",
    position = "2206x0",
    scale = 1,
    vrr = 0,
    transform = 1
})
S
SX="$W/sddm-x"; mkdir -p "$SX"
cat > "$SX/xrandr" <<'S'
#!/bin/sh
if [ "$1" = --query ]; then for o in $(cat "$XR/salidas"); do echo "$o connected 1280x720+0+0 (normal left inverted right x axis y axis) 300mm x 170mm"; done; echo "VGA-1 disconnected (normal left inverted right x axis y axis)"; exit 0; fi
echo "$*" >> "$XR/xrandr.log"
case "$*" in *--mode*) [ -e "$XR/sin-modo" ] && exit 1 ;; esac
exit 0
S
chmod +x "$SX/xrandr"
XSET() { rm -f "$SX/xrandr.log"; echo "$1" > "$SX/salidas"; env -i PATH="$SX:/usr/bin:/bin" XR="$SX" sh "$SR/usr/share/sddm/themes/remanso/Xsetup" >/dev/null 2>&1; }
check "the login screen theme installs and turns on" eval 'SDDM && test -s "$SR/usr/share/sddm/themes/remanso/Main.qml" && grep -qx "Current=remanso" "$SR/etc/sddm.conf.d/remanso.conf" && grep -qx "Current=remanso" "$SR/etc/sddm.conf"'
check "the login screen sets its screens with its own Xsetup" eval 'SDDM && test -x "$SR/usr/share/sddm/themes/remanso/Xsetup" && grep -qx "\[X11\]" "$SR/etc/sddm.conf.d/remanso.conf" && grep -qx "DisplayCommand=/usr/share/sddm/themes/remanso/Xsetup" "$SR/etc/sddm.conf.d/remanso.conf" && sh -n "$SR/usr/share/sddm/themes/remanso/Xsetup"'
check "login Xsetup: each screen with its mode, its turn and its place, the laptop as main (X names, from 0)" eval 'XSET "eDP-1 HDMI-1"; [[ $(wc -l < "$SX/xrandr.log") == 1 ]] && grep -q -- "--output eDP-1 --mode 1366x768 --pos 1080x0 --rotate normal --primary" "$SX/xrandr.log" && grep -q -- "--output HDMI-1 --mode 1920x1080 --pos 0x0 --rotate left" "$SX/xrandr.log"'
check "login Xsetup: a screen that is not plugged in is left out" eval 'XSET "eDP-1"; grep -q -- "--output eDP-1 --mode 1366x768" "$SX/xrandr.log" && ! grep -q HDMI "$SX/xrandr.log"'
check "login Xsetup: if X does not know the mode, each screen still gets its own" eval 'touch "$SX/sin-modo"; XSET "eDP-1 HDMI-1"; rm -f "$SX/sin-modo"; tail -1 "$SX/xrandr.log" | grep -q -- "--output eDP-1 --auto --pos 1080x0 --rotate normal --primary" && tail -1 "$SX/xrandr.log" | grep -q -- "--output HDMI-1 --auto --pos 0x0 --rotate left"'
check "login Xsetup without monitors.lua: the laptop is main and the others go to its right" eval 'SMON="$W/no-hay.lua" SDDM && XSET "HDMI-1 eDP-1"; grep -q -- "--output eDP-1 --auto --primary" "$SX/xrandr.log" && grep -q -- "--output HDMI-1 --auto --right-of eDP-1" "$SX/xrandr.log"'
LUA() { printf '%s\n' "$@" > "$W/sddm-otro.lua"; SMON="$W/sddm-otro.lua" SDDM; }
check "login Xsetup: names X does not have still get side by side, the laptop as main" eval 'LUA "hl.monitor({ output = \"DP-9\", mode = \"1920x1080@60\", position = \"0x0\", scale = 1 })"; XSET "eDP-1 HDMI-1"; grep -q -- "--output eDP-1 --auto --primary" "$SX/xrandr.log" && grep -q -- "--output HDMI-1 --auto --right-of eDP-1" "$SX/xrandr.log"'
check "login Xsetup: a plugged screen that monitors.lua does not list goes to the right of the others" eval 'SDDM && XSET "eDP-1 HDMI-1 DP-1"; grep -q -- "--output DP-1 --auto --right-of eDP-1" "$SX/xrandr.log"'
check "login Xsetup: screens with position auto go side by side, not one over the other" eval 'LUA "hl.monitor({ output = \"eDP-1\", mode = \"1366x768@60\", position = \"auto\", scale = 1 })" "hl.monitor({ output = \"HDMI-A-1\", mode = \"1920x1080@60\", position = \"auto\", scale = 1 })"; XSET "eDP-1 HDMI-1"; grep -q -- "--output eDP-1 --mode 1366x768 --pos 0x0" "$SX/xrandr.log" && grep -q -- "--output HDMI-1 --mode 1920x1080 --pos 1366x0" "$SX/xrandr.log"'
check "login Xsetup: a screen named by its description cannot break the script (it runs as root)" eval 'LUA "hl.monitor({ output = \"desc:LG Electronics LG ULTRAGEAR (0x0001A2B3) \$(touch $W/pwned)\", mode = \"1920x1080@60\", position = \"0x0\", scale = 1 })"; sh -n "$SR/usr/share/sddm/themes/remanso/Xsetup" && XSET "eDP-1 HDMI-1"; ! test -e "$W/pwned" && grep -q -- "--output eDP-1 --auto --primary" "$SX/xrandr.log"'
check "login Xsetup: with the lid closed and a monitor, the laptop screen goes off and the monitor is main" eval 'SDDM; mkdir -p "$SR/proc/acpi/button/lid/LID0"; echo "state:      closed" > "$SR/proc/acpi/button/lid/LID0/state"; XSET "eDP-1 HDMI-1"; rm -r "$SR/proc"; grep -q -- "--output eDP-1 --off" "$SX/xrandr.log" && grep -q -- "--output HDMI-1 --mode 1920x1080 --pos 0x0 --rotate left --primary" "$SX/xrandr.log" && ! grep -q -- "eDP-1 --mode" "$SX/xrandr.log"'
check "login Xsetup: with the lid closed and no monitor, the laptop stays on" eval 'SDDM; mkdir -p "$SR/proc/acpi/button/lid/LID0"; echo "state:      closed" > "$SR/proc/acpi/button/lid/LID0/state"; XSET "eDP-1"; rm -r "$SR/proc"; grep -q -- "--output eDP-1 --mode 1366x768" "$SX/xrandr.log" && ! grep -q -- "--off" "$SX/xrandr.log"'
check "login Xsetup: it keeps running what the system ran before (another DisplayCommand, like NVIDIA's)" eval 'printf "[X11]\nDisplayCommand=/opt/nvidia-xsetup.sh\n" > "$SR/etc/sddm.conf.d/10-nvidia.conf"; SDDM; r=0; grep -q "/opt/nvidia-xsetup.sh" "$SR/usr/share/sddm/themes/remanso/Xsetup" || r=1; rm "$SR/etc/sddm.conf.d/10-nvidia.conf"; SDDM; (( r == 0 )) && ! grep -q nvidia "$SR/usr/share/sddm/themes/remanso/Xsetup"'
check "login Xsetup: without another one, it runs the distro Xsetup, the admin one in /etc first" eval 'SDDM; a=$(grep -n "/etc/sddm/Xsetup" "$SR/usr/share/sddm/themes/remanso/Xsetup" | cut -d: -f1); b=$(grep -n "/usr/share/sddm/scripts/Xsetup" "$SR/usr/share/sddm/themes/remanso/Xsetup" | cut -d: -f1); [[ -n $a && -n $b ]] && (( a <= b )) && [[ $(grep "/etc/sddm/Xsetup" "$SR/usr/share/sddm/themes/remanso/Xsetup") == *"/etc/sddm/Xsetup "*"/usr/share/sddm/scripts/Xsetup"* ]]'
check "the login card shows on every screen (with no window manager one screen can cover another, and a click there takes the keyboard)" eval '! grep -q "root.principal" "$W/repo/sddm/remanso/Main.qml" && ! grep -q "primaryScreen" "$W/repo/sddm/remanso/Main.qml"'
check "taking it off brings back the login screen you had" eval 'SDDM --quitar && ! test -e "$SR/usr/share/sddm/themes/remanso" && ! test -e "$SR/etc/sddm.conf.d/remanso.conf" && grep -qx "Current=breeze" "$SR/etc/sddm.conf" && grep -qx "Numlock=on" "$SR/etc/sddm.conf"'

PR="$W/ply-raiz"; mkdir -p "$PR/bin"; echo bgrt > "$PR/tema"
printf '#!/bin/sh\nif [ $# -eq 0 ]; then cat "%s/tema"; exit 0; fi\necho "$*" >> "%s/pst.log"\nfor a in "$@"; do case "$a" in -*) ;; *) echo "$a" > "%s/tema";; esac; done\n' "$PR" "$PR" "$PR" > "$PR/bin/plymouth-set-default-theme"; chmod +x "$PR/bin/plymouth-set-default-theme"
PLY() { env -i HOME="$W" PATH="$PR/bin:$PATH" LANG=C.UTF-8 REMANSO_RAIZ="$PR" bash "$W/repo/installer/plymouth-remanso.sh" "$@" </dev/null >"$LOG" 2>&1; }
check "the boot screen theme installs and turns on" eval 'PLY && test -s "$PR/usr/share/plymouth/themes/remanso/remanso.script" && [[ "$(cat "$PR/tema")" == remanso ]]'
check "taking it off brings back the boot screen you had" eval 'PLY --quitar && [[ "$(cat "$PR/tema")" == bgrt ]] && tail -1 "$PR/pst.log" | grep -qx -- "-R bgrt" && ! test -e "$PR/usr/share/plymouth/themes/remanso"'

printf '\n%s passed, %s failed\n' "$OK" "$BAD"
# La portada dice cuántas pruebas pasan: guarda la última corrida que pasó entera (fuera de git)
(( BAD == 0 )) && printf '%s\n' "$OK" > "$(dirname "$0")/.ultima-corrida"
(( BAD == 0 ))
