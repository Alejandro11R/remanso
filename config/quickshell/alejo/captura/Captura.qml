// Miniatura de la captura, abajo a la derecha: se arrastra a otra ventana, se edita, se manda al celular (con
// LocalSend, si está), se borra o se abre con un clic.
// La abre UserScripts/captura.sh después de cada captura. Se va sola a los 6 segundos (con el mouse encima espera)
// y al irse se destruye: en reposo no queda nada.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: cap
    property string monitor: ""
    property string ruta: ""
    property int vez: 0
    property bool oculta: false   // mientras se toma otra captura
    visible: !oculta
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { bottom: true; right: true }
    implicitWidth: 280
    implicitHeight: 200
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    color: "transparent"
    mask: Region { item: tarjeta }
    WlrLayershell.namespace: "alejo-captura"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property var c: Tema.c
    readonly property string uri: "file://" + ruta.split("/").map(encodeURIComponent).join("/")
    readonly property bool ocupada: !oculta && (encima.hovered || arrastre.drag.active)
    onOcupadaChanged: programar()
    onVezChanged: { yendose = false; programar(); }
    Component.onCompleted: { tarjeta.lista = true; programar(); }

    property bool yendose: false
    function programar() { if (ocupada) { espera.stop(); yendose = false; } else espera.restart(); }
    function irse() { if (Tema.ahorro) cerrar(); else { yendose = true; salida.restart(); } }
    function editar() {
        Quickshell.execDetached(["sh", "-c", "command -v swappy >/dev/null 2>&1 && exec swappy -f \"$1\"; exec xdg-open \"$1\"", "_", ruta]);
        cerrar();
    }
    readonly property string alCelular: Tema.cfg + "/hypr/UserScripts/al-celular.sh"
    property bool hayCelular: false
    Process { running: true; command: [cap.alCelular, "--hay"]; onExited: codigo => cap.hayCelular = codigo === 0 }
    function enviar() { Quickshell.execDetached([alCelular, ruta]); cerrar(); }
    // A la papelera; si ahí no hay papelera (una captura temporal), se borra
    function borrar() {
        Quickshell.execDetached(["sh", "-c", "gio trash -- \"$1\" 2>/dev/null || rm -f -- \"$1\"", "_", ruta]);
        cerrar();
    }
    Timer { id: espera; interval: 6000; onTriggered: cap.irse() }
    Timer { id: salida; interval: 180; onTriggered: if (cap.yendose) cap.cerrar() }

    component Boton: Rectangle {
        id: b
        property string icono: ""
        property color tinta: cap.c.texto
        signal pulsado()
        width: 32; height: 32; radius: 16
        color: ma.containsMouse ? cap.c.fondo3 : Tema.vidrioDenso
        border.width: 1; border.color: Tema.bordeVidrio
        Text { anchors.centerIn: parent; text: b.icono; color: b.tinta; font.family: Tema.iconos; font.pixelSize: 14 }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }

    Rectangle {
        id: tarjeta
        property bool lista: false
        readonly property bool visto: lista && !cap.yendose
        anchors { right: parent.right; bottom: parent.bottom; margins: 20 }
        // Toma la forma de la foto, dentro de 240x150; nunca tan chica que no quepan los botones
        readonly property real escala: Math.min(1, 240 / Math.max(1, foto.implicitWidth), 150 / Math.max(1, foto.implicitHeight))
        width: Math.max(cap.hayCelular ? 160 : 128, foto.implicitWidth * escala) + 12
        height: Math.max(56, foto.implicitHeight * escala) + 12
        radius: 16
        color: Tema.vidrioDenso
        border.width: 1; border.color: Tema.bordeVidrio
        opacity: arrastre.drag.active ? 0.5 : visto ? 1 : 0
        transform: Translate { x: tarjeta.visto || Tema.ahorro ? 0 : 16
                               Behavior on x { enabled: !Tema.ahorro; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } } }
        Behavior on opacity { enabled: !Tema.ahorro; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        HoverHandler { id: encima }

        Image {
            id: foto
            anchors.fill: parent; anchors.margins: 6
            source: cap.ruta ? cap.uri : ""
            sourceSize.width: 240   // solo el ancho: así conserva su proporción
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
            onStatusChanged: if (status === Image.Error) cap.cerrar()
        }

        Item { id: fantasma }   // lo que mueve el arrastre: la tarjeta se queda quieta
        Item {
            id: paquete
            Drag.active: arrastre.drag.active
            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction
            Drag.mimeData: ({ "text/uri-list": cap.uri + "\r\n" })
            Drag.imageSource: cap.ruta ? cap.uri : ""
            Drag.imageSourceSize: Qt.size(160, 100)
            Drag.onDragFinished: accion => { if (accion !== Qt.IgnoreAction) cap.cerrar(); else cap.programar(); }
        }
        MouseArea {
            id: arrastre
            anchors.fill: parent
            cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            drag.target: fantasma
            onClicked: { Quickshell.execDetached(["xdg-open", cap.ruta]); cap.cerrar(); }
        }

        Row {
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 12 }
            spacing: 6
            visible: encima.hovered && !arrastre.drag.active
            Boton { icono: "\uf040"; onPulsado: cap.editar() }
            Boton { visible: cap.hayCelular; icono: "\uf10b"; onPulsado: cap.enviar() }
            Boton { icono: "\uf1f8"; tinta: cap.c.alerta; onPulsado: cap.borrar() }
            Boton { icono: "\uf00d"; onPulsado: cap.cerrar() }
        }
    }
}
