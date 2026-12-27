.pragma library
// Los planes B de la barra: lo que se pregunta cada 6 s con sh solo si la pieza que escucha no está lista
// (su módulo de Quickshell falta o no hay nada detrás). Cada trozo imprime líneas clave=valor, las mismas
// que lee EstadoSistema.procesarSonda. tests/test_install.sh los saca de aquí y los prueba sin Quickshell.
// Todo programa de fuera va con timeout: sin su servicio, alguno no responde nunca (bluetoothctl sin bluetoothd)
// y una sola parte colgada dejaría de pie la sonda entera, sin volver a preguntar nada.

var sonido =
    "vol=''; mute=0; " +
    "if command -v pamixer >/dev/null 2>&1; then " +
    "vol=$(timeout 2 pamixer --get-volume 2>/dev/null || echo 0); " +
    "[ \"$(timeout 2 pamixer --get-mute 2>/dev/null)\" = true ] && mute=1; " +
    "elif command -v wpctl >/dev/null 2>&1; then " +
    "w=$(timeout 2 wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo ''); " +
    "case \"$w\" in *MUTED*) mute=1;; esac; " +
    "vol=$(printf '%s' \"$w\" | awk '{printf \"%d\", $2*100}'); " +
    "fi; " +
    "printf 'vol=%s\\nmute=%s\\n' \"${vol:-0}\" \"$mute\"; " +
    "sn=''; sd=''; " +
    "if command -v pactl >/dev/null 2>&1; then " +
    // tr -d y no a espacios: con el salto de línea vuelto espacio el nombre nunca coincidía con el de pactl list
    "sn=$(timeout 2 pactl get-default-sink 2>/dev/null | tr -d '\\n\\r='); " +
    "if [ -n \"$sn\" ]; then " +
    "sd=$(timeout 2 pactl list sinks 2>/dev/null | awk -v s=\"$sn\" '$1==\"Name:\"{f=($2==s)} f&&/^[[:space:]]*Description:/{sub(/^[[:space:]]*Description:[[:space:]]*/,\"\"); print; exit}' | tr -d '\\n\\r='); " +
    "fi; fi; " +
    "printf 'sink_nom=%s\\nsink_desc=%s\\n' \"$sn\" \"$sd\"; ";

var red =
    "net_t=off; net_n=''; net_s=0; wifi_on=0; " +
    "if command -v nmcli >/dev/null 2>&1; then " +
    "[ \"$(timeout 2 nmcli radio wifi 2>/dev/null)\" = enabled ] && wifi_on=1; " +
    "nl=$(timeout 2 nmcli -t -f TYPE,STATE,CONNECTION dev 2>/dev/null | awk -F: '$2==\"connected\"{print $1\"|\"$3; exit}'); " +
    "case \"$nl\" in " +
    "wifi\\|*) net_t=wifi; net_n=\"${nl#wifi|}\"; net_s=$(timeout 2 nmcli -t -f ACTIVE,SIGNAL dev wifi 2>/dev/null | awk -F: '$1==\"yes\"{print $2; exit}');; " +
    "ethernet\\|*) net_t=eth; net_n=\"${nl#ethernet|}\";; " +
    "esac; " +
    "else " +
    "for st in \"${SYSFS:-/sys}\"/class/net/*/operstate; do " +
    "iface=$(basename \"$(dirname \"$st\")\"); [ \"$iface\" = lo ] && continue; " +
    "if [ \"$(cat \"$st\" 2>/dev/null)\" = up ]; then " +
    "case \"$iface\" in wl*) net_t=wifi; wifi_on=1;; *) net_t=eth;; esac; net_n=\"$iface\"; break; fi; done; " +
    "fi; " +
    "printf 'net_tipo=%s\\nnet_nom=%s\\nnet_sig=%s\\nwifi_on=%s\\n' \"$net_t\" \"$(printf '%s' \"$net_n\" | tr '\\n\\r=' '   ')\" \"${net_s:-0}\" \"$wifi_on\"; ";

var bluetooth =
    "bt=0; " +
    "if command -v bluetoothctl >/dev/null 2>&1; then " +
    "timeout 2 bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && bt=1; fi; " +
    "printf 'bt_on=%s\\n' \"$bt\"; ";

// Las cámaras cuyo driver no tiene contador: fuser (~200 ms) solo para esas
function camarasSinContador(devs) {
    var lista = devs.map(function (d) { return "'" + String(d).replace(/'/g, "") + "'"; }).join(" ");
    return "cam=0; for d in " + lista + "; do " +
        "if command -v fuser >/dev/null 2>&1 && timeout 2 fuser \"$d\" >/dev/null 2>&1; then cam=1; break; fi; done; " +
        "printf 'cam_fuser=%s\\n' \"$cam\"; ";
}

// Qué archivos leer: se busca una vez al arrancar y cada 60 s (un micrófono o una cámara USB que se conectan).
// Solo usa lo que trae sh (read, globs), sin arrancar un programa por archivo; pgrep una vez por minuto, por si
// otro programa lanzó wf-recorder sin dejar su número en /tmp/wf_recorder.pid.
var descubre =
    "S=\"${SYSFS:-/sys}\"; P=\"${PROCFS:-/proc}\"; " +
    "for h in \"$S\"/class/hwmon/hwmon*; do n=''; read -r n < \"$h/name\" 2>/dev/null; " +
    "if [ \"$n\" = coretemp ] || [ \"$n\" = k10temp ]; then echo \"temp=$h/temp1_input\"; break; fi; done; " +
    "bat=''; for p in \"$S\"/class/power_supply/*; do [ -d \"$p\" ] || continue; " +
    "sc=''; read -r sc < \"$p/scope\" 2>/dev/null; [ \"$sc\" = Device ] && continue; " +
    "tp=''; read -r tp < \"$p/type\" 2>/dev/null; " +
    "if [ \"$tp\" = Battery ] && [ -z \"$bat\" ]; then bat=1; echo \"bat=$p/capacity\"; fi; " +
    "if [ \"$tp\" = Mains ]; then echo \"ac=$p/online\"; fi; done; " +
    "for b in \"$S\"/class/backlight/*; do [ -r \"$b/brightness\" ] || continue; echo \"bri=$b\"; break; done; " +
    "for m in \"$P\"/asound/card*/pcm*c/sub*/status; do [ -e \"$m\" ] && echo \"mic=$m\"; done; " +
    "for v in \"$S\"/class/video4linux/video*; do [ -e \"$v\" ] || continue; " +
    "if [ -r \"$v/device/driver/module/refcnt\" ]; then echo \"cam=$v/device/driver/module/refcnt\"; " +
    "else echo \"camf=/dev/${v##*/}\"; fi; done; " +
    // Los cables con su aparato (no los virtuales como docker0 o virbr0), por si NetworkManager no los maneja
    "for n in \"$S\"/class/net/*; do [ -e \"$n/device\" ] || continue; case \"${n##*/}\" in wl*) continue;; esac; " +
    "echo \"cable=$n/operstate\"; done; " +
    "[ -x \"$HOME/.local/bin/remanso-chip\" ] && echo chip=1; " +
    "r=$(pgrep -o -x wf-recorder 2>/dev/null) && echo \"rec_pid=$r\"; " +
    "true";
