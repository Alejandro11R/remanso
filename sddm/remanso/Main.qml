// Tema SDDM de Remanso (Qt6 puro, cero desenfoques de GPU para arranque instantáneo).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#07090d"

    readonly property color accent: config.AccentColor || "#c8b8fe"
    readonly property color accentAlt: config.AccentAlt || "#7aa2f7"
    readonly property color surface: config.SurfaceColor || "#d80b0e16"
    readonly property color borderCol: config.BorderColor || "#38ffffff"
    readonly property color textCol: config.TextColor || "#eef0f6"
    readonly property color mutedCol: config.MutedColor || "#9aa6b3"
    readonly property color dangerCol: config.DangerColor || "#f38ba8"
    readonly property string fontSans: config.FontSans || "Inter"
    readonly property string fontSerif: config.FontSerif || "Instrument Serif"
    readonly property string fontMono: config.FontMono || "JetBrainsMono Nerd Font"
    readonly property string tagline: config.Tagline || "ELIGE TU REALIDAD"
    readonly property bool es: String(config.Locale || "es").startsWith("es")

    property date ahora: new Date()
    property int userIdx: Math.max(0, userModel.lastIndex >= 0 ? userModel.lastIndex : 0)
    property int sessionIdx: Math.max(0, sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0)
    property string errorMsg: ""
    property bool mostrarPass: false
    property bool iniciando: false

    readonly property string usuarioActual: {
        const u = userModel.data(userModel.index(userIdx, 0), Qt.UserRole + 1);
        return u ? String(u) : (userModel.lastUser || "");
    }
    readonly property string nombreMostrar: {
        const n = userModel.data(userModel.index(userIdx, 0), Qt.UserRole + 2);
        return n ? String(n) : usuarioActual;
    }
    readonly property string sesionActual: {
        const s = sessionModel.data(sessionModel.index(sessionIdx, 0), Qt.UserRole + 4);
        return s ? String(s) : "Hyprland";
    }
    readonly property string fechaTexto: {
        const d = ahora;
        const diasEs = ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"];
        const mesesEs = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"];
        if (es) {
            const nom = diasEs[d.getDay()];
            return nom.charAt(0).toUpperCase() + nom.slice(1) + ", " + d.getDate() + " de " + mesesEs[d.getMonth()];
        }
        return Qt.formatDate(d, "dddd, MMMM d");
    }

    function intentarLogin() {
        if (iniciando) return;
        errorMsg = "";
        iniciando = true;
        sddm.login(usuarioActual, passInput.text, sessionIdx);
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.iniciando = false;
            root.errorMsg = root.es ? "Contraseña incorrecta. Inténtalo de nuevo." : "Incorrect password. Try again.";
            passInput.text = "";
            passInput.forceActiveFocus();
        }
        function onLoginSucceeded() {
            root.errorMsg = "";
        }
    }

    Timer {
        interval: 15000
        repeat: true
        running: true
        onTriggered: root.ahora = new Date()
    }

    Component.onCompleted: passInput.forceActiveFocus()

    // Fondo estilo GRUB Remanso
    Image {
        anchors.fill: parent
        source: config.Background || "background.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    // Viñeta sutil para legibilidad impecable
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#5505070b" }
            GradientStop { position: 0.45; color: "#2205070b" }
            GradientStop { position: 1.0; color: "#7705070b" }
        }
    }

    // Barra superior minimalista
    RowLayout {
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 28 }
        Text {
            font.family: root.fontMono
            font.pixelSize: 12
            color: root.mutedCol
            text: sddm.hostName || "remanso"
        }
        Item { Layout.fillWidth: true }
        Rectangle {
            visible: keyboard.capsLock
            implicitWidth: capsTxt.implicitWidth + 18
            implicitHeight: 26
            radius: 13
            color: "#33f9c77e"
            border.width: 1
            border.color: "#88f9c77e"
            Text {
                id: capsTxt
                anchors.centerIn: parent
                font.family: root.fontMono
                font.pixelSize: 11
                color: "#f9c77e"
                text: root.es ? "BLOQ MAYÚS" : "CAPS LOCK"
            }
        }
    }

    // Bloque central: Reloj editorial + Tarjeta de vidrio
    ColumnLayout {
        anchors.centerIn: parent
        spacing: 22

        ColumnLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4
            Text {
                Layout.alignment: Qt.AlignHCenter
                font.family: root.fontSerif
                font.pixelSize: 96
                color: root.textCol
                text: Qt.formatTime(root.ahora, "HH:mm")
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                font.family: root.fontSans
                font.pixelSize: 15
                color: root.mutedCol
                text: root.fechaTexto
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                font.family: root.fontMono
                font.pixelSize: 11
                font.letterSpacing: 3.5
                color: Qt.alpha(root.accent, 0.85)
                text: "REMANSO  ·  " + root.tagline
            }
        }

        // Tarjeta de inicio de sesión (vidrio falso, 0 GPU blur)
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 344
            implicitHeight: cardCol.implicitHeight + 36
            radius: 22
            color: root.surface
            border.width: 1
            border.color: root.borderCol

            // Borde especular superior
            Rectangle {
                anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 24; rightMargin: 24 }
                height: 1
                color: "#44ffffff"
            }

            ColumnLayout {
                id: cardCol
                anchors { fill: parent; margins: 18 }
                spacing: 14

                // Selector de usuario con avatar inicial
                Item {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: usrRow.implicitWidth
                    implicitHeight: usrRow.implicitHeight
                    RowLayout {
                        id: usrRow
                        spacing: 12
                        Rectangle {
                            width: 44; height: 44; radius: 22
                            color: Qt.alpha(root.accent, 0.18)
                            border.width: 1.5
                            border.color: Qt.alpha(root.accent, 0.55)
                            Text {
                                anchors.centerIn: parent
                                font.family: root.fontSerif
                                font.pixelSize: 22
                                color: root.accent
                                text: (root.nombreMostrar || "U").charAt(0).toUpperCase()
                            }
                        }
                        ColumnLayout {
                            spacing: 1
                            Text {
                                font.family: root.fontSans
                                font.pixelSize: 16
                                font.bold: true
                                color: root.textCol
                                text: root.nombreMostrar || (root.es ? "Usuario" : "User")
                            }
                            Text {
                                font.family: root.fontMono
                                font.pixelSize: 11
                                color: root.mutedCol
                                text: "@" + (root.usuarioActual || "user") + (userModel.count > 1 ? "  ↻" : "")
                            }
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: userModel.count > 1
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            root.userIdx = (root.userIdx + 1) % userModel.count;
                            passInput.forceActiveFocus();
                        }
                    }
                }

                // Campo de contraseña
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: 14
                    color: "#1a1e2e"
                    border.width: passInput.activeFocus ? 1.5 : 1
                    border.color: root.errorMsg !== "" ? root.dangerCol
                        : passInput.activeFocus ? root.accent : "#2cffffff"

                    RowLayout {
                        anchors { fill: parent; leftMargin: 14; rightMargin: 6 }
                        spacing: 8

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            TextInput {
                                id: passInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: root.textCol
                                selectionColor: root.accent
                                selectedTextColor: "#0b0e16"
                                font.family: root.fontSans
                                font.pixelSize: 14
                                echoMode: root.mostrarPass ? TextInput.Normal : TextInput.Password
                                passwordCharacter: "•"
                                clip: true
                                focus: true
                                Keys.onReturnPressed: root.intentarLogin()
                                Keys.onEnterPressed: root.intentarLogin()
                                onTextChanged: if (root.errorMsg !== "") root.errorMsg = ""
                            }
                            Text {
                                visible: passInput.text === ""
                                anchors.verticalCenter: parent.verticalCenter
                                font.family: root.fontSans
                                font.pixelSize: 13
                                color: root.mutedCol
                                text: root.es ? "Contraseña" : "Password"
                            }
                        }

                        // Mostrar / ocultar
                        Rectangle {
                            width: 30; height: 30; radius: 10
                            color: eyeMa.containsMouse ? "#20ffffff" : "transparent"
                            Text {
                                anchors.centerIn: parent
                                font.family: root.fontMono
                                font.pixelSize: 13
                                color: root.mutedCol
                                text: root.mostrarPass ? "󰈉" : "󰈈"
                            }
                            MouseArea {
                                id: eyeMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.mostrarPass = !root.mostrarPass
                            }
                        }

                        // Botón entrar
                        Rectangle {
                            width: 34; height: 34; radius: 11
                            color: goMa.containsMouse ? root.accentAlt : root.accent
                            Text {
                                anchors.centerIn: parent
                                font.family: root.fontMono
                                font.pixelSize: 14
                                font.bold: true
                                color: "#0b0e16"
                                text: root.iniciando ? "…" : "→"
                            }
                            MouseArea {
                                id: goMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.intentarLogin()
                            }
                        }
                    }
                }

                // Mensaje de error
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.errorMsg !== ""
                    font.family: root.fontSans
                    font.pixelSize: 12
                    color: root.dangerCol
                    text: root.errorMsg
                }
            }
        }
    }

    // Barra inferior: selector de sesión (izq) y energía (der)
    RowLayout {
        anchors { bottom: parent.bottom; left: parent.left; right: parent.right; margins: 28 }

        Rectangle {
            implicitWidth: sesRow.implicitWidth + 24
            implicitHeight: 34
            radius: 17
            color: sesMa.containsMouse ? "#28ffffff" : root.surface
            border.width: 1
            border.color: root.borderCol
            Row {
                id: sesRow
                anchors.centerIn: parent
                spacing: 8
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: root.fontMono
                    font.pixelSize: 12
                    color: root.accent
                    text: "󰖳"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: root.fontSans
                    font.pixelSize: 12
                    color: root.textCol
                    text: root.sesionActual
                }
            }
            MouseArea {
                id: sesMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (sessionModel.count > 0) root.sessionIdx = (root.sessionIdx + 1) % sessionModel.count;
                }
            }
        }

        Item { Layout.fillWidth: true }

        Row {
            spacing: 8
            Repeater {
                model: [
                    { ico: "󰤄", lbl: root.es ? "Suspender" : "Suspend", act: "suspend" },
                    { ico: "󰜉", lbl: root.es ? "Reiniciar" : "Reboot", act: "reboot" },
                    { ico: "󰐥", lbl: root.es ? "Apagar" : "Power off", act: "poweroff" }
                ]
                Rectangle {
                    id: pwBtn
                    required property var modelData
                    width: pwRow.implicitWidth + 20
                    height: 34
                    radius: 17
                    color: pwMa.containsMouse ? (pwBtn.modelData.act === "poweroff" ? "#44f38ba8" : "#28ffffff") : root.surface
                    border.width: 1
                    border.color: pwMa.containsMouse ? (pwBtn.modelData.act === "poweroff" ? root.dangerCol : root.accent) : root.borderCol
                    Row {
                        id: pwRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text { anchors.verticalCenter: parent.verticalCenter; font.family: root.fontMono; font.pixelSize: 12; color: root.mutedCol; text: pwBtn.modelData.ico }
                        Text { anchors.verticalCenter: parent.verticalCenter; font.family: root.fontSans; font.pixelSize: 12; color: root.textCol; text: pwBtn.modelData.lbl }
                    }
                    MouseArea {
                        id: pwMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (pwBtn.modelData.act === "suspend") sddm.suspend();
                            else if (pwBtn.modelData.act === "reboot") sddm.reboot();
                            else if (pwBtn.modelData.act === "poweroff") sddm.powerOff();
                        }
                    }
                }
            }
        }
    }
}
