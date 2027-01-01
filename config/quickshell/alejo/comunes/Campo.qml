// Donde se escribe en los menús: la pregunta en cursiva y el nombre del menú a la derecha
import QtQuick

Item {
    id: campo
    property alias texto: entrada.text
    property string pregunta: ""
    property string nombre: ""
    signal tecla(var evento)   // antes de que la use el campo; si la aceptas, no la escribe
    function enfoca() { entrada.forceActiveFocus(); }
    implicitHeight: 40

    TextInput {
        id: entrada
        anchors { left: parent.left; right: etiqueta.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
        clip: true
        color: Tema.c.texto
        selectionColor: Tema.c.acento
        selectedTextColor: Tema.c.sobre_acento
        font.family: Tema.serif
        font.italic: true
        font.pixelSize: 26
        Keys.onPressed: e => campo.tecla(e)
        Text {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            visible: entrada.text === ""
            leftPadding: 3
            text: campo.pregunta
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Tema.c.texto2
            font: entrada.font
        }
    }
    Text {
        id: etiqueta
        anchors { right: parent.right; baseline: entrada.baseline }
        text: campo.nombre
        textFormat: Text.PlainText
        color: Tema.c.texto2
        font.family: Tema.letra
        font.pixelSize: 12
    }
}
