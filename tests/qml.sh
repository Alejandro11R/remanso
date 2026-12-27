#!/usr/bin/env bash
# Carga de verdad cada ventana de Quickshell (barra, isla, panel, overview y las piezas a pedido)
# en un sway sin pantalla, aparte de tu sesión, y falla si sale cualquier error de QML.
# También carga la pantalla de inicio de sesión (sddm/remanso) tal como la deja installer/sddm-remanso.sh.
# Uso: bash tests/qml.sh [--todo]   Necesita sway, quickshell y jq; sin ellos avisa y no prueba nada.
#      Sin sddm-greeter-qt6 se salta la pantalla de inicio. Con --todo (en GitHub) lo que falte es un fallo.
# Primero se prueba a sí misma: una copia con un error puesto a propósito tiene que fallar.
# Nunca abre el espejo de cámara (encendería la webcam), y lo que toca el sistema o la red
# (volumen, red, Bluetooth, portapapeles, actualizaciones...) va a programas de mentira.
set -uo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TODO=0; [[ "${1:-}" == --todo ]] && TODO=1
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
errores() { grep -E ' ERROR|@[^ ]*\.qml\[[0-9]+:[0-9]+\]|ReferenceError|TypeError|is not a type|non-existent property|Cannot assign' "$1" | grep -v 'built against'; }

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
  for p in pestana progreso escritorio personalizar lanzador sesion cuentagotas notas; do ipc abrir "$p" HEADLESS-1; done
  ipc isla '{"tipo":"volumen","valor":"40"}' HEADLESS-1
  ipc isla '{"tipo":"musica","estado":"Playing","titulo":"Canción","artista":"Alguien","imagen":""}' HEADLESS-1
  ipc isla '{"tipo":"estado","titulo":"Prueba","texto":"hola","icono":""}' HEADLESS-1
  ipc isla '{"tipo":"grabacion","estado":"inicio","archivo":""}' HEADLESS-1
  termina

  # El panel y el overview se cierran solos al perder el foco: pueden irse antes
  arranca panel PANEL_MODO=todo PANEL_MON=HEADLESS-1; sleep 1.5; termina puede-irse
  arranca overview OVERVIEW_MON=HEADLESS-1; sleep 1.5; termina puede-irse
  printf '%s\n' "${MALAS[@]}" > "$salida"
}
arranca() {   # arranca <config> [VAR=valor...]: lo lanza en su propio grupo y espera a que cargue (o falle)
  PARTE="$1"; shift; FALLO=()
  setsid "${Q[@]}" "$@" qs -p "$QD/$PARTE" >"$QH/$PARTE.log" 2>&1 &
  QSP+=("$!")
  local _; for _ in $(seq 1 60); do grep -qE 'Configuration Loaded|Failed to load' "$QH/$PARTE.log" 2>/dev/null && break; sleep 0.25; done
}
ipc() {   # una llamada a la ventana que está corriendo; si no contesta, la parte falla
  local destino="$PARTE"; [[ "$PARTE" == barra ]] || destino=alejo
  timeout 5 "${Q[@]}" qs -p "$QD/$PARTE" ipc call "$destino" "$@" >/dev/null 2>&1 || FALLO+=("$*")
  sleep 0.8
}
termina() {   # sigue vivo hasta el final, sin errores y con cada llamada contestada
  local pid="${QSP[-1]}" log="$QH/$PARTE.log" vivo=1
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
for parte in barra alejo panel overview; do
  if grep -qx "$parte" "$W/malas"; then bad "$parte loads and opens every window without QML errors" "$W/h/$parte.log"
  else ok "$parte loads and opens every window without QML errors"; fi
done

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
if [[ -z "$GREETER" ]]; then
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
