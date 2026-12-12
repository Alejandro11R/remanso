// La Isla: una píldora arriba al centro, debajo de la barra, que muestra un aviso corto (volumen,
// brillo, canción nueva, Pomodoro) y se recoge sola. Si llega otro aviso mientras se ve, cambia de
// forma en vez de abrir otra. No recibe clics ni teclado. La abre UserScripts/isla.sh; al recogerse
// se destruye y, si no queda otra pieza abierta, el proceso termina.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: isla
    property string monitor: ""
    property var datos: ({})
    property int vez: 0
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true }
    implicitWidth: 480
    implicitHeight: 76
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "alejo-isla"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property var c: Tema.c
    readonly property string tipo: datos && datos.tipo ? datos.tipo : ""
    readonly property bool mudo: tipo === "volumen" && (datos.valor === "mudo" || Number(datos.valor) === 0)
    readonly property int nivel: Math.max(0, Number(datos && datos.valor) || 0)
    property bool activa: false
    function g(n) { return String.fromCodePoint(n); }   // íconos de la Nerd Font

    function mostrar() {
        if (Tema.ahorro || tipo === "") { isla.cerrar(); return; }
        activa = true;
        ocultar.interval = tipo === "musica" ? 4000 : tipo === "reloj" ? 4500 : 1600;
        ocultar.restart();
    }
    onVezChanged: mostrar()
    Component.onCompleted: mostrar()

    Timer { id: ocultar; onTriggered: isla.activa = false }
    Timer { id: fin; interval: 260; onTriggered: isla.cerrar() }
    onActivaChanged: if (!activa) fin.restart(); else fin.stop()

    Rectangle {
        id: pildora
        anchors.horizontalCenter: parent.horizontalCenter
        y: isla.activa ? 8 : -height - 4
        opacity: isla.activa ? 1 : 0
        width: Math.min(parent.width - 16, contenido.implicitWidth + 36)
        height: isla.tipo === "musica" || isla.tipo === "reloj" ? 56 : 44
        radius: height / 2
        color: Tema.vidrio
        border.width: 1; border.color: Tema.bordeVidrio
        clip: true
        Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        Item {
            id: contenido
            anchors.centerIn: parent
            implicitWidth: isla.tipo === "musica" ? musica.implicitWidth : isla.tipo === "reloj" ? reloj.implicitWidth : barra.implicitWidth
            implicitHeight: parent.height

            // Volumen y brillo: ícono, barra y número
            Row {
                id: barra
                visible: isla.tipo === "volumen" || isla.tipo === "brillo"
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Tema.iconos; font.pixelSize: 18
                    color: isla.mudo ? isla.c.tenue : isla.c.acento
                    text: isla.tipo === "brillo" ? isla.g(0xF00E0) : isla.mudo ? isla.g(0xF075F) : isla.g(0xF057E)
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170; height: 6; radius: 3
                    color: isla.c.fondo3
                    Rectangle {
                        height: parent.height; radius: 3
                        width: isla.mudo ? 0 : parent.width * Math.min(100, isla.nivel) / 100
                        color: isla.c.acento
                        Behavior on width { NumberAnimation { duration: 140 } }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 46; horizontalAlignment: Text.AlignRight
                    font.family: Tema.letra; font.pixelSize: 14; font.weight: Font.DemiBold
                    color: isla.c.texto
                    text: isla.mudo ? Tema.t("Mudo", "Muted") : isla.nivel + "%"
                }
            }

            // Canción: carátula (o nota), título y artista, y si suena o está en pausa
            Row {
                id: musica
                visible: isla.tipo === "musica"
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36; height: 36; radius: 8
                    color: isla.c.fondo2
                    Image {
                        id: portada
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true; cache: false
                        sourceSize.width: 72; sourceSize.height: 72
                        readonly property string ruta: isla.tipo === "musica" && isla.datos.imagen ? String(isla.datos.imagen) : ""
                        source: ruta === "" ? "" : ruta.startsWith("/") ? "file://" + ruta : ruta
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: portada.status !== Image.Ready
                        font.family: Tema.iconos; font.pixelSize: 18
                        color: isla.c.acento
                        text: isla.g(0xF075A)
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(260, Math.max(titulo.implicitWidth, artista.implicitWidth))
                    Text {
                        id: titulo
                        width: parent.width; elide: Text.ElideRight
                        font.family: Tema.letra; font.pixelSize: 14; font.weight: Font.DemiBold
                        color: isla.c.texto
                        text: isla.tipo === "musica" ? String(isla.datos.titulo || "") : ""
                    }
                    Text {
                        id: artista
                        width: parent.width; elide: Text.ElideRight
                        font.family: Tema.letra; font.pixelSize: 12
                        color: isla.c.texto2
                        text: isla.tipo === "musica" ? String(isla.datos.artista || "") : ""
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Tema.iconos; font.pixelSize: 16
                    color: isla.c.acento
                    text: isla.tipo !== "musica" ? "" : isla.datos.estado === "Playing" ? isla.g(0xF040A) : isla.g(0xF03E4)
                }
            }

            // Pomodoro y temporizador: lo que empezó o terminó
            Row {
                id: reloj
                visible: isla.tipo === "reloj"
                anchors.verticalCenter: parent.verticalCenter
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Tema.iconos; font.pixelSize: 18
                    color: isla.c.acento
                    text: isla.g(0xF051B)
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(300, Math.max(rt.implicitWidth, rx.implicitWidth))
                    Text {
                        id: rt
                        width: parent.width; elide: Text.ElideRight
                        font.family: Tema.letra; font.pixelSize: 14; font.weight: Font.DemiBold
                        color: isla.c.texto
                        text: isla.tipo === "reloj" ? String(isla.datos.titulo || "") : ""
                    }
                    Text {
                        id: rx
                        visible: text !== ""
                        width: parent.width; elide: Text.ElideRight
                        font.family: Tema.letra; font.pixelSize: 12
                        color: isla.c.texto2
                        text: isla.tipo === "reloj" ? String(isla.datos.texto || "") : ""
                    }
                }
            }
        }
    }
}
