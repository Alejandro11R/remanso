// El estado del Pomodoro, temporizador o cronómetro, que lleva UserScripts/reloj.sh en
// $XDG_RUNTIME_DIR/alejodots-reloj.json. Lo comparten la pestaña y la línea de progreso.
// Solo mira el archivo y la hora cada segundo mientras alguna pieza lo usa (usuarios > 0).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: reloj
    readonly property string archivo: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/alejodots-reloj.json"
    property var estado: null
    property real ahora: Date.now() / 1000
    property int usuarios: 0
    readonly property bool hay: estado !== null
    readonly property bool cuenta: hay && estado.tipo !== "cronometro"
    readonly property bool pausado: hay && estado.pausado === true
    readonly property int segundos: !hay ? 0
        : estado.tipo === "cronometro" ? Math.floor(estado.acumulado + (estado.pausado ? 0 : Math.max(0, ahora - estado.inicio)))
        : Math.max(0, Math.ceil(estado.pausado ? estado.restante : estado.fin - ahora))
    readonly property real avance: cuenta && estado.total > 0 ? Math.min(1, Math.max(0, 1 - segundos / estado.total)) : 0

    function texto(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = s % 60;
        return (h ? h + ":" + String(m).padStart(2, "0") : String(m)) + ":" + String(x).padStart(2, "0");
    }
    function mandar(args) {
        Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/reloj.sh"].concat(args));
        pronto.restart();
    }
    function leer() { archivo_.reload(); ahora = Date.now() / 1000; }

    FileView {
        id: archivo_
        path: reloj.archivo
        blockLoading: true; printErrors: false
        onLoaded: { try { const e = JSON.parse(text()); reloj.estado = e && e.tipo ? e : null; } catch (x) { reloj.estado = null; } }
        onLoadFailed: reloj.estado = null
    }
    Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: reloj.usuarios > 0; onTriggered: reloj.leer() }
    Timer { id: pronto; interval: 250; onTriggered: reloj.leer() }   // después de un clic, sin esperar al segundo
}
