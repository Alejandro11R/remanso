// El agua: los menús de elegir (la poza) y el lanzador (la orilla), en un proceso aparte del resto de la interfaz.
// Aparte porque se abren a cada rato: así no cargan las demás piezas y se ven en un tercio de segundo, no en casi uno.
// También por eso se dibujan sin la tarjeta gráfica: encenderla tarda más que pintar esto. Al cerrarse no queda nada.
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QSG_RENDER_LOOP=basic
//@ pragma Env QT_QUICK_BACKEND=software
import QtQuick
import Quickshell
import Quickshell.Io
import "lanzador"
import "menu"

ShellRoot {
    id: raiz
    property string abierta: ""     // "", "menu" o "lanzador": los dos usan el teclado, y abrir uno cierra el otro
    property string monitor: ""
    property string inicio: "apps"
    property string ruta: ""        // el socket del menú, por donde llegan las filas (UserScripts/menu-remanso.py)
    property int vez: 0

    function pon(p, mon) {
        if (mon) monitor = mon;
        abierta = p;
        if (p === "") Qt.quit();
    }
    function menu(r, mon) {
        if (!r) { if (abierta === "") Qt.quit(); return; }
        ruta = r;
        vez++;
        pon("menu", mon);
    }
    // "ventanas" es el lanzador, solo con las ventanas abiertas
    function lanza(p, mon) {
        if (abierta !== "lanzador") inicio = p === "ventanas" ? "ventanas" : "apps";
        pon("lanzador", mon);
    }

    IpcHandler {
        target: "alejo"
        function alternar(pieza: string, mon: string): void { if (raiz.abierta === "lanzador") raiz.pon("", mon); else raiz.lanza(pieza, mon); }
        function abrir(pieza: string, mon: string): void { raiz.lanza(pieza, mon); }
        function cerrar(pieza: string, mon: string): void { if (raiz.abierta === "lanzador") raiz.pon("", mon); }
        function menu(ruta: string, mon: string): void { raiz.menu(ruta, mon); }
    }
    Component.onCompleted: {
        const p = Quickshell.env("ALEJO_ABRIR") || "lanzador", mon = Quickshell.env("ALEJO_MON") || "";
        if (p === "menu") menu(Quickshell.env("ALEJO_MENU") || "", mon);
        else lanza(p, mon);
    }

    LazyLoader {
        active: raiz.abierta === "menu"
        Menu { monitor: raiz.monitor; ruta: raiz.ruta; vez: raiz.vez; onCerrar: if (raiz.abierta === "menu") raiz.pon("", "") }
    }
    LazyLoader {
        active: raiz.abierta === "lanzador"
        Lanzador { monitor: raiz.monitor; inicio: raiz.inicio; onCerrar: if (raiz.abierta === "lanzador") raiz.pon("", "") }
    }
}
