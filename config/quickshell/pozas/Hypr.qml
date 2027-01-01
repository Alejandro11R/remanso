// Lo que Hyprland tiene abierto, en una sola foto: pantallas, escritorios y ventanas del mismo instante.
// Se vuelve a tomar cuando Hyprland avisa de un cambio, y nunca más de una vez cada 60 ms.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "pozas.js" as Pozas

Singleton {
    id: hypr
    property bool listo: false
    property var monitores: []
    property var espacios: []
    property var ventanas: ({})   // por dirección
    property var alAbrir: []      // las pozas que había al abrir
    property bool otra: false     // llegó un cambio mientras se leía

    function pantalla(nombre) { return monitores.find(m => m.name === nombre) ?? null; }
    function direcciones(id) {
        return Object.values(ventanas).filter(v => v.workspace.id === id && v.mapped && !v.hidden)
            .sort((a, b) => (a.floating - b.floating) || (b.focusHistoryID - a.focusHistoryID)).map(v => v.address);
    }

    // Las órdenes van por hyprctl aparte: llegan aunque esta ventana ya se esté cerrando
    function orden(lua) { Quickshell.execDetached(["hyprctl", "dispatch", lua]); }
    function ir(id) { orden("hl.dsp.focus({ workspace = " + id + " })"); }
    function mover(dir, id) { orden("hl.dsp.window.move({ workspace = " + id + ", follow = false, window = \"address:" + dir + "\" })"); }
    function cerrar(dir) { orden("hl.dsp.window.close({ window = \"address:" + dir + "\" })"); }
    // Espera a que las pozas suelten el teclado; si no, Hyprland devuelve el foco a la ventana de antes
    function enfocar(dir) {
        Quickshell.execDetached(["sh", "-c", "sleep 0.25; exec hyprctl dispatch \"$1\"", "sh", "hl.dsp.focus({ window = \"address:" + dir + "\" })"]);
    }

    Process {
        id: foto
        running: true
        command: ["sh", "-c", "for q in monitors workspaces clients; do hyprctl $q -j | jq -c .; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const [m, e, v] = text.trim().split("\n").map(l => JSON.parse(l));
                    hypr.monitores = m;
                    hypr.espacios = e;
                    hypr.ventanas = v.reduce((t, x) => { t[x.address] = x; return t; }, {});   // el motor de QML no trae Object.fromEntries
                    if (!hypr.listo) hypr.alAbrir = Pozas.pozas(e, m);
                    hypr.listo = true;
                } catch (err) { console.warn("pozas: hyprctl no contestó bien: " + err); }
                if (hypr.otra) { hypr.otra = false; pausa.restart(); }
            }
        }
    }
    Timer { id: pausa; interval: 60; onTriggered: if (foto.running) hypr.otra = true; else foto.running = true }
    Connections { target: Hyprland; function onRawEvent() { if (!pausa.running) pausa.start(); } }
}
