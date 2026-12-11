// Línea de progreso del Pomodoro o del temporizador: una raya fina arriba de la pantalla, del color
// del fondo, que se llena mientras corre. No recibe clics. Se cierra sola cuando la cuenta termina.
// No existe con el nivel de efectos Ahorro: ahí el tiempo se ve en la barra (reloj.sh barra).
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: linea
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; left: true; right: true }
    implicitHeight: 3
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "alejo-progreso"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function revisar() { if (!Reloj.cuenta || Tema.ahorro) linea.cerrar(); }
    Component.onCompleted: { Reloj.usuarios++; Reloj.leer(); Qt.callLater(revisar); }
    Component.onDestruction: Reloj.usuarios--
    Connections { target: Reloj; function onEstadoChanged() { linea.revisar(); } }

    Rectangle {
        height: parent.height
        width: parent.width * Reloj.avance
        color: Reloj.pausado ? Tema.c.tenue : Tema.c.acento
        Behavior on width { enabled: !Tema.ahorro; NumberAnimation { duration: 900; easing.type: Easing.Linear } }
    }
}
