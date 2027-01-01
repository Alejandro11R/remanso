// El contorno de los menús: una poza, o la orilla que sube desde abajo. Con tres ondas quietas, y una que sale al abrir.
import QtQuick
import QtQuick.Shapes
import "agua.js" as A

Item {
    id: agua
    property bool orilla: false
    property real forma: 0.42
    function camino(aire) { return orilla ? A.ladera(width, height, aire) : A.orilla(width, height, 2, aire, forma); }
    function onda() { if (!Tema.ahorro) sale.restart(); }

    Repeater {
        model: 3
        Shape {
            required property int index
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: [0.30, 0.18, 0.09][index]
            ShapePath { fillColor: "transparent"; strokeWidth: 1; strokeColor: Tema.c.texto
                        PathSvg { path: agua.camino([12, 28, 46][index]) } }
        }
    }
    Shape {
        id: ola
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        opacity: 0
        transformOrigin: agua.orilla ? Item.Bottom : Item.Center
        ShapePath { fillColor: "transparent"; strokeWidth: 1.5; strokeColor: Tema.c.acento
                    PathSvg { path: agua.camino(3) } }
        ParallelAnimation {
            id: sale
            NumberAnimation { target: ola; property: "scale"; from: 1; to: 1.14; duration: 900; easing.type: Easing.OutCubic }
            NumberAnimation { target: ola; property: "opacity"; from: 0.6; to: 0; duration: 900; easing.type: Easing.OutCubic }
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { fillColor: Tema.vidrioDenso; strokeWidth: 1.2; strokeColor: Qt.alpha(Tema.c.texto, 0.45)
                    PathSvg { path: agua.camino(0) } }
    }
}
