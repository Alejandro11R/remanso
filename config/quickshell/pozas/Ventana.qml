// Una ventana dentro de su poza: su imagen en vivo, en el lugar que tiene en la pantalla.
// Clic: ir a ella. Arrastrar: llevarla a otra poza. Botón central: cerrarla.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "pozas.js" as Pozas

Item {
    id: v
    required property string direccion
    required property int orden
    required property var cuadro     // lo que se ve del escritorio (encuadre)
    required property real escala
    required property real anchoEnMano
    required property real k
    required property bool enVivo
    readonly property var datos: Hypr.ventanas[direccion] ?? null
    readonly property var copia: ToplevelManager.toplevels.values.find(t => "0x" + t.HyprlandToplevel?.address === direccion) ?? null
    readonly property var programa: DesktopEntries.heuristicLookup(datos?.class ?? "")
    readonly property string icono: Quickshell.iconPath(programa?.icon || datos?.class || "", true)   // vacío si no hay
    readonly property string inicial: Pozas.nombre(datos?.class ?? "", datos?.title ?? "", programa?.name ?? "").trim().charAt(0).toUpperCase() || "·"
    readonly property real casaX: ((datos?.at[0] ?? 0) - cuadro.x) * escala
    readonly property real casaY: ((datos?.at[1] ?? 0) - cuadro.y) * escala
    readonly property bool enMano: raton.drag.active
    signal senalada(bool si)
    signal tomada()
    signal movida(point desde, point hasta)
    signal soltada()
    signal abierta()

    x: casaX; y: casaY; z: enMano ? 1000 : orden
    width: Math.max(8, (datos?.size[0] ?? 0) * escala)
    height: Math.max(8, (datos?.size[1] ?? 0) * escala)

    // El hueco que deja mientras la llevas
    Shape {
        x: v.casaX - v.x; y: v.casaY - v.y; visible: v.enMano
        ShapePath { strokeColor: Qt.alpha(Tema.c.texto, 0.35); strokeWidth: 1; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [5, 5]
                    PathRectangle { width: v.width; height: v.height; radius: 7 } }
    }

    Rectangle {
        id: cara
        anchors.fill: parent
        radius: 7
        color: Qt.alpha(Tema.c.fondo, 0.85)
        // En la mano se encoge hacia el cursor y se ladea, para no tapar la poza adonde va
        property real mano: v.enMano ? 1 : 0
        Behavior on mano { enabled: !Tema.ahorro; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        transform: [
            Scale { origin.x: raton.agarre.x; origin.y: raton.agarre.y; yScale: xScale
                    xScale: 1 - cara.mano * (1 - Math.min(1, v.anchoEnMano / v.width)) },
            Rotation { origin.x: raton.agarre.x; origin.y: raton.agarre.y; angle: -4 * cara.mano }
        ]

        Loader {   // solo si hay de qué sacar copia
            id: imagen
            readonly property bool lista: item?.hasContent ?? false
            anchors.fill: parent; anchors.margins: 1
            active: v.copia !== null && !v.deNuevo
            sourceComponent: ScreencopyView {
                captureSource: v.copia
                live: v.enVivo && !Tema.ahorro   // en Ahorro, una foto al abrir
            }
        }
        Rectangle {   // qué programa es: su icono, o su inicial si no tiene
            readonly property real lado: Math.round(Math.max(18, Math.min(30, Math.min(v.width, v.height) * 0.2)) * v.k)
            visible: v.width > lado * 1.6 && v.height > lado * 1.6
            anchors { left: parent.left; bottom: parent.bottom; margins: 5 * v.k }
            width: lado; height: lado; radius: lado * 0.28
            color: Qt.alpha(Tema.c.fondo, 0.88)
            border.width: 1; border.color: Qt.alpha(Tema.c.texto, 0.18)
            Image {
                anchors.fill: parent; anchors.margins: parent.lado * 0.14
                sourceSize: Qt.size(64, 64)
                source: v.icono
            }
            Text {
                anchors.centerIn: parent
                visible: v.icono === ""
                text: v.inicial
                font.family: "Inter"; font.weight: Font.DemiBold; font.pixelSize: parent.lado * 0.55
                color: Tema.c.texto
            }
        }
        Rectangle {   // el borde va encima de la imagen
            anchors.fill: parent
            radius: 7; color: "transparent"
            border.width: v.enMano || raton.containsMouse ? 2 : 1
            border.color: v.enMano || raton.containsMouse ? Tema.c.acento : Qt.alpha(Tema.c.texto, 0.18)
        }
    }

    // Al cambiar de tamaño la copia se pierde sin avisar: se pide otra vez, hasta 8 veces
    property bool deNuevo: false
    property int veces: 0
    Timer {
        interval: v.deNuevo ? 50 : 350; repeat: true
        running: v.copia !== null && (v.deNuevo || (!imagen.lista && v.veces < 8))
        onTriggered: { if (!v.deNuevo) v.veces++; v.deNuevo = !v.deNuevo; }
    }
    // Y una copia tomada a mitad del cambio sale en blanco: se repite cuando el tamaño se asienta
    Timer { id: asienta; interval: 400; onTriggered: v.deNuevo = true }
    function cambio() { veces = 0; if (imagen.lista) asienta.restart(); }
    onWidthChanged: cambio()
    onHeightChanged: cambio()
    // Las demás pozas, una foto por segundo: copiarlas todas en vivo calienta el equipo
    Timer { interval: 1000; repeat: true; running: !v.enVivo && !Tema.ahorro && imagen.lista; onTriggered: imagen.item?.captureFrame() }

    Drag.active: enMano
    Drag.hotSpot: raton.agarre
    onXChanged: avisa()
    onYChanged: avisa()
    function avisa() {
        if (enMano) movida(parent.mapToItem(null, casaX + width / 2, casaY + height / 2), mapToItem(null, raton.agarre.x, raton.agarre.y));
    }

    MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        onContainsMouseChanged: v.senalada(containsMouse)
        cursorShape: v.enMano ? Qt.ClosedHandCursor : Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        drag.target: v
        property point agarre
        onPressed: e => agarre = Qt.point(e.x, e.y)
        drag.onActiveChanged: {
            if (drag.active) { v.tomada(); return; }
            v.soltada();
            v.x = Qt.binding(() => v.casaX);
            v.y = Qt.binding(() => v.casaY);
        }
        onClicked: e => { if (e.button === Qt.MiddleButton) Hypr.cerrar(v.direccion); else v.abierta(); }
    }
}
