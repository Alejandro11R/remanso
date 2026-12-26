// Selector de fondos (SUPER + W): tarjetas en arco y, debajo, los colores que tendrá el escritorio.
// Teclas: ← → para moverse, Enter para aplicar, Tab para filtrar por color, escribir para buscar, Esc para cerrar.
// Solo existen las tarjetas que se ven (PathView), así que da igual tener 20 o 500 fondos.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: sel
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "alejo-fondos"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var c: Tema.c
    readonly property var grupos: [
        { id: "rojo", es: "Rojo", en: "Red", color: "#e5484d" }, { id: "naranja", es: "Naranja", en: "Orange", color: "#f2994a" },
        { id: "amarillo", es: "Amarillo", en: "Yellow", color: "#f2c94c" }, { id: "verde", es: "Verde", en: "Green", color: "#4cc38a" },
        { id: "cian", es: "Cian", en: "Cyan", color: "#3dc9c3" }, { id: "azul", es: "Azul", en: "Blue", color: "#4a8fd8" },
        { id: "violeta", es: "Violeta", en: "Violet", color: "#9b6ef3" }, { id: "rosa", es: "Rosa", en: "Pink", color: "#ec6fae" },
        { id: "gris", es: "Gris", en: "Gray", color: "#8d8d8d" }]
    property var todos: []
    property bool cargado: false
    property string grupo: ""
    readonly property string buscar: campo.text.trim().toLowerCase()
    readonly property string langKey: Tema.es ? "es" : "en"
    readonly property var lista: todos.filter(f => {
        if (grupo && f.grupo !== grupo) return false;
        if (!buscar) return true;
        const mn = f.mundo && f.mundo[langKey] && f.mundo[langKey].nombre ? String(f.mundo[langKey].nombre).toLowerCase() : "";
        return f.nombre.toLowerCase().includes(buscar) || mn.includes(buscar);
    })
    readonly property var elegido: lista.length ? lista[Math.min(vista.currentIndex, lista.length - 1)] : null
    readonly property var elegidoMundo: elegido && elegido.mundo && elegido.mundo[langKey] ? elegido.mundo[langKey] : null
    readonly property real ancho: Math.min(width * 0.3, 440)

    function url(p) { return "file://" + p.split("/").map(encodeURIComponent).join("/"); }
    function aplicar() {
        if (!elegido) return;
        Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/wallpaper-picker.sh", "pon", elegido.ruta]);
        sel.cerrar();
    }
    function siguienteGrupo(paso) {
        const ids = [""].concat(grupos.map(g => g.id));
        grupo = ids[(ids.indexOf(grupo) + paso + ids.length) % ids.length];
    }
    // Al filtrar, se queda en el fondo actual si sigue en la lista
    // (después de que la vista toma la lista nueva: si no, ella vuelve a la primera)
    onListaChanged: Qt.callLater(() => {
        const i = lista.findIndex(f => f.ruta === c.image);
        vista.positionViewAtIndex(i >= 0 ? i : 0, PathView.Center);
        vista.currentIndex = i >= 0 ? i : 0;
    })

    Process {
        running: true
        command: [Tema.cfg + "/hypr/UserScripts/thumbnails.py", Quickshell.env("ALEJO_FONDOS") || Tema.casa + "/Pictures/wallpapers", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { sel.todos = JSON.parse(text); } catch (e) {} sel.cargado = true; } }
    }

    // Fondo oscuro: un clic afuera cierra. Sin desenfoque: así no le cuesta a la gráfica.
    Rectangle {
        id: velo
        anchors.fill: parent
        color: Qt.alpha(sel.c.fondo, 0.95)
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { enabled: !Tema.ahorro; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: sel.cerrar() }
    }

    // Arriba: búsqueda y colores
    Column {
        id: arriba
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.1
        spacing: 14
        opacity: velo.opacity

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 380; height: 42; radius: 21
            color: sel.c.fondo2; border.width: 1; border.color: campo.activeFocus ? Qt.alpha(sel.c.acento, 0.6) : sel.c.fondo3
            Text { x: 16; anchors.verticalCenter: parent.verticalCenter; text: ""; color: sel.c.tenue; font.family: Tema.iconos; font.pixelSize: 14 }
            TextInput {
                id: campo
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 42; rightMargin: 16 }
                focus: true
                color: sel.c.texto; selectionColor: sel.c.acento; selectedTextColor: sel.c.sobre_acento
                font.family: Tema.letra; font.pixelSize: 15
                clip: true
                Text { visible: !campo.text; text: Tema.t("Buscar fondo…", "Search wallpapers…"); color: sel.c.tenue; font: campo.font }
                Keys.onPressed: e => {
                    if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) { vista.decrementCurrentIndex(); e.accepted = true; }
                    else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) { vista.incrementCurrentIndex(); e.accepted = true; }
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { sel.aplicar(); e.accepted = true; }
                    else if (e.key === Qt.Key_Tab) { sel.siguienteGrupo(1); e.accepted = true; }
                    else if (e.key === Qt.Key_Backtab) { sel.siguienteGrupo(-1); e.accepted = true; }
                    else if (e.key === Qt.Key_Escape) { if (campo.text) campo.text = ""; else sel.cerrar(); e.accepted = true; }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 10
            Rectangle {
                width: todosTxt.implicitWidth + 24; height: 28; radius: 14
                color: sel.grupo === "" ? sel.c.texto : "transparent"
                border.width: 1; border.color: sel.grupo === "" ? sel.c.texto : sel.c.fondo3
                Text { id: todosTxt; anchors.centerIn: parent; text: Tema.t("Todos", "All"); font.family: Tema.letra; font.pixelSize: 13
                       color: sel.grupo === "" ? sel.c.fondo : sel.c.texto2 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sel.grupo = "" }
            }
            Repeater {
                model: sel.grupos
                Rectangle {
                    required property var modelData
                    readonly property bool activo: sel.grupo === modelData.id
                    width: 28; height: 28; radius: 14
                    color: "transparent"; border.width: 2; border.color: activo ? sel.c.texto : "transparent"
                    Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: modelData.color }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: sel.grupo = parent.activo ? "" : parent.modelData.id }
                    Text { visible: ma.containsMouse; anchors { top: parent.bottom; topMargin: 6; horizontalCenter: parent.horizontalCenter }
                           text: Tema.t(modelData.es, modelData.en); color: sel.c.texto2; font.family: Tema.letra; font.pixelSize: 11 }
                }
            }
        }
    }

    // Las tarjetas, en un arco suave: la del centro grande y derecha; las de los lados se inclinan y se apagan
    PathView {
        id: vista
        anchors { left: parent.left; right: parent.right }
        y: parent.height * 0.26
        height: parent.height * 0.5
        model: sel.lista
        pathItemCount: Tema.ahorro ? 5 : (Tema.completo ? 9 : 7)
        preferredHighlightBegin: 0.5; preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: Tema.ahorro ? 0 : 260
        snapMode: PathView.SnapToItem
        opacity: velo.opacity
        path: Path {
            startX: -vista.width * 0.04; startY: vista.height * 0.62
            PathAttribute { name: "escala"; value: 0.5 }
            PathAttribute { name: "brillo"; value: 0.4 }
            PathAttribute { name: "giro"; value: -9 }
            PathAttribute { name: "capa"; value: 0 }
            PathQuad { x: vista.width / 2; y: vista.height * 0.42; controlX: vista.width * 0.24; controlY: vista.height * 0.4 }
            PathAttribute { name: "escala"; value: 1 }
            PathAttribute { name: "brillo"; value: 1 }
            PathAttribute { name: "giro"; value: 0 }
            PathAttribute { name: "capa"; value: 100 }
            PathQuad { x: vista.width * 1.04; y: vista.height * 0.62; controlX: vista.width * 0.76; controlY: vista.height * 0.4 }
            PathAttribute { name: "escala"; value: 0.5 }
            PathAttribute { name: "brillo"; value: 0.4 }
            PathAttribute { name: "giro"; value: 9 }
            PathAttribute { name: "capa"; value: 0 }
        }
        delegate: Item {
            id: carta
            required property var modelData
            required property int index
            readonly property bool actual: PathView.isCurrentItem
            width: sel.ancho; height: sel.ancho * 9 / 16
            scale: PathView.escala ?? 1
            opacity: PathView.brillo ?? 1
            rotation: PathView.giro ?? 0
            z: PathView.capa ?? 0
            Rectangle {
                anchors.fill: parent; anchors.margins: -6; radius: 24
                visible: carta.actual; color: "transparent"
                border.width: 2; border.color: sel.c.acento
            }
            Rectangle {
                id: marco
                anchors.fill: parent; radius: 18; color: sel.c.fondo2
                clip: true
                layer.enabled: true    // esquinas redondas de verdad en la imagen
                Image {
                    anchors.fill: parent
                    source: sel.url(carta.modelData.miniatura)
                    sourceSize: Qt.size(384, 216)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; cache: false
                }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: carta.actual ? sel.aplicar() : vista.currentIndex = carta.index
            }
        }
        WheelHandler { onWheel: e => e.angleDelta.y + e.angleDelta.x < 0 ? vista.incrementCurrentIndex() : vista.decrementCurrentIndex() }
    }

    Text {
        visible: sel.cargado && !sel.lista.length
        anchors.centerIn: vista
        text: sel.todos.length ? Tema.t("Ningún fondo con ese color o nombre", "No wallpaper with that color or name")
                               : Tema.t("No hay fondos en tu carpeta de fondos", "There are no wallpapers in your wallpapers folder")
        color: sel.c.texto2; font.family: Tema.letra; font.pixelSize: 16
    }

    // Abajo: nombre y los colores que tendrá el escritorio con ese fondo
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: vista.y + vista.height * 0.42 + sel.ancho * 9 / 32 + 34
        spacing: 12
        opacity: velo.opacity
        visible: !!sel.elegido

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, sel.width * 0.6); elide: Text.ElideMiddle; horizontalAlignment: Text.AlignHCenter
            text: sel.elegidoMundo ? sel.elegidoMundo.nombre : (sel.elegido ? sel.elegido.nombre : "")
            color: sel.c.texto
            font.family: sel.elegidoMundo ? Tema.serif : Tema.letra
            font.italic: !!sel.elegidoMundo
            font.pixelSize: sel.elegidoMundo ? 24 : 17
            font.weight: sel.elegidoMundo ? Font.Normal : Font.DemiBold
        }
        Text {
            visible: !!(sel.elegidoMundo && sel.elegidoMundo.frase)
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, sel.width * 0.6); elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter
            text: sel.elegidoMundo ? sel.elegidoMundo.frase : ""
            color: sel.c.texto2; font.family: Tema.letra; font.pixelSize: 13
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            visible: !!(sel.elegido && sel.elegido.colores)
            Text { anchors.verticalCenter: parent.verticalCenter; text: Tema.t("Así queda tu escritorio", "Your desktop will look like this")
                   color: sel.c.texto2; font.family: Tema.letra; font.pixelSize: 13 }
            Row {
                spacing: 0
                Repeater {
                    model: sel.elegido && sel.elegido.colores ? sel.elegido.colores : []
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: 34; height: 22; color: modelData
                        topLeftRadius: index === 0 ? 11 : 0; bottomLeftRadius: index === 0 ? 11 : 0
                        topRightRadius: index === 4 ? 11 : 0; bottomRightRadius: index === 4 ? 11 : 0
                        Behavior on color { enabled: !Tema.ahorro; ColorAnimation { duration: 200 } }
                    }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Tema.t("← →  moverse    Enter  aplicar    Tab  color    Esc  cerrar", "← →  move    Enter  apply    Tab  color    Esc  close")
                  + "    ·    " + sel.lista.length + Tema.t(" fondos", " wallpapers")
            color: sel.c.tenue; font.family: Tema.letra; font.pixelSize: 12
        }
    }
}
