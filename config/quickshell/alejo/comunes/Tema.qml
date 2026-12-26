// Colores (los del fondo, ~/.config/alejodots/colors.json), idioma y nivel de efectos.
// Lo comparten todas las piezas.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: tema
    readonly property string casa: Quickshell.env("HOME")
    readonly property string cfg: Quickshell.env("XDG_CONFIG_HOME") || casa + "/.config"
    property var c: ({ fondo: "#110f17", fondo2: "#1f1c28", fondo3: "#322f3e", texto: "#e8e6ef", texto2: "#aba8b8",
                       tenue: "#64616f", acento: "#c8b8fe", acento2: "#9ab8f0", sobre_acento: "#12101a", image: "",
                       alerta: "#f38ba8", aviso: "#f9c77e" })
    property bool es: true
    property string efectos: "equilibrado"
    readonly property bool ahorro: efectos === "ahorro"
    readonly property bool completo: efectos === "completo"
    readonly property string letra: "Inter"
    readonly property string serif: "Instrument Serif"
    // Vidrio falso (sin desenfoque): el fondo del tema translúcido y un borde claro fino
    readonly property string vidrio: (c.mode === "claro" ? "#d1" : "#8c") + String(c.fondo).replace("#", "")   // 82 % / 55 %
    readonly property string vidrioDenso: (c.mode === "claro" ? "#f0" : "#eb") + String(c.fondo).replace("#", "")   // 94 % / 92 %: el panel lleva letra chica
    readonly property string bordeVidrio: "#40" + String(c.texto).replace("#", "")
    readonly property string iconos: "JetBrainsMono Nerd Font"
    function t(a, b) { return es ? a : b; }

    FileView { path: tema.cfg + "/alejodots/colors.json"; blockLoading: true; printErrors: false; watchChanges: true
               onFileChanged: reload()
               onLoaded: { try { tema.c = Object.assign({}, tema.c, JSON.parse(text())); } catch (e) {} } }
    FileView { path: tema.cfg + "/alejodots/language"; blockLoading: true; printErrors: false; watchChanges: true
               onFileChanged: reload()
               onLoaded: { const l = text().trim() || Quickshell.env("LC_ALL") || Quickshell.env("LANG") || "en"; tema.es = l.startsWith("es"); } }
    FileView { path: tema.cfg + "/alejodots/effects"; blockLoading: true; printErrors: false; watchChanges: true
               onFileChanged: reload()
               onLoaded: tema.efectos = text().trim() || "equilibrado" }
}
