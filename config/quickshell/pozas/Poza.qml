// Una poza: un escritorio con el fondo de su pantalla en el agua, sus ventanas dentro y ondas alrededor
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "pozas.js" as Pozas

Item {
    id: poza
    required property var datos      // { id, monitor, nueva }
    required property bool aqui      // el escritorio donde estás
    required property bool elegida
    required property bool cae       // recibiría la ventana que llevas
    required property bool otraPantalla
    required property real k
    required property real enMano    // ancho de una ventana mientras la llevas
    readonly property var pantalla: Hypr.pantalla(datos.monitor)
    readonly property var direcciones: datos.nueva || !pantalla ? [] : Hypr.direcciones(datos.id)
    readonly property var cuadro: pantalla ? Pozas.encuadre(direcciones.map(d => Hypr.ventanas[d]), pantalla) : ({ x: 0, y: 0, w: 1, h: 1 })
    readonly property real escala: Math.min(width * Pozas.DENTRO.w / cuadro.w, height * Pozas.DENTRO.h / cuadro.h)
    readonly property bool viva: elegida || cae
    readonly property string clase: direcciones.length === 1 ? Hypr.ventanas[direcciones[0]]?.class ?? "" : ""
    required property real letrero   // lo que puede medir el nombre en una poza angosta
    property string bajoRaton: ""    // la ventana que señala el ratón
    readonly property string titulo: cae ? "" : Hypr.ventanas[bajoRaton]?.title ?? ""
    signal ir()
    signal entra()
    signal sale()
    signal tomada()
    signal movida(point desde, point hasta)
    signal soltada(string direccion)
    signal abierta(string direccion)

    // Una onda sale cuando la eliges; mientras le vas a soltar una ventana, salen seguidas
    onElegidaChanged: if (elegida && !Tema.ahorro) onda.restart()
    onCaeChanged: if (cae && !Tema.ahorro) onda.restart()

    Shape {
        id: ola
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: 0
        ShapePath { fillColor: "transparent"; strokeWidth: 1.5; strokeColor: Tema.c.acento
                    PathSvg { path: Pozas.orilla(poza.width, poza.height, poza.datos.id, 4) } }
        SequentialAnimation {
            id: onda
            ParallelAnimation {
                NumberAnimation { target: ola; property: "scale"; from: 1; to: 1.16; duration: 900; easing.type: Easing.OutCubic }
                NumberAnimation { target: ola; property: "opacity"; from: 0.6; to: 0; duration: 900; easing.type: Easing.OutCubic }
            }
            onFinished: if (poza.cae) restart()
        }
    }

    // Las ondas quietas: más en la tuya y en la elegida
    Repeater {
        model: poza.datos.nueva && !poza.viva ? 0 : poza.aqui || poza.viva ? 3 : 1
        Shape {
            required property int index
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: [0.30, 0.18, 0.09][index]
            ShapePath { fillColor: "transparent"; strokeWidth: 1; strokeColor: Tema.c.texto
                        PathSvg { path: Pozas.orilla(poza.width, poza.height, poza.datos.id, [14, 32, 52][index] * poza.k * (poza.aqui ? 0.6 : 0.3)) } }
        }
    }

    // El agua: el fondo de esa pantalla, recortado a la orilla; si falta, queda lisa
    FileView {
        id: cual
        path: poza.datos.nueva ? "" : Tema.cache + "/alejodots/lock-" + poza.datos.monitor + ".src"
        blockLoading: true; printErrors: false
    }
    Item {
        id: agua
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Image {
            id: foto
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(poza.width, poza.height)
            source: { const r = poza.datos.nueva ? "" : (cual.text() || "").trim() || Tema.c.image || ""; return r ? "file://" + r : ""; }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(Tema.c.fondo2, 0.75) }
                GradientStop { position: 0.35; color: Qt.alpha(Tema.c.fondo, 0.55) }
                GradientStop { position: 1; color: Qt.alpha(Tema.c.fondo, 0.30) }
            }
        }
    }
    Shape {
        id: molde
        anchors.fill: parent
        visible: false
        layer.enabled: true; layer.samples: 4
        ShapePath { fillColor: "white"; strokeColor: "transparent"
                    PathSvg { path: Pozas.orilla(poza.width, poza.height, poza.datos.id, 0) } }
    }
    MultiEffect {
        anchors.fill: parent
        source: agua
        visible: foto.status === Image.Ready
        maskEnabled: true; maskSource: molde
        maskThresholdMin: 0.5; maskSpreadAtMin: 1.0
    }

    // La orilla
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: poza.datos.nueva ? Qt.tint(Tema.c.fondo, Qt.alpha(Tema.c.texto, 0.06)) : foto.status === Image.Ready ? "transparent" : Tema.c.fondo2
            strokeColor: poza.viva ? Tema.c.acento : Qt.alpha(Tema.c.texto, poza.aqui ? 0.55 : 0.35)
            strokeWidth: poza.viva ? 2 : 1.2
            strokeStyle: poza.datos.nueva && !poza.viva ? ShapePath.DashLine : ShapePath.SolidLine
            dashPattern: [4, 5]
            PathSvg { path: Pozas.orilla(poza.width, poza.height, poza.datos.id, 0) }
        }
    }

    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: poza.ir() }
    DropArea { anchors.fill: parent; onEntered: poza.entra(); onExited: poza.sale() }

    Text {
        anchors.centerIn: parent
        visible: poza.datos.nueva
        text: "+"
        font.family: "Inter"; font.weight: Font.Light; font.pixelSize: 34 * poza.k
        color: Tema.c.texto
    }

    Item {
        anchors.centerIn: parent
        width: poza.cuadro.w * poza.escala; height: poza.cuadro.h * poza.escala
        // Direcciones y no objetos: Hyprland avisa a cada rato y una lista nueva reharía todas las copias en vivo
        Repeater {
            model: ScriptModel { values: poza.direcciones }
            Ventana {
                required property string modelData
                required property int index
                direccion: modelData
                orden: index
                cuadro: poza.cuadro
                escala: poza.escala
                k: poza.k
                onSenalada: si => { if (si) poza.bajoRaton = direccion; else if (poza.bajoRaton === direccion) poza.bajoRaton = ""; }
                anchoEnMano: poza.enMano
                enVivo: poza.aqui || poza.viva
                onTomada: poza.tomada()
                onMovida: (a, b) => poza.movida(a, b)
                onSoltada: poza.soltada(direccion)
                onAbierta: poza.abierta(direccion)
            }
        }
    }

    // El nombre, sobre la orilla de abajo. Con el ratón en una ventana, dice su título
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: poza.height - height / 2
        width: fila.width + 22 * poza.k; height: (poza.aqui ? 32 : 25) * poza.k
        radius: height / 2
        color: Tema.c.fondo
        border.width: 1
        border.color: poza.viva ? Tema.c.acento : Qt.alpha(Tema.c.texto, 0.22)
        Row {
            id: fila
            anchors.centerIn: parent
            spacing: 8 * poza.k
            Text {
                visible: !poza.datos.nueva
                anchors.verticalCenter: parent.verticalCenter
                text: poza.datos.id
                font.family: "Instrument Serif"; font.italic: true; font.pixelSize: (poza.aqui ? 25 : 19) * poza.k
                color: Tema.c.texto
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, Math.max(poza.width * 0.8, poza.letrero))
                elide: Text.ElideRight
                textFormat: Text.PlainText
                text: poza.titulo || Pozas.etiqueta({ nueva: poza.datos.nueva, monitor: poza.datos.monitor, ventanas: poza.direcciones.length, cae: poza.cae,
                                       aqui: poza.aqui, otraPantalla: poza.otraPantalla,
                                       programa: Pozas.nombre(poza.clase, Hypr.ventanas[poza.direcciones[0]]?.title ?? "", DesktopEntries.heuristicLookup(poza.clase)?.name ?? "") }, Tema.es)
                font.family: "Inter"; font.pixelSize: (poza.aqui ? 13 : 11.5) * poza.k
                color: poza.viva ? Tema.c.texto : Tema.c.texto2
            }
        }
    }
}
