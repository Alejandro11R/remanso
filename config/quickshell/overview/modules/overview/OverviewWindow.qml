import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../common"
import "../../services"

// Una ventana dentro de su escritorio: su copia en vivo, en la posición que tiene en su pantalla
Item {
    id: root
    property var toplevel
    property var windowData
    property var monitorData
    property real escala: 1
    property bool hovered: false
    property bool pressed: false

    readonly property real inicioX: ((windowData?.at[0] ?? 0) - (monitorData?.x ?? 0)) * escala
    readonly property real inicioY: ((windowData?.at[1] ?? 0) - (monitorData?.y ?? 0)) * escala
    readonly property var entry: DesktopEntries.heuristicLookup(windowData?.class)
    readonly property string iconPath: Quickshell.iconPath(entry?.icon ?? windowData?.class ?? "application-x-executable", "image-missing")

    x: inicioX
    y: inicioY
    width: Math.max((windowData?.size[0] ?? 100) * escala, 8)
    height: Math.max((windowData?.size[1] ?? 100) * escala, 8)

    function volver() {
        x = Qt.binding(() => root.inicioX);
        y = Qt.binding(() => root.inicioY);
    }

    Rectangle {
        anchors.fill: parent
        radius: 5
        clip: true
        color: Qt.alpha(Appearance.m3colors.m3background, 0.7)
        border.width: 1
        border.color: Qt.alpha(Appearance.m3colors.m3onBackground, root.hovered ? 0.35 : 0.12)

        ScreencopyView {
            id: vista
            anchors.fill: parent
            anchors.margins: 1
            captureSource: GlobalStates.overviewOpen ? (root.toplevel ?? null) : null
            live: !Appearance.ahorro   // en Ahorro, una foto al abrir
        }
        Image {
            anchors.centerIn: parent
            visible: !vista.hasContent
            readonly property real lado: Math.min(root.width, root.height) * 0.35
            width: lado; height: lado
            sourceSize: Qt.size(lado, lado)
            source: root.iconPath
        }
        Rectangle {
            anchors.fill: parent
            color: Appearance.m3colors.m3onBackground
            opacity: root.pressed ? 0.15 : root.hovered ? 0.07 : 0
        }
    }
}
