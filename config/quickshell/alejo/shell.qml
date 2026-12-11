// Interfaz de alejo dots: un solo proceso para las piezas que se abren y se cierran.
// La abre UserScripts/alejo-shell.sh PIEZA. Cada pieza se crea al abrirla y se destruye al
// cerrarla; cuando no queda ninguna abierta el proceso termina y no gasta memoria.
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import Quickshell
import Quickshell.Io
import "fondos"
import "pestana"
import "progreso"

ShellRoot {
    id: raiz
    property var abiertas: ({})
    property string monitor: Quickshell.env("ALEJO_MON") || ""
    function abierta(p) { return abiertas[p] === true; }
    function poner(p, si) {
        const a = Object.assign({}, abiertas);
        if (si) a[p] = true; else delete a[p];
        abiertas = a;
        if (Object.keys(a).length === 0) Qt.quit();
    }
    function alternar(p, mon) { if (mon) monitor = mon; poner(p, !abierta(p)); }
    function abrir(p, mon) { if (mon) monitor = mon; poner(p, true); }

    IpcHandler {
        target: "alejo"
        function alternar(pieza: string, mon: string): void { raiz.alternar(pieza, mon); }
        function abrir(pieza: string, mon: string): void { raiz.abrir(pieza, mon); }
        function cerrar(pieza: string, mon: string): void { raiz.poner(pieza, false); }
    }
    Component.onCompleted: alternar(Quickshell.env("ALEJO_ABRIR") || "fondos", "")

    LazyLoader {
        active: raiz.abierta("fondos")
        Fondos { monitor: raiz.monitor; onCerrar: raiz.poner("fondos", false) }
    }
    LazyLoader {
        active: raiz.abierta("pestana")
        Pestana { monitor: raiz.monitor; onCerrar: raiz.poner("pestana", false) }
    }
    LazyLoader {
        active: raiz.abierta("progreso")
        Progreso { monitor: raiz.monitor; onCerrar: raiz.poner("progreso", false) }
    }
}
