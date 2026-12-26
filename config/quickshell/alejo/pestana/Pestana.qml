// Pestaña lateral (SUPER + SHIFT + P): Pomodoro, temporizador y cronómetro.
// El tiempo lo lleva UserScripts/reloj.sh: al cerrar la pestaña sigue corriendo y esto deja de gastar.
// Teclas: ← → cambiar de modo, ↑ ↓ minutos del temporizador, Enter empezar, Espacio pausar, Esc cerrar.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: pes
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "alejo-pestana"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var c: Tema.c
    readonly property var modos: [
        { id: "pomodoro", es: "Pomodoro", en: "Pomodoro" },
        { id: "temporizador", es: "Temporizador", en: "Timer" },
        { id: "cronometro", es: "Cronómetro", en: "Stopwatch" }]
    readonly property var bloques: [
        { min: 25, es: "Sprint de estudio", en: "Study sprint" },
        { min: 15, es: "Sprint corto", en: "Short sprint" },
        { min: 5, es: "Descanso corto", en: "Short break" },
        { min: 15, es: "Descanso largo", en: "Long break" }]
    property string modo: Reloj.hay ? Reloj.estado.tipo : "pomodoro"
    property int minutos: 10
    readonly property bool suyo: Reloj.hay && Reloj.estado.tipo === modo    // lo que corre es de este modo

    Component.onCompleted: { Reloj.usuarios++; Reloj.leer(); }
    Component.onDestruction: Reloj.usuarios--

    function moverModo(paso) {
        const i = modos.findIndex(m => m.id === modo);
        modo = modos[(i + paso + modos.length) % modos.length].id;
    }
    function bloque(b) { Reloj.mandar(["empezar", "pomodoro", String(b.min), Tema.t(b.es, b.en)]); }
    function empezar() {
        if (modo === "pomodoro") bloque(bloques[0]);
        else if (modo === "temporizador") Reloj.mandar(["empezar", "temporizador", String(minutos)]);
        else Reloj.mandar(["cronometro"]);
    }

    component Boton: Rectangle {
        id: b
        property string texto: ""
        property string icono: ""
        property bool fuerte: false
        signal pulsado()
        implicitWidth: fila.implicitWidth + 32; implicitHeight: 42; radius: 21
        color: fuerte ? pes.c.acento : (ma.containsMouse ? pes.c.fondo3 : pes.c.fondo2)
        border.width: fuerte ? 0 : 1; border.color: pes.c.fondo3
        Behavior on color { enabled: !Tema.ahorro; ColorAnimation { duration: 120 } }
        Row {
            id: fila
            anchors.centerIn: parent; spacing: 8
            Text { visible: !!b.icono; anchors.verticalCenter: parent.verticalCenter; text: b.icono
                   color: b.fuerte ? pes.c.sobre_acento : pes.c.texto; font.family: Tema.iconos; font.pixelSize: 13 }
            Text { anchors.verticalCenter: parent.verticalCenter; text: b.texto
                   color: b.fuerte ? pes.c.sobre_acento : pes.c.texto; font.family: Tema.letra; font.pixelSize: 14; font.weight: Font.DemiBold }
        }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }

    // Un clic afuera cierra. Velo suave, sin desenfoque.
    Rectangle {
        id: velo
        anchors.fill: parent
        color: Qt.alpha(pes.c.fondo, 0.35)
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { enabled: !Tema.ahorro; NumberAnimation { duration: 160 } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: pes.cerrar() }
    }

    Rectangle {
        id: tarjeta
        width: 360
        height: contenido.implicitHeight + 48
        anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
        radius: 24
        color: Tema.vidrioDenso
        border.width: 1; border.color: Tema.bordeVidrio
        opacity: velo.opacity
        transform: Translate { id: corre; x: Tema.ahorro ? 0 : 14
                               Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
        Component.onCompleted: corre.x = 0
        MouseArea { anchors.fill: parent }    // los clics en la tarjeta no la cierran

        Item {
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) pes.cerrar();
                else if (e.key === Qt.Key_Left) pes.moverModo(-1);
                else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) pes.moverModo(1);
                else if (e.key === Qt.Key_Up && pes.modo === "temporizador") pes.minutos = Math.min(180, pes.minutos + 1);
                else if (e.key === Qt.Key_Down && pes.modo === "temporizador") pes.minutos = Math.max(1, pes.minutos - 1);
                else if (e.key === Qt.Key_Space && Reloj.hay) Reloj.mandar(["alternar"]);
                else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && !pes.suyo) pes.empezar();
                else return;
                e.accepted = true;
            }
        }

        Column {
            id: contenido
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 24 }
            spacing: 20

            // Los tres modos
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Repeater {
                    model: pes.modos
                    Rectangle {
                        required property var modelData
                        readonly property bool activo: pes.modo === modelData.id
                        width: nombre.implicitWidth + 24; height: 30; radius: 15
                        color: activo ? pes.c.texto : "transparent"
                        border.width: 1; border.color: activo ? pes.c.texto : pes.c.fondo3
                        Text { id: nombre; anchors.centerIn: parent; text: Tema.t(modelData.es, modelData.en)
                               color: parent.activo ? pes.c.fondo : pes.c.texto2; font.family: Tema.letra; font.pixelSize: 13 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pes.modo = parent.modelData.id }
                    }
                }
            }

            // El tiempo
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pes.suyo ? Reloj.texto(Reloj.segundos)
                        : pes.modo === "pomodoro" ? "25:00"
                        : pes.modo === "temporizador" ? Reloj.texto(pes.minutos * 60) : "0:00"
                    color: pes.suyo && Reloj.pausado ? pes.c.texto2 : pes.c.texto
                    font.family: Tema.serif; font.pixelSize: 68
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: pes.suyo ? Reloj.estado.etiqueta + (Reloj.pausado ? Tema.t(" · en pausa", " · paused") : "")
                        : pes.modo === "pomodoro" ? Tema.t("Elige un bloque", "Pick a block")
                        : pes.modo === "temporizador" ? Tema.t("Elige los minutos", "Pick the minutes")
                        : Tema.t("Listo para empezar", "Ready to start")
                    color: pes.c.texto2; font.family: Tema.letra; font.pixelSize: 14
                }
            }

            // Cuánto va de la cuenta atrás
            Rectangle {
                visible: pes.suyo && Reloj.cuenta
                width: parent.width; height: 6; radius: 3
                color: pes.c.fondo2
                Rectangle {
                    width: parent.width * Reloj.avance; height: parent.height; radius: 3
                    color: Reloj.pausado ? pes.c.tenue : pes.c.acento
                    Behavior on width { enabled: !Tema.ahorro; NumberAnimation { duration: 900 } }
                }
            }

            // Lo que corre: pausar o detener
            Row {
                visible: pes.suyo
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10
                Boton { fuerte: true; icono: Reloj.pausado ? "" : ""; texto: Reloj.pausado ? Tema.t("Seguir", "Resume") : Tema.t("Pausar", "Pause")
                        onPulsado: Reloj.mandar(["alternar"]) }
                Boton { icono: ""; texto: Tema.t("Detener", "Stop"); onPulsado: Reloj.mandar(["detener"]) }
            }

            // Pomodoro: cuatro bloques
            Grid {
                visible: !pes.suyo && pes.modo === "pomodoro"
                anchors.horizontalCenter: parent.horizontalCenter
                columns: 2; spacing: 10
                Repeater {
                    model: pes.bloques
                    Rectangle {
                        required property var modelData
                        width: 151; height: 64; radius: 16
                        color: mb.containsMouse ? pes.c.fondo3 : pes.c.fondo2
                        border.width: 1; border.color: pes.c.fondo3
                        Column {
                            anchors.centerIn: parent; spacing: 2
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.modelData.min + " min"
                                   color: pes.c.texto; font.family: Tema.letra; font.pixelSize: 17; font.weight: Font.DemiBold }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Tema.t(parent.parent.modelData.es, parent.parent.modelData.en)
                                   color: pes.c.texto2; font.family: Tema.letra; font.pixelSize: 12 }
                        }
                        MouseArea { id: mb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: pes.bloque(parent.modelData) }
                    }
                }
            }

            // Temporizador: los minutos
            Column {
                visible: !pes.suyo && pes.modo === "temporizador"
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    Repeater {
                        model: [-5, -1, 1, 5]
                        Boton { required property int modelData
                                texto: (modelData > 0 ? "+" : "−") + Math.abs(modelData)
                                onPulsado: pes.minutos = Math.min(180, Math.max(1, pes.minutos + modelData)) }
                    }
                }
                Boton { anchors.horizontalCenter: parent.horizontalCenter; fuerte: true; icono: ""
                        texto: Tema.t("Empezar", "Start"); onPulsado: pes.empezar() }
            }

            // Cronómetro
            Boton {
                visible: !pes.suyo && pes.modo === "cronometro"
                anchors.horizontalCenter: parent.horizontalCenter
                fuerte: true; icono: ""; texto: Tema.t("Empezar", "Start")
                onPulsado: pes.empezar()
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tema.t("← →  modo    Espacio  pausar    Esc  cerrar", "← →  mode    Space  pause    Esc  close")
                color: pes.c.tenue; font.family: Tema.letra; font.pixelSize: 11
            }
        }
    }
}
