// El escritorio vacío: el nombre del mundo (el fondo de Remanso que está puesto) y su frase, abajo a
// la izquierda, sobre el fondo y debajo de las ventanas. La hora y la canción viven en la isla de la
// barra. Un fondo propio, que no está en config/alejodots/mundos.json, no muestra nada. Solo existe
// con el escritorio vacío: lo abre y cierra UserScripts/escritorio-vigia.sh. No recibe clics ni teclado.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: esc
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { bottom: true; left: true }
    margins { bottom: 56; left: 64 }
    implicitWidth: Math.max(1, col.implicitWidth)
    implicitHeight: Math.max(1, col.implicitHeight)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "alejo-escritorio"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property var c: Tema.c
    // colors.json lo escribe wallpaper-theme.py con cada fondo; los viejos no traen "mundo"
    readonly property var mundo: (c.mundo && c.mundo[Tema.es ? "es" : "en"]) || null

    Column {
        id: col
        visible: esc.mundo !== null
        spacing: 8
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: Tema.ahorro ? 0 : 600; easing.type: Easing.OutCubic }

        Text {
            text: esc.mundo ? esc.mundo.nombre.toUpperCase() : ""
            font.family: Tema.letra; font.pixelSize: 13; font.weight: Font.Medium; font.letterSpacing: 4
            color: esc.c.texto; opacity: 0.85
            style: Text.Raised; styleColor: "#40" + String(esc.c.fondo).replace("#", "")
        }
        Text {
            text: esc.mundo ? esc.mundo.frase : ""
            width: Math.min(implicitWidth, 560); wrapMode: Text.WordWrap
            font.family: Tema.serif; font.pixelSize: 34; font.italic: true
            color: esc.c.texto
            style: Text.Raised; styleColor: "#40" + String(esc.c.fondo).replace("#", "")
        }
    }
}
