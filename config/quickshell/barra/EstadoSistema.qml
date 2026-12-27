// Estado ligero del sistema para la barra unificada y la Isla Dinámica.
// Usa una sola sonda shell cada 6 s, MPRIS nativo y cargadores bajo demanda
// para Bandeja, Control y Clima (cero polling innecesario en reposo).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

Singleton {
    id: sys

    signal evento(var datos)

    // Reloj (actualizado cada 15 s)
    property date ahora: new Date()
    readonly property string horaTxt: Qt.formatTime(ahora, "hh:mm")
    readonly property string fechaCorta: TemaBarra.diasCortos[ahora.getDay()] + " " + ahora.getDate()
    readonly property string fechaLarga: {
        const d = ahora;
        const nomDia = TemaBarra.dias[d.getDay()];
        const mes = TemaBarra.meses[d.getMonth()];
        return TemaBarra.es
            ? nomDia.charAt(0).toUpperCase() + nomDia.slice(1) + " " + d.getDate() + " de " + mes
            : nomDia + ", " + mes + " " + d.getDate();
    }

    // MPRIS nativo
    property int playerIdx: 0
    readonly property var players: {
        const todos = Mpris.players.values;
        const res = [];
        for (let i = 0; i < todos.length; i++) {
            const p = todos[i];
            if (p && (p.isPlaying || p.trackTitle)) res.push(p);
        }
        return res;
    }
    readonly property var player: {
        const ps = players;
        if (ps.length === 0) return null;
        if (playerIdx >= 0 && playerIdx < ps.length) {
            const elegido = ps[playerIdx];
            if (elegido && elegido.isPlaying) return elegido;
        }
        const sonando = ps.find(p => p.isPlaying);
        if (sonando) return sonando;
        return ps[Math.max(0, Math.min(playerIdx, ps.length - 1))] || null;
    }
    function elegirReproductor(i) {
        if (i >= 0 && i < players.length) playerIdx = i;
    }

    // Métricas de la sonda (cada 6 s)
    property var cpuPrev: null
    property real cpu: 0
    property real ram: 0
    property string ramTxt: "0 GB"
    property int temp: 0
    property int bateria: -1
    property bool acOnline: false
    property bool acInicializado: false
    property int volumen: 0
    property bool mute: false
    property int brillo: -1
    property string netTipo: "off"
    property string netNombre: ""
    property int netSenal: 0
    property int notifCount: 0
    property bool dnd: false
    property bool grabando: false
    property int recSeg: 0
    property int recInicioEpoch: 0
    property bool micActivo: false
    property bool camActivo: false
    property bool wifiOn: false
    property bool btOn: false
    property string chipTexto: ""
    property string chipTooltip: ""
    property string sinkNombre: ""
    property string sinkDesc: ""
    property bool sinkInicializado: false

    // Estado bajo demanda: Control, Bandeja, Clima, Audio, Energía, Wi-Fi, BT, Actualizaciones
    property var estadoAmbiente: ({
        ambiente: "normal",
        luz: false,
        dnd: false,
        calor: true,
        efectos: TemaBarra.efectos
    })
    property var shelfItems: []
    property var clipItems: []
    property var clima: null
    property double ultimoClimaMs: 0
    property var audioSinks: []
    property string perfilEnergia: ""
    property var perfilesDisponibles: []
    property var wifiRedes: []
    property bool wifiCargando: false
    property var btDispositivos: []
    property int actualizaciones: 0
    property double ultimoUpdMs: 0

    readonly property string shelfPath: (Quickshell.env("XDG_STATE_HOME") || (TemaBarra.casa + "/.local/state")) + "/alejodots/shelf.json"

    Timer {
        interval: 15000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: sys.ahora = new Date()
    }

    // Timer de 1 s solo cuando se está grabando la pantalla
    Timer {
        interval: 1000
        repeat: true
        running: sys.grabando
        onTriggered: {
            if (sys.recInicioEpoch > 0) {
                sys.recSeg = Math.max(0, Math.floor(Date.now() / 1000) - sys.recInicioEpoch);
            } else {
                sys.recSeg += 1;
            }
        }
    }

    // Chip de clima inicial y refresco suave cada 30 min solo si está activado
    Timer {
        interval: 3000
        running: TemaBarra.climaEnBarra
        repeat: false
        onTriggered: sys.cargarClima(false)
    }
    Timer {
        interval: 1800000
        running: TemaBarra.climaEnBarra
        repeat: true
        onTriggered: sys.cargarClima(false)
    }

    // Sonda única y liviana cada 6 s
    Timer {
        interval: 6000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: sys.refrescar()
    }

    function refrescar() {
        if (!sonda.running) sonda.running = true;
    }

    function procesarSonda(raw) {
        const kv = {};
        const lines = String(raw || "").split("\n");
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i];
            const eq = line.indexOf("=");
            if (eq > 0) kv[line.slice(0, eq)] = line.slice(eq + 1);
        }

        // CPU delta
        if (kv.cpu) {
            const parts = kv.cpu.trim().split(/\s+/).map(Number);
            if (parts.length >= 5) {
                let total = 0;
                for (let j = 0; j < parts.length; j++) total += (parts[j] || 0);
                const libre = (parts[3] || 0) + (parts[4] || 0);
                if (sys.cpuPrev && total > sys.cpuPrev[0]) {
                    sys.cpu = Math.max(0, Math.min(1, 1 - (libre - sys.cpuPrev[1]) / (total - sys.cpuPrev[0])));
                }
                sys.cpuPrev = [total, libre];
            }
        }

        // RAM
        if (kv.memt && kv.mema) {
            const mt = Number(kv.memt) || 0;
            const ma = Number(kv.mema) || 0;
            if (mt > 0) {
                sys.ram = Math.max(0, Math.min(1, 1 - ma / mt));
                const gb = ((mt - ma) / 1048576).toFixed(1);
                sys.ramTxt = (TemaBarra.es ? gb.replace(".", ",") : gb) + " GB";
            }
        }

        // Temperatura
        if (kv.temp !== undefined) sys.temp = Math.round((Number(kv.temp) || 0) / 1000);

        // Batería y cargador (emite evento solo en cambios reales tras el arranque)
        const bat = Number(kv.bat);
        sys.bateria = isNaN(bat) ? -1 : bat;
        const nuevoAc = kv.ac === "1";
        if (sys.bateria >= 0) {
            if (sys.acInicializado && nuevoAc !== sys.acOnline) {
                sys.evento({
                    tipo: "estado",
                    titulo: nuevoAc
                        ? TemaBarra.t("Cargador conectado", "Charger plugged in")
                        : TemaBarra.t("En batería", "On battery"),
                    texto: sys.bateria + "%",
                    icono: nuevoAc ? "\uf0e7" : "\uf242"
                });
            }
            sys.acOnline = nuevoAc;
            sys.acInicializado = true;
        }

        // Volumen, brillo, red, notificaciones
        if (kv.vol !== undefined && kv.vol !== "") sys.volumen = Math.max(0, Math.min(100, Number(kv.vol) || 0));
        if (kv.mute !== undefined) sys.mute = kv.mute === "1";
        const bri = Number(kv.bri);
        sys.brillo = (kv.bri === undefined || kv.bri === "" || isNaN(bri)) ? -1 : bri;
        sys.netTipo = kv.net_tipo || "off";
        sys.netNombre = kv.net_nom || "";
        sys.netSenal = Number(kv.net_sig) || 0;
        sys.notifCount = Math.max(0, Number(kv.notif) || 0);
        sys.dnd = kv.dnd === "1";

        // Grabación
        const recOn = kv.rec === "1";
        if (recOn) {
            const inicio = Number(kv.rec_ini) || 0;
            if (!sys.grabando || inicio > 0) {
                sys.recInicioEpoch = inicio > 0 ? inicio : Math.floor(Date.now() / 1000);
            }
            sys.recSeg = Math.max(0, Math.floor(Date.now() / 1000) - sys.recInicioEpoch);
        } else {
            sys.recInicioEpoch = 0;
            sys.recSeg = 0;
        }
        sys.grabando = recOn;

        // Privacidad y radios
        sys.micActivo = kv.mic === "1";
        sys.camActivo = kv.cam === "1";
        sys.wifiOn = kv.wifi_on === "1";
        sys.btOn = kv.bt_on === "1";

        // Chip opcional genérico del usuario ($HOME/.local/bin/remanso-chip)
        sys.chipTexto = (kv.chip_txt || "").trim();
        sys.chipTooltip = (kv.chip_tip || "").trim();

        // Salida de audio por defecto (aviso estilo Alcove al cambiar, tras el arranque)
        const nuevoSink = (kv.sink_nom || "").trim();
        const nuevaDesc = (kv.sink_desc || "").trim() || nuevoSink;
        if (nuevoSink !== "") {
            if (sys.sinkInicializado && nuevoSink !== sys.sinkNombre) {
                const esBt = /bluez|bluetooth/i.test(nuevoSink + " " + nuevaDesc);
                sys.evento({
                    tipo: "estado",
                    titulo: TemaBarra.t("Salida de audio", "Audio output"),
                    texto: nuevaDesc,
                    icono: esBt ? "\uf293" : "\uf028"
                });
            }
            sys.sinkNombre = nuevoSink;
            sys.sinkDesc = nuevaDesc;
            sys.sinkInicializado = true;
        }
    }

    Process {
        id: sonda
        command: ["sh", "-c",
            "awk '/^cpu /{print \"cpu=\"$2,$3,$4,$5,$6,$7,$8,$9; exit}' /proc/stat 2>/dev/null; " +
            "awk '/^MemTotal:/{print \"memt=\"$2}/^MemAvailable:/{print \"mema=\"$2}' /proc/meminfo 2>/dev/null; " +
            "t=0; for h in /sys/class/hwmon/hwmon*; do n=$(cat \"$h/name\" 2>/dev/null); " +
            "if [ \"$n\" = coretemp ] || [ \"$n\" = k10temp ]; then t=$(cat \"$h/temp1_input\" 2>/dev/null || echo 0); break; fi; done; " +
            "printf 'temp=%s\\n' \"${t:-0}\"; " +
            "bat=-1; ac=0; " +
            "for p in /sys/class/power_supply/*; do " +
            "[ -d \"$p\" ] || continue; " +
            "sc=$(cat \"$p/scope\" 2>/dev/null); [ \"$sc\" = Device ] && continue; " +
            "tp=$(cat \"$p/type\" 2>/dev/null); " +
            "if [ \"$tp\" = Battery ] && [ \"$bat\" = -1 ]; then bat=$(cat \"$p/capacity\" 2>/dev/null || echo -1); fi; " +
            "if [ \"$tp\" = Mains ] && [ \"$(cat \"$p/online\" 2>/dev/null)\" = 1 ]; then ac=1; fi; " +
            "done; " +
            "printf 'bat=%s\\nac=%s\\n' \"${bat:--1}\" \"$ac\"; " +
            "vol=''; mute=0; " +
            "if command -v pamixer >/dev/null 2>&1; then " +
            "vol=$(pamixer --get-volume 2>/dev/null || echo 0); " +
            "[ \"$(pamixer --get-mute 2>/dev/null)\" = true ] && mute=1; " +
            "elif command -v wpctl >/dev/null 2>&1; then " +
            "w=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo ''); " +
            "case \"$w\" in *MUTED*) mute=1;; esac; " +
            "vol=$(printf '%s' \"$w\" | awk '{printf \"%d\", $2*100}'); " +
            "fi; " +
            "printf 'vol=%s\\nmute=%s\\n' \"${vol:-0}\" \"$mute\"; " +
            "bri=-1; " +
            "if command -v brightnessctl >/dev/null 2>&1; then " +
            "b=$(brightnessctl -m -c backlight 2>/dev/null | head -n1 | cut -d, -f4 | tr -d '%'); " +
            "case \"$b\" in ''|*[!0-9]*) ;; *) bri=\"$b\";; esac; " +
            "fi; " +
            "printf 'bri=%s\\n' \"$bri\"; " +
            "net_t=off; net_n=''; net_s=0; wifi_on=0; " +
            "if command -v nmcli >/dev/null 2>&1; then " +
            "[ \"$(nmcli radio wifi 2>/dev/null)\" = enabled ] && wifi_on=1; " +
            "nl=$(nmcli -t -f TYPE,STATE,CONNECTION dev 2>/dev/null | awk -F: '$2==\"connected\"{print $1\"|\"$3; exit}'); " +
            "case \"$nl\" in " +
            "wifi\\|*) net_t=wifi; net_n=\"${nl#wifi|}\"; net_s=$(nmcli -t -f ACTIVE,SIGNAL dev wifi 2>/dev/null | awk -F: '$1==\"yes\"{print $2; exit}');; " +
            "ethernet\\|*) net_t=eth; net_n=\"${nl#ethernet|}\";; " +
            "esac; " +
            "else " +
            "for st in /sys/class/net/*/operstate; do " +
            "iface=$(basename \"$(dirname \"$st\")\"); [ \"$iface\" = lo ] && continue; " +
            "if [ \"$(cat \"$st\" 2>/dev/null)\" = up ]; then " +
            "case \"$iface\" in wl*) net_t=wifi; wifi_on=1;; *) net_t=eth;; esac; net_n=\"$iface\"; break; fi; done; " +
            "fi; " +
            "printf 'net_tipo=%s\\nnet_nom=%s\\nnet_sig=%s\\nwifi_on=%s\\n' \"$net_t\" \"$(printf '%s' \"$net_n\" | tr '\\n\\r=' '   ')\" \"${net_s:-0}\" \"$wifi_on\"; " +
            "nc=0; dnd=0; " +
            "if command -v swaync-client >/dev/null 2>&1; then " +
            "nc=$(swaync-client -c 2>/dev/null || echo 0); " +
            "[ \"$(swaync-client -D 2>/dev/null)\" = true ] && dnd=1; " +
            "fi; " +
            "printf 'notif=%s\\ndnd=%s\\n' \"${nc:-0}\" \"$dnd\"; " +
            "rec=0; rec_ini=0; " +
            "if pgrep -x wf-recorder >/dev/null 2>&1; then " +
            "rec=1; cf=$(cat /tmp/wf_recorder_current_file 2>/dev/null); " +
            "if [ -n \"$cf\" ] && [ -e \"$cf\" ]; then rec_ini=$(stat -c %Y \"$cf\" 2>/dev/null || echo 0); fi; " +
            "fi; " +
            "printf 'rec=%s\\nrec_ini=%s\\n' \"$rec\" \"${rec_ini:-0}\"; " +
            "mic=0; " +
            "if grep -q '^state: RUNNING' /proc/asound/card*/pcm*c/sub*/status 2>/dev/null; then mic=1; fi; " +
            "cam=0; " +
            // La cámara está en uso si el contador de su driver sube (un archivo, sin recorrer los procesos);
            // fuser, que tarda ~200 ms, queda solo para una cámara cuyo driver no tiene contador
            "for v in \"${SYSFS:-/sys}\"/class/video4linux/video*; do [ -e \"$v\" ] || continue; " +
            "if [ -r \"$v/device/driver/module/refcnt\" ]; then " +
            "[ \"$(cat \"$v/device/driver/module/refcnt\")\" -gt 0 ] 2>/dev/null && { cam=1; break; }; " +
            "elif command -v fuser >/dev/null 2>&1 && fuser \"/dev/${v##*/}\" >/dev/null 2>&1; then cam=1; break; fi; done; " +
            "printf 'mic=%s\\ncam=%s\\n' \"$mic\" \"$cam\"; " +
            "bt=0; " +
            "if command -v bluetoothctl >/dev/null 2>&1; then " +
            "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && bt=1; fi; " +
            "printf 'bt_on=%s\\n' \"$bt\"; " +
            "chip_t=''; chip_p=''; " +
            "if [ -x \"$HOME/.local/bin/remanso-chip\" ] && command -v jq >/dev/null 2>&1; then " +
            "cj=$(timeout 1 \"$HOME/.local/bin/remanso-chip\" 2>/dev/null || true); " +
            "if [ -n \"$cj\" ]; then " +
            "chip_t=$(printf '%s' \"$cj\" | jq -r '.text // \"\"' 2>/dev/null | tr '\\n\\r=' '   '); " +
            "chip_p=$(printf '%s' \"$cj\" | jq -r '.tooltip // \"\"' 2>/dev/null | tr '\\n\\r=' '   '); " +
            "fi; fi; " +
            "printf 'chip_txt=%s\\nchip_tip=%s\\n' \"$chip_t\" \"$chip_p\"; " +
            "sn=''; sd=''; " +
            "if command -v pactl >/dev/null 2>&1; then " +
            "sn=$(pactl get-default-sink 2>/dev/null | tr '\\n\\r=' '   '); " +
            "if [ -n \"$sn\" ]; then " +
            "sd=$(pactl list sinks 2>/dev/null | awk -v s=\"$sn\" '$1==\"Name:\"{f=($2==s)} f&&/^[[:space:]]*Description:/{sub(/^[[:space:]]*Description:[[:space:]]*/,\"\"); print; exit}' | tr '\\n\\r=' '   '); " +
            "fi; fi; " +
            "printf 'sink_nom=%s\\nsink_desc=%s\\n' \"$sn\" \"$sd\""
        ]
        stdout: StdioCollector {
            onStreamFinished: sys.procesarSonda(text)
        }
    }

    // --- Control bajo demanda ---
    function cargarControl() {
        refrescar();
        if (!leeAmb.running) leeAmb.running = true;
    }
    Process {
        id: leeAmb
        command: [TemaBarra.alejo, "ambiente", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { sys.estadoAmbiente = Object.assign({}, sys.estadoAmbiente, JSON.parse(text)); } catch (e) {}
            }
        }
    }
    Timer {
        id: releeControl
        interval: 350
        onTriggered: sys.cargarControl()
    }
    function ejecutarControl(cmd) {
        Quickshell.execDetached(cmd);
        releeControl.restart();
    }

    // --- Clima bajo demanda (máximo una vez cada 15 min) ---
    function cargarClima(forzar) {
        const ahoraMs = Date.now();
        if (!forzar && sys.clima && (ahoraMs - sys.ultimoClimaMs) < 900000) return;
        if (!leeClima.running) leeClima.running = true;
    }
    Process {
        id: leeClima
        command: [TemaBarra.cfg + "/hypr/UserScripts/weather-panel.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    if (d && typeof d === "object") {
                        sys.clima = d;
                        sys.ultimoClimaMs = Date.now();
                    }
                } catch (e) {}
            }
        }
    }

    // --- Bandeja bajo demanda (Estante / Shelf + cliphist) ---
    function cargarBandeja() {
        if (!leeShelf.running) leeShelf.running = true;
        if (!leeClip.running) leeClip.running = true;
    }
    Process {
        id: leeShelf
        command: ["python3", "-c",
            "import json,os,sys,urllib.parse\n" +
            "p=sys.argv[1]\n" +
            "try: arr=json.load(open(p,encoding='utf8')) if os.path.exists(p) else []\n" +
            "except Exception: arr=[]\n" +
            "if not isinstance(arr,list): arr=[]\n" +
            "IMGS={'.png','.jpg','.jpeg','.webp','.gif','.bmp'}\n" +
            "for x in arr:\n" +
            " if not isinstance(x,dict): continue\n" +
            " r=str(x.get('ruta') or '')\n" +
            " t=str(x.get('texto') or '')\n" +
            " if r.startswith('/') and os.path.exists(r):\n" +
            "  ext=os.path.splitext(r)[1].lower()\n" +
            "  x.setdefault('esDir', os.path.isdir(r))\n" +
            "  x.setdefault('esImg', (not x['esDir']) and (ext in IMGS))\n" +
            "  x.setdefault('ext', ext.lstrip('.'))\n" +
            "  x.setdefault('nombre', os.path.basename(r) or r)\n" +
            " elif r.startswith('http://') or r.startswith('https://'):\n" +
            "  x.setdefault('esDir', False); x.setdefault('esImg', False); x.setdefault('ext', 'url')\n" +
            "  x.setdefault('nombre', urllib.parse.urlparse(r).netloc or r[:28])\n" +
            " else:\n" +
            "  x.setdefault('esDir', False); x.setdefault('esImg', False); x.setdefault('ext', 'txt')\n" +
            "  x.setdefault('nombre', t[:28])\n" +
            "print(json.dumps(arr,ensure_ascii=False))",
            sys.shelfPath
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    sys.shelfItems = Array.isArray(arr) ? arr : [];
                } catch (e) { sys.shelfItems = []; }
            }
        }
    }
    Process {
        id: leeClip
        command: ["sh", "-c", "command -v cliphist >/dev/null 2>&1 && cliphist list | head -n 6 || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text || "").split("\n").filter(l => l.trim() !== "");
                const out = [];
                for (let i = 0; i < lines.length; i++) {
                    const raw = lines[i];
                    const tab = raw.indexOf("\t");
                    let label = (tab >= 0 ? raw.slice(tab + 1) : raw).trim();
                    if (/^\[\[\s*binary data\b/i.test(label)) {
                        const res = label.match(/(\d+\s*[x×]\s*\d+)/);
                        const base = TemaBarra.t("[Imagen]", "[Image]");
                        label = res ? (base.slice(0, -1) + " · " + res[1].replace("x", "×") + "]") : base;
                    }
                    out.push({ raw: raw, texto: label });
                }
                sys.clipItems = out;
            }
        }
    }
    Process {
        id: shelfMod
        property string accion: ""
        property string dato: ""
        command: ["python3", "-c",
            "import json,os,subprocess,sys,time,urllib.parse\n" +
            "p,acc,dato=sys.argv[1],sys.argv[2],sys.argv[3]\n" +
            "os.makedirs(os.path.dirname(p),exist_ok=True)\n" +
            "IMGS={'.png','.jpg','.jpeg','.webp','.gif','.bmp'}\n" +
            "def meta(t):\n" +
            " t=t.strip()\n" +
            " if t.startswith('file://'): t=urllib.parse.unquote(t[7:])\n" +
            " if not t: return None\n" +
            " if t.startswith('/') and os.path.exists(t):\n" +
            "  isdir=os.path.isdir(t)\n" +
            "  ext=os.path.splitext(t)[1].lower()\n" +
            "  return {'texto':t[:300],'ruta':t,'esDir':isdir,'esImg':(not isdir) and (ext in IMGS),'ext':ext.lstrip('.'),'nombre':os.path.basename(t) or t}\n" +
            " if t.startswith('http://') or t.startswith('https://'):\n" +
            "  return {'texto':t[:300],'ruta':t,'esDir':False,'esImg':False,'ext':'url','nombre':urllib.parse.urlparse(t).netloc or t[:28]}\n" +
            " return {'texto':t[:300],'ruta':'','esDir':False,'esImg':False,'ext':'txt','nombre':t[:28]}\n" +
            "try: items=json.load(open(p,encoding='utf8'))\n" +
            "except Exception: items=[]\n" +
            "if not isinstance(items,list): items=[]\n" +
            "if acc=='add':\n" +
            " m=meta(dato)\n" +
            " if m:\n" +
            "  items=[x for x in items if x.get('texto')!=m['texto']]\n" +
            "  m['id']=str(int(time.time()*1000)); m['ts']=int(time.time())\n" +
            "  items.insert(0,m)\n" +
            " items=items[:16]\n" +
            "elif acc=='addclip':\n" +
            " try: t=subprocess.check_output(['wl-paste','-n'],text=True,timeout=2).strip()\n" +
            " except Exception: t=''\n" +
            " m=meta(t)\n" +
            " if m:\n" +
            "  items=[x for x in items if x.get('texto')!=m['texto']]\n" +
            "  m['id']=str(int(time.time()*1000)); m['ts']=int(time.time())\n" +
            "  items.insert(0,m)\n" +
            " items=items[:16]\n" +
            "elif acc=='addbatch':\n" +
            " try: arr=json.loads(dato)\n" +
            " except Exception: arr=[]\n" +
            " for idx,raw in enumerate(reversed(arr if isinstance(arr,list) else [])):\n" +
            "  m=meta(str(raw))\n" +
            "  if not m: continue\n" +
            "  items=[x for x in items if x.get('texto')!=m['texto']]\n" +
            "  m['id']=str(int(time.time()*1000))+str(idx); m['ts']=int(time.time())\n" +
            "  items.insert(0,m)\n" +
            " items=items[:16]\n" +
            "elif acc=='del':\n" +
            " items=[x for x in items if str(x.get('id'))!=dato]\n" +
            "tmp=p+'.tmp'; open(tmp,'w',encoding='utf8').write(json.dumps(items,ensure_ascii=False,indent=1)); os.replace(tmp,p)\n" +
            "print(json.dumps(items,ensure_ascii=False))",
            sys.shelfPath, accion, dato
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    if (Array.isArray(arr)) sys.shelfItems = arr;
                } catch (e) {}
            }
        }
    }
    function fijarTexto(txt) {
        if (!txt || String(txt).trim() === "") return;
        shelfMod.accion = "add";
        shelfMod.dato = String(txt);
        shelfMod.running = false;
        shelfMod.running = true;
    }
    function fijarPortapapeles() {
        shelfMod.accion = "addclip";
        shelfMod.dato = "";
        shelfMod.running = false;
        shelfMod.running = true;
    }
    function quitarShelf(id) {
        shelfMod.accion = "del";
        shelfMod.dato = String(id);
        shelfMod.running = false;
        shelfMod.running = true;
    }
    function copiarTexto(txt) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "_", String(txt || "")]);
    }
    function copiarClip(rawLine) {
        Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode | wl-copy", "_", String(rawLine || "")]);
    }
    function copiarArchivo(ruta) {
        const r = String(ruta || "");
        if (r === "") return;
        if (r.indexOf("/") === 0) {
            Quickshell.execDetached(["python3", "-c",
                "import os,subprocess,sys,urllib.parse\n" +
                "p=sys.argv[1]\n" +
                "if os.path.exists(p):\n" +
                " uri=('file://'+urllib.parse.quote(p)+'\\r\\n').encode('utf-8')\n" +
                " subprocess.run(['wl-copy','-t','text/uri-list'],input=uri)\n" +
                "else:\n" +
                " subprocess.run(['wl-copy'],input=p.encode('utf-8'))",
                r
            ]);
        } else {
            copiarTexto(r);
        }
    }
    function fijarVarios(lista) {
        if (!lista || lista.length === 0) return;
        shelfMod.accion = "addbatch";
        shelfMod.dato = JSON.stringify(lista);
        shelfMod.running = false;
        shelfMod.running = true;
    }
    function limpiarNotificaciones() {
        Quickshell.execDetached(["swaync-client", "-C"]);
        releeControl.restart();
    }

    // --- Selectores bajo demanda en Control (0 costo en reposo) ---
    function cargarSinks() {
        if (!leeSinks.running) leeSinks.running = true;
    }
    function elegirSink(name) {
        if (!name) return;
        Quickshell.execDetached(["pactl", "set-default-sink", String(name)]);
        sys.sinkNombre = String(name);
        releeSinks.restart();
        releeControl.restart();
    }
    Timer { id: releeSinks; interval: 350; onTriggered: sys.cargarSinks() }
    Process {
        id: leeSinks
        command: ["python3", "-c",
            "import json,subprocess; " +
            "def_s=subprocess.run(['pactl','get-default-sink'],capture_output=True,text=True).stdout.strip(); " +
            "r=subprocess.run(['pactl','-f','json','list','sinks'],capture_output=True,text=True); " +
            "arr=json.loads(r.stdout) if r.returncode==0 and r.stdout.strip() else []; " +
            "out=[{'name':s.get('name',''),'desc':s.get('description') or s.get('name',''),'activo':s.get('name','')==def_s,'bt':('bluez' in (s.get('name','')+s.get('description','')).lower())} for s in arr]; " +
            "print(json.dumps(out,ensure_ascii=False))"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    if (Array.isArray(arr)) sys.audioSinks = arr;
                } catch (e) {}
            }
        }
    }

    function cargarEnergia() {
        if (!leeEnergia.running) leeEnergia.running = true;
    }
    function elegirEnergia(perfil) {
        if (!perfil) return;
        sys.perfilEnergia = String(perfil);
        Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/perfil-energia.sh", "set", String(perfil)]);
        releeEnergia.restart();
    }
    Timer { id: releeEnergia; interval: 350; onTriggered: sys.cargarEnergia() }
    Process {
        id: leeEnergia
        command: ["python3", "-c",
            "import json,os,re,shutil,subprocess\n" +
            "sh=os.path.expanduser('~/.config/hypr/UserScripts/perfil-energia.sh')\n" +
            "if os.path.exists(sh):\n" +
            " cur=subprocess.run([sh,'get'],capture_output=True,text=True).stdout.strip()\n" +
            "elif shutil.which('powerprofilesctl'):\n" +
            " cur=subprocess.run(['powerprofilesctl','get'],capture_output=True,text=True).stdout.strip()\n" +
            "else:\n" +
            " cur=''\n" +
            "av=[]\n" +
            "if shutil.which('powerprofilesctl'):\n" +
            " lst=subprocess.run(['powerprofilesctl','list'],capture_output=True,text=True).stdout\n" +
            " for p in ('power-saver','balanced','performance'):\n" +
            "  if re.search(r'(?m)^\\*?\\s*'+re.escape(p)+r':', lst): av.append(p)\n" +
            "elif cur:\n" +
            " av=['power-saver','balanced']\n" +
            "print(json.dumps({'actual':cur,'disponibles':av}))"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    if (d && typeof d === "object") {
                        sys.perfilEnergia = String(d.actual || "");
                        sys.perfilesDisponibles = Array.isArray(d.disponibles) ? d.disponibles : [];
                    }
                } catch (e) {}
            }
        }
    }

    function cargarWifi(rescan) {
        if (leeWifi.running) return;
        sys.wifiCargando = true;
        leeWifi.rescan = Boolean(rescan);
        leeWifi.running = true;
    }
    function conectarWifi(ssid) {
        if (!ssid) return;
        Quickshell.execDetached(["nmcli", "dev", "wifi", "connect", String(ssid)]);
        releeControl.restart();
    }
    Process {
        id: leeWifi
        property bool rescan: false
        command: ["python3", "-c",
            "import json,shutil,subprocess,sys\n" +
            "if not shutil.which('nmcli'):\n" +
            " print('[]'); raise SystemExit\n" +
            "args=['nmcli','-t','-f','IN-USE,SIGNAL,SECURITY,SSID','dev','wifi','list','--rescan','yes' if sys.argv[1]=='1' else 'no']\n" +
            "r=subprocess.run(args,capture_output=True,text=True,timeout=12)\n" +
            "seen=set(); out=[]\n" +
            "for ln in r.stdout.splitlines():\n" +
            " parts=ln.split(':',3)\n" +
            " if len(parts)<4: continue\n" +
            " inuse,sig,sec,ssid=parts[0]=='*',parts[1],parts[2],parts[3].strip()\n" +
            " if not ssid or ssid in seen: continue\n" +
            " seen.add(ssid); out.append({'ssid':ssid,'sig':int(sig) if sig.isdigit() else 0,'sec':sec,'activo':inuse})\n" +
            "out.sort(key=lambda x:(not x['activo'], -x['sig']))\n" +
            "print(json.dumps(out[:6],ensure_ascii=False))",
            rescan ? "1" : "0"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                sys.wifiCargando = false;
                try {
                    const arr = JSON.parse(text);
                    if (Array.isArray(arr)) sys.wifiRedes = arr;
                } catch (e) {}
            }
        }
    }

    function cargarBluetooth() {
        if (!leeBt.running) leeBt.running = true;
    }
    function alternarBtDisp(mac, conectado) {
        if (!mac) return;
        Quickshell.execDetached(["bluetoothctl", conectado ? "disconnect" : "connect", String(mac)]);
        releeBt.restart();
    }
    Timer { id: releeBt; interval: 900; onTriggered: sys.cargarBluetooth() }
    Process {
        id: leeBt
        command: ["python3", "-c",
            "import json,shutil,subprocess\n" +
            "if not shutil.which('bluetoothctl'):\n" +
            " print('[]'); raise SystemExit\n" +
            "paired=subprocess.run(['bluetoothctl','devices','Paired'],capture_output=True,text=True,timeout=4).stdout.splitlines()\n" +
            "conn_raw=subprocess.run(['bluetoothctl','devices','Connected'],capture_output=True,text=True,timeout=4).stdout.splitlines()\n" +
            "conn={ln.split()[1] for ln in conn_raw if ln.startswith('Device ') and len(ln.split())>=2}\n" +
            "out=[]\n" +
            "for ln in paired:\n" +
            " if not ln.startswith('Device '): continue\n" +
            " parts=ln.split(' ',2)\n" +
            " if len(parts)<3: continue\n" +
            " out.append({'mac':parts[1],'nombre':parts[2].strip(),'conectado':parts[1] in conn})\n" +
            "print(json.dumps(out[:8],ensure_ascii=False))"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    if (Array.isArray(arr)) sys.btDispositivos = arr;
                } catch (e) {}
            }
        }
    }

    function cargarActualizaciones() {
        const ahoraMs = Date.now();
        if (sys.ultimoUpdMs > 0 && (ahoraMs - sys.ultimoUpdMs) < 21600000) return;
        if (!leeUpd.running) leeUpd.running = true;
    }
    Process {
        id: leeUpd
        command: ["sh", "-c", "command -v checkupdates >/dev/null 2>&1 && (checkupdates 2>/dev/null | wc -l) || echo 0"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(String(text || "").trim(), 10);
                sys.actualizaciones = isNaN(n) ? 0 : Math.max(0, n);
                sys.ultimoUpdMs = Date.now();
            }
        }
    }
    // --- Letras sincronizadas bajo demanda (lrclib.net; apagado = 0 red, 0 CPU) ---
    property bool letrasActivas: false
    property var letrasLineas: []
    property string letrasEstado: ""
    property string letrasClave: ""
    property var letrasCache: ({})
    property string _letrasArt: ""
    property string _letrasTit: ""

    readonly property string claveCancionActual: {
        const p = sys.player;
        if (!p || !p.trackTitle) return "";
        return (String(p.trackArtist || "").trim() + "|" + String(p.trackTitle || "").trim()).toLowerCase();
    }
    onClaveCancionActualChanged: {
        if (sys.letrasActivas) sys.cargarLetras();
    }

    function toggleLetras() {
        sys.letrasActivas = !sys.letrasActivas;
        if (sys.letrasActivas) sys.cargarLetras();
    }
    function cargarLetras() {
        const p = sys.player;
        if (!p || !p.trackTitle) {
            sys.letrasLineas = [];
            sys.letrasEstado = "sin_cancion";
            sys.letrasClave = "";
            return;
        }
        const art = String(p.trackArtist || "").trim();
        const tit = String(p.trackTitle || "").trim();
        const clave = (art + "|" + tit).toLowerCase();
        if (clave === sys.letrasClave && sys.letrasEstado !== "") return;
        sys.letrasClave = clave;
        if (sys.letrasCache[clave] !== undefined) {
            sys.letrasLineas = sys.letrasCache[clave];
            sys.letrasEstado = sys.letrasLineas.length > 0 ? "ok" : "no";
            return;
        }
        sys._letrasArt = art;
        sys._letrasTit = tit;
        sys.letrasLineas = [];
        sys.letrasEstado = "buscando";
        leeLetras.running = false;
        leeLetras.running = true;
    }
    Process {
        id: leeLetras
        command: ["python3", "-c",
            "import json,re,sys,urllib.parse,urllib.request\n" +
            "art,tit=sys.argv[1].strip(),sys.argv[2].strip()\n" +
            "if not tit: print('[]'); raise SystemExit\n" +
            "q=urllib.parse.urlencode({'artist_name':art,'track_name':tit})\n" +
            "req=urllib.request.Request('https://lrclib.net/api/get?'+q,headers={'User-Agent':'remanso-desktop'})\n" +
            "try:\n" +
            " d=json.loads(urllib.request.urlopen(req,timeout=4).read().decode('utf-8','replace'))\n" +
            "except Exception:\n" +
            " q2=urllib.parse.urlencode({'q':(art+' '+tit).strip()})\n" +
            " try:\n" +
            "  arr=json.loads(urllib.request.urlopen(urllib.request.Request('https://lrclib.net/api/search?'+q2,headers={'User-Agent':'remanso-desktop'}),timeout=4).read().decode('utf-8','replace'))\n" +
            "  d=arr[0] if isinstance(arr,list) and arr else {}\n" +
            " except Exception: d={}\n" +
            "out=[]\n" +
            "synced=str(d.get('syncedLyrics') or '') if isinstance(d,dict) else ''\n" +
            "if synced:\n" +
            " for ln in synced.splitlines():\n" +
            "  m=re.match(r'^\\[(\\d+):(\\d+(?:\\.\\d+)?)\\]\\s*(.*)$',ln.strip())\n" +
            "  if m and m.group(3).strip():\n" +
            "   out.append({'t':int(m.group(1))*60+float(m.group(2)),'txt':m.group(3).strip()})\n" +
            "elif isinstance(d,dict) and d.get('plainLyrics'):\n" +
            " for ln in str(d['plainLyrics']).splitlines()[:80]:\n" +
            "  if ln.strip(): out.append({'t':-1,'txt':ln.strip()})\n" +
            "print(json.dumps(out,ensure_ascii=False))",
            sys._letrasArt, sys._letrasTit
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                let arr = [];
                try {
                    const parsed = JSON.parse(text);
                    if (Array.isArray(parsed)) arr = parsed;
                } catch (e) {}
                const copia = Object.assign({}, sys.letrasCache);
                copia[sys.letrasClave] = arr;
                sys.letrasCache = copia;
                sys.letrasLineas = arr;
                sys.letrasEstado = arr.length > 0 ? "ok" : "no";
            }
        }
    }

    // --- Mezclador de audio por aplicación bajo demanda (pactl list sink-inputs) ---
    property var appStreams: []
    function cargarMixer() {
        if (!leeMixer.running) leeMixer.running = true;
    }
    function setStreamVol(idx, pct) {
        const v = Math.max(0, Math.min(150, Math.round(Number(pct) || 0)));
        Quickshell.execDetached(["pactl", "set-sink-input-volume", String(idx), v + "%"]);
    }
    function toggleStreamMute(idx) {
        Quickshell.execDetached(["pactl", "set-sink-input-mute", String(idx), "toggle"]);
        releeMixer.restart();
    }
    Timer { id: releeMixer; interval: 250; onTriggered: sys.cargarMixer() }
    Process {
        id: leeMixer
        command: ["python3", "-c",
            "import json,re,subprocess\n" +
            "r=subprocess.run(['pactl','-f','json','list','sink-inputs'],capture_output=True,text=True,timeout=3)\n" +
            "arr=json.loads(r.stdout) if r.returncode==0 and r.stdout.strip() else []\n" +
            "out=[]\n" +
            "for s in arr:\n" +
            " props=s.get('properties',{}) or {}\n" +
            " app=props.get('application.name') or props.get('media.name') or ('App #'+str(s.get('index',0)))\n" +
            " vols=list((s.get('volume') or {}).values())\n" +
            " vp=str(vols[0].get('value_percent','0%')) if vols else '0%'\n" +
            " m=re.search(r'(\\d+)',vp)\n" +
            " out.append({'idx':s.get('index',0),'app':str(app)[:28],'mute':bool(s.get('mute',False)),'vol':min(100,int(m.group(1))) if m else 0})\n" +
            "print(json.dumps(out,ensure_ascii=False))"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    if (Array.isArray(arr)) sys.appStreams = arr;
                } catch (e) { sys.appStreams = []; }
            }
        }
    }

    function abrirRuta(ruta) {
        if (!ruta) return;
        Quickshell.execDetached(["xdg-open", String(ruta)]);
    }
}
