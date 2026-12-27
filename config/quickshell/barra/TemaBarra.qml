// Paleta, tipografía, idioma, efectos, notas y reloj compartidos por la barra
// unificada y la Isla Dinámica de Remanso.
// Sin desenfoques de GPU ni timers activos cuando no hay cuenta atrás.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: tema
    readonly property string casa: Quickshell.env("HOME")
    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || (casa + "/.config")
    readonly property string runDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string alejo: casa + "/.local/bin/remanso"

    property var c: ({
        fondo: "#110f17",
        fondo2: "#1f1c28",
        fondo3: "#322f3e",
        texto: "#e8e6ef",
        texto2: "#aba8b8",
        tenue: "#64616f",
        acento: "#c8b8fe",
        acento2: "#9ab8f0",
        sobre_acento: "#12101a",
        image: "",
        alerta: "#f38ba8",
        aviso: "#f9c77e",
        bien: "#a6e3a1",
        mode: "oscuro"
    })
    property bool es: true
    property string efectos: "equilibrado"
    property bool climaEnBarra: true
    property bool hoverAbrir: false
    property string estiloBarra: "notch"
    readonly property bool esNotch: estiloBarra === "notch" || estiloBarra === "notch-vidrio"
    readonly property bool esNotchNegro: estiloBarra === "notch"
    readonly property bool ahorro: efectos === "ahorro"
    readonly property bool completo: efectos === "completo"

    readonly property string letra: "Inter"
    readonly property string serif: "Instrument Serif"
    readonly property string iconos: "JetBrainsMono Nerd Font"

    // Vidrio falso (sin desenfoque de GPU): misma fórmula que comunes/Tema.qml
    readonly property string vidrio: (c.mode === "claro" ? "#d1" : "#8c") + String(c.fondo).replace("#", "")
    readonly property string vidrioDenso: (c.mode === "claro" ? "#f0" : "#eb") + String(c.fondo).replace("#", "")
    readonly property string bordeVidrio: "#40" + String(c.texto).replace("#", "")

    // Paleta adaptativa de la Isla (OLED carbono con borde sutil legible sobre fondos negros, vidrio sigue modo claro/oscuro)
    readonly property color fondoIsla: esNotchNegro ? "#101218" : vidrio
    readonly property color fondoHub: esNotchNegro ? "#f5101218" : ((c.mode === "claro" ? "#dc" : "#c6") + String(c.fondo).replace("#", ""))
    readonly property color bordeIsla: esNotchNegro ? Qt.tint("#38ffffff", Qt.alpha(c.acento, 0.28))
        : (estiloBarra === "notch-vidrio" ? Qt.alpha(c.acento, c.mode === "claro" ? 0.50 : 0.52) : bordeVidrio)
    readonly property color textoIsla: esNotchNegro ? "#f2f2f6" : c.texto
    readonly property color textoIsla2: esNotchNegro ? "#a4a4b2" : c.texto2
    readonly property color tenueIsla: esNotchNegro ? "#6c6c7a" : c.tenue
    readonly property color cajaIsla: esNotchNegro ? "#181820" : Qt.alpha(c.texto, 0.05)
    readonly property color bordeCajaIsla: esNotchNegro ? "#24ffffff" : Qt.alpha(c.texto, 0.10)

    readonly property var mundo: (c.mundo && c.mundo[es ? "es" : "en"]) ? c.mundo[es ? "es" : "en"] : null
    readonly property var meses: es
        ? ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
        : ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var dias: es
        ? ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
        : ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var diasCortos: es
        ? ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"]
        : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    function t(a, b) { return es ? a : b; }
    function mmss(seg) {
        const s = Math.max(0, Math.floor(Number(seg) || 0));
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
    }
    function relojTexto(s) {
        const n = Math.max(0, Math.floor(Number(s) || 0));
        const h = Math.floor(n / 3600);
        const m = Math.floor((n % 3600) / 60);
        const x = n % 60;
        return (h > 0 ? h + ":" + String(m).padStart(2, "0") : String(m)) + ":" + String(x).padStart(2, "0");
    }

    // Notas del calendario (~/.config/alejodots/notes.json)
    property var notas: ({})
    function leerNotas(txt) {
        try {
            const d = JSON.parse(txt);
            tema.notas = (d && typeof d === "object" && !Array.isArray(d)) ? d : {};
        } catch (e) {
            tema.notas = {};
        }
    }
    function guardarNota(dia, texto) {
        const limpia = String(texto || "").trim();
        const copia = Object.assign({}, tema.notas);
        if (limpia !== "") copia[dia] = limpia;
        else delete copia[dia];
        tema.notas = copia;
        guardaNotaProc.dia = dia;
        guardaNotaProc.texto = limpia;
        guardaNotaProc.startDetached();
    }
    Process {
        id: guardaNotaProc
        property string dia: ""
        property string texto: ""
        command: [tema.alejo, "nota", dia, texto]
    }

    // Estado del Pomodoro, temporizador o cronómetro ($XDG_RUNTIME_DIR/alejodots-reloj.json)
    property var relojEstado: null
    property real relojAhora: Date.now() / 1000
    readonly property bool relojHay: relojEstado !== null
    readonly property bool relojCuenta: relojHay && relojEstado.tipo !== "cronometro"
    readonly property bool relojPausado: relojHay && relojEstado.pausado === true
    readonly property int relojSegundos: !relojHay ? 0
        : relojEstado.tipo === "cronometro"
            ? Math.floor((Number(relojEstado.acumulado) || 0) + (relojPausado ? 0 : Math.max(0, relojAhora - (Number(relojEstado.inicio) || 0))))
            : Math.max(0, Math.ceil(relojPausado ? (Number(relojEstado.restante) || 0) : ((Number(relojEstado.fin) || 0) - relojAhora)))
    readonly property real relojAvance: relojCuenta && (Number(relojEstado.total) || 0) > 0
        ? Math.min(1, Math.max(0, 1 - relojSegundos / Number(relojEstado.total)))
        : 0

    function leerReloj(txt) {
        try {
            const e = JSON.parse(txt);
            tema.relojEstado = (e && e.tipo) ? e : null;
        } catch (x) {
            tema.relojEstado = null;
        }
        tema.relojAhora = Date.now() / 1000;
    }
    function mandarReloj(args) {
        Quickshell.execDetached([tema.cfg + "/hypr/UserScripts/reloj.sh"].concat(args));
        relojPronto.restart();
    }

    // Solo corre cada segundo mientras hay un reloj activo y sin pausar
    Timer {
        interval: 1000
        repeat: true
        running: tema.relojHay && !tema.relojPausado
        onTriggered: tema.relojAhora = Date.now() / 1000
    }
    Timer {
        id: relojPronto
        interval: 300
        onTriggered: {
            relojFile.reload();
            tema.relojAhora = Date.now() / 1000;
        }
    }

    FileView {
        path: tema.cfg + "/alejodots/colors.json"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { tema.c = Object.assign({}, tema.c, JSON.parse(text())); } catch (e) {} }
    }
    FileView {
        path: tema.cfg + "/alejodots/language"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const l = text().trim() || Quickshell.env("LC_ALL") || Quickshell.env("LANG") || "en";
            tema.es = l.startsWith("es");
        }
    }
    FileView {
        path: tema.cfg + "/alejodots/effects"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: tema.efectos = text().trim() || "equilibrado"
    }
    FileView {
        path: tema.cfg + "/alejodots/notes.json"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: tema.leerNotas(text())
    }
    FileView {
        id: relojFile
        path: tema.runDir + "/alejodots-reloj.json"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: tema.leerReloj(text())
        onLoadFailed: tema.relojEstado = null
    }
    FileView {
        path: tema.cfg + "/alejodots/bar-weather"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: tema.climaEnBarra = text().trim() !== "no"
        onLoadFailed: tema.climaEnBarra = true
    }
    FileView {
        path: tema.cfg + "/alejodots/bar-hover"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: tema.hoverAbrir = text().trim() === "si"
        onLoadFailed: tema.hoverAbrir = false
    }
    FileView {
        path: tema.cfg + "/alejodots/bar-style"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const v = text().trim();
            tema.estiloBarra = (v === "notch" || v === "notch-vidrio" || v === "pildora") ? v : "notch";
        }
        onLoadFailed: tema.estiloBarra = "notch"
    }
}
