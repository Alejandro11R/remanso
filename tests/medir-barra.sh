#!/usr/bin/env bash
# Mide cuánto procesador gasta la barra en reposo: el proceso qs y todo lo que lanza (campos 14-17 de /proc/<pid>/stat).
# Uso: bash tests/medir-barra.sh [segundos]            la barra de tu sesión (la que está corriendo)
#      bash tests/medir-barra.sh --aparte [segundos]   la barra de este repo en un sway sin pantalla, aparte de tu sesión:
#                                                      sin ventanas en tu escritorio, pero escuchando tu PipeWire, tu bus de
#                                                      sesión y tu swaync (solo lee), como la barra de verdad; sin tu chip
#      MEDIR_CONFIG=<carpeta quickshell> ...           otra copia (por ejemplo la de un commit viejo) para comparar
# No se exige en las pruebas: depende de la máquina. Sirve para comparar antes y después en el mismo equipo.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APARTE=0; [[ "${1:-}" == --aparte ]] && { APARTE=1; shift; }
SEG="${1:-120}"
hz="$(getconf CLK_TCK)"
uso() { awk '{print $14 + $15 + $16 + $17}' "/proc/$1/stat"; }

if (( ! APARTE )); then
  pid="$(pgrep -f '^qs -p .*quickshell/barra$' | head -n1)"
  [[ -n "$pid" ]] || { echo "No hay una barra corriendo en tu sesión"; exit 1; }
  a="$(uso "$pid")"; sleep "$SEG"; b="$(uso "$pid")"
  awk -v a="$a" -v b="$b" -v hz="$hz" -v s="$SEG" 'BEGIN { printf "tu barra: %.2f %% de un núcleo (%d s)\n", (b - a) / hz / s * 100, s }'
  exit 0
fi

for c in sway qs setsid; do command -v "$c" >/dev/null 2>&1 || { echo "falta $c"; exit 1; }; done
W="$(mktemp -d /tmp/medir.XXXXXX)"; RUN="$W/run"; SW=""; Q=""
mata() { [[ -n "$1" ]] || return 0; kill -- "-$1" 2>/dev/null; sleep 0.5; kill -9 -- "-$1" 2>/dev/null; true; }
trap 'mata "$Q"; mata "$SW"; rm -rf "$W"' EXIT
mkdir -p "$RUN" "$W/bin" "$W/h/.config"; chmod 700 "$RUN"
cp -a "${MEDIR_CONFIG:-$REPO/config/quickshell}" "$W/h/.config/quickshell"
printf '#!/bin/sh\nexit 0\n' > "$W/bin/checkupdates"; chmod +x "$W/bin/checkupdates"   # no sale a la red
SES="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
printf 'xwayland disable\nswaybg_command -\noutput HEADLESS-1 resolution 1366x768\n' > "$W/sway.conf"
setsid env -i HOME="$W" XDG_RUNTIME_DIR="$RUN" PATH=/usr/bin:/bin WLR_BACKENDS=headless WLR_RENDERER=pixman \
  WLR_LIBINPUT_NO_DEVICES=1 sway -c "$W/sway.conf" >/dev/null 2>&1 &
SW=$!
for _ in $(seq 1 50); do [[ -S "$RUN/wayland-1" ]] && break; sleep 0.2; done
setsid env -i HOME="$W/h" XDG_RUNTIME_DIR="$RUN" PATH="$W/bin:/usr/bin:/bin" WAYLAND_DISPLAY=wayland-1 \
  QT_QPA_PLATFORM=wayland LANG=C.UTF-8 DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=$SES/bus}" \
  PIPEWIRE_RUNTIME_DIR="$SES" PULSE_RUNTIME_PATH="$SES/pulse" qs -p "$W/h/.config/quickshell/barra" >"$W/qs.log" 2>&1 &
Q=$!
sleep 15
a="$(uso "$Q")"; sleep "$SEG"; b="$(uso "$Q")"
awk -v a="$a" -v b="$b" -v hz="$hz" -v s="$SEG" 'BEGIN { printf "barra de este repo, aparte: %.2f %% de un núcleo (%d s)\n", (b - a) / hz / s * 100, s }'
awk '/^Pss:/ { printf "memoria: %.1f MB\n", $2 / 1024 }' "/proc/$Q/smaps_rollup" 2>/dev/null
# Qué partes se siguieron preguntando con sh: si aquí sale algo, la medida no es la de la barra escuchando
pb="$(env -i HOME="$W/h" XDG_RUNTIME_DIR="$RUN" PATH=/usr/bin:/bin WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland \
  timeout 5 qs -p "$W/h/.config/quickshell/barra" ipc call barra estado 2>/dev/null | sed -n 's/.*"planB":\[\([^]]*\)\].*/\1/p')"
grep -q 'function estado' "$W/h/.config/quickshell/barra/shell.qml" && echo "preguntadas con sh: ${pb:-ninguna}"

