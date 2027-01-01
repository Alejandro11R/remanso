// Colores del fondo (~/.config/alejodots/colors.json), idioma y efectos, leídos al abrir
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: tema
    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"
    readonly property string cache: Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache"
    property var c: ({ fondo: "#110f17", fondo2: "#1f1c28", texto: "#e8e6ef", texto2: "#aba8b8", acento: "#c8b8fe", image: "", mode: "oscuro" })
    property bool es: true
    property bool ahorro: false
    readonly property bool claro: c.mode === "claro"
    readonly property color velo: Qt.alpha(c.fondo, claro ? 0.82 : 0.55)   // en las demás pantallas
    function t(a, b) { return es ? a : b; }

    component Archivo: FileView { blockLoading: true; printErrors: false }
    Archivo { path: tema.cfg + "/alejodots/colors.json"; watchChanges: true
              onFileChanged: reload()
              onLoaded: { try { tema.c = Object.assign({}, tema.c, JSON.parse(text())); } catch (e) {} } }
    Archivo { path: tema.cfg + "/alejodots/language"
              onLoaded: { const l = text().trim() || Quickshell.env("LC_ALL") || Quickshell.env("LANG") || "en"; tema.es = l.startsWith("es"); } }
    // La ayuda de teclas sale las primeras 5 veces; después, con «?»
    property bool ayuda: false
    Archivo { id: cuenta; path: tema.cache + "/alejodots/pozas-abiertas"
              onLoaded: tema.cuentaUna(parseInt(text()) || 0)
              onLoadFailed: tema.cuentaUna(0) }
    property bool contada: false
    function cuentaUna(n) {
        if (contada) return;
        contada = true;
        if (n < 5) { ayuda = true; Qt.callLater(() => cuenta.setText((n + 1) + "\n")); }
    }
    Archivo { path: tema.cfg + "/alejodots/effects"; onLoaded: tema.ahorro = text().trim() === "ahorro" }
}
