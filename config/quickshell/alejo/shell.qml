// Interfaz de Remanso: un solo proceso para las piezas que se abren y se cierran.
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
import "isla"
import "escritorio"
import "personalizar"
import "lanzador"
import "sesion"
import "cuentagotas"
import "notas"
import "captura"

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
    // La Isla recibe cada aviso como JSON (UserScripts/isla.sh); si ya se ve, solo cambia lo que muestra
    property var islaDatos: ({})
    property int islaVez: 0
    function isla(datos, mon) {
        try { islaDatos = JSON.parse(datos); } catch (e) { if (Object.keys(abiertas).length === 0) Qt.quit(); return; }
        islaVez++;
        abrir("isla", mon);
    }

    // La miniatura de la última captura (UserScripts/captura.sh); otra captura la reemplaza
    property string capturaRuta: ""
    property int capturaVez: 0
    property bool capturaOculta: false
    function captura(ruta, mon) {
        if (!ruta) { if (Object.keys(abiertas).length === 0) Qt.quit(); return; }
        capturaRuta = ruta;
        capturaOculta = false;
        capturaVez++;
        abrir("captura", mon);
    }

    IpcHandler {
        target: "alejo"
        function alternar(pieza: string, mon: string): void { raiz.alternar(pieza, mon); }
        function abrir(pieza: string, mon: string): void { raiz.abrir(pieza, mon); }
        function cerrar(pieza: string, mon: string): void { raiz.poner(pieza, false); }
        function isla(datos: string, mon: string): void { raiz.isla(datos, mon); }
        function captura(ruta: string, mon: string): void { raiz.captura(ruta, mon); }
        function ocultarCaptura(): void { raiz.capturaOculta = true; }
    }
    Component.onCompleted: {
        const p = Quickshell.env("ALEJO_ABRIR") || "fondos";
        if (p === "isla") isla(Quickshell.env("ALEJO_ISLA") || "", "");
        else if (p === "captura") captura(Quickshell.env("ALEJO_CAPTURA") || "", "");
        else alternar(p, "");
    }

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
    LazyLoader {
        active: raiz.abierta("escritorio")
        Escritorio { monitor: raiz.monitor; onCerrar: raiz.poner("escritorio", false) }
    }
    LazyLoader {
        active: raiz.abierta("isla")
        Isla { monitor: raiz.monitor; datos: raiz.islaDatos; vez: raiz.islaVez; onCerrar: raiz.poner("isla", false) }
    }
    LazyLoader {
        active: raiz.abierta("personalizar")
        Personalizar { monitor: raiz.monitor; onCerrar: raiz.poner("personalizar", false) }
    }
    LazyLoader {
        active: raiz.abierta("lanzador")
        Lanzador { monitor: raiz.monitor; onCerrar: raiz.poner("lanzador", false) }
    }
    LazyLoader {
        active: raiz.abierta("sesion")
        Sesion { monitor: raiz.monitor; onCerrar: raiz.poner("sesion", false) }
    }
    LazyLoader {
        active: raiz.abierta("cuentagotas")
        Cuentagotas { monitor: raiz.monitor; onCerrar: raiz.poner("cuentagotas", false) }
    }
    LazyLoader {
        active: raiz.abierta("notas")
        Notas { monitor: raiz.monitor; onCerrar: raiz.poner("notas", false) }
    }
    LazyLoader {
        active: raiz.abierta("captura")
        Captura { monitor: raiz.monitor; ruta: raiz.capturaRuta; vez: raiz.capturaVez; oculta: raiz.capturaOculta; onCerrar: raiz.poner("captura", false) }
    }
}
