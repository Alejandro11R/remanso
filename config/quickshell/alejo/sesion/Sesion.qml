// Menú de apagado nativo de Remanso (reemplaza wlogout fuera del nivel Ahorro).
// Vive bajo demanda en quickshell/alejo: al cerrarse termina (0 MB en reposo).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: ses
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "alejo-sesion"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var c: Tema.c
    readonly property var mundoActual: Tema.c.mundo && Tema.c.mundo[Tema.es ? "es" : "en"] ? Tema.c.mundo[Tema.es ? "es" : "en"] : null
    property string confirmarId: ""
    property date ahora: new Date()

    readonly property var opciones: [
        { id: "lock", key: "L", icono: "\uf023", titulo: Tema.t("Bloquear", "Lock"), peligro: false, confirm: false, cmd: [Tema.cfg + "/hypr/UserScripts/bloquear.sh"] },
        { id: "susp", key: "S", icono: "\uf186", titulo: Tema.t("Suspender", "Suspend"), peligro: false, confirm: false, cmd: ["systemctl", "suspend"] },
        { id: "exit", key: "E", icono: "\uf2f5", titulo: Tema.t("Cerrar sesión", "Log out"), peligro: false, confirm: false, cmd: [Tema.cfg + "/hypr/scripts/Logout.sh"] },
        { id: "hibe", key: "H", icono: "\uf2dc", titulo: Tema.t("Hibernar", "Hibernate"), peligro: false, confirm: false, cmd: ["systemctl", "hibernate"] },
        { id: "rebt", key: "R", icono: "\uf021", titulo: Tema.t("Reiniciar", "Reboot"), peligro: true, confirm: true, cmd: ["systemctl", "reboot"] },
        { id: "shut", key: "U", icono: "\uf011", titulo: Tema.t("Apagar", "Power off"), peligro: true, confirm: true, cmd: ["systemctl", "poweroff"] }
    ]

    function activar(op) {
        if (!op) return;
        if (op.confirm && confirmarId !== op.id) {
            confirmarId = op.id;
            return;
        }
        ses.cerrar();
        Quickshell.execDetached(op.cmd);
    }

    Component.onCompleted: foco.forceActiveFocus()

    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: ses.ahora = new Date()
    }

    Rectangle {
        anchors.fill: parent
        color: ses.c.mode === "claro" ? "#a8e8e6ef" : "#b807090d"
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (ses.confirmarId !== "") ses.confirmarId = "";
                else ses.cerrar();
            }
        }
    }

    Item {
        id: foco
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) {
                if (ses.confirmarId !== "") ses.confirmarId = "";
                else ses.cerrar();
                e.accepted = true;
                return;
            }
            if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && ses.confirmarId !== "") {
                const op = ses.opciones.find(x => x.id === ses.confirmarId);
                if (op) ses.activar(op);
                e.accepted = true;
                return;
            }
            const ch = (e.text || "").toUpperCase();
            if (ch !== "") {
                const match = ses.opciones.find(x => x.key === ch);
                if (match) { ses.activar(match); e.accepted = true; }
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 26

            // Cabecera editorial con reloj y Mundo
            ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    color: ses.c.texto
                    font.family: Tema.serif
                    font.pixelSize: 64
                    text: Qt.formatTime(ses.ahora, "HH:mm")
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    color: ses.c.texto2
                    font.family: Tema.letra
                    font.pixelSize: 13
                    text: {
                        const d = ses.ahora;
                        const diasEs = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"];
                        const mesesEs = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];
                        const diasEn = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
                        const mesesEn = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
                        const fecha = Tema.es
                            ? (diasEs[d.getDay()].charAt(0).toUpperCase() + diasEs[d.getDay()].slice(1) + " " + d.getDate() + " de " + mesesEs[d.getMonth()])
                            : (diasEn[d.getDay()] + ", " + mesesEn[d.getMonth()] + " " + d.getDate());
                        return fecha + (ses.mundoActual ? ("  ·  " + ses.mundoActual.nombre) : "");
                    }
                }
            }

            // Rejilla 3x2 de tarjetas
            GridLayout {
                Layout.alignment: Qt.AlignHCenter
                columns: 3
                columnSpacing: 14
                rowSpacing: 14

                Repeater {
                    model: ses.opciones
                    Rectangle {
                        id: tile
                        required property var modelData
                        readonly property bool pending: ses.confirmarId === modelData.id
                        implicitWidth: 148
                        implicitHeight: 108
                        radius: 18
                        color: pending ? Qt.alpha(ses.c.alerta, 0.24)
                            : tMa.containsMouse ? Qt.alpha(ses.c.acento, 0.16)
                            : Tema.vidrioDenso
                        border.width: pending ? 1.5 : 1
                        border.color: pending ? ses.c.alerta
                            : tMa.containsMouse ? ses.c.acento
                            : Tema.bordeVidrio
                        Behavior on color { enabled: !Tema.ahorro; ColorAnimation { duration: 130 } }

                        // Badge tecla rápida
                        Rectangle {
                            anchors { top: parent.top; right: parent.right; margins: 9 }
                            width: 20; height: 20; radius: 6
                            color: Qt.alpha(ses.c.texto, 0.08)
                            Text {
                                anchors.centerIn: parent
                                font.family: Tema.iconos
                                font.pixelSize: 10
                                font.bold: true
                                color: tile.pending ? ses.c.alerta : ses.c.texto2
                                text: tile.modelData.key
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            spacing: 9
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                font.family: Tema.iconos
                                font.pixelSize: 26
                                color: tile.pending ? ses.c.alerta
                                    : (tile.modelData.peligro && tMa.containsMouse) ? ses.c.alerta
                                    : tMa.containsMouse ? ses.c.acento : ses.c.texto
                                text: tile.modelData.icono
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                font.family: Tema.letra
                                font.pixelSize: 12
                                font.bold: tile.pending
                                color: tile.pending ? ses.c.alerta : ses.c.texto
                                text: tile.pending
                                    ? Tema.t("¿Confirmar?", "Confirm?")
                                    : tile.modelData.titulo
                            }
                        }

                        MouseArea {
                            id: tMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ses.activar(tile.modelData)
                        }
                    }
                }
            }

            // Ayuda inferior
            Text {
                Layout.alignment: Qt.AlignHCenter
                color: ses.c.tenue
                font.family: Tema.letra
                font.pixelSize: 11
                text: ses.confirmarId !== ""
                    ? Tema.t("Pulsa Enter o la misma tecla para confirmar · Esc cancela", "Press Enter or the same key to confirm · Esc cancels")
                    : Tema.t("Usa las teclas rápidas o clic · Esc para salir", "Use shortcut keys or click · Esc to close")
            }
        }
    }
}
