// Estado ligero del sistema para la barra unificada y la Isla Dinámica.
// Escucha lo que avisa solo, relee /proc y /sys sin arrancar programas, MPRIS nativo y cargadores
// bajo demanda para Bandeja, Control y Clima (cero polling innecesario en reposo).
pragma Singleton
import QtQml
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "SondaPartes.js" as SondaPartes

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
    // La música ocupa la píldora mientras suena y unos segundos más tras la pausa; en el Hub sigue siempre
    readonly property bool sonando: player !== null && player.isPlaying
    property bool musicaViva: false
    onSonandoChanged: {
        if (sonando) { pausaLarga.stop(); musicaViva = true; }
        else pausaLarga.restart();
    }
    Timer { id: pausaLarga; interval: 8000; onTriggered: sys.musicaViva = false }

    // Lleva a la ventana del reproductor. Con varias del mismo programa (un navegador), la que nombra la canción
    readonly property var ventanas: ToplevelManager.toplevels   // desde el arranque: si se pide al hacer clic, llega vacía
    function irAlReproductor() {
        const p = player;
        if (!p) return false;
        const limpio = t => String(t || "").toLowerCase().replace(/\.desktop$/, "");
        const nombres = [limpio(p.desktopEntry), limpio(p.identity)].filter(x => x);
        const suyas = ventanas.values.filter(v => {
            const id = limpio(v.appId);
            return id !== "" && nombres.some(n => id === n || id.split(".").pop() === n);
        });
        const cancion = limpio(p.trackTitle);
        const v = (cancion && suyas.find(x => limpio(x.title).indexOf(cancion) >= 0)) || suyas[0];
        if (v) { v.activate(); return true; }
        if (p.canRaise) { p.raise(); return true; }
        return false;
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

    // ------------------------------------------------------------ Lo que la barra sabe del sistema
    // Escucha lo que avisa solo (sonido, red, Bluetooth con sus piezas; notificaciones con un swaync-client
    // suscrito) y cada 6 s relee los archivos de /proc y /sys sin arrancar programas. Lo que no puede escuchar
    // (una pieza sin su módulo o sin nada detrás) se pregunta con sh como antes: SondaPartes.js.
    readonly property string sysfs: Quickshell.env("REMANSO_SYSFS") || "/sys"     // las pruebas usan otros
    readonly property string procfs: Quickshell.env("REMANSO_PROCFS") || "/proc"
    readonly property string grabacionPid: Quickshell.env("REMANSO_GRABACION_PID") || "/tmp/wf_recorder.pid"   // ScreenRecord.sh

    // Las piezas: cada una en su archivo, para que un módulo que falta no rompa la barra
    property var pSonido: null
    property var pRed: null
    property var pBt: null
    property var pPantalla: null
    property var pCargador: null
    function cargaPieza(archivo, que) {
        const c = Qt.createComponent(archivo);
        if (c.status === Component.Ready) return c.createObject(sys);
        console.warn("barra: " + archivo + " no cargó (" + c.errorString().trim() + "); " + que + " se pregunta como antes");
        return null;
    }
    Component.onCompleted: {
        pSonido = cargaPieza("PiezaSonido.qml", "el sonido");
        pRed = cargaPieza("PiezaRed.qml", "la red");
        pBt = cargaPieza("PiezaBluetooth.qml", "el Bluetooth");
        pPantalla = cargaPieza("PiezaPantalla.qml", "la pantalla compartida");
        pCargador = cargaPieza("PiezaCargador.qml", "el cargador");
    }
    readonly property bool sonidoEscucha: pSonido !== null && pSonido.listo
    readonly property bool redEscucha: pRed !== null && pRed.listo
    readonly property bool btEscucha: pBt !== null && pBt.listo
    readonly property bool pantallaCompartida: pPantalla !== null && pPantalla.compartiendo
    readonly property var planB: [sonidoEscucha ? "" : "sonido", redEscucha ? "" : "red", btEscucha ? "" : "bluetooth"].filter(x => x)

    readonly property var _sonido: sonidoEscucha ? [pSonido.volumen, pSonido.mute, pSonido.nombre, pSonido.descripcion] : null
    on_SonidoChanged: if (_sonido) { volumen = _sonido[0]; mute = _sonido[1]; aplicaSalida(_sonido[2], _sonido[3]); }
    readonly property var _red: redEscucha ? [pRed.tipo, pRed.nombre, pRed.senal, pRed.wifiOn] : null
    on_RedChanged: aplicaRed()
    // La pieza ve lo que maneja NetworkManager; un cable que maneja otro (systemd-networkd, por ejemplo) se ve en /sys
    function aplicaRed() {
        if (!_red) return;
        const cable = _red[0] === "eth" ? "" : (sys.rutas.cables.find(c => sys._cables[c] === true) || "");
        netTipo = cable ? "eth" : _red[0];
        netNombre = cable ? cable.split("/").slice(-2)[0] : _red[1];
        netSenal = cable ? 0 : _red[2];
        wifiOn = _red[3];
    }
    readonly property bool _bt: btEscucha && pBt.encendido
    on_BtChanged: if (btEscucha) btOn = _bt
    onBtEscuchaChanged: if (btEscucha) btOn = _bt

    // Salida de audio por defecto (aviso estilo Alcove al cambiar, tras el arranque)
    function aplicaSalida(nombre, desc) {
        const nuevoSink = String(nombre || "").trim();
        const nuevaDesc = String(desc || "").trim() || nuevoSink;
        if (nuevoSink === "") return;
        if (sys.sinkInicializado && nuevoSink !== sys.sinkNombre) {
            const esBt = /bluez|bluetooth/i.test(nuevoSink + " " + nuevaDesc);
            sys.evento({ tipo: "estado", titulo: TemaBarra.t("Salida de audio", "Audio output"), texto: nuevaDesc, icono: esBt ? "\uf293" : "\uf028" });
        }
        sys.sinkNombre = nuevoSink;
        sys.sinkDesc = nuevaDesc;
        sys.sinkInicializado = true;
    }

    // Cada 6 s: relee los archivos, el chip y, si hace falta, los planes B
    Timer {
        interval: 6000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: sys.refrescar()
    }
    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: if (!descubre.running) descubre.running = true
    }

    function refrescar() {
        fStat.reload(); fMem.reload();
        if (rutas.temp) fTemp.reload();
        if (rutas.bat) fBat.reload();
        if (rutas.bri) { fBri.reload(); fBriMax.reload(); }
        for (const ins of [insAc, insMic, insCam, insCable]) for (let i = 0; i < ins.count; i++) { const o = ins.objectAt(i); if (o) o.reload(); }
        fRecPid.reload();
        if (rutas.chip && !chip.running) { chip.running = true; chipCorte.restart(); }
        let partes = "";
        if (!sonidoEscucha) partes += SondaPartes.sonido;
        if (!redEscucha) partes += SondaPartes.red;
        if (!btEscucha) partes += SondaPartes.bluetooth;
        if (rutas.camf.length) partes += SondaPartes.camarasSinContador(rutas.camf);
        if (partes && !sonda.running) { sonda.command = ["sh", "-c", partes]; sonda.running = true; }
    }

    // Qué archivos leer: una búsqueda al arrancar y cada 60 s (SondaPartes.descubre)
    property var rutas: ({ temp: "", bat: "", acs: [], bri: "", mics: [], cams: [], camf: [], cables: [], chip: false, recPid: "" })
    Process {
        id: descubre
        running: true
        command: ["sh", "-c", SondaPartes.descubre]
        environment: ({ SYSFS: sys.sysfs, PROCFS: sys.procfs })
        stdout: StdioCollector {
            onStreamFinished: {
                const r = { temp: "", bat: "", acs: [], bri: "", mics: [], cams: [], camf: [], cables: [], chip: false, recPid: "" };
                for (const l of String(text || "").split("\n")) {
                    const i = l.indexOf("="); if (i < 1) continue;
                    const k = l.slice(0, i), v = l.slice(i + 1);
                    if (k === "temp") r.temp = v; else if (k === "bat") r.bat = v; else if (k === "bri") r.bri = v;
                    else if (k === "ac") r.acs.push(v); else if (k === "mic") r.mics.push(v);
                    else if (k === "cam") r.cams.push(v); else if (k === "camf") r.camf.push(v); else if (k === "cable") r.cables.push(v);
                    else if (k === "chip") r.chip = true; else if (k === "rec_pid") r.recPid = v;
                }
                // Lo que ya no está (una cámara USB desenchufada) no deja su último valor encendido
                sys._acs = sys.soloDe(sys._acs, r.acs); sys._mics = sys.soloDe(sys._mics, r.mics);
                sys._cams = sys.soloDe(sys._cams, r.cams); sys._cables = sys.soloDe(sys._cables, r.cables);
                if (JSON.stringify(r) !== JSON.stringify(sys.rutas)) sys.rutas = r;   // igual: no rehace los lectores
                sys.micActivo = r.mics.some(x => sys._mics[x] === true);
                sys._camContador = r.cams.some(x => sys._cams[x] === true);
                sys.aplicaRed();
                if (!r.bat) sys.bateria = -1;
                if (!r.bri) sys.brillo = -1;
                if (!r.temp) sys.temp = 0;
                if (!r.chip) { sys.chipTexto = ""; sys.chipTooltip = ""; }
                if (!r.camf.length) sys._camFuser = false;
                sys.camActivo = sys._camContador || sys._camFuser;
                sys.refrescar();
            }
        }
    }

    function soloDe(mapa, claves) { const m = {}; for (const c of claves) if (c in mapa) m[c] = mapa[c]; return m; }
    function marca(nombre, clave, valor) { const m = Object.assign({}, sys[nombre]); m[clave] = valor; sys[nombre] = m; }

    // Procesador y memoria
    FileView {
        id: fStat; path: sys.procfs + "/stat"; printErrors: false
        onLoaded: {
            const t = text();
            const b = /^btime (\d+)/m.exec(t); if (b) sys._btime = Number(b[1]);
            const l = t.split("\n")[0];
            if (!l.startsWith("cpu ")) return;
            const parts = l.trim().split(/\s+/).slice(1, 9).map(Number);
            let total = 0;
            for (let j = 0; j < parts.length; j++) total += (parts[j] || 0);
            const libre = (parts[3] || 0) + (parts[4] || 0);
            if (sys.cpuPrev && total > sys.cpuPrev[0]) sys.cpu = Math.max(0, Math.min(1, 1 - (libre - sys.cpuPrev[1]) / (total - sys.cpuPrev[0])));
            sys.cpuPrev = [total, libre];
        }
    }
    FileView {
        id: fMem; path: sys.procfs + "/meminfo"; printErrors: false
        onLoaded: {
            const t = text(), mt = Number((/^MemTotal:\s+(\d+)/m.exec(t) || [])[1]) || 0, ma = Number((/^MemAvailable:\s+(\d+)/m.exec(t) || [])[1]) || 0;
            if (mt <= 0) return;
            sys.ram = Math.max(0, Math.min(1, 1 - ma / mt));
            const gb = ((mt - ma) / 1048576).toFixed(1);
            sys.ramTxt = (TemaBarra.es ? gb.replace(".", ",") : gb) + " GB";
        }
    }
    // Temperatura (coretemp o k10temp)
    FileView { id: fTemp; path: sys.rutas.temp; printErrors: false; onLoaded: sys.temp = Math.round((Number(text().trim()) || 0) / 1000) }
    // Batería y cargador (avisa solo en cambios reales tras el arranque)
    readonly property bool _enBateria: pCargador !== null && pCargador.enBateria
    on_EnBateriaChanged: refrescar()
    FileView { id: fBat; path: sys.rutas.bat; printErrors: false; onLoaded: { const b = Number(text().trim()); sys.bateria = isNaN(b) ? -1 : b; sys.aplicaCargador(); } }
    property var _acs: ({})
    Instantiator {
        id: insAc
        model: sys.rutas.acs
        delegate: FileView {
            required property string modelData
            path: modelData; printErrors: false
            onLoaded: { sys.marca("_acs", modelData, text().trim() === "1"); sys.aplicaCargador(); }
            onLoadFailed: { sys.marca("_acs", modelData, false); sys.aplicaCargador(); }
        }
    }
    function aplicaCargador() {
        const nuevoAc = sys.rutas.acs.some(a => sys._acs[a] === true);
        if (sys.bateria < 0 || !sys.rutas.acs.every(a => a in sys._acs)) return;   // aún falta leer algún cargador
        if (sys.acInicializado && nuevoAc !== sys.acOnline) {
            sys.evento({
                tipo: "estado",
                titulo: nuevoAc ? TemaBarra.t("Cargador conectado", "Charger plugged in") : TemaBarra.t("En batería", "On battery"),
                texto: sys.bateria + "%",
                icono: nuevoAc ? "\uf0e7" : "\uf242"
            });
        }
        sys.acOnline = nuevoAc;
        sys.acInicializado = true;
    }
    // Brillo, en porcentaje como lo daba brightnessctl
    FileView { id: fBri; path: sys.rutas.bri ? sys.rutas.bri + "/brightness" : ""; printErrors: false; onLoaded: sys.aplicaBrillo() }
    FileView { id: fBriMax; path: sys.rutas.bri ? sys.rutas.bri + "/max_brightness" : ""; printErrors: false; onLoaded: sys.aplicaBrillo() }
    function aplicaBrillo() {
        const b = Number(fBri.text().trim()), m = Number(fBriMax.text().trim());
        sys.brillo = (m > 0 && !isNaN(b)) ? Math.round(b * 100 / m) : -1;
    }
    // Micrófono: algún capturador de ALSA en RUNNING
    property var _mics: ({})
    Instantiator {
        id: insMic
        model: sys.rutas.mics
        delegate: FileView {
            required property string modelData
            path: modelData; printErrors: false
            onLoaded: sys.aplicaMic(modelData, /^state: RUNNING/m.test(text()))
            onLoadFailed: sys.aplicaMic(modelData, false)
        }
    }
    function aplicaMic(ruta, on) { sys.marca("_mics", ruta, on); sys.micActivo = sys.rutas.mics.some(x => sys._mics[x] === true); }
    function aplicaCam(ruta, on) {
        sys.marca("_cams", ruta, on);
        sys._camContador = sys.rutas.cams.some(x => sys._cams[x] === true);
        sys.camActivo = sys._camContador || sys._camFuser;
    }
    // Cámara: el contador de su driver sube cuando alguien la abre (las que no tienen contador van con fuser, en la sonda)
    property var _cams: ({})
    property bool _camContador: false
    property bool _camFuser: false
    Instantiator {
        id: insCam
        model: sys.rutas.cams
        delegate: FileView {
            required property string modelData
            path: modelData; printErrors: false
            onLoaded: sys.aplicaCam(modelData, (Number(text().trim()) || 0) > 0)
            onLoadFailed: sys.aplicaCam(modelData, false)
        }
    }

    // Cables con su aparato: solo cuentan si la pieza de red no ve ninguno (ver aplicaRed)
    property var _cables: ({})
    Instantiator {
        id: insCable
        model: sys.rutas.cables
        delegate: FileView {
            required property string modelData
            path: modelData; printErrors: false
            onLoaded: { sys.marca("_cables", modelData, text().trim() === "up"); sys.aplicaRed(); }
            onLoadFailed: { sys.marca("_cables", modelData, false); sys.aplicaRed(); }
        }
    }

    // Grabación: el número de wf-recorder que deja ScreenRecord.sh (o el que halló la búsqueda de cada minuto)
    // y su /proc: grabando si sigue vivo, y desde cuándo según la hora de arranque del proceso
    property double _btime: 0
    property string _recPid: ""
    FileView {
        id: fRecPid; path: sys.grabacionPid; printErrors: false
        onLoaded: sys.mirarGrabacion(text().trim())
        onLoadFailed: sys.mirarGrabacion("")
    }
    function mirarGrabacion(pidArchivo) {
        const pid = /^\d+$/.test(pidArchivo) ? pidArchivo : sys.rutas.recPid;
        if (!pid) { sys.aplicaGrabacion(false, 0); return; }
        if (sys._recPid === pid) fRecProc.reload(); else sys._recPid = pid;
    }
    FileView {
        id: fRecProc; path: sys._recPid ? sys.procfs + "/" + sys._recPid + "/stat" : ""; printErrors: false
        onLoaded: {
            const t = text(), cierre = t.lastIndexOf(")");
            const nombre = t.slice(t.indexOf("(") + 1, cierre), campos = t.slice(cierre + 2).trim().split(/\s+/);
            // campo 22 de /proc/<pid>/stat: arranque en ticks (100 por segundo) desde btime
            const arranque = Number(campos[19]) || 0;
            sys.aplicaGrabacion(nombre === "wf-recorder", sys._btime > 0 && arranque > 0 ? Math.floor(sys._btime + arranque / 100) : 0);
        }
        onLoadFailed: sys.aplicaGrabacion(false, 0)
    }
    function aplicaGrabacion(recOn, inicio) {
        if (recOn) {
            if (!sys.grabando || inicio > 0) sys.recInicioEpoch = inicio > 0 ? inicio : Math.floor(Date.now() / 1000);
            sys.recSeg = Math.max(0, Math.floor(Date.now() / 1000) - sys.recInicioEpoch);
        } else {
            sys.recInicioEpoch = 0;
            sys.recSeg = 0;
        }
        sys.grabando = recOn;
    }

    // Notificaciones: un solo swaync-client que avisa con cada cambio; si se cae, vuelve con una espera creciente
    Process {
        id: escuchaNotif
        running: true
        command: ["swaync-client", "-swb"]
        stdout: SplitParser {
            onRead: linea => {
                try {
                    const d = JSON.parse(linea);
                    sys.notifCount = Math.max(0, Number(d.text) || 0);
                    sys.dnd = String(d.alt || "").startsWith("dnd");
                    reNotif.interval = 2000;
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) reNotif.start()
    }
    Timer {
        id: reNotif
        interval: 2000
        onTriggered: { interval = Math.min(60000, interval * 2); escuchaNotif.running = true; }
    }

    // Chip opcional genérico del usuario ($HOME/.local/bin/remanso-chip): su JSON, leído aquí sin jq
    Process {
        id: chip
        command: [TemaBarra.casa + "/.local/bin/remanso-chip"]
        stdout: StdioCollector {
            onStreamFinished: {
                let d = {};
                try { d = JSON.parse(String(text || "").trim() || "{}"); } catch (e) { d = {}; }
                sys.chipTexto = String(d.text || "").replace(/[\n\r=]/g, " ").trim();
                sys.chipTooltip = String(d.tooltip || "").replace(/[\n\r=]/g, " ").trim();
            }
        }
    }
    Timer { id: chipCorte; interval: 1000; onTriggered: if (chip.running) chip.running = false }

    // Los planes B: solo lo que no escucha
    function procesarSonda(raw) {
        const kv = {};
        for (const line of String(raw || "").split("\n")) {
            const eq = line.indexOf("=");
            if (eq > 0) kv[line.slice(0, eq)] = line.slice(eq + 1);
        }
        if (!sonidoEscucha && kv.vol !== undefined) {
            if (kv.vol !== "") sys.volumen = Math.max(0, Math.min(100, Number(kv.vol) || 0));
            sys.mute = kv.mute === "1";
            aplicaSalida(kv.sink_nom, kv.sink_desc);
        }
        if (!redEscucha && kv.net_tipo !== undefined) {
            sys.netTipo = kv.net_tipo || "off";
            sys.netNombre = kv.net_nom || "";
            sys.netSenal = Number(kv.net_sig) || 0;
            sys.wifiOn = kv.wifi_on === "1";
        }
        if (!btEscucha && kv.bt_on !== undefined) sys.btOn = kv.bt_on === "1";
        if (kv.cam_fuser !== undefined) { sys._camFuser = kv.cam_fuser === "1"; sys.camActivo = sys._camContador || sys._camFuser; }
    }
    Process {
        id: sonda
        environment: ({ SYSFS: sys.sysfs })
        stdout: StdioCollector {
            onStreamFinished: sys.procesarSonda(text)
        }
    }

    // Para las pruebas (tests/qml.sh): lo que la barra cree del sistema
    function estadoPrueba() {
        return { cpu: cpu, ramTxt: ramTxt, temp: temp, bateria: bateria, acOnline: acOnline, volumen: volumen, mute: mute, brillo: brillo,
                 netTipo: netTipo, netNombre: netNombre, netSenal: netSenal, wifiOn: wifiOn, btOn: btOn, notifCount: notifCount, dnd: dnd,
                 grabando: grabando, recSeg: recSeg, micActivo: micActivo, camActivo: camActivo, pantallaCompartida: pantallaCompartida, chipTexto: chipTexto, chipTooltip: chipTooltip,
                 sinkNombre: sinkNombre, sinkDesc: sinkDesc, planB: planB };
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
