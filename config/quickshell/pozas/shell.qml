// La vista de escritorios de Remanso: cada escritorio es una poza, y la tuya está al centro.
// La abre scripts/OverviewToggle.sh (SUPER+A) en la pantalla donde estás (POZAS_MON); al cerrarse, el proceso termina.
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "pozas.js" as Pozas

ShellRoot {
    id: raiz
    readonly property var pantalla: Quickshell.screens.find(s => s.name === Quickshell.env("POZAS_MON")) ?? Quickshell.screens[0]

    component Velo: PanelWindow {
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Tema.velo
        WlrLayershell.namespace: "remanso-pozas"
        WlrLayershell.layer: WlrLayer.Overlay
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Qt.quit() }
    }

    // Las demás pantallas llevan solo el velo
    Variants {
        model: Quickshell.screens.filter(s => s !== raiz.pantalla)
        Velo { required property var modelData; screen: modelData }
    }

    Velo {
        id: vista
        screen: raiz.pantalla
        // Opaca: la copia de una ventana translúcida dejaría ver el escritorio de atrás
        color: Tema.c.fondo
        surfaceFormat.opaque: true
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // Las letras crecen con el lado corto: en una pantalla de pie no se agrandan de más
        readonly property real k: Math.min(width, height) / 768
        readonly property var pozas: Hypr.listo ? Pozas.pozas(Hypr.espacios, Hypr.monitores, Hypr.alAbrir) : []
        readonly property int activo: Hypr.pantalla(raiz.pantalla?.name)?.activeWorkspace?.id ?? -1
        readonly property int centro: Math.max(0, pozas.findIndex(p => p.id === activo && !p.nueva))
        readonly property var lugares: Pozas.colocar(pozas.map(p => {
            const m = p.nueva ? null : Hypr.pantalla(p.monitor);
            if (!m) return 1.5;
            const l = Pozas.lienzo(m);
            return l.w / l.h;
        }), centro, width, height)
        property int marcada: activo   // el escritorio elegido con las flechas
        readonly property int elegida: { const i = pozas.findIndex(p => p.id === marcada); return i < 0 ? centro : i; }
        property int origen: -1    // escritorio de la ventana que llevas
        property int destino: -1   // escritorio bajo ella
        property point desde
        property point hasta
        property real nace: Tema.ahorro ? 1 : 0

        function ir(i) { if (pozas[i]) { Hypr.ir(pozas[i].id); Qt.quit(); } }
        function hacia(dx, dy) { if (pozas.length) marcada = pozas[Pozas.vecina(lugares, elegida, dx, dy)].id; }

        NumberAnimation on nace { running: Hypr.listo && !Tema.ahorro; to: 1; duration: 320; easing.type: Easing.OutCubic }

        Item {
            id: mar
            anchors.fill: parent
            focus: true
            Keys.onPressed: e => {
                const n = vista.pozas.length, num = e.key - Qt.Key_0;
                if (e.key === Qt.Key_Escape) Qt.quit();
                else if (e.key === Qt.Key_Left) vista.hacia(-1, 0);
                else if (e.key === Qt.Key_Right) vista.hacia(1, 0);
                else if (e.key === Qt.Key_Up) vista.hacia(0, -1);
                else if (e.key === Qt.Key_Down) vista.hacia(0, 1);
                else if (e.key === Qt.Key_Tab) vista.marcada = vista.pozas[(vista.elegida + 1) % n]?.id ?? -1;
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) vista.ir(vista.elegida);
                else if (e.text === "?") Tema.ayuda = !Tema.ayuda;
                else if (num >= 1 && num <= 9) { Hypr.ir(num); Qt.quit(); }
                else return;
                e.accepted = true;
            }

            WheelHandler {
                property real giro: 0   // un panel táctil manda pasos pequeños: se juntan
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: e => {
                    giro += e.angleDelta.y || e.angleDelta.x;
                    if (Math.abs(giro) < 120 || vista.origen !== -1) return;
                    vista.marcada = vista.pozas[Pozas.rueda(vista.elegida, vista.pozas.length, giro)]?.id ?? -1;
                    giro = 0;
                }
            }

            // Un resplandor del color del fondo, bajo las pozas
            Shape {
                anchors.fill: parent
                opacity: vista.nace
                ShapePath {
                    strokeColor: "transparent"
                    fillGradient: RadialGradient {
                        centerX: vista.width * 0.5; centerY: vista.height * 0.85; focalX: centerX; focalY: centerY
                        centerRadius: Math.max(vista.width, vista.height) * 0.6
                        GradientStop { position: 0; color: Qt.alpha(Tema.c.acento, 0.10) }
                        GradientStop { position: 1; color: Qt.alpha(Tema.c.acento, 0) }
                    }
                    PathRectangle { width: vista.width; height: vista.height }
                }
            }

            // Los hilos de agua que unen tu poza con las demás
            Repeater {
                model: vista.pozas.length
                Shape {
                    id: hilo
                    required property int index
                    readonly property var a: vista.lugares[vista.centro] ?? ({ x: 0, y: 0, w: 0, h: 0 })
                    readonly property var b: vista.lugares[index] ?? a
                    visible: index !== vista.centro
                    opacity: vista.nace * (vista.elegida === index ? 1 : 0.6)
                    preferredRendererType: Shape.CurveRenderer
                    component Hebra: ShapePath {
                        fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        startX: hilo.a.x; startY: hilo.a.y
                        PathQuad { x: hilo.b.x; y: hilo.b.y; controlX: (hilo.a.x + hilo.b.x) / 2; controlY: hilo.a.y + (hilo.b.y - hilo.a.y) * 0.9 }
                    }
                    Hebra { strokeWidth: 26 * vista.k; strokeColor: Qt.alpha(Tema.c.acento, 0.025) }
                    Hebra { strokeWidth: 19 * vista.k; strokeColor: Qt.alpha(Tema.c.acento, 0.03) }
                    Hebra { strokeWidth: 12 * vista.k; strokeColor: Qt.alpha(Tema.c.acento, 0.04) }
                    Hebra { strokeWidth: 6 * vista.k; strokeColor: Qt.alpha(Tema.c.acento, 0.05) }
                }
            }

            // Cantidad y no lista: así un aviso de Hyprland no rehace las pozas
            Repeater {
                model: vista.pozas.length
                Poza {
                    id: una
                    required property int index
                    readonly property var lugar: vista.lugares[index] ?? ({ x: 0, y: 0, w: 1, h: 1 })
                    readonly property var medio: vista.lugares[vista.centro] ?? lugar
                    readonly property real talla: datos.nueva ? 0.72 : 1
                    datos: vista.pozas[index] ?? ({ id: 0, monitor: "", nueva: true })
                    aqui: index === vista.centro
                    elegida: index === vista.elegida
                    cae: vista.destino === datos.id && vista.origen !== -1 && vista.origen !== datos.id
                    otraPantalla: Hypr.monitores.length > 1 && datos.monitor !== raiz.pantalla?.name
                    k: vista.k
                    enMano: vista.width * 0.11
                    letrero: vista.width * 0.14
                    width: Math.round(lugar.w * talla); height: Math.round(lugar.h * talla)
                    // Al abrir, salen de la tuya y se acomodan
                    x: medio.x + (lugar.x - medio.x) * (0.8 + 0.2 * vista.nace) - width / 2
                    y: medio.y + (lugar.y - medio.y) * (0.8 + 0.2 * vista.nace) - height / 2
                    scale: 0.92 + 0.08 * vista.nace
                    opacity: vista.nace
                    z: vista.origen === datos.id ? 10 : 0
                    onIr: vista.ir(index)
                    onEntra: vista.destino = datos.id
                    onSale: if (vista.destino === datos.id) vista.destino = -1
                    onTomada: vista.origen = datos.id
                    onMovida: (a, b) => { vista.desde = a; vista.hasta = b; }
                    onSoltada: direccion => {
                        // Fuera de una poza, o en la misma, no se mueve nada
                        if (vista.destino !== -1 && vista.destino !== vista.origen) Hypr.mover(direccion, vista.destino);
                        vista.origen = vista.destino = -1;
                    }
                    onAbierta: direccion => { Hypr.enfocar(direccion); Qt.quit(); }
                }
            }

            // El rastro de la ventana que llevas
            Shape {
                visible: vista.origen !== -1
                z: 20
                ShapePath {
                    strokeColor: Qt.alpha(Tema.c.texto, 0.6); strokeWidth: 1.6 * vista.k; fillColor: "transparent"
                    strokeStyle: ShapePath.DashLine; dashPattern: [0.1, 4]; capStyle: ShapePath.RoundCap
                    startX: vista.desde.x; startY: vista.desde.y
                    PathQuad { x: vista.hasta.x; y: vista.hasta.y; controlX: (vista.desde.x + vista.hasta.x) / 2
                               controlY: Math.max(vista.desde.y, vista.hasta.y) + 50 * vista.k }
                }
            }

            Text {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 30 * vista.k }
                opacity: Tema.ayuda ? vista.nace : 0
                Behavior on opacity { enabled: !Tema.ahorro && vista.nace === 1; NumberAnimation { duration: 180 } }
                width: Math.min(implicitWidth, parent.width * 0.92)
                elide: Text.ElideRight
                text: Tema.t("Flechas o rueda: elegir · Enter: entrar · 1-9: ir directo · Arrastrar: llevar una ventana a otra poza · Esc: volver · ?: esta ayuda",
                             "Arrows or wheel: choose · Enter: go in · 1-9: jump · Drag: take a window to another pool · Esc: back · ?: this help")
                font.family: "Inter"; font.pixelSize: 11.5 * vista.k
                color: Tema.c.texto2
            }
        }
    }
}
