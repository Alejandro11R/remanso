// Una fila de los menús: icono (una imagen, uno del tema o un símbolo), texto, segundo renglón e insignia
import QtQuick
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: fila
    property string titulo: ""
    property string sub: ""
    property string icono: ""      // ruta de una imagen o nombre de un icono del tema
    property string glifo: ""      // el símbolo si no hay icono
    property string insignia: ""
    property bool elegida: false
    property bool mono: false
    signal senalada()
    signal pulsada()
    readonly property string imagen: icono === "" ? "" : icono.startsWith("/") ? "file://" + icono.split("/").map(encodeURIComponent).join("/") : Quickshell.iconPath(icono, true)

    implicitHeight: 44
    radius: height / 2
    color: elegida ? Qt.alpha(Tema.c.acento, 0.20) : "transparent"
    border.width: elegida ? 1 : 0
    border.color: Qt.alpha(Tema.c.acento, 0.65)

    RowLayout {
        anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
        spacing: 13
        Item {
            visible: fila.icono !== "" || fila.glifo !== ""
            implicitWidth: 32; implicitHeight: 32
            Image {
                id: foto
                anchors.centerIn: parent
                width: fila.icono.startsWith("/") ? 32 : 26; height: width
                source: fila.imagen
                sourceSize: Qt.size(64, 64)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            Text {
                anchors.centerIn: parent
                visible: foto.status === Image.Null || foto.status === Image.Error
                text: fila.glifo || "\uf15b"
                color: fila.elegida ? Tema.c.acento : Tema.c.texto2
                font.family: Tema.iconos
                font.pixelSize: 16
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                Layout.fillWidth: true
                text: fila.titulo
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
                color: Tema.c.texto
                font.family: fila.mono ? Tema.iconos : Tema.letra
                font.pixelSize: 14
                font.weight: fila.elegida ? Font.Medium : Font.Normal
            }
            Text {
                Layout.fillWidth: true
                visible: fila.sub !== ""
                text: fila.sub
                textFormat: Text.PlainText
                maximumLineCount: 1
                elide: Text.ElideRight
                color: Tema.c.texto2
                font.family: Tema.letra
                font.pixelSize: 11
            }
        }
        Text {
            visible: fila.insignia !== ""
            text: fila.insignia
            textFormat: Text.PlainText
            color: Tema.c.acento
            font.family: Tema.letra
            font.pixelSize: 11
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: fila.senalada()   // y no al entrar: la lista que se mueve bajo el ratón no cambia lo elegido
        onClicked: fila.pulsada()
    }
}
