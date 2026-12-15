import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../common"
import "../../services"
import "."
import "calma.js" as Calma

// La rejilla de calma: los escritorios en uso, grandes, cada uno con la forma y el fondo
// de su pantalla, y el "+". Qué cuadros salen y cuánto miden lo decide calma.js.
Item {
    id: root
    required property var panelWindow

    readonly property real k: Math.min(panelWindow.width, panelWindow.height) / 768
    readonly property string cache: Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")
    readonly property var cuadros: Calma.cuadros(HyprlandData.workspaces, HyprlandData.monitors)
    readonly property var aspectos: cuadros.map(c => (c.nuevo || !monitorDe(c.monitor)) ? (c.nuevo ? 0.5 : 16 / 9) : Calma.aspecto(monitorDe(c.monitor)))
    readonly property var medidas: Calma.medidas(aspectos, panelWindow.width, panelWindow.height)
    readonly property int activoAqui: HyprlandData.monitors.find(m => m.name === panelWindow.screen?.name)?.activeWorkspace?.id ?? -1
    readonly property int indiceActivo: Math.max(0, cuadros.findIndex(c => c.id === activoAqui && !c.nuevo))

    property int elegido: indiceActivo
    property int origen: -1    // escritorio de la ventana que se arrastra
    property int destino: -1   // escritorio bajo ella

    implicitWidth: columna.implicitWidth
    implicitHeight: columna.implicitHeight

    function monitorDe(nombre) { return HyprlandData.monitors.find(m => m.name === nombre) ?? null; }

    // Las órdenes van en la forma Lua de Hyprland 0.57 y por hyprctl aparte, para que lleguen aunque el overview ya se esté cerrando
    function orden(lua) { Quickshell.execDetached(["hyprctl", "dispatch", lua]); }
    function ir(indice) {
        const c = cuadros[indice];
        if (!c) return;
        orden("hl.dsp.focus({ workspace = " + c.id + " })");
        GlobalStates.overviewOpen = false;
    }
    function mover(direccion, id) { orden("hl.dsp.window.move({ workspace = " + id + ", follow = false, window = \"address:" + direccion + "\" })"); }
    // Enfocar una ventana espera a que el overview suelte el teclado: si no, al cerrarse Hyprland
    // le devuelve el foco a la ventana de antes
    function enfocar(direccion) {
        Quickshell.execDetached(["sh", "-c", "sleep 0.25; exec hyprctl dispatch \"$1\"", "sh",
            "hl.dsp.focus({ window = \"address:" + direccion + "\" })"]);
        GlobalStates.overviewOpen = false;
    }
    function cerrar(direccion) { orden("hl.dsp.window.close({ window = \"address:" + direccion + "\" })"); }

    Column {
        id: columna
        spacing: 18 * root.k
        // Los modelos son cantidades, no listas: Hyprland manda un evento a cada rato (un título que
        // cambia, una notificación) y una lista nueva rehacía todos los cuadros y sus copias en vivo
        Repeater {
            model: root.medidas.filas.length
            Row {
                id: fila
                required property int index
                readonly property var lista: root.medidas.filas[index] ?? []
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 22
                z: fila.lista.some(i => root.cuadros[i]?.id === root.origen) ? 10 : 0
                Repeater {
                    model: fila.lista.length
                    Cuadro {
                        required property int index
                        indice: fila.lista[index] ?? 0
                    }
                }
            }
        }
    }

    component Cuadro: Column {
        id: cuadro
        property int indice: 0
        readonly property var datos: root.cuadros[indice] ?? ({ id: -1, monitor: "", ventanas: 0, nuevo: false })
        readonly property var mon: root.monitorDe(datos.monitor)
        readonly property real alto: root.medidas.alto
        readonly property real ancho: Math.round((root.aspectos[indice] ?? 1) * alto)
        readonly property real altoLogico: mon ? ((mon.transform % 2 === 1 ? mon.width : mon.height) / (mon.scale || 1)) : alto
        readonly property real escala: alto / altoLogico
        readonly property bool encima: root.destino === datos.id && root.origen !== datos.id

        spacing: 8 * root.k
        z: root.origen === datos.id ? 10 : 0

        // El fondo de su pantalla, como lo tiene el bloqueo; si falta, el cuadro queda liso
        FileView {
            id: fuente
            path: datos.nuevo ? "" : root.cache + "/alejodots/lock-" + cuadro.datos.monitor + ".src"
            blockLoading: true
            printErrors: false
        }
        readonly property string ruta: datos.nuevo ? "" : ((fuente.text() || "").trim() || Appearance.pal.image || "")

        Item {
            id: marco
            width: cuadro.ancho
            height: cuadro.alto

            Rectangle {
                id: mascara
                anchors.fill: parent
                radius: 10
                visible: false
                layer.enabled: true
            }
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: Qt.alpha(Appearance.m3colors.m3onBackground, cuadro.datos.nuevo ? 0.06 : 0.04)
            }
            Image {
                id: foto
                anchors.fill: parent
                visible: false
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(cuadro.ancho, cuadro.alto)
                source: cuadro.ruta ? "file://" + cuadro.ruta : ""
            }
            MultiEffect {
                anchors.fill: parent
                source: foto
                visible: foto.status === Image.Ready
                maskEnabled: true
                maskSource: mascara
            }

            // Clic en el escritorio (o en el "+"): ir ahí
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                onClicked: root.ir(cuadro.indice)
            }

            Text {
                z: 40
                x: 10 * root.k
                y: 6 * root.k
                visible: !cuadro.datos.nuevo
                text: cuadro.datos.id
                font.family: "Instrument Serif"
                font.pixelSize: 24 * root.k
                color: Appearance.m3colors.m3onBackground
                style: Text.Raised
                styleColor: Qt.alpha(Appearance.m3colors.m3background, 0.5)
            }
            Text {
                anchors.centerIn: parent
                visible: cuadro.datos.nuevo
                text: "+"
                font.family: "Instrument Serif"
                font.pixelSize: 40 * root.k
                color: Appearance.m3colors.m3outline
            }

            // Sobre las ventanas de Wayland, que no cambian con cada evento; sin su pantalla todavía, ninguna (si no, saldrían a tamaño real)
            Repeater {
                model: ScriptModel {
                    values: (cuadro.datos.nuevo || !cuadro.mon) ? [] : ToplevelManager.toplevels.values
                        .filter(t => HyprlandData.windowByAddress["0x" + t.HyprlandToplevel?.address]?.workspace?.id === cuadro.datos.id)
                        .sort((a, b) => {
                            const wa = HyprlandData.windowByAddress["0x" + a.HyprlandToplevel?.address];
                            const wb = HyprlandData.windowByAddress["0x" + b.HyprlandToplevel?.address];
                            return ((wa?.floating ? 1 : 0) - (wb?.floating ? 1 : 0)) || ((wb?.focusHistoryID ?? 0) - (wa?.focusHistoryID ?? 0));
                        })
                }
                OverviewWindow {
                    id: ventana
                    required property var modelData
                    required property int index
                    windowData: HyprlandData.windowByAddress["0x" + modelData.HyprlandToplevel?.address] ?? null
                    toplevel: modelData
                    monitorData: cuadro.mon
                    escala: cuadro.escala
                    z: arrastre.drag.active ? 100 : index
                    Drag.active: arrastre.drag.active
                    Drag.hotSpot.x: width / 2
                    Drag.hotSpot.y: height / 2

                    MouseArea {
                        id: arrastre
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        drag.target: ventana
                        onEntered: ventana.hovered = true
                        onExited: ventana.hovered = false
                        onPressed: mouse => {
                            ventana.pressed = true;
                            ventana.Drag.hotSpot.x = mouse.x;
                            ventana.Drag.hotSpot.y = mouse.y;
                            if (mouse.button === Qt.LeftButton) root.origen = cuadro.datos.id;
                        }
                        onReleased: {
                            ventana.pressed = false;
                            const destino = root.destino;
                            const origen = root.origen;
                            root.origen = -1;
                            root.destino = -1;
                            if (!drag.active) return;
                            if (destino !== -1 && destino !== origen) root.mover(ventana.windowData.address, destino);
                            ventana.volver();
                        }
                        onClicked: event => {
                            if (event.button === Qt.MiddleButton) root.cerrar(ventana.windowData.address);
                            else root.enfocar(ventana.windowData.address);
                        }
                    }
                }
            }

            DropArea {
                anchors.fill: parent
                onEntered: root.destino = cuadro.datos.id
                onExited: if (root.destino === cuadro.datos.id) root.destino = -1
            }

            // El elegido (con las flechas, o el activo al abrir) y el que recibe la ventana
            Rectangle {
                anchors.fill: parent
                radius: 10
                color: "transparent"
                border.width: 2
                border.color: cuadro.encima ? Appearance.m3colors.m3outline : Appearance.m3colors.m3primary
                visible: cuadro.encima || root.elegido === cuadro.indice
                z: 50
            }
        }

        Text {
            width: cuadro.ancho
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: Calma.etiqueta(cuadro.datos.monitor, cuadro.datos.ventanas, Appearance.es, cuadro.datos.nuevo)
            font.family: "Inter"
            font.pixelSize: 12 * root.k
            color: Appearance.m3colors.m3onSurfaceVariant
        }
    }
}
