// Panel del reloj y tarjeta de música. Lo abre y cierra UserScripts/panel.sh.
// Al cerrarse termina el proceso: cerrado no gasta nada.
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris

ShellRoot {
    id: raiz
    readonly property bool soloMusica: Quickshell.env("PANEL_MODO") === "musica"
    readonly property string casa: Quickshell.env("HOME")
    property var c: ({ fondo: "#110f17", fondo2: "#1f1c28", fondo3: "#322f3e", texto: "#e8e6ef", texto2: "#aba8b8",
                       tenue: "#64616f", acento: "#c8b8fe", sobre_acento: "#12101a", alerta: "#f38ba8", aviso: "#f9c77e" })
    property date ahora: new Date()
    property real cpu: 0
    property real ram: 0
    property string ramTxt: ""
    property real temp: 0
    property real bateria: 0
    property var cpuPrev: null
    property var clima: null
    property bool es: true
    // Ambiente y ajustes rápidos: los lee y cambia el comando alejo
    property var estado: ({ ambiente: "normal", luz: false, dnd: false, calor: true, efectos: "equilibrado" })
    readonly property string alejo: casa + "/.local/bin/alejo"
    Process {
        id: leerEstado
        running: !raiz.soloMusica
        command: [raiz.alejo, "ambiente", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { raiz.estado = JSON.parse(text); } catch (e) {} } }
    }
    Process { id: orden; onExited: leerEstado.running = true }
    function hacer(cmd) { if (!orden.running) { orden.command = cmd; orden.running = true; } }
    function t(a, b) { return es ? a : b; }

    // Notas del calendario: las guarda `alejo nota` (pruebas y escritura segura); aquí solo se leen
    property var notas: ({})
    function leerNotas(txt) {
        try { const d = JSON.parse(txt); raiz.notas = (d && typeof d === "object" && !Array.isArray(d)) ? d : {}; }
        catch (e) { raiz.notas = {}; }
    }
    FileView {
        path: raiz.casa + "/.config/alejodots/notes.json"; blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: raiz.leerNotas(text())
        Component.onCompleted: raiz.leerNotas(text())
    }
    Process {
        id: guardaNota
        property string dia
        property string texto
        command: [raiz.casa + "/.local/bin/alejo", "nota", dia, texto]
    }
    function guardarNota(dia, texto) {
        const n = Object.assign({}, raiz.notas);          // se ve al instante; el archivo llega enseguida
        if (texto.trim()) n[dia] = texto.trim(); else delete n[dia];
        raiz.notas = n;
        guardaNota.dia = dia; guardaNota.texto = texto; guardaNota.running = true;
    }
    FileView {
        path: raiz.casa + "/.config/alejodots/language"; blockLoading: true; printErrors: false
        Component.onCompleted: { const l = text().trim() || Quickshell.env("LC_ALL") || Quickshell.env("LANG") || "en"; raiz.es = l.startsWith("es"); }
    }
    readonly property var meses: !es ? ["January","February","March","April","May","June","July","August","September","October","November","December"] : ["enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"]
    readonly property var dias: !es ? ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"] : ["domingo","lunes","martes","miércoles","jueves","viernes","sábado"]
    readonly property var player: {
        const l = Mpris.players.values;
        return l.find(p => p.isPlaying) ?? l.find(p => p.trackTitle) ?? null;
    }

    FileView {
        path: raiz.casa + "/.config/alejodots/colors.json"; blockLoading: true; printErrors: false
        Component.onCompleted: { try { raiz.c = JSON.parse(text()); } catch (e) {} }
    }
    // Un solo proceso liviano cada 3 s, únicamente con el panel abierto
    Process {
        id: datos
        command: ["sh", "-c", "head -n1 /proc/stat; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; cat \"$PANEL_TEMP\" 2>/dev/null || echo 0; cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1 | grep . || echo -1"]
        stdout: StdioCollector { onStreamFinished: raiz.leer(text) }
    }
    function cerrar(por) { if (Quickshell.env("PANEL_PRUEBA")) console.log("CERRADO POR", por); Qt.quit(); }
    function leer(t) {
        const l = t.trim().split("\n");
        if (l.length < 5) return;
        const v = l[0].trim().split(/\s+/).slice(1, 9).map(Number);
        const total = v.reduce((a, b) => a + b, 0), libre = v[3] + v[4];
        if (cpuPrev && total > cpuPrev[0]) cpu = 1 - (libre - cpuPrev[1]) / (total - cpuPrev[0]);
        cpuPrev = [total, libre];
        const mt = Number(l[1].match(/\d+/)[0]), ma = Number(l[2].match(/\d+/)[0]);
        ram = 1 - ma / mt;
        ramTxt = ((mt - ma) / 1048576).toFixed(1) + " GB";
        temp = Number(l[3]) / 1000;
        bateria = Number(l[4]) / 100;
    }
    Timer { interval: 3000; running: !raiz.soloMusica; repeat: true; triggeredOnStart: true
            onTriggered: { raiz.ahora = new Date(); datos.running = true; } }
    Timer { interval: 600; running: !raiz.soloMusica; onTriggered: datos.running = true }   // primera lectura de CPU pronto
    // El ambiente, el calor o un atajo pueden cambiar con el panel abierto: se relee cada 5 s, solo mientras está abierto
    Timer { interval: 5000; running: !raiz.soloMusica; repeat: true
            onTriggered: if (!orden.running && !leerEstado.running) leerEstado.running = true }
    Process {
        running: !raiz.soloMusica
        command: [raiz.casa + "/.config/hypr/UserScripts/weather-panel.py"]
        stdout: StdioCollector { onStreamFinished: { try { raiz.clima = JSON.parse(text); } catch (e) {} } }
    }

    component Txt: Text { color: raiz.c.texto; font.family: "Cantarell"; font.pixelSize: 13; elide: Text.ElideRight; textFormat: Text.PlainText }
    component Ico: Text { color: raiz.c.texto; font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 15
                          horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
    component Caja: Rectangle { color: raiz.c.fondo2; radius: 16 }
    component Boton: Rectangle {
        id: b
        property alias icono: ic.text
        property bool principal: false
        property bool activo: true
        signal pulsado()
        implicitWidth: principal ? 52 : 34; implicitHeight: 34; radius: 12; opacity: activo ? 1 : .35
        color: principal ? raiz.c.acento : (ma.containsMouse ? raiz.c.fondo3 : "transparent")
        Ico { id: ic; anchors.centerIn: parent; color: b.principal ? raiz.c.sobre_acento : raiz.c.texto }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; enabled: b.activo; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }
    component Chip: Rectangle {
        id: ch
        property string icono: ""
        property string texto: ""
        property bool encendido: false
        signal pulsado()
        Layout.fillWidth: true; implicitHeight: 34; radius: 12
        color: encendido ? raiz.c.acento : (mc.containsMouse ? raiz.c.fondo3 : "transparent")
        border.width: encendido ? 0 : 1; border.color: raiz.c.fondo3
        RowLayout {
            anchors.centerIn: parent; spacing: 7
            Ico { text: ch.icono; font.pixelSize: 13; color: ch.encendido ? raiz.c.sobre_acento : raiz.c.texto2 }
            Txt { text: ch.texto; font.bold: ch.encendido; color: ch.encendido ? raiz.c.sobre_acento : raiz.c.texto }
        }
        MouseArea { id: mc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ch.pulsado() }
    }
    // Una ventanita de la muestra (m: la Muestra; fondoDe: el lienzo, para alinear el vidrio)
    component Ventana: Item {
        id: v
        property var m: null
        property Item fondoDe: null
        property bool delante: false
        // sombra: una capa en Equilibrado, tres cada vez más suaves en Completo
        Repeater {
            model: !v.m.sombra ? 0 : v.m.vidrio ? 3 : 1
            Rectangle { required property int index
                x: 0; y: (index + 1) * (v.m.vidrio ? 2 : 1.5); width: v.width; height: v.height
                radius: v.m.curva + index; color: "#000000"; opacity: v.m.vidrio ? [0.28, 0.16, 0.08][index] : 0.35 }
        }
        ClippingRectangle {
            anchors.fill: parent; radius: v.m.curva
            color: v.m.vidrio ? "transparent" : raiz.c.fondo2
            border.width: 1; border.color: v.m.vidrio ? Qt.rgba(1, 1, 1, 0.22) : raiz.c.fondo3
            Image {   // vidrio: el mismo fondo, diminuto y ampliado, en su lugar
                visible: v.m.vidrio
                x: -v.x; y: -v.y; width: v.fondoDe.width; height: v.fondoDe.height
                source: v.m.vidrio ? v.m.fondo : ""; fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(16, 9); smooth: true; asynchronous: true; cache: true
            }
            Rectangle { anchors.fill: parent; visible: v.m.vidrio; color: raiz.c.fondo2; opacity: 0.45 }
            Rectangle { x: 4; y: 4; width: parent.width * 0.4; height: 2; radius: 1
                        color: v.delante ? raiz.c.acento : raiz.c.tenue }
        }
    }
    // Muestra de un nivel de efectos dibujada con el fondo actual: dos ventanitas que hacen lo que hace
    // ese nivel. Ahorro: planas y sin sombra. Equilibrado: redondeadas y con sombra suave. Completo:
    // de vidrio (el fondo desenfocado detrás), sombra grande y un rebote al pasar el mouse.
    // El desenfoque es el fondo cargado diminuto y ampliado: no usa efectos de GPU.
    component Muestra: Rectangle {
        id: mu
        property string nivel: "equilibrado"
        property string texto: ""
        property bool encendido: false
        signal pulsado()
        readonly property bool vidrio: nivel === "completo"
        readonly property bool sombra: nivel !== "ahorro"
        readonly property int curva: nivel === "ahorro" ? 2 : nivel === "equilibrado" ? 6 : 8
        readonly property string fondo: raiz.c.image ? "file://" + raiz.c.image : ""
        Layout.fillWidth: true; implicitHeight: 84; radius: 12
        color: mm.containsMouse && !encendido ? raiz.c.fondo3 : "transparent"
        border.width: encendido ? 2 : 1; border.color: encendido ? raiz.c.acento : raiz.c.fondo3
        ClippingRectangle {
            id: lienzo
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 5 }
            height: 52; radius: 8; color: raiz.c.fondo3
            Image { anchors.fill: parent; source: mu.fondo; fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(240, 135); asynchronous: true; cache: true }
            Ventana { m: mu; fondoDe: lienzo; x: lienzo.width * 0.10; y: 8; width: lienzo.width * 0.46; height: 30 }
            Ventana {
                id: delantera; m: mu; fondoDe: lienzo; delante: true
                x: lienzo.width * 0.42; y: 16; width: lienzo.width * 0.48; height: 30
                transformOrigin: Item.Bottom
                SequentialAnimation on scale {
                    running: mm.containsMouse && mu.nivel !== "ahorro"
                    loops: 1; alwaysRunToEnd: true
                    NumberAnimation { to: mu.vidrio ? 1.1 : 1.04; duration: mu.vidrio ? 160 : 200; easing.type: Easing.OutQuad }
                    NumberAnimation { to: 1; duration: mu.vidrio ? 420 : 200; easing.type: mu.vidrio ? Easing.OutBack : Easing.InOutQuad; easing.overshoot: 3 }
                }
            }
        }
        Txt {
            anchors { bottom: parent.bottom; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
            text: mu.texto; font.pixelSize: 12; font.bold: mu.encendido
            color: mu.encendido ? raiz.c.acento : raiz.c.texto
        }
        MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: mu.pulsado() }
    }
    component Ajustes: Caja {
        implicitHeight: rejilla.implicitHeight + 24
        GridLayout {
            id: rejilla
            anchors.fill: parent; anchors.margins: 12; columns: 5; rowSpacing: 8; columnSpacing: 8
            Txt { text: raiz.t("Ambiente", "Mode"); color: raiz.c.texto2; Layout.preferredWidth: 78 }
            Repeater {
                model: [["normal", "\uf015", raiz.t("Normal", "Normal")], ["estudio", "\uf02d", raiz.t("Estudio", "Study")],
                        ["noche", "\uf186", raiz.t("Noche", "Night")], ["ligero", "\uf06c", raiz.t("Ligero", "Light")]]
                Chip { required property var modelData; icono: modelData[1]; texto: modelData[2]
                       encendido: raiz.estado.ambiente === modelData[0]; onPulsado: raiz.hacer([raiz.alejo, "ambiente", modelData[0]]) }
            }
            Txt { text: raiz.t("Rápido", "Quick"); color: raiz.c.texto2; Layout.preferredWidth: 78 }
            Chip { icono: "\uf0eb"; texto: raiz.t("Luz cálida", "Warm light"); encendido: raiz.estado.luz
                   onPulsado: raiz.hacer([raiz.casa + "/.config/hypr/scripts/Hyprsunset.sh", "toggle"]) }
            Chip { icono: "\uf1f6"; texto: raiz.t("No molestar", "Do not disturb"); encendido: raiz.estado.dnd
                   onPulsado: raiz.hacer(["swaync-client", "--toggle-dnd"]) }
            Chip { icono: "\uf2c9"; texto: raiz.t("Cuidar calor", "Heat care"); encendido: raiz.estado.calor
                   onPulsado: raiz.hacer([raiz.alejo, "calor", raiz.estado.calor ? "apagar" : "encender"]) }
            Item { Layout.fillWidth: true }
            Txt { text: raiz.t("Efectos", "Effects"); color: raiz.c.texto2; Layout.preferredWidth: 78 }
            Repeater {
                model: [["ahorro", raiz.t("Ahorro", "Saver")], ["equilibrado", raiz.t("Equilibrado", "Balanced")],
                        ["completo", raiz.t("Completo", "Full")]]
                Muestra { required property var modelData; nivel: modelData[0]; texto: modelData[1]
                          encendido: raiz.estado.efectos === modelData[0]; onPulsado: raiz.hacer([raiz.alejo, "efectos", modelData[0]]) }
            }
            Item { Layout.fillWidth: true }
        }
    }
    component Anillo: ColumnLayout {
        id: an
        property real valor: 0
        property string icono: ""
        property string nombre: ""
        property string detalle: ""
        property color tinte: raiz.c.acento
        spacing: 3
        Item {
            implicitWidth: 54; implicitHeight: 54; Layout.alignment: Qt.AlignHCenter
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: raiz.c.fondo3; strokeWidth: 5; fillColor: "transparent"
                    PathAngleArc { centerX: 27; centerY: 27; radiusX: 23; radiusY: 23; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: an.tinte; strokeWidth: 5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 27; centerY: 27; radiusX: 23; radiusY: 23; startAngle: -90
                                   sweepAngle: 360 * Math.max(0.005, Math.min(1, an.valor)) } }
            }
            Ico { anchors.centerIn: parent; text: an.icono; color: raiz.c.texto2 }
        }
        Txt { text: an.detalle; font.bold: true; Layout.alignment: Qt.AlignHCenter }
        Txt { text: an.nombre; color: raiz.c.texto2; font.pixelSize: 11; Layout.alignment: Qt.AlignHCenter }
    }
    component Musica: Caja {
        id: mu
        readonly property var p: raiz.player
        readonly property bool conTiempo: p && p.positionSupported && p.length > 0
        implicitHeight: 148
        Timer { interval: 1000; repeat: true; running: mu.p?.isPlaying ?? false; onTriggered: mu.p?.positionChanged() }
        Txt { anchors.centerIn: parent; visible: !mu.p; text: raiz.t("No hay nada sonando", "Nothing playing"); color: raiz.c.texto2 }
        RowLayout {
            anchors.fill: parent; anchors.margins: 14; spacing: 16; visible: !!mu.p
            ClippingRectangle {
                implicitWidth: 120; implicitHeight: 120; radius: 14; color: raiz.c.fondo3
                Ico { anchors.centerIn: parent; text: ""; font.pixelSize: 34; color: raiz.c.tenue }
                Image { anchors.fill: parent; source: mu.p?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(240, 240); asynchronous: true; cache: false }
            }
            ColumnLayout {
                Layout.fillWidth: true; spacing: 4
                Txt { Layout.fillWidth: true; text: mu.p?.trackTitle || raiz.t("Sin título", "Untitled"); font.pixelSize: 16; font.bold: true; maximumLineCount: 2; wrapMode: Text.Wrap }
                Txt { Layout.fillWidth: true; text: mu.p?.trackArtist || mu.p?.identity || ""; color: raiz.c.texto2 }
                Item { Layout.fillHeight: true }
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 5; radius: 3; color: raiz.c.fondo3; visible: mu.conTiempo
                    Rectangle { height: 5; radius: 3; color: raiz.c.acento
                        width: mu.conTiempo ? parent.width * Math.max(0, Math.min(1, mu.p.position / mu.p.length)) : 0 }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter; spacing: 8
                    Boton { icono: ""; activo: mu.p?.canGoPrevious ?? false; onPulsado: mu.p.previous() }
                    Boton { icono: mu.p?.isPlaying ? "" : ""; principal: true; activo: mu.p?.canTogglePlaying ?? false; onPulsado: mu.p.togglePlaying() }
                    Boton { icono: ""; activo: mu.p?.canGoNext ?? false; onPulsado: mu.p.next() }
                }
            }
        }
    }
    component Calendario: Caja {
        id: ca
        property int salto: 0
        readonly property date mes: new Date(raiz.ahora.getFullYear(), raiz.ahora.getMonth() + salto, 1)
        readonly property int hueco: (mes.getDay() + 6) % 7
        property string elegido: Qt.formatDate(raiz.ahora, "yyyy-MM-dd")
        readonly property date diaElegido: new Date(+elegido.slice(0, 4), +elegido.slice(5, 7) - 1, +elegido.slice(8, 10))
        function refrescar() { if (!campo.activeFocus) campo.text = raiz.notas[elegido] ?? ""; }
        onElegidoChanged: { campo.focus = false; refrescar(); }
        Connections { target: raiz; function onNotasChanged() { ca.refrescar(); } }
        implicitHeight: hoja.implicitHeight + 24
        ColumnLayout {
            id: hoja
            anchors.fill: parent; anchors.margins: 12; spacing: 4
            RowLayout {
                Boton { icono: ""; implicitHeight: 26; onPulsado: ca.salto-- }
                Txt { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.bold: true
                      text: raiz.meses[ca.mes.getMonth()] + " " + ca.mes.getFullYear() }
                Boton { icono: ""; implicitHeight: 26; onPulsado: ca.salto++ }
            }
            GridLayout {
                columns: 7; rowSpacing: 0; columnSpacing: 0; Layout.fillWidth: true; Layout.fillHeight: true
                Repeater { model: ["L","M","M","J","V","S","D"]
                    Txt { required property string modelData; text: modelData; color: raiz.c.tenue; font.pixelSize: 11; font.bold: true
                          Layout.fillWidth: true; Layout.preferredWidth: 1; horizontalAlignment: Text.AlignHCenter } }
                Repeater { model: 42
                    Item {
                        required property int index
                        readonly property date d: new Date(ca.mes.getFullYear(), ca.mes.getMonth(), index - ca.hueco + 1)
                        readonly property bool hoy: d.toDateString() === raiz.ahora.toDateString()
                        readonly property string iso: Qt.formatDate(d, "yyyy-MM-dd")
                        Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.fillHeight: true; implicitHeight: 22
                        Rectangle { anchors.centerIn: parent; width: 26; height: 22; radius: 9; visible: parent.hoy; color: raiz.c.acento }
                        Rectangle { anchors.centerIn: parent; width: 26; height: 22; radius: 9; color: "transparent"; border.width: 1
                                    border.color: raiz.c.acento; visible: !parent.hoy && parent.iso === ca.elegido }
                        Txt { anchors.centerIn: parent; anchors.verticalCenterOffset: -1; text: parent.d.getDate(); font.bold: parent.hoy
                              color: parent.hoy ? raiz.c.sobre_acento : parent.d.getMonth() === ca.mes.getMonth() ? raiz.c.texto : raiz.c.tenue }
                        Rectangle { width: 4; height: 4; radius: 2; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 2; color: parent.hoy ? raiz.c.sobre_acento : raiz.c.acento; visible: !!raiz.notas[parent.iso] }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ca.elegido = parent.iso }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true; Layout.topMargin: 2; spacing: 6
                Txt { text: "✎ " + ca.diaElegido.getDate() + " " + raiz.meses[ca.diaElegido.getMonth()].slice(0, 3); color: raiz.c.acento
                      font.pixelSize: 12; font.bold: true }
                TextInput {
                    id: campo
                    maximumLength: 80
                    Layout.fillWidth: true; clip: true; selectByMouse: true
                    color: raiz.c.texto; selectionColor: raiz.c.acento; selectedTextColor: raiz.c.sobre_acento
                    font.family: "Cantarell"; font.pixelSize: 12
                    Component.onCompleted: ca.refrescar()
                    onAccepted: { raiz.guardarNota(ca.elegido, text); focus = false; }
                    Txt { anchors.fill: parent; visible: !campo.text && !campo.activeFocus; font.pixelSize: 12; color: raiz.c.tenue
                          text: raiz.t("Escribe una nota", "Write a note") }
                }
            }
        }
    }

    readonly property var pantalla: Quickshell.screens.find(s => s.name === Quickshell.env("PANEL_MON")) ?? Quickshell.screens[0]

    // Las demás pantallas: capa invisible para que un clic allá también cierre
    Variants {
        model: Quickshell.screens.filter(s => s !== raiz.pantalla)
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.namespace: "panel-tema"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: raiz.cerrar("clic") }
        }
    }

    // Pantalla del panel: la ventana la cubre toda, así recibe Esc y los clics de afuera
    PanelWindow {
        id: ven
        screen: raiz.pantalla
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "panel-tema"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Shortcut { sequence: "Escape"; context: Qt.ApplicationShortcut; onActivated: raiz.cerrar("esc") }
        MouseArea { id: afuera; anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: raiz.cerrar("clic")
                    Window.onActiveChanged: if (Quickshell.env("PANEL_PRUEBA")) console.log("TECLADO", Window.active) }

        Rectangle {
            id: tarjeta
            anchors.horizontalCenter: parent.horizontalCenter
            y: 47
            width: raiz.soloMusica ? 440 : 700
            // El alto sale del contenido: con una altura fija, al sumar una fila el reloj quedaba aplastado
            height: raiz.soloMusica ? 172 : contenido.implicitHeight + 24
            radius: 24; color: raiz.c.fondo
            border.width: 1; border.color: raiz.c.fondo3
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }   // dentro no cierra

            Musica { visible: raiz.soloMusica; anchors.fill: parent; anchors.margins: 12 }

            ColumnLayout {
                id: contenido
                visible: !raiz.soloMusica
                anchors.fill: parent; anchors.margins: 12; spacing: 12
                RowLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true; spacing: 12
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.preferredWidth: 10; Layout.fillHeight: true; spacing: 12
                        Caja {
                            Layout.fillWidth: true; Layout.fillHeight: true; implicitHeight: filaReloj.implicitHeight + 32
                            RowLayout {
                                id: filaReloj
                                anchors.fill: parent; anchors.margins: 16
                                ColumnLayout {
                                    spacing: 0; Layout.fillWidth: true
                                    Txt { text: (raiz.ahora.getHours() % 12 || 12) + ":" + String(raiz.ahora.getMinutes()).padStart(2, "0") + (raiz.ahora.getHours() < 12 ? " am" : " pm"); font.pixelSize: 50; font.bold: true; color: raiz.c.acento }
                                    Txt { text: raiz.es ? raiz.dias[raiz.ahora.getDay()] + ", " + raiz.ahora.getDate() + " de " + raiz.meses[raiz.ahora.getMonth()] : raiz.dias[raiz.ahora.getDay()] + ", " + raiz.meses[raiz.ahora.getMonth()] + " " + raiz.ahora.getDate(); color: raiz.c.texto2 }
                                }
                                ColumnLayout {
                                    visible: !!raiz.clima?.temp; spacing: 0; Layout.alignment: Qt.AlignVCenter
                                    RowLayout { Layout.alignment: Qt.AlignRight
                                        Ico { text: raiz.clima?.icono ?? ""; font.pixelSize: 24; color: raiz.c.acento }
                                        Txt { text: raiz.clima?.temp ?? ""; font.pixelSize: 24; font.bold: true } }
                                    Txt { text: raiz.clima?.estado ?? ""; color: raiz.c.texto2; Layout.alignment: Qt.AlignRight }
                                    Txt { text: raiz.clima?.ciudad ?? ""; color: raiz.c.tenue; font.pixelSize: 11; Layout.alignment: Qt.AlignRight }
                                }
                            }
                        }
                        Caja {
                            Layout.fillWidth: true; implicitHeight: 122
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 0
                                Item { Layout.fillWidth: true }
                                Anillo { nombre: raiz.t("Procesador", "CPU"); icono: ""; valor: raiz.cpu; detalle: Math.round(raiz.cpu * 100) + "%" }
                                Item { Layout.fillWidth: true }
                                Anillo { nombre: raiz.t("Memoria", "Memory"); icono: ""; valor: raiz.ram; detalle: raiz.ramTxt }
                                Item { Layout.fillWidth: true }
                                Anillo { nombre: raiz.t("Calor", "Heat"); icono: ""; valor: raiz.temp / 105; detalle: Math.round(raiz.temp) + "°"
                                         tinte: raiz.temp >= 90 ? raiz.c.alerta : raiz.temp >= 80 ? raiz.c.aviso : raiz.c.acento }
                                Item { Layout.fillWidth: true }
                                Anillo { visible: raiz.bateria >= 0; nombre: raiz.t("Batería", "Battery"); icono: ""; valor: raiz.bateria; detalle: Math.round(raiz.bateria * 100) + "%"
                                         tinte: raiz.bateria < .2 ? raiz.c.alerta : raiz.c.acento }
                                Item { Layout.fillWidth: true }
                            }
                        }
                    }
                    Calendario { Layout.fillWidth: true; Layout.preferredWidth: 8; Layout.fillHeight: true }
                }
                Musica { Layout.fillWidth: true; visible: !!raiz.player }
                Ajustes { Layout.fillWidth: true }
            }
        }
    }
}
