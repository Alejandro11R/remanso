#!/usr/bin/env bash
# Carga de verdad cada ventana de Quickshell (barra, isla, panel, pozas y las piezas a pedido)
# en un sway sin pantalla, aparte de tu sesión, y falla si sale cualquier error de QML.
# También carga la pantalla de inicio de sesión (sddm/remanso) tal como la deja installer/sddm-remanso.sh.
# Uso: bash tests/qml.sh [--todo]   Necesita sway, quickshell y jq; sin ellos avisa y no prueba nada.
#      Sin sddm-greeter-qt6 se salta la pantalla de inicio. Con --todo (en GitHub) lo que falte es un fallo.
#      Con --sin-inicio se salta la pantalla de inicio a propósito (Fedora en GitHub).
# Primero se prueba a sí misma: una copia con un error puesto a propósito tiene que fallar.
# Nunca abre el espejo de cámara (encendería la webcam), y lo que toca el sistema o la red
# (volumen, red, Bluetooth, portapapeles, actualizaciones...) va a programas de mentira.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TODO=0; SIN_INICIO=0
for a in "$@"; do
  case "$a" in
    --todo) TODO=1 ;;
    --sin-inicio) SIN_INICIO=1 ;;   # en el contenedor de Fedora el greeter de SDDM no llega a mostrar ninguna pantalla, ni la suya
  esac
done
for c in sway qs jq setsid timeout; do
  command -v "$c" >/dev/null 2>&1 || { echo "skip: falta $c, no se cargaron los QML"; exit "$TODO"; }
done

W="$(mktemp -d /tmp/qml.XXXXXX)"   # ruta corta: el socket de Quickshell no puede pasar de 108 letras
SWAY=""; QSP=()
mata() {   # mata <pid>: al grupo entero (qs y lo que lanzó), con -9 si no se va
  kill -- "-$1" 2>/dev/null || kill "$1" 2>/dev/null
  local _; for _ in 1 2 3 4 5 6 7 8 9 10; do kill -0 "$1" 2>/dev/null || break; sleep 0.1; done
  kill -9 -- "-$1" 2>/dev/null; kill -9 "$1" 2>/dev/null; true
}
limpia() {
  local p; for p in "${QSP[@]}"; do mata "$p"; done
  if [[ -n "$SWAY" ]]; then mata "$SWAY"; fi
  rm -rf "${W:?}"
}
trap limpia EXIT
trap 'exit 130' INT TERM
OK=0; BAD=0
ok() { printf '  ok    %s\n' "$1"; OK=$((OK + 1)); }
bad() { printf '  FAIL  %s\n' "$1"; if [[ -n "${2:-}" ]]; then { errores "$2" || tail -5 "$2"; } | cut -c1-220 | sed 's/^/        /' | head -12; fi; BAD=$((BAD + 1)); }

# Un sway sin pantalla ni Xwayland, con su propio XDG_RUNTIME_DIR: no ve tu sesión ni tus ventanas
RUN="$W/run"; mkdir -p "$RUN"; chmod 700 "$RUN"
printf 'xwayland disable\nswaybg_command -\noutput HEADLESS-1 resolution 1366x768\n' > "$W/sway.conf"
setsid env -i HOME="$W" XDG_RUNTIME_DIR="$RUN" PATH="/usr/bin:/bin" WLR_BACKENDS=headless WLR_RENDERER=pixman \
  WLR_LIBINPUT_NO_DEVICES=1 sway -c "$W/sway.conf" >"$W/sway.log" 2>&1 &
SWAY=$!
for _ in $(seq 1 50); do [[ -S "$RUN/wayland-1" ]] && break; sleep 0.2; done
[[ -S "$RUN/wayland-1" ]] || { echo "sway no arrancó:"; tail -5 "$W/sway.log"; exit 1; }

# Programas de mentira. hyprctl contesta como un Hyprland con una pantalla y una ventana;
# lo que cambia el sistema, sale a la red o espera un DBus que aquí no hay, no hace nada.
mkdir -p "$W/bin"
cat > "$W/bin/hyprctl" <<'S'
#!/bin/sh
case "$*" in
  *monitors*) echo '[{"id":0,"name":"HEADLESS-1","width":1366,"height":768,"x":0,"y":0,"scale":1,"focused":true,"activeWorkspace":{"id":1,"name":"1"}}]' ;;
  *activeworkspace*) echo '{"id":1,"name":"1","monitor":"HEADLESS-1","windows":1}' ;;
  *workspaces*) echo '[{"id":1,"name":"1","monitor":"HEADLESS-1","windows":1}]' ;;
  *clients*) echo '[{"address":"0x1","mapped":true,"hidden":false,"at":[40,60],"size":[800,500],"workspace":{"id":1,"name":"1"},"floating":false,"monitor":0,"class":"kitty","title":"Terminal","pid":1,"xwayland":false,"pinned":false,"fullscreen":0,"focusHistoryID":0}]' ;;
  *-j*) echo '{}' ;;
esac
exit 0
S
for c in pamixer wpctl pactl pavucontrol nmcli nm-connection-editor bluetoothctl powerprofilesctl brightnessctl playerctl \
         swaync-client notify-send cliphist wl-copy wl-paste systemctl loginctl hyprlock checkupdates kitty rofi xdg-open \
         gtk-launch grim slurp swappy wf-recorder tesseract fuser pkill killall curl wget gsettings; do
  printf '#!/bin/sh\nexit 0\n' > "$W/bin/$c"
done
chmod +x "$W/bin"/*

# Un error de QML: lo que Quickshell marca como ERROR, o un aviso con archivo y línea (@pieza/Archivo.qml[12:3])
errores() { grep -E ' ERROR|@[^ ]*\.qml\[[0-9]+:[0-9]+\]|ReferenceError|TypeError|is not a type|non-existent property|Cannot assign' "$1" | grep -v 'built against' | grep -vE 'Failed to (connect|create) pipewire context' | grep -v 'Network will not work. Could not find an available backend'; }   # sin PipeWire ni NetworkManager (GitHub) el sonido y la red van por su plan B

# Revisa una copia de config/quickshell y escribe en $3 el nombre de cada parte que falló.
# Corre en este mismo shell (no en una subshell), así la limpieza ve todos los qs que lanzó.
revisa() {
  local origen="$1" h="$2" salida="$3"
  rm -rf "$h"; mkdir -p "$h/.config" "$h/fondos"; cp -a "$origen" "$h/.config/quickshell"
  Q=(env -i HOME="$h" XDG_CONFIG_HOME="$h/.config" XDG_RUNTIME_DIR="$RUN" PATH="$W/bin:/usr/bin:/bin" LANG=C.UTF-8
     WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software)   # sin tarjeta gráfica, igual que en GitHub
  QD="$h/.config/quickshell"; QH="$h"; MALAS=()

  # La barra y sus cuatro pestañas, más un aviso (sin la pestaña del espejo de cámara)
  arranca barra
  for tab in ahora bandeja control calendario; do ipc abrir HEADLESS-1 "$tab"; done
  ipc aviso '{"tipo":"estado","titulo":"Prueba","texto":"hola","icono":""}' HEADLESS-1
  termina

  # Las piezas a pedido, una por una, y la Isla con cada tipo de aviso
  cp "$REPO/assets/isla_preview.png" "$RUN/remanso-cuentagotas.png"   # la captura que alejo-shell.sh le toma con grim
  arranca alejo ALEJO_ABRIR=fondos ALEJO_MON=HEADLESS-1 ALEJO_FONDOS="$h/fondos"
  for p in pestana progreso escritorio personalizar sesion cuentagotas notas; do ipc abrir "$p" HEADLESS-1; done
  ipc captura "$REPO/assets/isla_preview.png" HEADLESS-1; ipc ocultarCaptura; ipc captura "$REPO/assets/isla_preview.png" HEADLESS-1
  ipc isla '{"tipo":"volumen","valor":"40"}' HEADLESS-1
  ipc isla '{"tipo":"musica","estado":"Playing","titulo":"Canción","artista":"Alguien","imagen":""}' HEADLESS-1
  ipc isla '{"tipo":"estado","titulo":"Prueba","texto":"hola","icono":""}' HEADLESS-1
  ipc isla '{"tipo":"grabacion","estado":"inicio","archivo":""}' HEADLESS-1
  termina

  # El lanzador va aparte, con los menús: primero solo con ventanas, después entero, y un menú cuyo guion ya no está
  arranca alejo/agua.qml ALEJO_ABRIR=ventanas ALEJO_MON=HEADLESS-1; sleep 1; ipc menu /no-existe HEADLESS-1; ipc abrir lanzador HEADLESS-1; termina

  # El panel y las pozas se cierran solos al perder el foco: pueden irse antes
  arranca panel PANEL_MODO=todo PANEL_MON=HEADLESS-1; sleep 1.5; termina puede-irse
  arranca pozas POZAS_MON=HEADLESS-1; sleep 1.5; termina puede-irse
  printf '%s\n' "${MALAS[@]}" > "$salida"
}
arranca() {   # arranca <config> [VAR=valor...]: lo lanza en su propio grupo y espera a que cargue (o falle)
  PARTE="$1"; shift; FALLO=(); local reg="$QH/${PARTE//\//-}.log"
  setsid "${Q[@]}" "$@" qs -p "$QD/$PARTE" >"$reg" 2>&1 &
  QSP+=("$!")
  local _; for _ in $(seq 1 60); do grep -qE 'Configuration Loaded|Failed to load' "$reg" 2>/dev/null && break; sleep 0.25; done
}
ipc() {   # una llamada a la ventana que está corriendo; si no contesta, la parte falla
  local destino="$PARTE"; [[ "$PARTE" == barra ]] || destino=alejo
  timeout 5 "${Q[@]}" qs -p "$QD/$PARTE" ipc call "$destino" "$@" >/dev/null 2>&1 || FALLO+=("$*")
  sleep 0.8
}
termina() {   # sigue vivo hasta el final, sin errores y con cada llamada contestada
  local pid="${QSP[-1]}" log="$QH/${PARTE//\//-}.log" vivo=1
  kill -0 "$pid" 2>/dev/null || vivo=0
  mata "$pid"; unset 'QSP[-1]'
  if (( ! vivo )) && [[ "${1:-}" != puede-irse ]]; then echo "qs terminó antes de tiempo" >> "$log"; MALAS+=("$PARTE"); return; fi
  if (( ${#FALLO[@]} )); then printf 'sin respuesta: %s\n' "${FALLO[@]}" >> "$log"; MALAS+=("$PARTE"); return; fi
  if ! grep -q 'Configuration Loaded' "$log" || errores "$log" >/dev/null; then MALAS+=("$PARTE"); fi
}

echo "La prueba de la prueba"
# Un error que solo sale al abrir Notas (a pedido): un nombre que no existe, al cargar sus notas
cp -a "$REPO/config/quickshell" "$W/rota"
sed -i 's/leeNotas.running = true;/leeNotas.running = true; noExiste.x = 1;/' "$W/rota/alejo/notas/Notas.qml"
revisa "$W/rota" "$W/h-rota" "$W/malas-rota"
if grep -q 'noExiste' "$W/rota/alejo/notas/Notas.qml" && grep -qx alejo "$W/malas-rota" && grep -q 'noExiste' "$W/h-rota/alejo.log"; then
  ok "an error that only shows when a window opens on demand (Notas.qml) is caught"
else
  bad "an error that only shows when a window opens on demand (Notas.qml) is caught" "$W/h-rota/alejo.log"
fi

echo "Quickshell windows"
revisa "$REPO/config/quickshell" "$W/h" "$W/malas"
for parte in barra alejo alejo/agua.qml panel pozas; do
  if grep -qx "$parte" "$W/malas"; then bad "$parte loads and opens every window without QML errors" "$W/h/${parte//\//-}.log"
  else ok "$parte loads and opens every window without QML errors"; fi
done

# El menú de elegir, de punta a punta: el puente de verdad le pregunta a un Quickshell de verdad. Una copia con una
# puerta para las pruebas aprieta las teclas (en un sway sin pantalla no hay teclado)
echo "Menus in the pool"
rm -rf "$RUN/quickshell/by-id"   # solo cuentan los registros de esta parte
MH="$W/h-menu"; mkdir -p "$MH/.config"; cp -a "$REPO/config/quickshell" "$MH/.config/quickshell"
MQ="$MH/.config/quickshell/alejo"; AG="$MQ/agua.qml"; PUENTE="$REPO/config/hypr/UserScripts/menu-remanso.py"
sed -i 's|^    Timer { id: reposo;|    IpcHandler { target: "prueba"; function tecla(k: int, m: int): void { menu.tecla({ key: k, modifiers: m, accepted: false }); }\n        function escribe(t: string): void { campo.texto = t; }\n        function mira(): string { return [menu.visibles.length, menu.sel, poza.width, poza.height, ventana.width, ventana.height].join(" "); } }\n&|' "$MQ/menu/Menu.qml"
M=(env -i HOME="$MH" XDG_CONFIG_HOME="$MH/.config" XDG_RUNTIME_DIR="$RUN" PATH="$W/bin:/usr/bin:/bin" LANG=C.UTF-8
   WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software)
toca() { timeout 5 "${M[@]}" qs -p "$AG" ipc call prueba "$@" 2>/dev/null; }
abre_menu() {   # abre_menu FILAS [opciones]: queda abierto, con el puente en $BP y su respuesta en $W/eligio
  local filas="$1" _; shift
  printf '%b' "$filas" > "$W/filas"
  setsid "${M[@]}" timeout 8 "$PUENTE" -i -dmenu "$@" < "$W/filas" > "$W/eligio" 2>/dev/null & BP=$!; QSP+=("$BP")
  for _ in $(seq 1 60); do [[ "$(toca mira)" == [1-9]*\ * || ( -z "$filas" && "$(toca mira)" == 0\ * ) ]] && break; sleep 0.1; done; sleep 0.3
}
eligio() { wait "$BP"; local r=$?; unset 'QSP[-1]'; [[ "$r" == "$1" && "$(cat "$W/eligio")" == "$2" ]]; }   # eligio CÓDIGO TEXTO
prueba() { local n="$1"; shift; if "$@"; then ok "$n"; else bad "$n"; echo "        $(cat "$W/eligio" 2>/dev/null)"; fi; }
ESC=16777216; ENTER=16777220; ABAJO=16777237; SUPR=16777223; CTRL=67108864
F='Canción\0meta\x1fmúsica\nLuna llena\nMar\0meta\x1folas agua\n'
abre_menu "$F" -p prueba -no-custom; toca tecla $ABAJO 0; toca tecla $ENTER 0
prueba "arrows and Enter choose a row" eligio 0 "Luna llena"
abre_menu "$F" -p prueba -no-custom; toca escribe "AGUA ola"; toca tecla $ENTER 0
prueba "it finds hidden words, in any order and case" eligio 0 "Mar"
abre_menu "$F" -p prueba -no-custom -format i -kb-custom-1 Control-Delete; toca escribe cancion; toca tecla $SUPR $CTRL
prueba "accents do not matter, and a menu key answers with the row's real place" eligio 10 0
abre_menu "$F" -p prueba; toca escribe lun; toca tecla $ENTER $CTRL
prueba "Ctrl+Enter sends what you typed even if a row matches" eligio 0 lun
abre_menu "$F" -p prueba -no-custom; toca escribe zzz; toca tecla $ENTER 0; toca tecla $ESC 0
prueba "with nothing found Enter does nothing, and Esc cancels" eligio 1 ""
abre_menu "$F" -p prueba; toca tecla $ESC 0; eligio 1 ""; pgrep -f "^qs -p $AG\$" > "$W/antes"
abre_menu "$F" -p prueba; pgrep -f "^qs -p $AG\$" > "$W/despues"; toca tecla $ENTER 0; eligio 0 Canción
prueba "asking again right away uses the same process" eval '[[ -s "$W/antes" && "$(<"$W/antes")" == "$(<"$W/despues")" ]]'
abre_menu "$F" -p prueba; timeout 5 "${M[@]}" qs -p "$AG" ipc call alejo abrir lanzador HEADLESS-1 >/dev/null 2>&1
prueba "opening the launcher cancels the menu" eligio 1 ""
timeout 5 "${M[@]}" qs -p "$AG" ipc call alejo cerrar lanzador HEADLESS-1 >/dev/null 2>&1
SWAYSOCK="$(compgen -G "$RUN/sway-ipc.*.sock")" swaymsg output HEADLESS-1 transform 90 >/dev/null
abre_menu "$F" -p prueba -theme-str 'element-text { font: "JetBrainsMono 11"; }'
# shellcheck disable=SC2034  # se usan dentro de eval
read -r _ _ an al van val <<< "$(toca mira)"; toca tecla $ENTER 0; eligio 0 Canción
prueba "on an upright screen the pool fits" eval '(( van < val && ${an%.*} + 60 <= van && ${al%.*} < val ))'
SWAYSOCK="$(compgen -G "$RUN/sway-ipc.*.sock")" swaymsg output HEADLESS-1 transform normal >/dev/null
sleep 1.6; prueba "a second later nothing is left running" eval '! pgrep -f "^qs -p $AG\$" >/dev/null'
cat "$RUN"/quickshell/by-id/*/log.log > "$W/menu-qs.log" 2>/dev/null
prueba "and it leaves no QML errors" eval 'grep -q "Configuration Loaded" "$W/menu-qs.log" && ! errores "$W/menu-qs.log"'

# Lo que la barra cree del sistema (EstadoSistema), leído con "qs ipc call barra estado".
# /sys y /proc de mentira (REMANSO_SYSFS, REMANSO_PROCFS), sin PipeWire ni el bus del sistema (las piezas que
# escuchan no tienen nada detrás y la barra pregunta con sus planes B, a programas de mentira que anotan cada llamada).
F="$W/falso"; FS="$F/sys"; FP="$F/proc"; FB="$F/bin"; LL="$F/llamadas"; HZ="$(getconf CLK_TCK)"
mkdir -p "$FS/class/hwmon/hwmon3" "$FS/class/power_supply/BAT0" "$FS/class/power_supply/AC" "$FS/class/backlight/intel" \
  "$FS/class/video4linux/video0/device/driver/module" "$FP/asound/card0/pcm0c/sub0" "$FP/4242" "$FB"
printf 'cpu  100 0 100 800 0 0 0 0 0 0\nbtime 1700000000\n' > "$FP/stat"
printf 'MemTotal:        8000000 kB\nMemFree:         1000000 kB\nMemAvailable:    6000000 kB\n' > "$FP/meminfo"
echo 'state: RUNNING' > "$FP/asound/card0/pcm0c/sub0/status"
echo coretemp > "$FS/class/hwmon/hwmon3/name"; echo 48000 > "$FS/class/hwmon/hwmon3/temp1_input"
echo Battery > "$FS/class/power_supply/BAT0/type"; echo 77 > "$FS/class/power_supply/BAT0/capacity"
echo Mains > "$FS/class/power_supply/AC/type"; echo 1 > "$FS/class/power_supply/AC/online"
echo 30 > "$FS/class/backlight/intel/brightness"; echo 120 > "$FS/class/backlight/intel/max_brightness"
echo 1 > "$FS/class/video4linux/video0/device/driver/module/refcnt"
# Una grabación que empezó hace 30 s: wf-recorder con su número en el archivo de ScreenRecord.sh
echo 4242 > "$F/rec.pid"; echo wf-recorder > "$FP/4242/comm"
inicio=$(( ($(date +%s) - 30 - 1700000000) * HZ ))
echo "4242 (wf-recorder) S 1 4242 4242 0 -1 4194304 0 0 0 0 0 0 0 0 20 0 1 0 $inicio 0 0" > "$FP/4242/stat"
falso() { printf '#!/bin/sh\necho "%s $*" >> "%s"\n%s\n' "$1" "$LL" "$2" > "$FB/$1"; chmod +x "$FB/$1"; }
falso pamixer 'case "$1" in --get-volume) echo 37;; --get-mute) echo true;; esac'
falso pactl 'case "$1" in get-default-sink) echo falsa.salida;; list) printf "Sink #1\n\tName: falsa.salida\n\tDescription: Altavoz falso\n";; esac'
falso nmcli 'case "$*" in "radio wifi") echo enabled;; *TYPE,STATE*) echo wifi:connected:RedFalsa;; *ACTIVE,SIGNAL*) echo yes:71;; esac'
falso bluetoothctl 'echo "Controller 00:00 falso"; echo "	Powered: yes"'
falso jq 'exit 1'
falso cat 'exec /usr/bin/cat "$@"'; falso pgrep 'exec /usr/bin/pgrep "$@"'; falso brightnessctl 'exit 0'; falso fuser 'exit 1'
# swaync-client escuchando: el primero avisa 4 con "no molestar" y se cae; el segundo avisa 6 y se queda
falso swaync-client 'case "$1" in -swb|-s) n=0; read -r n < "'"$F"'/swaync-n" 2>/dev/null; n=$((n + 1)); echo $n > "'"$F"'/swaync-n"
  if [ $n = 1 ]; then echo "{\"text\": \"4\", \"alt\": \"dnd-notification\"}"; sleep 1; exit 0; fi
  echo "{\"text\": \"6\", \"alt\": \"notification\"}"; exec sleep 1000;; -c) echo 9;; -D) echo false;; esac'
valores() {   # valores <config de quickshell> <home> <salida.json> [cambio]: arranca la barra, espera y le pregunta su estado;
  # con [cambio], después corre esa función y le vuelve a preguntar una vuelta de 6 s más tarde (<salida>-despues.json)
  local origen="$1" h="$2" salida="$3" cambio="${4:-}" pid _
  rm -rf "$h"; mkdir -p "$h/.config" "$h/.local/bin"; cp -a "$origen" "$h/.config/quickshell"
  printf '#!/bin/sh\necho "remanso-chip $*" >> "%s"\necho "{\\"text\\": \\"chip\\", \\"tooltip\\": \\"hola\\"}"\n' "$LL" > "$h/.local/bin/remanso-chip"; chmod +x "$h/.local/bin/remanso-chip"
  rm -f "$LL" "$F/swaync-n"
  V=(env -i HOME="$h" XDG_CONFIG_HOME="$h/.config" XDG_RUNTIME_DIR="$RUN" PATH="$FB:$W/bin:/usr/bin:/bin" LANG=C.UTF-8
     WAYLAND_DISPLAY=wayland-1 QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software DBUS_SYSTEM_BUS_ADDRESS="unix:path=$F/no-hay-bus"
     REMANSO_SYSFS="$FS" REMANSO_PROCFS="$FP" REMANSO_GRABACION_PID="$F/rec.pid" PIPEWIRE_RUNTIME_DIR="${PWDIR:-$F/sin-pipewire}")
  setsid "${V[@]}" qs -p "$h/.config/quickshell/barra" >"$h/barra.log" 2>&1 &
  pid=$!; QSP+=("$pid")
  for _ in $(seq 1 60); do grep -qE 'Configuration Loaded|Failed to load' "$h/barra.log" 2>/dev/null && break; sleep 0.25; done
  sleep 9   # dos vueltas de 6 s: la primera lectura del procesador no da porcentaje, y el swaync-client que se cae vuelve
  timeout 5 "${V[@]}" qs -p "$h/.config/quickshell/barra" ipc call barra estado > "$salida" 2>/dev/null || echo '{}' > "$salida"
  if [[ -n "$cambio" ]]; then
    "$cambio"; sleep 7
    timeout 5 "${V[@]}" qs -p "$h/.config/quickshell/barra" ipc call barra estado > "${salida%.json}-despues.json" 2>/dev/null || echo '{}' > "${salida%.json}-despues.json"
  fi
  kill -0 "$pid" 2>/dev/null || echo "qs terminó antes de tiempo" >> "$h/barra.log"
  mata "$pid"; unset 'QSP[-1]'
}
es() { jq -e "$2" "$1" >/dev/null 2>&1; }   # es <estado.json> <expresión de jq que debe dar verdadero>

echo "What the bar knows"
desenchufa() { rm -rf "${FS:?}/class/video4linux/video0" "${FP:?}/asound/card0"; }   # la cámara USB con su micrófono, en plena llamada
printf '{"tipo":"cronometro","inicio":%s,"acumulado":0}\n' "$(date +%s)" > "$RUN/alejodots-reloj.json"   # y un cronómetro andando
valores "$REPO/config/quickshell" "$W/hv" "$W/estado.json" desenchufa
rm -f "$RUN/alejodots-reloj.json"
E="$W/estado.json"; cp "$LL" "$W/llamadas-todas" 2>/dev/null || : > "$W/llamadas-todas"
if es "$E" '.temp == 48 and .bateria == 77 and .acOnline == true and .brillo == 25 and .micActivo == true and .camActivo == true and (.ramTxt | test("^1[,.]9 GB$"))'; then
  ok "it reads temperature, battery, charger, brightness, memory, mic and camera from the system files"
else bad "it reads temperature, battery, charger, brightness, memory, mic and camera from the system files" "$W/hv/barra.log"; jq -c . "$E" 2>/dev/null | cut -c1-400 | sed 's/^/        /'; fi
# Solo caben dos actividades (la píldora y la burbuja): grabando, con un cronómetro y el micrófono abierto, la privacidad no se queda fuera
if es "$E" '(.actividades[0:2] | index("privacidad")) != null'; then ok "with a recording and a timer running, the privacy dots still show"
else bad "with a recording and a timer running, the privacy dots still show"; jq -c '{actividades}' "$E" 2>/dev/null | sed 's/^/        /'; fi
if es "$E" '.grabando == true and .recSeg >= 25 and .recSeg <= 50'; then ok "it sees a recording and counts from when it started"
else bad "it sees a recording and counts from when it started"; jq -c '{grabando, recSeg}' "$E" 2>/dev/null | sed 's/^/        /'; fi
if es "$E" '.volumen == 37 and .mute == true and .sinkDesc == "Altavoz falso" and .netTipo == "wifi" and .netNombre == "RedFalsa" and .netSenal == 71 and .wifiOn == true and .btOn == true' \
   && es "$E" '(.planB | index("sonido")) and (.planB | index("red")) and (.planB | index("bluetooth"))'; then
  ok "with nothing behind PipeWire, NetworkManager or BlueZ it asks with the old commands"
else bad "with nothing behind PipeWire, NetworkManager or BlueZ it asks with the old commands"; jq -c '{volumen, mute, sinkDesc, netTipo, netNombre, netSenal, wifiOn, btOn, planB}' "$E" 2>/dev/null | sed 's/^/        /'; fi
if es "$E" '.notifCount == 6 and .dnd == false' && [[ "$(cat "$F/swaync-n" 2>/dev/null)" == 2 ]] && ! grep -qE '^swaync-client -[cD]' "$W/llamadas-todas"; then
  ok "notifications come from one swaync-client that listens, and it comes back when it dies"
else bad "notifications come from one swaync-client that listens, and it comes back when it dies"; jq -c '{notifCount, dnd}' "$E" 2>/dev/null | sed 's/^/        /'; echo "        lanzados: $(cat "$F/swaync-n" 2>/dev/null)"; fi
if es "$E" '.chipTexto == "chip" and .chipTooltip == "hola"' && ! grep -q '^jq' "$W/llamadas-todas"; then ok "the optional chip is read without jq"
else bad "the optional chip is read without jq"; jq -c '{chipTexto, chipTooltip}' "$E" 2>/dev/null | sed 's/^/        /'; fi
# pgrep una sola vez: la búsqueda de archivos al arrancar (se repite cada 60 s, más de lo que dura la prueba)
if ! grep -qE '^(cat|brightnessctl|fuser)( |$)' "$W/llamadas-todas" && (( $(grep -c '^pgrep' "$W/llamadas-todas") <= 1 )); then ok "no program is started to read the system files"
else bad "no program is started to read the system files"; grep -E '^(cat|brightnessctl|fuser|pgrep)( |$)' "$W/llamadas-todas" | sort | uniq -c | head -6 | sed 's/^/        /'; fi

if es "$W/estado-despues.json" '.micActivo == false and .camActivo == false'; then ok "a camera and microphone unplugged while in use go off in one round"
else bad "a camera and microphone unplugged while in use go off in one round"; jq -c '{micActivo, camActivo}' "$W/estado-despues.json" 2>/dev/null | sed 's/^/        /'; fi

# Una pieza lista manda y sus programas ya no se llaman; una que no carga (falta su módulo) no rompe la barra
cp -a "$REPO/config/quickshell" "$W/qs-piezas"
printf 'import QtQuick\nQtObject {\n    readonly property bool listo: true\n    readonly property int volumen: 55\n    readonly property bool mute: false\n    readonly property string nombre: "pieza"\n    readonly property string descripcion: "Salida de la pieza"\n}\n' > "$W/qs-piezas/barra/PiezaSonido.qml"
printf 'import QtQuick\nQtObject {\n    readonly property bool listo: true\n    readonly property bool wifiOn: true\n    readonly property string tipo: "wifi"\n    readonly property string nombre: "RedPieza"\n    readonly property int senal: 50\n}\n' > "$W/qs-piezas/barra/PiezaRed.qml"
sed -i 's/^import Quickshell.Bluetooth$/import Quickshell.NoExiste/' "$W/qs-piezas/barra/PiezaBluetooth.qml"
# Un cable que NetworkManager no maneja (systemd-networkd, por ejemplo): la pieza no lo ve, /sys sí
mkdir -p "$FS/class/net/enp9s0/device" "$FS/class/net/docker0"; echo up > "$FS/class/net/enp9s0/operstate"; echo up > "$FS/class/net/docker0/operstate"
# Sin bluetoothd, bluetoothctl se queda esperando para siempre
falso bluetoothctl 'exec sleep 1000'
# … y de paso: una cámara sin contador (se revisa con fuser, solo esa) y la grabación que se cerró sola
mkdir -p "$FS/class/video4linux/video0/device/driver/module" "$FS/class/video4linux/video1"; echo 0 > "$FS/class/video4linux/video0/device/driver/module/refcnt"
falso fuser '[ "$1" = /dev/video1 ]'; rm -rf "${FP:?}/4242"
valores "$W/qs-piezas" "$W/hp" "$W/estado-piezas.json"
E="$W/estado-piezas.json"
if es "$E" '.camActivo == true' && [[ "$(grep '^fuser' "$LL" | sort -u)" == "fuser /dev/video1" ]]; then ok "a camera whose driver has no count is checked with fuser, only that one"
else bad "a camera whose driver has no count is checked with fuser, only that one"; jq -c '{camActivo}' "$E" 2>/dev/null | sed 's/^/        /'; grep '^fuser' "$LL" | sort | uniq -c | sed 's/^/        /'; fi
if es "$E" '.grabando == false and .recSeg == 0'; then ok "when wf-recorder is gone the recording ends, even with its number still in the file"
else bad "when wf-recorder is gone the recording ends, even with its number still in the file"; jq -c '{grabando, recSeg}' "$E" 2>/dev/null | sed 's/^/        /'; fi
if es "$E" '.volumen == 55 and .sinkDesc == "Salida de la pieza" and ((.planB | index("sonido")) | not)' && ! grep -q '^pamixer' "$LL" 2>/dev/null; then
  ok "a piece that is ready takes over and its commands are no longer called"
else bad "a piece that is ready takes over and its commands are no longer called" "$W/hp/barra.log"; jq -c '{volumen, sinkDesc, planB}' "$E" 2>/dev/null | sed 's/^/        /'; fi
if grep -q NoExiste "$W/qs-piezas/barra/PiezaBluetooth.qml" && grep -q 'Configuration Loaded' "$W/hp/barra.log" && grep -q 'PiezaBluetooth' "$W/hp/barra.log" && es "$E" '(.planB | index("bluetooth")) and .btOn == false'; then
  ok "a piece whose module is missing does not break the bar: that part asks as before"
else bad "a piece whose module is missing does not break the bar: that part asks as before" "$W/hp/barra.log"; jq -c '{btOn, planB}' "$E" 2>/dev/null | sed 's/^/        /'; fi
if es "$E" '.camActivo == true and .btOn == false'; then ok "a command that never answers (bluetoothctl without bluetoothd) does not freeze the rest"
else bad "a command that never answers (bluetoothctl without bluetoothd) does not freeze the rest"; jq -c '{camActivo, btOn}' "$E" 2>/dev/null | sed 's/^/        /'; fi
if es "$E" '.netTipo == "eth" and .netNombre == "enp9s0"'; then ok "a cable the network piece does not see is read from /sys (virtual ones do not count)"
else bad "a cable the network piece does not see is read from /sys (virtual ones do not count)"; jq -c '{netTipo, netNombre}' "$E" 2>/dev/null | sed 's/^/        /'; fi

# La pantalla compartida: un PipeWire propio, en una carpeta temporal, con los nodos que crearía el portal de Hyprland
echo "Shared screen"
if command -v pipewire >/dev/null 2>&1 && command -v pw-cli >/dev/null 2>&1; then
  PWD_="$W/pw"; mkdir -p "$PWD_"; chmod 700 "$PWD_"
  PWE=(env -i HOME="$W" XDG_RUNTIME_DIR="$PWD_" PIPEWIRE_RUNTIME_DIR="$PWD_" PATH=/usr/bin:/bin DBUS_SESSION_BUS_ADDRESS="unix:path=$W/no-hay-bus")
  setsid "${PWE[@]}" pipewire >"$W/pipewire.log" 2>&1 &
  QSP+=("$!"); PWPID="$!"
  for _ in $(seq 1 40); do [[ -S "$PWD_/pipewire-0" ]] && break; sleep 0.25; done
  [[ -S "$PWD_/pipewire-0" ]] || bad "a private pipewire starts" "$W/pipewire.log"
  # Como lo deja el portal de Hyprland: pw_stream_new(…, "xdph-streaming-…") pone ese nombre en media.name, y
  # node.name es el del programa (xdg-desktop-portal-hyprland), porque el portal no fija otro
  nodo() { "${PWE[@]}" pw-cli create-node adapter "{ factory.name=support.null-audio-sink node.name=\"$1\" media.name=\"$2\" media.class=Video/Source object.linger=true }" >/dev/null 2>&1; }
  hay() {   # el nodo recién creado tarda un momento en aparecer en la lista (más en un contenedor lento)
    local _; for _ in $(seq 1 12); do grep -qF "node.name = \"$1\"" < <("${PWE[@]}" pw-cli ls Node 2>/dev/null) && return 0; sleep 0.25; done; return 1
  }
  idde() { "${PWE[@]}" pw-cli ls Node 2>/dev/null | awk -v n="node.name = \"$1\"" '/^[[:space:]]*id [0-9]+,/ { gsub(",", "", $2); id = $2 } index($0, n) { print id; exit }'; }
  empieza_compartir() { nodo xdg-desktop-portal-hyprland xdph-streaming-7; hay xdg-desktop-portal-hyprland || bad "the fake portal node is created" "$W/pipewire.log"; }
  termina_compartir() { "${PWE[@]}" pw-cli destroy "$(idde xdg-desktop-portal-hyprland)" >/dev/null 2>&1; }
  nodo v4l2_input.pci-0000_00_14.0-usb-camara "Cámara USB"   # una cámara, que también es video y no cuenta
  hay v4l2_input.pci-0000_00_14.0-usb-camara || bad "the fake camera node is created" "$W/pipewire.log"
  # Con la barra ya andando empieza a compartir, y después termina
  PWDIR="$PWD_" valores "$REPO/config/quickshell" "$W/hs" "$W/estado-pantalla.json" empieza_compartir
  PWDIR="$PWD_" valores "$REPO/config/quickshell" "$W/hs2" "$W/estado-pantalla2.json" termina_compartir
  if es "$W/estado-pantalla.json" '.pantallaCompartida == false'; then ok "a camera does not count as your screen"
  else bad "a camera does not count as your screen" "$W/hs/barra.log"; jq -c '{pantallaCompartida}' "$W/estado-pantalla.json" 2>/dev/null | sed 's/^/        /'; fi
  if es "$W/estado-pantalla-despues.json" '.pantallaCompartida == true' && es "$W/estado-pantalla2.json" '.pantallaCompartida == true'; then
    ok "when you start sharing your screen, the bar knows"
  else bad "when you start sharing your screen, the bar knows" "$W/hs/barra.log"; jq -c '{pantallaCompartida}' "$W/estado-pantalla-despues.json" "$W/estado-pantalla2.json" 2>/dev/null | sed 's/^/        /'; fi
  if es "$W/estado-pantalla2-despues.json" '.pantallaCompartida == false' && [[ -z "$(idde xdg-desktop-portal-hyprland)" ]]; then ok "when the sharing ends it goes off"
  else bad "when the sharing ends it goes off"; jq -c '{pantallaCompartida}' "$W/estado-pantalla2-despues.json" 2>/dev/null | sed 's/^/        /'; fi
  mata "$PWPID"; unset 'QSP[-1]'
elif (( TODO )); then
  bad "pipewire is installed to try the shared screen"
else
  echo "skip: falta pipewire, no se probó la pantalla compartida"
fi

# La pantalla de inicio de sesión. Si su QML se rompe, SDDM pone callado su tema de reserva y
# nadie lo nota hasta ver otra pantalla al prender; por eso también falla si aparece "Fallback".
GREETER="$(command -v sddm-greeter-qt6 || true)"
pantalla() {   # pantalla <carpeta del tema> <log>: la carga en modo de prueba y dice si quedó la de Remanso, limpia
  local tema="$1" log="$2" h="${2%.log}-home" pid vivo=1 _
  mkdir -p "$h"
  setsid env -i HOME="$h" XDG_RUNTIME_DIR="$RUN" PATH="$W/bin:/usr/bin:/bin" LANG=C.UTF-8 WAYLAND_DISPLAY=wayland-1 \
    QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software QT_FORCE_STDERR_LOGGING=1 \
    "$GREETER" --test-mode --theme "$tema" >"$log" 2>&1 &
  QSP+=("$!"); pid="$!"
  for _ in $(seq 1 60); do grep -qE 'Adding view|Fallback to embedded' "$log" 2>/dev/null && break; sleep 0.25; done
  sleep 1.5
  kill -0 "$pid" 2>/dev/null || vivo=0
  mata "$pid"; unset 'QSP[-1]'
  (( vivo )) && grep -qF "Loading file://$tema/Main.qml" "$log" && grep -q 'Adding view' "$log" \
    && ! grep -q 'Fallback to embedded theme' "$log" && ! errores "$log" >/dev/null && ! grep -qE 'file://[^ ]*\.qml:[0-9]+' "$log"
}
if (( SIN_INICIO )); then
  echo "skip: --sin-inicio, no se cargó la pantalla de inicio de sesión"
elif [[ -z "$GREETER" ]]; then
  echo "skip: falta sddm-greeter-qt6, no se cargó la pantalla de inicio de sesión"
  if (( TODO )); then bad "the login screen can be loaded (sddm-greeter-qt6 is missing)"; fi
else
  echo "Login screen"
  # Un error que solo sale al cargarla (un nombre que no existe) y otro que SDDM no puede cargar (un módulo que no hay)
  cp -a "$REPO/sddm/remanso" "$W/sddm-rota"; cp -a "$REPO/sddm/remanso" "$W/sddm-mala"
  sed -i 's/Component.onCompleted: passInput.forceActiveFocus()/Component.onCompleted: { passInput.forceActiveFocus(); noExiste.x = 1 }/' "$W/sddm-rota/Main.qml"
  sed -i 's/^import SddmComponents 2.0$/import SddmComponents 2.0\nimport NoExiste 1.0/' "$W/sddm-mala/Main.qml"
  if grep -q noExiste "$W/sddm-rota/Main.qml" && ! pantalla "$W/sddm-rota" "$W/sddm-rota.log" && grep -q noExiste "$W/sddm-rota.log"; then
    ok "a mistake that only shows when the login screen loads is caught"
  else bad "a mistake that only shows when the login screen loads is caught" "$W/sddm-rota.log"; fi
  if grep -q NoExiste "$W/sddm-mala/Main.qml" && ! pantalla "$W/sddm-mala" "$W/sddm-mala.log" && grep -q 'Fallback to embedded theme' "$W/sddm-mala.log"; then
    ok "a login screen SDDM cannot load (it would quietly show its own instead) is caught"
  else bad "a login screen SDDM cannot load (it would quietly show its own instead) is caught" "$W/sddm-mala.log"; fi
  # La de verdad, instalada por el instalador en una raíz de mentira
  if REMANSO_RAIZ="$W/raiz" bash "$REPO/installer/sddm-remanso.sh" >"$W/sddm-instala.log" 2>&1 \
     && pantalla "$W/raiz/usr/share/sddm/themes/remanso" "$W/sddm.log"; then
    ok "the login screen loads as installed, without QML errors"
  else bad "the login screen loads as installed, without QML errors" "$W/sddm.log"; fi
fi

# Nada de lo que lanzó la prueba sigue corriendo (antes quedaban esperas colgadas de swaync-client)
for p in "${QSP[@]}"; do mata "$p"; done; QSP=(); mata "$SWAY"; SWAY=""; sleep 0.5
quedan=$(for e in /proc/[0-9]*/environ; do { grep -qxF "XDG_RUNTIME_DIR=$RUN" < <(tr '\0' '\n' < "$e") && echo "${e//[^0-9]/}"; } 2>/dev/null; done)
if [[ -z "$quedan" ]]; then ok "nothing the test started keeps running"
else bad "nothing the test started keeps running"; ps -o pid=,args= -p "${quedan//$'\n'/,}" | cut -c1-120 | sed 's/^/        /'; fi

printf '\n%s passed, %s failed\n' "$OK" "$BAD"
(( BAD == 0 ))
