import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../common"
import "../../services"
import "."

// El overview de Remanso: abre ya visible en la pantalla donde se pulsó SUPER+A (OVERVIEW_MON,
// la pone OverviewToggle.sh) y se cierra del todo al cerrarse. Las demás pantallas llevan solo el velo.
Scope {
    id: overviewScope

    // El velo: el fondo del tema al 55 % (oscuro) o al 82 % (claro), sin desenfoque
    readonly property color velo: (Appearance.pal.mode === "claro" ? "#d1" : "#8c") + String(Appearance.m3colors.m3background).replace("#", "")
    readonly property var pantalla: Quickshell.screens.find(s => s.name === Quickshell.env("OVERVIEW_MON")) ?? Quickshell.screens[0]

    Connections {
        target: GlobalStates
        function onOverviewOpenChanged() {
            if (!GlobalStates.overviewOpen) Qt.quit();
        }
    }

    // Las demás pantallas: el velo, y un clic ahí cierra
    Variants {
        model: Quickshell.screens.filter(s => s !== overviewScope.pantalla)
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "quickshell:overview"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            Rectangle { anchors.fill: parent; color: overviewScope.velo }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: GlobalStates.overviewOpen = false }
        }
    }

    // La pantalla del overview
    PanelWindow {
        id: root
        screen: overviewScope.pantalla
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.screen)
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "quickshell:overview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle { anchors.fill: parent; color: overviewScope.velo }

        // Un clic fuera de los escritorios cierra
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: GlobalStates.overviewOpen = false }

        // ← → eligen, Enter va, Esc cierra
        Item {
            id: keyHandler
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                const n = rejilla.cuadros.length;
                if (event.key === Qt.Key_Escape) {
                    GlobalStates.overviewOpen = false;
                } else if (event.key === Qt.Key_Left) {
                    rejilla.elegido = (rejilla.elegido - 1 + n) % n;
                } else if (event.key === Qt.Key_Right) {
                    rejilla.elegido = (rejilla.elegido + 1) % n;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    rejilla.ir(rejilla.elegido);
                } else {
                    return;
                }
                event.accepted = true;
            }
        }

        // Las letras crecen con el lado corto de la pantalla (como el bloqueo): en una vertical no se agrandan de más
        readonly property real k: Math.min(width, height) / 768

        // El mundo del fondo y su frase, arriba a la izquierda
        Column {
            x: root.width * 0.06
            y: root.height * 0.15
            spacing: 4 * root.k
            visible: Appearance.mundo !== null
            Text {
                text: Appearance.mundo?.nombre ?? ""
                font.family: "Instrument Serif"
                font.italic: true
                font.pixelSize: 34 * root.k
                color: Appearance.m3colors.m3onBackground
            }
            Text {
                text: Appearance.mundo?.frase ?? ""
                font.family: "Instrument Serif"
                font.pixelSize: 18 * root.k
                color: Appearance.m3colors.m3onSurfaceVariant
            }
        }

        // La ayuda, abajo
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            width: Math.min(implicitWidth, parent.width * 0.9)
            elide: Text.ElideRight
            text: Appearance.es
                ? "← → elegir · Enter ir · Esc cerrar · arrastra una ventana a otro escritorio o a \"+\" · botón central la cierra"
                : "← → choose · Enter go · Esc close · drag a window to another desktop or to \"+\" · middle click closes it"
            font.family: "Inter"
            font.pixelSize: 12 * root.k
            color: Appearance.m3colors.m3outline
        }

        OverviewWidget {
            id: rejilla
            panelWindow: root
            anchors.centerIn: parent
        }
    }
}
