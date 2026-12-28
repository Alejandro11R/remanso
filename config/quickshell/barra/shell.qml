// Barra unificada e Isla Dinámica v2 de Remanso (arquitectura horizontal estilo NotchNook).
// Tres estilos en vivo desde ~/.config/alejodots/bar-style (o Personalizar):
//   - "notch":        Notch negro OLED pegado arriba con orejas cóncavas vectoriales
//   - "notch-vidrio": Notch pegado arriba en vidrio falso de Remanso
//   - "pildora":      Píldora flotante clásica en vidrio falso
// Sin desenfoque de GPU, sin animaciones infinitas y con Waybar intacto como respaldo en Ahorro.
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray

ShellRoot {
    id: raiz

    property bool expandida: false
    property string tabActiva: "ahora"
    property string subPanel: ""
    property bool espejoActivo: false
    property bool listoEventos: false
    property string monitorActivo: ""
    property var avisoDatos: null
    property bool avisoVisible: false
    property int avisoVez: 0
    property bool avisoHover: false
    // Cómo se mueve la píldora: "abrir" y "aviso" salen rápido y aterrizan suave (sin rebote); "calma" (recogerse, cambiar de
    // pestaña o de texto) va parejo. Se pone antes del cambio, para que la animación arranque ya con su curva
    property string movimiento: "calma"
    signal volumenAlTope()
    property int volLocal: -1
    property int briLocal: -1
    property string calElegido: ""
    property string copiadoId: ""

    function g(n) { return String.fromCodePoint(n); }
    function isoFecha(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }
    function monitorActual(mon) {
        if (mon && Quickshell.screens.some(s => s.name === mon)) return mon;
        const fm = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        if (fm && Quickshell.screens.some(s => s.name === fm)) return fm;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }
    function duracionAviso(d) {
        const tipo = d && d.tipo ? String(d.tipo) : "";
        if (tipo === "grabacion" && d.estado === "inicio") return 4500;
        if (tipo === "musica") return 4000;
        if (tipo === "reloj") return 4500;
        if (tipo === "estado") return 2600;
        return 1800;
    }
    function programarAvisoTimer() {
        if (!avisoVisible || avisoHover || expandida) {
            avisoTimer.stop();
            return;
        }
        avisoTimer.interval = duracionAviso(avisoDatos);
        avisoTimer.restart();
    }
    function mostrarAvisoObj(d, mon) {
        if (!d || typeof d !== "object") return;
        const tipo = String(d.tipo || "");
        if (tipo === "hub" || d.expandir === true) {
            abrirHub(mon, "ahora", true);
            return;
        }
        raiz.monitorActivo = raiz.monitorActual(mon);
        raiz.volLocal = -1;
        raiz.briLocal = -1;
        raiz.avisoDatos = d;
        raiz.avisoVez += 1;
        raiz.movimiento = "aviso";
        raiz.avisoVisible = true;
        if (tipo === "volumen" && (Number(d.valor) >= 100 || Number(d.valor) === 0)) raiz.volumenAlTope();
        programarAvisoTimer();
    }
    function abrirHub(mon, tab, forzarAbrir) {
        const targetMon = raiz.monitorActual(mon);
        const targetTab = (tab && ["ahora", "bandeja", "control", "calendario"].indexOf(tab) >= 0) ? tab : "ahora";
        if (!forzarAbrir && raiz.expandida && raiz.monitorActivo === targetMon && (!tab || raiz.tabActiva === targetTab)) {
            cerrarTodo();
            return;
        }
        raiz.avisoVisible = false;
        avisoTimer.stop();
        raiz.monitorActivo = targetMon;
        raiz.tabActiva = targetTab;
        if (targetTab !== "ahora") raiz.espejoActivo = false;
        raiz.movimiento = "abrir";
        raiz.expandida = true;
        cargarDatosTab(targetTab);
        Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/sonido-ui.sh", "abrir"]);
    }
    function cambiarTab(tab) {
        raiz.movimiento = "calma";
        raiz.tabActiva = tab;
        raiz.subPanel = "";
        if (tab !== "ahora") raiz.espejoActivo = false;
        cargarDatosTab(tab);
    }
    function cargarDatosTab(tab) {
        if (tab === "bandeja") EstadoSistema.cargarBandeja();
        else if (tab === "control") {
            EstadoSistema.cargarControl();
            EstadoSistema.cargarEnergia();
            EstadoSistema.cargarSinks();
            EstadoSistema.cargarActualizaciones();
        }
        else if (tab === "calendario") EstadoSistema.cargarClima(false);
        else {
            EstadoSistema.refrescar();
            EstadoSistema.cargarClima(false);
        }
    }
    function cerrarTodo() {
        raiz.movimiento = "calma";
        raiz.expandida = false;
        raiz.subPanel = "";
        raiz.espejoActivo = false;
        raiz.avisoVisible = false;
        avisoTimer.stop();
    }
    function quitarAviso() {
        raiz.movimiento = "calma";
        raiz.avisoVisible = false;
        avisoTimer.stop();
    }

    onAvisoHoverChanged: programarAvisoTimer()

    Timer {
        id: avisoTimer
        onTriggered: raiz.quitarAviso()
    }
    Timer {
        id: swipeCooldown
        interval: 450
    }
    Timer { id: copiadoTimer; interval: 1200; onTriggered: raiz.copiadoId = "" }
    Timer {
        interval: 2000
        running: true
        repeat: false
        onTriggered: raiz.listoEventos = true
    }

    Connections {
        target: EstadoSistema
        function onEvento(datos) {
            raiz.mostrarAvisoObj(datos, "");
        }
    }

    // OSD instantáneo al cambiar distribución de teclado (0 polling)
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (!raiz.listoEventos || !ev) return;
            if (ev.name === "activelayout") {
                const parts = String(ev.data || "").split(",");
                const lay = (parts[1] || parts[0] || "").trim();
                if (lay !== "") {
                    raiz.mostrarAvisoObj({
                        tipo: "estado",
                        titulo: lay,
                        texto: TemaBarra.t("Teclado", "Keyboard"),
                        icono: "\uf11c"
                    }, "");
                }
            } else if (ev.name === "submap") {
                const sm = String(ev.data || "").trim();
                raiz.mostrarAvisoObj({
                    tipo: "estado",
                    titulo: sm !== "" ? (TemaBarra.t("Modo: ", "Mode: ") + sm) : TemaBarra.t("Modo normal", "Normal mode"),
                    texto: sm !== "" ? TemaBarra.t("Pulsa Esc para salir", "Press Esc to exit") : "",
                    icono: "\uf11c"
                }, "");
            }
        }
    }

    IpcHandler {
        target: "barra"
        // Solo para las pruebas (tests/qml.sh): lo que la barra cree del sistema
        function estado(): string { return JSON.stringify(Object.assign(EstadoSistema.estadoPrueba(), { actividades: raiz.actividadesVivas, movimiento: raiz.movimiento })); }
        function aviso(datos: string, mon: string): void {
            try {
                const obj = JSON.parse(datos);
                raiz.mostrarAvisoObj(obj, mon);
            } catch (e) {}
        }
        function abrir(mon: string, tab: string): void {
            raiz.abrirHub(mon, tab, false);
        }
        function cerrar(): void {
            raiz.cerrarTodo();
        }
    }

    // Actividades vivas ordenadas por prioridad: grabacion > privacidad > reloj > musica. Solo caben dos (la píldora y
    // la burbuja), y quién usa el micrófono, la cámara o tu pantalla nunca se queda fuera
    readonly property var actividadesVivas: {
        const lista = [];
        if (EstadoSistema.grabando) lista.push("grabacion");
        if (EstadoSistema.micActivo || EstadoSistema.camActivo || EstadoSistema.pantallaCompartida) lista.push("privacidad");
        if (TemaBarra.relojHay) lista.push("reloj");
        if (EstadoSistema.player && EstadoSistema.musicaViva) lista.push("musica");
        return lista;
    }
    readonly property string actPrincipal: actividadesVivas.length > 0 ? actividadesVivas[0] : ""
    readonly property string actSecundaria: actividadesVivas.length > 1 ? actividadesVivas[1] : ""

    // Filtra iconos duplicados de red (nm-applet) en la bandeja del sistema
    readonly property var trayItems: {
        const todos = SystemTray.items.values;
        const out = [];
        for (let i = 0; i < todos.length; i++) {
            const it = todos[i];
            if (!it) continue;
            const clave = (String(it.id || "") + " " + String(it.title || "")).toLowerCase();
            if (clave.indexOf("nm-applet") >= 0 || clave.indexOf("networkmanager") >= 0) continue;
            out.push(it);
        }
        return out;
    }

    function etiquetaReproductor(p, idx) {
        const ps = EstadoSistema.players;
        const id = String(p && p.identity ? p.identity : "Player");
        const dups = ps.filter(y => String(y && y.identity ? y.identity : "Player") === id).length;
        if (dups <= 1) return id;
        const tit = String(p && p.trackTitle ? p.trackTitle : "").trim();
        const corto = tit !== "" ? (tit.length > 13 ? tit.slice(0, 13) + "…" : tit) : id;
        return "#" + (idx + 1) + " · " + corto;
    }

    readonly property real progresoCompacto: {
        if (raiz.actPrincipal === "reloj" && TemaBarra.relojCuenta) return TemaBarra.relojAvance;
        const p = EstadoSistema.player;
        if (p && p.isPlaying && p.length > 0) return Math.max(0, Math.min(1, p.position / p.length));
        return 0;
    }

    // Posición de canción: cada 1 s en Hub abierto o cada 2 s en píldora compacta si está sonando
    Timer {
        interval: 1000
        repeat: true
        running: raiz.expandida && raiz.tabActiva === "ahora" && Boolean(EstadoSistema.player && EstadoSistema.player.isPlaying)
        onTriggered: {
            if (EstadoSistema.player) EstadoSistema.player.positionChanged();
        }
    }
    Timer {
        interval: 2000
        repeat: true
        running: !raiz.expandida && !raiz.avisoVisible && Boolean(EstadoSistema.player && EstadoSistema.player.isPlaying && EstadoSistema.player.length > 0)
        onTriggered: {
            if (EstadoSistema.player) EstadoSistema.player.positionChanged();
        }
    }

    // Componentes reutilizables (adaptativos entre OLED negro y vidrio falso)
    component Txt: Text {
        color: TemaBarra.c.texto
        font.family: TemaBarra.letra
        font.pixelSize: 12
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component ITxt: Text {
        color: TemaBarra.textoIsla
        font.family: TemaBarra.letra
        font.pixelSize: 12
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component Ico: Text {
        color: TemaBarra.c.texto2
        font.family: TemaBarra.iconos
        font.pixelSize: 14
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    component IIco: Text {
        color: TemaBarra.textoIsla2
        font.family: TemaBarra.iconos
        font.pixelSize: 14
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    component IslaBtn: Rectangle {
        id: ib
        property string icono: ""
        property string texto: ""
        property bool acento: false
        property bool peligro: false
        property bool activo: true
        property int tam: 28
        property int radio: tam / 2
        property string tip: ""
        signal pulsado()
        signal clicDer()
        implicitWidth: texto !== "" ? ibRow.implicitWidth + 18 : tam
        implicitHeight: tam
        radius: radio
        opacity: activo ? 1 : 0.4
        color: acento ? TemaBarra.c.acento
            : peligro ? Qt.alpha(TemaBarra.c.alerta, ibMa.containsMouse ? 0.34 : 0.22)
            : (ibMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.16) : Qt.alpha(TemaBarra.textoIsla, 0.08))
        Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 120 } }
        Row {
            id: ibRow
            anchors.centerIn: parent
            spacing: 5
            IIco {
                visible: ib.icono !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: ib.icono
                font.pixelSize: ib.acento ? 13 : 12
                color: ib.acento ? TemaBarra.c.sobre_acento : ib.peligro ? TemaBarra.c.alerta : TemaBarra.textoIsla
            }
            ITxt {
                visible: ib.texto !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: ib.texto
                font.pixelSize: 11
                font.bold: ib.acento || ib.peligro
                color: ib.acento ? TemaBarra.c.sobre_acento : ib.peligro ? TemaBarra.c.alerta : TemaBarra.textoIsla
            }
        }
        MouseArea {
            id: ibMa
            anchors.fill: parent
            enabled: ib.activo
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: e => {
                if (e.button === Qt.RightButton) ib.clicDer();
                else ib.pulsado();
            }
        }
        ToolTip.visible: ibMa.containsMouse && ib.tip !== ""
        ToolTip.delay: 420
        ToolTip.text: ib.tip
    }
    component CajaHub: Rectangle {
        radius: 15
        color: TemaBarra.cajaIsla
        border.width: 1
        border.color: TemaBarra.bordeCajaIsla
    }
    component ToggleCard: Rectangle {
        id: tc
        property string icono: ""
        property string texto: ""
        property bool encendido: false
        signal pulsado()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 36
        radius: 11
        color: encendido ? TemaBarra.c.acento : (tcMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.13) : Qt.alpha(TemaBarra.textoIsla, 0.06))
        border.width: encendido ? 0 : 1
        border.color: Qt.alpha(TemaBarra.textoIsla, 0.10)
        Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 130 } }
        Row {
            anchors.centerIn: parent
            spacing: 6
            IIco {
                anchors.verticalCenter: parent.verticalCenter
                text: tc.icono
                font.pixelSize: 12
                color: tc.encendido ? TemaBarra.c.sobre_acento : TemaBarra.textoIsla2
            }
            ITxt {
                anchors.verticalCenter: parent.verticalCenter
                text: tc.texto
                font.pixelSize: 11
                font.bold: tc.encendido
                color: tc.encendido ? TemaBarra.c.sobre_acento : TemaBarra.textoIsla
            }
        }
        MouseArea {
            id: tcMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tc.pulsado()
        }
    }
    component SliderRow: Item {
        id: sr
        property string icono: ""
        property int valor: 0
        property int minimo: 0
        property bool mudo: false
        property bool iconoClicable: false
        signal iconoPulsado()
        signal valorCambiado(int v, bool final)
        implicitHeight: 24
        RowLayout {
            anchors.fill: parent
            spacing: 8
            Item {
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                IIco {
                    anchors.centerIn: parent
                    text: sr.icono
                    font.pixelSize: 14
                    color: sr.mudo ? TemaBarra.tenueIsla : TemaBarra.c.acento
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: sr.iconoClicable
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: sr.iconoPulsado()
                }
            }
            Item {
                id: pista
                Layout.fillWidth: true
                Layout.preferredHeight: 20
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 5
                    radius: 2.5
                    color: Qt.alpha(TemaBarra.textoIsla, 0.14)
                    Rectangle {
                        height: parent.height
                        radius: 2.5
                        width: sr.mudo ? 0 : parent.width * Math.max(0, Math.min(100, sr.valor)) / 100
                        color: TemaBarra.c.acento
                        Behavior on width { enabled: !srMa.pressed && !TemaBarra.ahorro; NumberAnimation { duration: 110 } }
                    }
                }
                MouseArea {
                    id: srMa
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    function calc(px) {
                        const pct = Math.round(px / Math.max(1, pista.width) * 100);
                        return Math.max(sr.minimo, Math.min(100, pct));
                    }
                    onPressed: e => sr.valorCambiado(calc(e.x), false)
                    onPositionChanged: e => { if (pressed) sr.valorCambiado(calc(e.x), false); }
                    onReleased: e => sr.valorCambiado(calc(e.x), true)
                }
            }
            ITxt {
                Layout.preferredWidth: 36
                horizontalAlignment: Text.AlignRight
                font.pixelSize: 11
                font.weight: Font.DemiBold
                text: sr.mudo ? TemaBarra.t("Mudo", "Mute") : sr.valor + "%"
            }
        }
    }

    // Contenido compacto de una actividad (usado en la píldora principal y en la Burbuja Dividida)
    component ChipActividad: Item {
        id: ca
        property string kind: ""
        property bool soloIcono: false
        implicitWidth: caRow.implicitWidth
        implicitHeight: 22
        Row {
            id: caRow
            anchors.centerIn: parent
            spacing: 6

            Timer {
                id: pulsoTimer
                interval: 850
                repeat: true
                property bool bajo: false
                running: !TemaBarra.ahorro && (ca.kind === "grabacion" || (ca.kind === "privacidad" && (EstadoSistema.micActivo || EstadoSistema.camActivo || EstadoSistema.pantallaCompartida)))
                onRunningChanged: if (!running) bajo = false
                onTriggered: bajo = !bajo
            }

            Rectangle {
                id: recDot
                visible: ca.kind === "grabacion"
                anchors.verticalCenter: parent.verticalCenter
                width: 8; height: 8; radius: 4
                color: TemaBarra.c.alerta
                opacity: (visible && !TemaBarra.ahorro && pulsoTimer.bajo) ? 0.35 : 1.0
                Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.InOutSine } }
            }
            ITxt {
                visible: ca.kind === "grabacion"
                anchors.verticalCenter: parent.verticalCenter
                text: TemaBarra.mmss(EstadoSistema.recSeg)
                color: TemaBarra.c.alerta
                font.pixelSize: 11
                font.bold: true
            }

            IIco {
                visible: ca.kind === "reloj"
                anchors.verticalCenter: parent.verticalCenter
                text: raiz.g(0xF051B)
                font.pixelSize: 12
                color: TemaBarra.relojPausado ? TemaBarra.tenueIsla : TemaBarra.c.acento
            }
            ITxt {
                visible: ca.kind === "reloj"
                anchors.verticalCenter: parent.verticalCenter
                text: TemaBarra.relojTexto(TemaBarra.relojSegundos)
                font.pixelSize: 11
                font.bold: true
                color: TemaBarra.relojPausado ? TemaBarra.textoIsla2 : TemaBarra.c.acento
            }

            Rectangle {
                visible: ca.kind === "musica"
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 18; radius: 5
                color: Qt.alpha(TemaBarra.textoIsla, 0.10)
                clip: true
                Image {
                    id: chipArt
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true; cache: false
                    sourceSize.width: 36; sourceSize.height: 36
                    source: EstadoSistema.player && EstadoSistema.player.trackArtUrl ? String(EstadoSistema.player.trackArtUrl) : ""
                    visible: status === Image.Ready
                }
                IIco {
                    anchors.centerIn: parent
                    visible: chipArt.status !== Image.Ready
                    text: EstadoSistema.player && EstadoSistema.player.isPlaying ? "\uf001" : "\uf04c"
                    font.pixelSize: 10
                    color: TemaBarra.c.acento
                }
            }
            ITxt {
                visible: ca.kind === "musica" && !ca.soloIcono
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(132, implicitWidth)
                text: EstadoSistema.player ? String(EstadoSistema.player.trackTitle || EstadoSistema.player.identity || "") : ""
                font.pixelSize: 11
                color: EstadoSistema.player && EstadoSistema.player.isPlaying ? TemaBarra.textoIsla : TemaBarra.textoIsla2
            }

            // Mini visualizador de 4 barritas de ritmo (cero CPU en pausa o Ahorro). Cambian a pasos: deslizarlas
            // redibujaba la barra en cada cuadro mientras sonara algo, diez veces más gasto
            Row {
                id: eqBars
                property int tick: 0
                readonly property var alturas: [
                    [5, 11, 7, 9],
                    [10, 6, 13, 5],
                    [7, 13, 5, 11],
                    [12, 8, 10, 6],
                    [6, 10, 8, 13],
                    [9, 5, 12, 7]
                ]
                visible: ca.kind === "musica" && Boolean(EstadoSistema.player && EstadoSistema.player.isPlaying) && !TemaBarra.ahorro
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                height: 14
                Timer {
                    interval: 260
                    repeat: true
                    running: eqBars.visible
                    onTriggered: eqBars.tick = (eqBars.tick + 1) % eqBars.alturas.length
                }
                Repeater {
                    model: 4
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2; radius: 1
                        color: TemaBarra.c.acento
                        height: eqBars.visible ? eqBars.alturas[eqBars.tick][index] : 4
                    }
                }
            }

            Rectangle {
                id: micDot
                visible: ca.kind === "privacidad" && EstadoSistema.micActivo
                anchors.verticalCenter: parent.verticalCenter
                width: 7; height: 7; radius: 3.5
                color: "#f59e0b"
                opacity: (visible && !TemaBarra.ahorro && pulsoTimer.bajo) ? 0.35 : 1.0
                Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.InOutSine } }
            }
            Rectangle {
                id: camDot
                visible: ca.kind === "privacidad" && EstadoSistema.camActivo
                anchors.verticalCenter: parent.verticalCenter
                width: 7; height: 7; radius: 3.5
                color: "#22c55e"
                opacity: (visible && !TemaBarra.ahorro && pulsoTimer.bajo) ? 0.35 : 1.0
                Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.InOutSine } }
            }
            Rectangle {
                id: pantallaDot   // alguien recibe tu pantalla
                visible: ca.kind === "privacidad" && EstadoSistema.pantallaCompartida
                anchors.verticalCenter: parent.verticalCenter
                width: 7; height: 7; radius: 3.5
                color: "#60a5fa"
                opacity: (visible && !TemaBarra.ahorro && pulsoTimer.bajo) ? 0.35 : 1.0
                Behavior on opacity { NumberAnimation { duration: 480; easing.type: Easing.InOutSine } }
            }
        }
    }

    // Oreja cóncava vectorial con CurveRenderer SDF (14×14 px, cero dientes de sierra)
    component OrejaNotch: Shape {
        id: ear
        property bool derecha: false
        property color relleno: TemaBarra.fondoIsla
        property color borde: TemaBarra.bordeIsla
        property bool mostrarBorde: true
        width: 14
        height: 14
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: ear.relleno
            strokeColor: "transparent"
            strokeWidth: 0
            startX: ear.derecha ? 0 : 14
            startY: 0
            PathLine { x: ear.derecha ? 14 : 0; y: 0 }
            PathArc {
                x: ear.derecha ? 0 : 14
                y: 14
                radiusX: 14
                radiusY: 14
                direction: ear.derecha ? PathArc.Counterclockwise : PathArc.Clockwise
            }
            PathLine { x: ear.derecha ? 0 : 14; y: 0 }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: ear.mostrarBorde ? ear.borde : "transparent"
            strokeWidth: 1
            capStyle: ShapePath.RoundCap
            startX: ear.derecha ? 14 : 0
            startY: 0.5
            PathArc {
                x: ear.derecha ? 0.5 : 13.5
                y: 14
                radiusX: 13.5
                radiusY: 13.5
                direction: ear.derecha ? PathArc.Counterclockwise : PathArc.Clockwise
            }
        }
    }

    // Instancia por monitor: barra fija + overlay de Isla/Notch
    Variants {
        model: Quickshell.screens

        Item {
            id: porPantalla
            required property var modelData
            readonly property string nombreMon: modelData.name
            readonly property bool esExpandidaAqui: raiz.expandida && raiz.monitorActivo === nombreMon
            readonly property bool esAvisoAqui: raiz.avisoVisible && !raiz.expandida && raiz.monitorActivo === nombreMon

            readonly property var wsLista: {
                const fijos = nombreMon === "eDP-1" ? [1, 2]
                    : nombreMon === "HDMI-A-1" ? [3, 4]
                    : [];
                const mapa = {};
                for (let i = 0; i < fijos.length; i++) mapa[fijos[i]] = { id: fijos[i], active: false, urgent: false, ocup: false };
                const vivos = Hyprland.workspaces.values;
                for (let j = 0; j < vivos.length; j++) {
                    const w = vivos[j];
                    if (!w || w.id <= 0) continue;
                    const wm = w.monitor ? w.monitor.name : "";
                    if (wm === nombreMon || (wm === "" && fijos.indexOf(w.id) >= 0)) {
                        mapa[w.id] = {
                            id: w.id,
                            active: Boolean(w.active),
                            urgent: Boolean(w.urgent),
                            ocup: true
                        };
                    }
                }
                const keys = Object.keys(mapa).map(Number).sort((a, b) => a - b);
                return keys.map(k => mapa[k]);
            }

            // ─── 1. Barra superior fija (islas izquierda y derecha) ───
            PanelWindow {
                id: barraWin
                screen: porPantalla.modelData
                anchors { top: true; left: true; right: true }
                implicitHeight: 40
                exclusiveZone: 36
                exclusionMode: ExclusionMode.Normal
                color: "transparent"
                WlrLayershell.namespace: "remanso-barra"
                WlrLayershell.layer: WlrLayer.Top

                // Isla izquierda: lanzador + workspaces
                Rectangle {
                    id: islaIzq
                    x: 10
                    y: 6
                    height: 30
                    width: izqRow.implicitWidth + 18
                    radius: 15
                    color: TemaBarra.vidrio
                    border.width: 1
                    border.color: TemaBarra.bordeVidrio
                    opacity: (porPantalla.esExpandidaAqui && barraWin.width <= 1220) ? 0 : 1
                    visible: opacity > 0.01
                    Behavior on opacity { enabled: !TemaBarra.ahorro; NumberAnimation { duration: 140 } }

                    Rectangle {
                        anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 }
                        height: 1
                        color: Qt.alpha(TemaBarra.c.texto, 0.22)
                    }

                    Row {
                        id: izqRow
                        anchors.centerIn: parent
                        spacing: 6

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24
                            Ico {
                                anchors.centerIn: parent
                                text: "\udb82\udcc7"
                                font.pixelSize: 15
                                color: archMa.containsMouse ? TemaBarra.c.acento : TemaBarra.c.texto
                            }
                            MouseArea {
                                id: archMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    if (e.button === Qt.RightButton) {
                                        Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/OverviewToggle.sh"]);
                                    } else {
                                        Quickshell.execDetached(["sh", "-c",
                                            "pkill -x rofi || { \"$1/hypr/scripts/RofiFocusedWallpaperLink.sh\" >/dev/null 2>&1; rofi -show drun -modi drun,filebrowser,run,window || wofi --show drun; }",
                                            "_", TemaBarra.cfg]);
                                    }
                                }
                            }
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 1; height: 12
                            color: Qt.alpha(TemaBarra.c.texto, 0.14)
                        }

                        Repeater {
                            model: porPantalla.wsLista
                            Item {
                                id: wsItem
                                required property var modelData
                                anchors.verticalCenter: parent.verticalCenter
                                width: modelData.active ? 28 : 16
                                height: 22
                                Behavior on width { enabled: !TemaBarra.ahorro; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: wsItem.modelData.active ? 26 : 8
                                    height: wsItem.modelData.active ? 20 : 8
                                    radius: wsItem.modelData.active ? 10 : 4
                                    color: wsItem.modelData.active ? TemaBarra.c.acento
                                        : wsItem.modelData.urgent ? TemaBarra.c.alerta
                                        : wsItem.modelData.ocup ? Qt.alpha(TemaBarra.c.texto, 0.55)
                                        : Qt.alpha(TemaBarra.c.texto, 0.22)
                                    Behavior on width { enabled: !TemaBarra.ahorro; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                    Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 130 } }
                                    Txt {
                                        anchors.centerIn: parent
                                        visible: wsItem.modelData.active
                                        text: String(wsItem.modelData.id)
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: TemaBarra.c.sobre_acento
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + wsItem.modelData.id + " })"]);
                                    }
                                }
                            }
                        }
                    }
                }

                // Isla derecha: chip opcional + vitales + volumen + red + tray + campana + apagado
                Rectangle {
                    id: islaDer
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    y: 6
                    height: 30
                    width: derRow.implicitWidth + 20
                    radius: 15
                    color: TemaBarra.vidrio
                    border.width: 1
                    border.color: TemaBarra.bordeVidrio
                    opacity: (porPantalla.esExpandidaAqui && barraWin.width <= 1220) ? 0 : 1
                    visible: opacity > 0.01
                    Behavior on opacity { enabled: !TemaBarra.ahorro; NumberAnimation { duration: 140 } }

                    Rectangle {
                        anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 }
                        height: 1
                        color: Qt.alpha(TemaBarra.c.texto, 0.22)
                    }

                    Row {
                        id: derRow
                        anchors.centerIn: parent
                        spacing: 9

                        Rectangle {
                            visible: EstadoSistema.chipTexto !== ""
                            anchors.verticalCenter: parent.verticalCenter
                            width: chipLbl.implicitWidth + 14
                            height: 20
                            radius: 10
                            color: chipMa.containsMouse ? Qt.alpha(TemaBarra.c.acento, 0.24) : Qt.alpha(TemaBarra.c.acento, 0.14)
                            border.width: 1
                            border.color: Qt.alpha(TemaBarra.c.acento, 0.35)
                            Txt {
                                id: chipLbl
                                anchors.centerIn: parent
                                text: EstadoSistema.chipTexto
                                font.pixelSize: 11
                                color: TemaBarra.c.acento
                            }
                            MouseArea {
                                id: chipMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    if (e.button === Qt.RightButton) {
                                        Quickshell.execDetached(["sh", "-c", "[ -x \"$HOME/.local/bin/remanso-chip-right\" ] && exec \"$HOME/.local/bin/remanso-chip-right\""]);
                                    } else {
                                        Quickshell.execDetached(["sh", "-c", "[ -x \"$HOME/.local/bin/remanso-chip-click\" ] && exec \"$HOME/.local/bin/remanso-chip-click\""]);
                                    }
                                }
                            }
                            ToolTip.visible: chipMa.containsMouse && EstadoSistema.chipTooltip !== ""
                            ToolTip.delay: 350
                            ToolTip.text: EstadoSistema.chipTooltip
                        }

                        Rectangle {
                            visible: EstadoSistema.temp >= 80 || EstadoSistema.bateria >= 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: vitRow.implicitWidth + 12
                            height: 20
                            radius: 10
                            color: Qt.alpha(TemaBarra.c.texto, 0.06)
                            Row {
                                id: vitRow
                                anchors.centerIn: parent
                                spacing: 7
                                Item {
                                    visible: EstadoSistema.temp >= 80
                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitWidth: tLbl.implicitWidth
                                    implicitHeight: 18
                                    Txt {
                                        id: tLbl
                                        anchors.centerIn: parent
                                        text: (EstadoSistema.temp >= 88 ? "\udb80\ude38 " : "\uf2c9 ") + EstadoSistema.temp + "°"
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: EstadoSistema.temp >= 88 ? TemaBarra.c.alerta : TemaBarra.c.aviso
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Quickshell.execDetached(["kitty", "-e", "btop"])
                                    }
                                }
                                Item {
                                    visible: EstadoSistema.bateria >= 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitWidth: batRow.implicitWidth
                                    implicitHeight: 18
                                    Row {
                                        id: batRow
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Ico {
                                            anchors.verticalCenter: parent.verticalCenter
                                            font.pixelSize: 12
                                            color: EstadoSistema.acOnline ? TemaBarra.c.acento
                                                : EstadoSistema.bateria < 20 ? TemaBarra.c.alerta
                                                : TemaBarra.c.texto
                                            text: EstadoSistema.acOnline ? raiz.g(0xF0084)
                                                : EstadoSistema.bateria >= 90 ? raiz.g(0xF0079)
                                                : EstadoSistema.bateria >= 60 ? raiz.g(0xF0080)
                                                : EstadoSistema.bateria >= 35 ? raiz.g(0xF007D)
                                                : raiz.g(0xF007A)
                                        }
                                        Txt {
                                            anchors.verticalCenter: parent.verticalCenter
                                            font.pixelSize: 11
                                            color: (EstadoSistema.bateria < 20 && !EstadoSistema.acOnline) ? TemaBarra.c.alerta : TemaBarra.c.texto
                                            text: EstadoSistema.bateria + "%"
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: raiz.abrirHub(porPantalla.nombreMon, "control", false)
                                    }
                                }
                            }
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20; height: 22
                            Ico {
                                anchors.centerIn: parent
                                font.pixelSize: 14
                                color: EstadoSistema.mute ? TemaBarra.c.tenue : volMa.containsMouse ? TemaBarra.c.acento : TemaBarra.c.texto
                                text: EstadoSistema.mute ? raiz.g(0xF075F)
                                    : EstadoSistema.volumen >= 60 ? raiz.g(0xF057E)
                                    : EstadoSistema.volumen >= 25 ? raiz.g(0xF0580)
                                    : raiz.g(0xF057F)
                            }
                            MouseArea {
                                id: volMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    if (e.button === Qt.RightButton) Quickshell.execDetached(["pavucontrol"]);
                                    else {
                                        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
                                        EstadoSistema.refrescar();
                                    }
                                }
                                onWheel: w => {
                                    const flag = w.angleDelta.y > 0 ? "--inc" : "--dec";
                                    Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/Volume.sh", flag]);
                                }
                            }
                            ToolTip.visible: volMa.containsMouse
                            ToolTip.delay: 400
                            ToolTip.text: EstadoSistema.mute ? TemaBarra.t("Silenciado", "Muted") : (EstadoSistema.volumen + "%")
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20; height: 22
                            Ico {
                                anchors.centerIn: parent
                                font.pixelSize: 14
                                color: EstadoSistema.netTipo === "off" ? TemaBarra.c.tenue : netMa.containsMouse ? TemaBarra.c.acento : TemaBarra.c.texto
                                text: EstadoSistema.netTipo === "eth" ? raiz.g(0xF0200)
                                    : EstadoSistema.netTipo === "wifi" ? (
                                        EstadoSistema.netSenal >= 75 ? raiz.g(0xF0928)
                                        : EstadoSistema.netSenal >= 50 ? raiz.g(0xF0925)
                                        : EstadoSistema.netSenal >= 25 ? raiz.g(0xF0922)
                                        : raiz.g(0xF091F))
                                    : raiz.g(0xF092D)
                            }
                            MouseArea {
                                id: netMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    if (e.button === Qt.RightButton) raiz.abrirHub(porPantalla.nombreMon, "control", false);
                                    else Quickshell.execDetached(["nm-connection-editor"]);
                                }
                            }
                            ToolTip.visible: netMa.containsMouse
                            ToolTip.delay: 400
                            ToolTip.text: EstadoSistema.netNombre || (EstadoSistema.netTipo === "off" ? TemaBarra.t("Sin red", "Offline") : EstadoSistema.netTipo)
                        }

                        Row {
                            visible: raiz.trayItems.length > 0
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6
                            Repeater {
                                model: raiz.trayItems
                                Item {
                                    id: trayItem
                                    required property var modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 18; height: 20
                                    IconImage {
                                        anchors.centerIn: parent
                                        source: trayItem.modelData.icon
                                        implicitSize: 15
                                        asynchronous: true
                                    }
                                    MouseArea {
                                        id: trayMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: e => {
                                            const pt = trayItem.mapToItem(null, trayItem.width / 2, trayItem.height + 6);
                                            if (e.button === Qt.RightButton || trayItem.modelData.onlyMenu) {
                                                if (trayItem.modelData.hasMenu) trayItem.modelData.display(barraWin, Math.round(pt.x), Math.round(pt.y));
                                                else trayItem.modelData.secondaryActivate();
                                            } else {
                                                trayItem.modelData.activate();
                                            }
                                        }
                                    }
                                    ToolTip.visible: trayMa.containsMouse && (trayItem.modelData.tooltipTitle || trayItem.modelData.title)
                                    ToolTip.delay: 450
                                    ToolTip.text: trayItem.modelData.tooltipTitle || trayItem.modelData.title || ""
                                }
                            }
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20; height: 22
                            Ico {
                                anchors.centerIn: parent
                                font.pixelSize: 14
                                color: EstadoSistema.dnd ? TemaBarra.c.tenue : bellMa.containsMouse ? TemaBarra.c.acento : TemaBarra.c.texto
                                text: EstadoSistema.dnd ? raiz.g(0xF009B)
                                    : EstadoSistema.notifCount > 0 ? raiz.g(0xF116B)
                                    : raiz.g(0xF009A)
                            }
                            Rectangle {
                                visible: EstadoSistema.notifCount > 0 && !EstadoSistema.dnd
                                width: 6; height: 6; radius: 3
                                anchors { top: parent.top; right: parent.right; topMargin: 2; rightMargin: 1 }
                                color: TemaBarra.c.acento
                            }
                            MouseArea {
                                id: bellMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: e => {
                                    if (e.button === Qt.RightButton) Quickshell.execDetached(["swaync-client", "-d", "-sw"]);
                                    else Quickshell.execDetached(["swaync-client", "-t", "-sw"]);
                                    EstadoSistema.refrescar();
                                }
                            }
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20; height: 22
                            Ico {
                                anchors.centerIn: parent
                                font.pixelSize: 13
                                color: pwrMa.containsMouse ? TemaBarra.c.alerta : TemaBarra.c.texto2
                                text: "\u23fb"
                            }
                            MouseArea {
                                id: pwrMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/Wlogout.sh"])
                            }
                        }
                    }
                }
            }

            // ─── 2. Isla Dinámica / Notch estilo NotchNook (overlay con gestos y 3 estilos) ───
            PanelWindow {
                id: islaWin
                screen: porPantalla.modelData
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.namespace: "remanso-isla-barra"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: porPantalla.esExpandidaAqui ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                mask: Region {
                    item: porPantalla.esExpandidaAqui ? fondoClick : islaMask
                }

                // Fondo invisible para cerrar con clic afuera cuando el Hub está expandido
                Item {
                    id: fondoClick
                    anchors.fill: parent
                    visible: porPantalla.esExpandidaAqui
                    focus: porPantalla.esExpandidaAqui
                    Keys.onEscapePressed: raiz.cerrarTodo()
                    Rectangle {
                        anchors.fill: parent
                        color: Qt.alpha(TemaBarra.c.fondo, 0.16)
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onPressed: raiz.cerrarTodo()
                    }
                }

                // Contenedor exacto de la máscara (orejas + Notch/píldora + Burbuja Dividida)
                Item {
                    id: islaMask
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: TemaBarra.esNotch ? 0 : 6
                    width: burbuja.visible
                        ? (pildora.width + (TemaBarra.esNotch ? 18 : 8) + burbuja.width)
                        : pildora.width
                    height: pildora.height

                    // Orejas cóncavas vectoriales (solo en modos Notch pegado arriba)
                    OrejaNotch {
                        visible: TemaBarra.esNotch
                        x: pildora.x - width + 1
                        y: 0
                        derecha: false
                        relleno: pildora.color
                        borde: dropArea.containsDrag ? TemaBarra.c.acento : TemaBarra.bordeIsla
                    }
                    OrejaNotch {
                        visible: TemaBarra.esNotch
                        x: pildora.x + pildora.width - 1
                        y: 0
                        derecha: true
                        relleno: pildora.color
                        borde: dropArea.containsDrag ? TemaBarra.c.acento : TemaBarra.bordeIsla
                    }

                    // Contorno en U continuo con CurveRenderer SDF (hermano de pildora: sin recorte de clip!)
                    Shape {
                        id: bordeNotch
                        visible: TemaBarra.esNotch
                        x: pildora.x
                        y: pildora.y
                        width: pildora.width
                        height: pildora.height
                        z: 50
                        antialiasing: true
                        preferredRendererType: Shape.CurveRenderer
                        readonly property real r: Math.max(2, pildora.radioBase - 0.5)
                        ShapePath {
                            fillColor: "transparent"
                            strokeWidth: dropArea.containsDrag ? 1.5 : 1
                            strokeColor: dropArea.containsDrag ? TemaBarra.c.acento : TemaBarra.bordeIsla
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            startX: 0.5
                            startY: 13.5
                            PathLine { x: 0.5; y: Math.max(13.5, pildora.height - 0.5 - bordeNotch.r) }
                            PathArc {
                                x: 0.5 + bordeNotch.r
                                y: pildora.height - 0.5
                                radiusX: bordeNotch.r
                                radiusY: bordeNotch.r
                                direction: PathArc.Counterclockwise
                            }
                            PathLine { x: pildora.width - 0.5 - bordeNotch.r; y: pildora.height - 0.5 }
                            PathArc {
                                x: pildora.width - 0.5
                                y: Math.max(13.5, pildora.height - 0.5 - bordeNotch.r)
                                radiusX: bordeNotch.r
                                radiusY: bordeNotch.r
                                direction: PathArc.Counterclockwise
                            }
                            PathLine { x: pildora.width - 0.5; y: 13.5 }
                        }
                    }

                    // Píldora / Notch principal
                    Rectangle {
                        id: pildora
                        x: 0
                        y: 0
                        readonly property string aTipo: raiz.avisoDatos && raiz.avisoDatos.tipo ? String(raiz.avisoDatos.tipo) : ""
                        readonly property bool aMudo: aTipo === "volumen" && raiz.volLocal < 0 && (raiz.avisoDatos.valor === "mudo" || Number(raiz.avisoDatos.valor) === 0)
                        readonly property int aNivel: aTipo === "volumen"
                            ? (raiz.volLocal >= 0 ? raiz.volLocal : Math.max(0, Math.min(100, Number(raiz.avisoDatos && raiz.avisoDatos.valor) || 0)))
                            : (raiz.briLocal >= 0 ? raiz.briLocal : Math.max(5, Math.min(100, Number(raiz.avisoDatos && raiz.avisoDatos.valor) || 0)))
                        readonly property bool aGrabando: aTipo === "grabacion" && raiz.avisoDatos && raiz.avisoDatos.estado === "inicio"
                        readonly property int radioBase: porPantalla.esExpandidaAqui ? 24 : Math.min(22, height / 2)

                        width: porPantalla.esExpandidaAqui ? Math.min(670, islaWin.width - 28)
                            : dropArea.containsDrag ? Math.max(220, dropPrompt.implicitWidth + 32)
                            : porPantalla.esAvisoAqui ? Math.min(410, Math.max(204, avisoContent.implicitWidth + 34))
                            : Math.min(390, compactContent.implicitWidth + (TemaBarra.esNotch ? 36 : 28))
                        height: porPantalla.esExpandidaAqui ? (hubCol.implicitHeight + 24)
                            : porPantalla.esAvisoAqui ? (
                                aTipo === "musica" ? 56
                                : aTipo === "reloj" ? 52
                                : aTipo === "grabacion" ? 48
                                : aTipo === "estado" ? (String(raiz.avisoDatos && raiz.avisoDatos.texto || "") !== "" ? 52 : 44)
                                : 44)
                            : (TemaBarra.esNotch ? 32 : 30)

                        topLeftRadius: TemaBarra.esNotch ? 0 : radioBase
                        topRightRadius: TemaBarra.esNotch ? 0 : radioBase
                        bottomLeftRadius: radioBase
                        bottomRightRadius: radioBase

                        color: porPantalla.esExpandidaAqui ? TemaBarra.fondoHub : TemaBarra.fondoIsla
                        border.width: TemaBarra.esNotch ? 0 : (dropArea.containsDrag ? 1.5 : 1)
                        border.color: dropArea.containsDrag ? TemaBarra.c.acento : TemaBarra.bordeIsla
                        clip: true

                        // El ancho llega un poco antes que el alto: se estira y luego cae
                        readonly property bool viva: raiz.movimiento !== "calma"
                        Behavior on width {
                            enabled: !TemaBarra.ahorro
                            NumberAnimation {
                                duration: raiz.movimiento === "abrir" ? 340 : pildora.viva ? 300 : 220
                                easing.type: pildora.viva ? Easing.OutQuint : Easing.OutCubic
                            }
                        }
                        Behavior on height {
                            enabled: !TemaBarra.ahorro
                            NumberAnimation {
                                duration: raiz.movimiento === "abrir" ? 430 : pildora.viva ? 340 : 240
                                easing.type: pildora.viva ? Easing.OutQuint : Easing.OutCubic
                            }
                        }
                        // Lo de adentro aparece cuando la forma ya va en camino
                        property real entrada: 1
                        SequentialAnimation {
                            id: entraContenido
                            PropertyAction { target: pildora; property: "entrada"; value: 0 }
                            PauseAnimation { duration: 70 }
                            NumberAnimation { target: pildora; property: "entrada"; to: 1; duration: 210; easing.type: Easing.OutCubic }
                        }
                        readonly property string vista: porPantalla.esExpandidaAqui ? "hub" : porPantalla.esAvisoAqui ? "aviso" : "reposo"
                        onVistaChanged: if (!TemaBarra.ahorro) entraContenido.restart()
                        Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 150 } }

                        // Brillo fino inferior con acento en reposo (visible sobre ventanas negras)
                        Rectangle {
                            visible: TemaBarra.esNotchNegro && !porPantalla.esExpandidaAqui && !porPantalla.esAvisoAqui && raiz.progresoCompacto <= 0
                            anchors {
                                bottom: parent.bottom; bottomMargin: 1
                                left: parent.left; right: parent.right
                                leftMargin: pildora.radioBase + 8; rightMargin: pildora.radioBase + 8
                            }
                            height: 1
                            z: 49
                            color: Qt.alpha(TemaBarra.c.acento, 0.35)
                        }

                        // Brillo fino superior solo en estilo flotante
                        Rectangle {
                            visible: !TemaBarra.esNotch
                            anchors {
                                top: parent.top; topMargin: 1
                                left: parent.left; right: parent.right
                                leftMargin: pildora.radioBase; rightMargin: pildora.radioBase
                            }
                            height: 1
                            color: Qt.alpha(TemaBarra.textoIsla, 0.22)
                        }

                        // Línea de progreso ultra-fina (2 px) en reposo para Pomodoro o música
                        Rectangle {
                            visible: !porPantalla.esExpandidaAqui && !porPantalla.esAvisoAqui && !dropArea.containsDrag && raiz.progresoCompacto > 0
                            anchors {
                                bottom: parent.bottom; bottomMargin: 3
                                left: parent.left; leftMargin: pildora.radioBase + 4
                            }
                            height: 2
                            radius: 1
                            width: Math.max(0, (pildora.width - (pildora.radioBase + 4) * 2) * raiz.progresoCompacto)
                            color: TemaBarra.c.acento
                            opacity: 0.9
                        }

                        // Arrastrar archivos, imágenes, enlaces o texto para fijarlos en el Estante
                        DropArea {
                            id: dropArea
                            anchors.fill: parent
                            onDropped: drop => {
                                const lista = [];
                                if (drop.hasUrls && drop.urls.length > 0) {
                                    for (let i = 0; i < drop.urls.length; i++) lista.push(String(drop.urls[i]));
                                } else if (drop.hasText && String(drop.text).trim() !== "") {
                                    lista.push(String(drop.text).trim());
                                }
                                if (lista.length > 0) {
                                    EstadoSistema.fijarVarios(lista);
                                    if (!raiz.expandida) {
                                        raiz.mostrarAvisoObj({
                                            tipo: "estado",
                                            titulo: TemaBarra.t("Guardado en Estante", "Pinned to Shelf"),
                                            texto: lista.length === 1
                                                ? lista[0].replace(/^file:\/\//, "").split("/").pop()
                                                : (lista.length + TemaBarra.t(" elementos", " items")),
                                            icono: "\uf08d"
                                        }, porPantalla.nombreMon);
                                    }
                                }
                                drop.acceptProposedAction();
                            }
                        }

                        // Hover y clic derecho en avisos
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            propagateComposedEvents: true
                            onEntered: if (porPantalla.esAvisoAqui) raiz.avisoHover = true
                            onExited: if (porPantalla.esAvisoAqui) raiz.avisoHover = false
                            onClicked: e => {
                                if (porPantalla.esAvisoAqui && e.button === Qt.RightButton) raiz.quitarAviso();
                                else e.accepted = false;
                            }
                        }

                        // ── A) Modo compacto (reposo / actividad viva / gestos) ──
                        Item {
                            id: compactWrap
                            anchors.fill: parent
                            opacity: pildora.entrada
                            visible: !porPantalla.esExpandidaAqui && !porPantalla.esAvisoAqui

                            Timer {
                                id: hoverPeekTimer
                                interval: 420
                                onTriggered: {
                                    if (TemaBarra.hoverAbrir && !raiz.expandida && !raiz.avisoVisible) {
                                        raiz.abrirHub(porPantalla.nombreMon, "ahora", true);
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onEntered: if (TemaBarra.hoverAbrir) hoverPeekTimer.restart()
                                onExited: hoverPeekTimer.stop()
                                onClicked: e => {
                                    hoverPeekTimer.stop();
                                    if (e.button === Qt.RightButton) raiz.abrirHub(porPantalla.nombreMon, "calendario", false);
                                    else raiz.abrirHub(porPantalla.nombreMon, "ahora", false);
                                }
                                onWheel: w => {
                                    // Scroll horizontal (touchpad 2 dedos): pista siguiente/anterior
                                    if (Math.abs(w.angleDelta.x) > Math.abs(w.angleDelta.y) && Math.abs(w.angleDelta.x) >= 15) {
                                        if (!swipeCooldown.running && EstadoSistema.player) {
                                            if (w.angleDelta.x < 0) EstadoSistema.player.next();
                                            else EstadoSistema.player.previous();
                                            swipeCooldown.restart();
                                        }
                                        return;
                                    }
                                    // Scroll vertical abajo: desplegar Isla; arriba: ajustar volumen
                                    if (w.angleDelta.y < -15) {
                                        raiz.abrirHub(porPantalla.nombreMon, "ahora", true);
                                    } else if (w.angleDelta.y > 15) {
                                        Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/Volume.sh", "--inc"]);
                                    }
                                }
                            }

                            Row {
                                id: dropPrompt
                                visible: dropArea.containsDrag
                                anchors.centerIn: parent
                                spacing: 8
                                IIco { anchors.verticalCenter: parent.verticalCenter; text: "\uf08d"; font.pixelSize: 12; color: TemaBarra.c.acento }
                                ITxt { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.bold: true; color: TemaBarra.c.acento; text: TemaBarra.t("Soltar en Estante", "Drop to Shelf") }
                            }

                            Row {
                                id: compactContent
                                visible: !dropArea.containsDrag
                                anchors.centerIn: parent
                                spacing: 9
                                ITxt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.family: TemaBarra.serif
                                    font.pixelSize: 19
                                    text: EstadoSistema.horaTxt
                                }
                                ITxt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.pixelSize: 11
                                    color: TemaBarra.textoIsla2
                                    text: EstadoSistema.fechaCorta
                                }
                                ITxt {
                                    visible: TemaBarra.climaEnBarra && Boolean(EstadoSistema.clima && EstadoSistema.clima.temp)
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.pixelSize: 11
                                    color: TemaBarra.textoIsla2
                                    text: (raiz.actPrincipal === "" && EstadoSistema.clima && EstadoSistema.clima.icono
                                        ? (EstadoSistema.clima.icono + " ") : "")
                                        + (EstadoSistema.clima && EstadoSistema.clima.temp ? EstadoSistema.clima.temp : "")
                                }
                                Rectangle {
                                    visible: raiz.actPrincipal !== ""
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 1; height: 12
                                    color: Qt.alpha(TemaBarra.textoIsla, 0.16)
                                }
                                ChipActividad {
                                    visible: raiz.actPrincipal !== ""
                                    anchors.verticalCenter: parent.verticalCenter
                                    kind: raiz.actPrincipal
                                }
                            }
                        }

                        // ── B) Modo aviso (morph de prioridad) ──
                        Item {
                            id: avisoContent
                            anchors.fill: parent
                            opacity: pildora.entrada
                            visible: porPantalla.esAvisoAqui
                            implicitWidth: pildora.aTipo === "musica" ? avMus.implicitWidth
                                : pildora.aTipo === "reloj" ? avRel.implicitWidth
                                : pildora.aTipo === "grabacion" ? avRec.implicitWidth
                                : pildora.aTipo === "estado" ? avEst.implicitWidth
                                : avBar.implicitWidth

                            Row {
                                id: avBar
                                visible: pildora.aTipo === "volumen" || pildora.aTipo === "brillo"
                                anchors.centerIn: parent
                                spacing: 12
                                // Un latido al llegar a 0 o a 100: ya no hay más
                                Connections {
                                    target: raiz
                                    function onVolumenAlTope() { if (porPantalla.esAvisoAqui && !TemaBarra.ahorro) latido.restart(); }
                                }
                                SequentialAnimation {
                                    id: latido
                                    NumberAnimation { target: avBar; property: "scale"; to: 1.05; duration: 90; easing.type: Easing.OutCubic }
                                    NumberAnimation { target: avBar; property: "scale"; to: 1; duration: 240; easing.type: Easing.OutCubic }
                                }
                                Item {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22; height: 22
                                    IIco {
                                        anchors.centerIn: parent
                                        font.pixelSize: 16
                                        color: pildora.aMudo ? TemaBarra.tenueIsla : TemaBarra.c.acento
                                        text: pildora.aTipo === "brillo" ? raiz.g(0xF00E0)
                                            : pildora.aMudo ? raiz.g(0xF075F) : raiz.g(0xF057E)
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: pildora.aTipo === "volumen"
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            raiz.volLocal = -1;
                                            Quickshell.execDetached(["pamixer", "-t"]);
                                            EstadoSistema.refrescar();
                                            raiz.programarAvisoTimer();
                                        }
                                    }
                                }
                                Item {
                                    id: avSlider
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 158; height: 18
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width; height: 6; radius: 3
                                        color: Qt.alpha(TemaBarra.textoIsla, 0.16)
                                        Rectangle {
                                            height: parent.height; radius: 3
                                            width: pildora.aMudo ? 0 : parent.width * Math.max(0, Math.min(100, pildora.aNivel)) / 100
                                            color: TemaBarra.c.acento
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        function setVal(px, fin) {
                                            const min = pildora.aTipo === "brillo" ? 5 : 0;
                                            const v = Math.max(min, Math.min(100, Math.round(px / avSlider.width * 100)));
                                            if (pildora.aTipo === "volumen") {
                                                raiz.volLocal = v;
                                                if (fin) Quickshell.execDetached(["pamixer", "--set-volume", String(v)]);
                                            } else {
                                                raiz.briLocal = v;
                                                if (fin) Quickshell.execDetached(["brightnessctl", "set", v + "%"]);
                                            }
                                            if (fin) EstadoSistema.refrescar();
                                        }
                                        onPressed: e => setVal(e.x, false)
                                        onPositionChanged: e => { if (pressed) setVal(e.x, false); }
                                        onReleased: e => { setVal(e.x, true); raiz.programarAvisoTimer(); }
                                    }
                                }
                                ITxt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 38
                                    horizontalAlignment: Text.AlignRight
                                    font.pixelSize: 13
                                    font.bold: true
                                    text: pildora.aMudo ? TemaBarra.t("Mudo", "Mute") : pildora.aNivel + "%"
                                }
                            }

                            Row {
                                id: avMus
                                visible: pildora.aTipo === "musica"
                                anchors.centerIn: parent
                                spacing: 11
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 34; height: 34; radius: 9
                                    color: TemaBarra.cajaIsla
                                    clip: true
                                    Image {
                                        id: avArt
                                        anchors.fill: parent
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true; cache: false
                                        sourceSize.width: 68; sourceSize.height: 68
                                        readonly property string u: raiz.avisoDatos && raiz.avisoDatos.imagen ? String(raiz.avisoDatos.imagen) : ""
                                        source: (porPantalla.esAvisoAqui && pildora.aTipo === "musica" && u !== "") ? (u.startsWith("/") ? "file://" + u : u) : ""
                                        visible: status === Image.Ready
                                    }
                                    IIco {
                                        anchors.centerIn: parent
                                        visible: avArt.status !== Image.Ready
                                        text: raiz.g(0xF075A)
                                        color: TemaBarra.c.acento
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: raiz.abrirHub(porPantalla.nombreMon, "ahora", true)
                                    }
                                }
                                Item {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: avMusCol.width
                                    height: avMusCol.implicitHeight
                                    Column {
                                        id: avMusCol
                                        width: Math.min(200, Math.max(avMt.implicitWidth, avMa.implicitWidth))
                                        ITxt {
                                            id: avMt; width: parent.width; font.pixelSize: 13; font.bold: true
                                            text: raiz.avisoDatos ? String(raiz.avisoDatos.titulo || "") : ""
                                        }
                                        ITxt {
                                            id: avMa; width: parent.width; font.pixelSize: 11; color: TemaBarra.textoIsla2
                                            text: raiz.avisoDatos ? String(raiz.avisoDatos.artista || "") : ""
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: raiz.abrirHub(porPantalla.nombreMon, "ahora", true)
                                    }
                                }
                                IslaBtn {
                                    anchors.verticalCenter: parent.verticalCenter
                                    tam: 28
                                    icono: (raiz.avisoDatos && raiz.avisoDatos.estado === "Playing") ? raiz.g(0xF03E4) : raiz.g(0xF040A)
                                    onPulsado: Quickshell.execDetached(["playerctl", "play-pause"])
                                }
                            }

                            Row {
                                id: avRel
                                visible: pildora.aTipo === "reloj"
                                anchors.centerIn: parent
                                spacing: 11
                                IIco { anchors.verticalCenter: parent.verticalCenter; text: raiz.g(0xF051B); font.pixelSize: 16; color: TemaBarra.c.acento }
                                Item {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: avRelCol.width; height: avRelCol.implicitHeight
                                    Column {
                                        id: avRelCol
                                        width: Math.min(240, Math.max(avRt.implicitWidth, avRx.implicitWidth))
                                        ITxt { id: avRt; width: parent.width; font.pixelSize: 13; font.bold: true; text: raiz.avisoDatos ? String(raiz.avisoDatos.titulo || "") : "" }
                                        ITxt { id: avRx; visible: text !== ""; width: parent.width; font.pixelSize: 11; color: TemaBarra.textoIsla2; text: raiz.avisoDatos ? String(raiz.avisoDatos.texto || "") : "" }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.abrirHub(porPantalla.nombreMon, "ahora", true) }
                                }
                            }

                            Row {
                                id: avRec
                                visible: pildora.aTipo === "grabacion"
                                anchors.centerIn: parent
                                spacing: 11
                                Rectangle { visible: pildora.aGrabando; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: TemaBarra.c.alerta }
                                IIco { visible: !pildora.aGrabando; anchors.verticalCenter: parent.verticalCenter; text: raiz.g(0xF012C); font.pixelSize: 16; color: TemaBarra.c.bien || TemaBarra.c.acento }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    ITxt { font.pixelSize: 12; font.bold: true; text: pildora.aGrabando ? TemaBarra.t("Grabando pantalla", "Recording screen") : TemaBarra.t("Grabación guardada", "Recording saved") }
                                    ITxt {
                                        visible: !pildora.aGrabando && Boolean(raiz.avisoDatos && raiz.avisoDatos.archivo)
                                        width: Math.min(220, implicitWidth); elide: Text.ElideMiddle; font.pixelSize: 11; color: TemaBarra.textoIsla2
                                        text: raiz.avisoDatos ? String(raiz.avisoDatos.archivo || "") : ""
                                    }
                                }
                                IslaBtn {
                                    visible: pildora.aGrabando; anchors.verticalCenter: parent.verticalCenter; tam: 26; peligro: true
                                    texto: TemaBarra.t("Detener", "Stop")
                                    onPulsado: { Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenRecord.sh"]); raiz.quitarAviso(); }
                                }
                            }

                            Row {
                                id: avEst
                                visible: pildora.aTipo === "estado"
                                anchors.centerIn: parent
                                spacing: 11
                                IIco {
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.pixelSize: 16; color: TemaBarra.c.acento
                                    text: (raiz.avisoDatos && raiz.avisoDatos.icono) ? String(raiz.avisoDatos.icono) : raiz.g(0xF05E0)
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(290, Math.max(avEt.implicitWidth, avEx.implicitWidth))
                                    ITxt { id: avEt; width: parent.width; font.pixelSize: 13; font.bold: true; text: raiz.avisoDatos ? String(raiz.avisoDatos.titulo || "") : "" }
                                    ITxt { id: avEx; visible: text !== ""; width: parent.width; font.pixelSize: 11; color: TemaBarra.textoIsla2; text: raiz.avisoDatos ? String(raiz.avisoDatos.texto || "") : "" }
                                }
                            }
                        }

                        // ── C) Hub horizontal estilo NotchNook (4 pestañas) ──
                        // Un recorte más adentro que las esquinas: mientras la píldora crece, nada asoma por fuera de su curva
                        Item {
                            id: hubRecorte
                            anchors { fill: parent; leftMargin: 10; rightMargin: 10; bottomMargin: 10 }
                            clip: true
                        }
                        ColumnLayout {
                            id: hubCol
                            parent: hubRecorte
                            visible: porPantalla.esExpandidaAqui
                            // Con su ancho final desde el principio: la píldora lo va descubriendo sin reacomodarlo en cada cuadro
                            anchors { top: parent.top; topMargin: TemaBarra.esNotch ? 10 : 12; horizontalCenter: parent.horizontalCenter }
                            width: Math.min(670, islaWin.width - 28) - 24
                            opacity: pildora.entrada
                            spacing: 10

                            // Encabezado compacto (scroll arriba cierra)
                            Item {
                                Layout.fillWidth: true
                                implicitHeight: 26
                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.NoButton
                                    onWheel: w => { if (w.angleDelta.y > 15) raiz.cerrarTodo(); }
                                }
                                RowLayout {
                                    anchors.fill: parent
                                    spacing: 6
                                    Repeater {
                                        model: [
                                            ["ahora", "\uf015", TemaBarra.t("Ahora", "Now")],
                                            ["bandeja", "\uf07b", TemaBarra.t("Bandeja", "Tray")],
                                            ["control", "\uf1de", TemaBarra.t("Control", "Control")],
                                            ["calendario", "\uf073", TemaBarra.t("Calendario", "Calendar")]
                                        ]
                                        Rectangle {
                                            id: tabBtn
                                            required property var modelData
                                            readonly property bool activa: raiz.tabActiva === modelData[0]
                                            implicitWidth: tabRow.implicitWidth + 18
                                            implicitHeight: 26
                                            radius: 13
                                            color: activa ? TemaBarra.c.acento : (tabMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.12) : "transparent")
                                            Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 120 } }
                                            Row {
                                                id: tabRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                IIco {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: tabBtn.modelData[1]
                                                    font.pixelSize: 10
                                                    color: tabBtn.activa ? TemaBarra.c.sobre_acento : TemaBarra.textoIsla2
                                                }
                                                ITxt {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: tabBtn.modelData[2]
                                                    font.pixelSize: 11
                                                    font.bold: tabBtn.activa
                                                    color: tabBtn.activa ? TemaBarra.c.sobre_acento : TemaBarra.textoIsla2
                                                }
                                            }
                                            MouseArea {
                                                id: tabMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: raiz.cambiarTab(tabBtn.modelData[0])
                                            }
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    IslaBtn {
                                        tam: 24; icono: "\uf013"
                                        onPulsado: {
                                            Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/alejo-shell.sh", "personalizar", "abrir"]);
                                            raiz.cerrarTodo();
                                        }
                                    }
                                    IslaBtn { tam: 24; icono: "\uf00d"; onPulsado: raiz.cerrarTodo() }
                                }
                            }

                            // ── Pestaña 1: AHORA (Dashboard horizontal de 3 columnas estilo NotchNook) ──
                            RowLayout {
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "ahora"
                                spacing: 10

                                // Col 1: Mini calendario (tira de 5 días) + Enfoque/Pomodoro
                                CajaHub {
                                    Layout.preferredWidth: 196
                                    Layout.minimumWidth: 196
                                    Layout.maximumWidth: 196
                                    Layout.fillHeight: true
                                    implicitHeight: 156
                                    ColumnLayout {
                                        anchors { fill: parent; margins: 11 }
                                        spacing: 8
                                        RowLayout {
                                            Layout.fillWidth: true
                                            ITxt {
                                                Layout.fillWidth: true
                                                font.family: TemaBarra.serif; font.pixelSize: 19
                                                text: TemaBarra.meses[EstadoSistema.ahora.getMonth()].slice(0, 3) + " " + EstadoSistema.ahora.getDate()
                                            }
                                            ITxt {
                                                visible: Boolean(EstadoSistema.clima && EstadoSistema.clima.temp)
                                                font.pixelSize: 12; color: TemaBarra.textoIsla2
                                                text: (EstadoSistema.clima && EstadoSistema.clima.icono ? EstadoSistema.clima.icono + " " : "")
                                                    + (EstadoSistema.clima && EstadoSistema.clima.temp ? EstadoSistema.clima.temp : "")
                                            }
                                        }
                                        // Tira horizontal de 5 días (hoy - 2 .. hoy + 2)
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 3
                                            Repeater {
                                                model: [-2, -1, 0, 1, 2]
                                                Item {
                                                    id: dChip
                                                    required property int modelData
                                                    readonly property date d: new Date(EstadoSistema.ahora.getFullYear(), EstadoSistema.ahora.getMonth(), EstadoSistema.ahora.getDate() + modelData)
                                                    readonly property string iso: raiz.isoFecha(d)
                                                    readonly property bool esHoy: modelData === 0
                                                    Layout.fillWidth: true; Layout.preferredWidth: 1
                                                    implicitHeight: 44
                                                    Rectangle {
                                                        anchors.fill: parent; radius: 10
                                                        color: dChip.esHoy ? TemaBarra.c.acento
                                                            : (dChipMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.10) : Qt.alpha(TemaBarra.textoIsla, 0.04))
                                                    }
                                                    Column {
                                                        anchors.centerIn: parent; spacing: 1
                                                        ITxt {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            font.pixelSize: 9; font.bold: true
                                                            color: dChip.esHoy ? TemaBarra.c.sobre_acento : TemaBarra.tenueIsla
                                                            text: TemaBarra.diasCortos[dChip.d.getDay()].slice(0, 2).toUpperCase()
                                                        }
                                                        ITxt {
                                                            anchors.horizontalCenter: parent.horizontalCenter
                                                            font.pixelSize: 13; font.bold: dChip.esHoy
                                                            color: dChip.esHoy ? TemaBarra.c.sobre_acento : TemaBarra.textoIsla
                                                            text: String(dChip.d.getDate())
                                                        }
                                                    }
                                                    Rectangle {
                                                        visible: Boolean(TemaBarra.notas[dChip.iso])
                                                        width: 4; height: 4; radius: 2
                                                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
                                                        color: dChip.esHoy ? TemaBarra.c.sobre_acento : TemaBarra.c.acento
                                                    }
                                                    MouseArea {
                                                        id: dChipMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                        onClicked: { raiz.calElegido = dChip.iso; raiz.cambiarTab("calendario"); }
                                                    }
                                                }
                                            }
                                        }
                                        Item { Layout.fillHeight: true }
                                        // Pomodoro activo o inicio rápido
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: TemaBarra.relojHay
                                            spacing: 5
                                            ITxt {
                                                font.family: TemaBarra.serif; font.pixelSize: 22
                                                color: TemaBarra.relojPausado ? TemaBarra.textoIsla2 : TemaBarra.c.acento
                                                text: TemaBarra.relojTexto(TemaBarra.relojSegundos)
                                            }
                                            Item { Layout.fillWidth: true }
                                            IslaBtn { tam: 24; acento: true; icono: TemaBarra.relojPausado ? "\uf04b" : "\uf04c"; onPulsado: TemaBarra.mandarReloj(["alternar"]) }
                                            IslaBtn { tam: 24; peligro: true; icono: "\uf04d"; onPulsado: TemaBarra.mandarReloj(["detener"]) }
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: !TemaBarra.relojHay
                                            spacing: 4
                                            IslaBtn { Layout.fillWidth: true; tam: 24; texto: "25m"; tip: TemaBarra.t("Pomodoro 25 min", "25 min Pomodoro"); onPulsado: TemaBarra.mandarReloj(["empezar", "pomodoro", "25", "Pomodoro"]) }
                                            IslaBtn { Layout.fillWidth: true; tam: 24; texto: "10m"; tip: TemaBarra.t("Descanso 10 min", "10 min break"); onPulsado: TemaBarra.mandarReloj(["empezar", "temporizador", "10", TemaBarra.t("Descanso", "Break")]) }
                                            IslaBtn { tam: 24; icono: "\uf017"; tip: TemaBarra.t("Cronómetro", "Stopwatch"); onPulsado: TemaBarra.mandarReloj(["cronometro"]) }
                                        }
                                    }
                                }

                                // Col 2: Espejo de cámara bajo demanda + herramientas rápidas (Grabar · Captura · OCR)
                                ColumnLayout {
                                    Layout.preferredWidth: 154
                                    Layout.minimumWidth: 154
                                    Layout.maximumWidth: 154
                                    Layout.fillHeight: true
                                    spacing: 8
                                    ClippingRectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        Layout.minimumHeight: 112
                                        radius: 15
                                        color: TemaBarra.cajaIsla
                                        border.width: 1
                                        border.color: raiz.espejoActivo ? TemaBarra.c.acento : TemaBarra.bordeCajaIsla

                                        Loader {
                                            id: espejoLoader
                                            anchors.fill: parent
                                            active: raiz.espejoActivo && porPantalla.esExpandidaAqui && raiz.tabActiva === "ahora"
                                            source: active ? "EspejoCam.qml" : ""
                                        }

                                        Column {
                                            anchors.centerIn: parent
                                            visible: !raiz.espejoActivo || espejoLoader.status === Loader.Error
                                            spacing: 4
                                            IIco {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: espejoLoader.status === Loader.Error ? "\uf071" : "\uf03d"
                                                font.pixelSize: 22
                                                color: TemaBarra.textoIsla2
                                            }
                                            ITxt {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                font.pixelSize: 11; color: TemaBarra.textoIsla2
                                                text: espejoLoader.status === Loader.Error
                                                    ? TemaBarra.t("Sin cámara", "No camera")
                                                    : TemaBarra.t("Espejo", "Mirror")
                                            }
                                        }

                                        // Indicador mínimo cuando está encendido
                                        Rectangle {
                                            visible: raiz.espejoActivo && espejoLoader.status === Loader.Ready
                                            anchors { top: parent.top; right: parent.right; margins: 6 }
                                            width: 20; height: 20; radius: 10
                                            color: Qt.alpha("#000000", 0.55)
                                            IIco { anchors.centerIn: parent; text: "\uf00d"; font.pixelSize: 10; color: "#ffffff" }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: raiz.espejoActivo = !raiz.espejoActivo
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        IslaBtn {
                                            Layout.fillWidth: true; tam: 30
                                            peligro: EstadoSistema.grabando
                                            icono: EstadoSistema.grabando ? "\uf04d" : "\uf111"
                                            texto: EstadoSistema.grabando ? TemaBarra.mmss(EstadoSistema.recSeg) : ""
                                            tip: EstadoSistema.grabando ? TemaBarra.t("Detener grabación", "Stop recording") : TemaBarra.t("Grabar pantalla", "Record screen")
                                            onPulsado: { Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenRecord.sh"]); raiz.cerrarTodo(); }
                                        }
                                        IslaBtn {
                                            Layout.fillWidth: true; tam: 30; icono: "\uf030"
                                            tip: TemaBarra.t("Captura de área (clic der.: anotar)", "Area screenshot (right-click: annotate)")
                                            onPulsado: {
                                                raiz.cerrarTodo();
                                                Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/sonido-ui.sh", "captura"]);
                                                Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenShot.sh", "--area"]);
                                            }
                                            onClicDer: {
                                                raiz.cerrarTodo();
                                                Quickshell.execDetached(["sh", "-c", "command -v swappy >/dev/null 2>&1 && grim -g \"$(slurp)\" - | swappy -f - || exec \"$1/hypr/scripts/ScreenShot.sh\" --area", "_", TemaBarra.cfg]);
                                            }
                                        }
                                        IslaBtn {
                                            Layout.fillWidth: true; tam: 30; icono: "\uf06e"
                                            tip: TemaBarra.t("Extraer texto (OCR)", "Extract text (OCR)")
                                            onPulsado: { raiz.cerrarTodo(); Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenOCR.sh"]); }
                                        }
                                        IslaBtn {
                                            visible: EstadoSistema.notifCount > 0
                                            tam: 30; acento: true; icono: "\uf0f3"; texto: String(EstadoSistema.notifCount)
                                            tip: TemaBarra.t("Notificaciones", "Notifications")
                                            onPulsado: { Quickshell.execDetached(["swaync-client", "-t", "-sw"]); raiz.cerrarTodo(); }
                                        }
                                    }
                                }

                                // Col 3: Reproductor de música (o Mundo de Remanso si no suena nada)
                                CajaHub {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 200
                                    Layout.fillHeight: true
                                    implicitHeight: 156

                                    ColumnLayout {
                                        anchors { fill: parent; margins: 12 }
                                        spacing: 8

                                        // Mundo cuando no hay reproductor
                                        ColumnLayout {
                                            Layout.fillWidth: true; Layout.fillHeight: true
                                            visible: !EstadoSistema.player
                                            Item { Layout.fillHeight: true }
                                            ITxt {
                                                Layout.fillWidth: true
                                                font.family: TemaBarra.serif; font.italic: true; font.pixelSize: 25
                                                text: TemaBarra.mundo ? TemaBarra.mundo.nombre : TemaBarra.t("Todo en calma", "All is calm")
                                            }
                                            ITxt {
                                                Layout.fillWidth: true
                                                font.family: TemaBarra.serif; font.pixelSize: 15
                                                color: TemaBarra.textoIsla2
                                                wrapMode: Text.Wrap; maximumLineCount: 2
                                                text: TemaBarra.mundo ? TemaBarra.mundo.frase : TemaBarra.t("No suena nada ahora mismo.", "Nothing is playing right now.")
                                            }
                                            Item { Layout.fillHeight: true }
                                        }

                                        // Selector de reproductor si hay >1
                                        Row {
                                            visible: EstadoSistema.players.length > 1
                                            spacing: 5
                                            Repeater {
                                                model: EstadoSistema.players
                                                Rectangle {
                                                    id: plPill
                                                    required property var modelData
                                                    required property int index
                                                    readonly property bool sel: EstadoSistema.player === modelData
                                                    width: Math.min(130, plLbl.implicitWidth + 12); height: 18; radius: 9
                                                    color: sel ? Qt.alpha(TemaBarra.c.acento, 0.28) : Qt.alpha(TemaBarra.textoIsla, 0.08)
                                                    ITxt {
                                                        id: plLbl; anchors.centerIn: parent; width: Math.min(118, implicitWidth); font.pixelSize: 10
                                                        color: plPill.sel ? TemaBarra.c.acento : TemaBarra.textoIsla2
                                                        text: raiz.etiquetaReproductor(plPill.modelData, plPill.index)
                                                    }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.elegirReproductor(plPill.index) }
                                                }
                                            }
                                        }

                                        // Reproductor activo
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: Boolean(EstadoSistema.player)
                                            spacing: 11
                                            ClippingRectangle {
                                                implicitWidth: 62; implicitHeight: 62; radius: 12
                                                color: Qt.alpha(TemaBarra.textoIsla, 0.08)
                                                IIco { anchors.centerIn: parent; text: "\uf001"; font.pixelSize: 22; color: TemaBarra.tenueIsla }
                                                Image {
                                                    anchors.fill: parent; fillMode: Image.PreserveAspectCrop
                                                    asynchronous: true; cache: false
                                                    sourceSize.width: 124; sourceSize.height: 124
                                                    source: EstadoSistema.player && EstadoSistema.player.trackArtUrl ? String(EstadoSistema.player.trackArtUrl) : ""
                                                }
                                                // La portada lleva a la ventana donde suena
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: if (EstadoSistema.irAlReproductor()) raiz.cerrarTodo()
                                                }
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true; spacing: 2
                                                ITxt {
                                                    Layout.fillWidth: true
                                                    font.family: TemaBarra.serif; font.pixelSize: 21
                                                    text: EstadoSistema.player ? (EstadoSistema.player.trackTitle || TemaBarra.t("Sin título", "Untitled")) : ""
                                                }
                                                ITxt {
                                                    Layout.fillWidth: true; font.pixelSize: 11; color: TemaBarra.textoIsla2
                                                    text: EstadoSistema.player ? (EstadoSistema.player.trackArtist || EstadoSistema.player.identity || "") : ""
                                                }
                                                RowLayout {
                                                    spacing: 7
                                                    IslaBtn { tam: 26; icono: raiz.g(0xF04AE); activo: Boolean(EstadoSistema.player && EstadoSistema.player.canGoPrevious); onPulsado: if (EstadoSistema.player) EstadoSistema.player.previous() }
                                                    IslaBtn { tam: 32; acento: true; icono: (EstadoSistema.player && EstadoSistema.player.isPlaying) ? raiz.g(0xF03E4) : raiz.g(0xF040A); activo: Boolean(EstadoSistema.player && EstadoSistema.player.canTogglePlaying); onPulsado: if (EstadoSistema.player) EstadoSistema.player.togglePlaying() }
                                                    IslaBtn { tam: 26; icono: raiz.g(0xF04AD); activo: Boolean(EstadoSistema.player && EstadoSistema.player.canGoNext); onPulsado: if (EstadoSistema.player) EstadoSistema.player.next() }
                                                    IslaBtn { tam: 26; acento: EstadoSistema.letrasActivas; icono: "\uf001"; tip: TemaBarra.t("Letras sincronizadas", "Synced lyrics"); onPulsado: EstadoSistema.toggleLetras() }
                                                }
                                            }
                                        }

                                        Item { Layout.fillHeight: true; visible: Boolean(EstadoSistema.player) && !EstadoSistema.letrasActivas }

                                        // Letras sincronizadas bajo demanda (lrclib.net)
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            visible: EstadoSistema.letrasActivas && Boolean(EstadoSistema.player)
                                            spacing: 1
                                            readonly property int idxLinea: {
                                                const ls = EstadoSistema.letrasLineas;
                                                if (!ls || ls.length === 0) return -1;
                                                if (ls[0].t < 0) return 0;
                                                const pos = EstadoSistema.player ? Number(EstadoSistema.player.position || 0) : 0;
                                                let cur = 0;
                                                for (let i = 0; i < ls.length; i++) {
                                                    if (ls[i].t <= pos) cur = i;
                                                    else break;
                                                }
                                                return cur;
                                            }
                                            ITxt {
                                                Layout.fillWidth: true
                                                font.pixelSize: 11
                                                font.bold: EstadoSistema.letrasEstado === "ok"
                                                color: EstadoSistema.letrasEstado === "ok" ? TemaBarra.c.acento : TemaBarra.tenueIsla
                                                text: EstadoSistema.letrasEstado === "buscando" ? TemaBarra.t("Buscando letra…", "Searching lyrics…")
                                                    : (EstadoSistema.letrasEstado === "ok" && parent.idxLinea >= 0) ? String(EstadoSistema.letrasLineas[parent.idxLinea].txt || "")
                                                    : TemaBarra.t("Sin letra sincronizada", "No synced lyrics found")
                                            }
                                            ITxt {
                                                Layout.fillWidth: true
                                                visible: EstadoSistema.letrasEstado === "ok" && parent.idxLinea >= 0 && (parent.idxLinea + 1) < EstadoSistema.letrasLineas.length
                                                font.pixelSize: 10
                                                color: TemaBarra.textoIsla2
                                                text: (parent.idxLinea >= 0 && (parent.idxLinea + 1) < EstadoSistema.letrasLineas.length) ? String(EstadoSistema.letrasLineas[parent.idxLinea + 1].txt || "") : ""
                                            }
                                        }

                                        // Seek bar interactiva
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            visible: Boolean(EstadoSistema.player && EstadoSistema.player.positionSupported && EstadoSistema.player.length > 0)
                                            spacing: 2
                                            Item {
                                                id: seekBar
                                                Layout.fillWidth: true; implicitHeight: 12
                                                property real arrastre: -1   // de 0 a 1 mientras se arrastra; -1 si no
                                                readonly property real avance: arrastre >= 0 ? arrastre
                                                    : (EstadoSistema.player && EstadoSistema.player.length > 0)
                                                        ? Math.max(0, Math.min(1, EstadoSistema.player.position / EstadoSistema.player.length)) : 0
                                                Rectangle {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width; height: seekMa.containsMouse || seekMa.pressed ? 6 : 4; radius: height / 2
                                                    color: Qt.alpha(TemaBarra.textoIsla, 0.16)
                                                    Rectangle {
                                                        height: parent.height; radius: height / 2; color: TemaBarra.c.acento
                                                        width: parent.width * seekBar.avance
                                                    }
                                                }
                                                MouseArea {
                                                    id: seekMa
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    preventStealing: true
                                                    enabled: Boolean(EstadoSistema.player && EstadoSistema.player.canSeek && EstadoSistema.player.length > 0)
                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                    function lugar(x) { return Math.max(0, Math.min(1, x / Math.max(1, seekBar.width))); }
                                                    onPressed: e => seekBar.arrastre = lugar(e.x)
                                                    onPositionChanged: e => { if (pressed) seekBar.arrastre = lugar(e.x); }
                                                    onCanceled: seekBar.arrastre = -1
                                                    onReleased: e => {
                                                        const p = EstadoSistema.player;
                                                        if (p && p.canSeek && p.length > 0) p.seek(lugar(e.x) * p.length - p.position);
                                                        seekBar.arrastre = -1;
                                                    }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                ITxt { font.pixelSize: 10; color: TemaBarra.tenueIsla; text: EstadoSistema.player ? TemaBarra.mmss(seekBar.arrastre >= 0 ? seekBar.arrastre * EstadoSistema.player.length : EstadoSistema.player.position) : "0:00" }
                                                Item { Layout.fillWidth: true }
                                                ITxt { font.pixelSize: 10; color: TemaBarra.tenueIsla; text: EstadoSistema.player ? TemaBarra.mmss(EstadoSistema.player.length) : "0:00" }
                                            }
                                        }
                                    }
                                }
                            }

                            // ── Pestaña 2: BANDEJA (Estante visual con miniaturas + Ctrl+V como archivo) ──
                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "bandeja"
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    ITxt { font.bold: true; color: TemaBarra.textoIsla; text: TemaBarra.t("Estante de archivos", "File Tray") }
                                    ITxt { Layout.fillWidth: true; font.pixelSize: 11; color: TemaBarra.tenueIsla; text: TemaBarra.t(" · Clic copia (Ctrl+V pega archivos)", " · Click copies (Ctrl+V pastes files)") }
                                    IslaBtn { tam: 24; acento: true; icono: "\uf08d"; texto: TemaBarra.t("Fijar portapapeles", "Pin clipboard"); onPulsado: EstadoSistema.fijarPortapapeles() }
                                }

                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: 104
                                    ITxt {
                                        anchors.centerIn: parent
                                        visible: EstadoSistema.shelfItems.length === 0
                                        color: TemaBarra.tenueIsla; font.pixelSize: 12
                                        text: TemaBarra.t("Arrastra fotos, PDFs o enlaces a la Isla — o pulsa «Fijar portapapeles».", "Drop photos, PDFs or links onto the Island — or click Pin clipboard.")
                                    }
                                    Flickable {
                                        id: trayFlick
                                        anchors { fill: parent; margins: 6 }
                                        visible: EstadoSistema.shelfItems.length > 0
                                        contentWidth: trayCardsRow.implicitWidth
                                        contentHeight: height
                                        clip: true
                                        flickableDirection: Flickable.HorizontalFlick
                                        WheelHandler {
                                            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                            onWheel: e => {
                                                const d = e.angleDelta.y !== 0 ? e.angleDelta.y : e.angleDelta.x;
                                                const maxX = Math.max(0, trayFlick.contentWidth - trayFlick.width);
                                                trayFlick.contentX = Math.max(0, Math.min(maxX, trayFlick.contentX - d * 0.6));
                                            }
                                        }
                                        Row {
                                            id: trayCardsRow
                                            spacing: 8
                                            Repeater {
                                                model: EstadoSistema.shelfItems
                                                Rectangle {
                                                    id: tCard
                                                    required property var modelData
                                                    width: 106; height: 90; radius: 13
                                                    color: tCardMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.12) : Qt.alpha(TemaBarra.textoIsla, 0.05)
                                                    border.width: 1; border.color: tCardMa.containsMouse ? TemaBarra.c.acento : Qt.alpha(TemaBarra.textoIsla, 0.10)
                                                    clip: true

                                                    // Área de miniatura o icono grande
                                                    ClippingRectangle {
                                                        x: 6; y: 6; width: parent.width - 12; height: 54; radius: 9
                                                        color: Qt.alpha(TemaBarra.textoIsla, 0.07)
                                                        Image {
                                                            anchors.fill: parent
                                                            visible: Boolean(tCard.modelData.esImg && tCard.modelData.ruta)
                                                            source: tCard.modelData.esImg && tCard.modelData.ruta ? ("file://" + tCard.modelData.ruta) : ""
                                                            fillMode: Image.PreserveAspectCrop
                                                            sourceSize: Qt.size(96, 96)
                                                            asynchronous: true; cache: false
                                                        }
                                                        IIco {
                                                            anchors.centerIn: parent
                                                            visible: !tCard.modelData.esImg
                                                            font.pixelSize: 22
                                                            color: tCard.modelData.ruta ? TemaBarra.c.acento : TemaBarra.textoIsla2
                                                            text: tCard.modelData.esDir ? "\uf07b"
                                                                : tCard.modelData.ext === "pdf" ? "\uf1c1"
                                                                : tCard.modelData.ext === "url" ? "\uf0c1"
                                                                : tCard.modelData.ruta ? "\uf15b" : "\uf0f6"
                                                        }
                                                    }

                                                    ITxt {
                                                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 7; rightMargin: 7; bottomMargin: 7 }
                                                        font.pixelSize: 10; horizontalAlignment: Text.AlignHCenter
                                                        text: String(tCard.modelData.nombre || tCard.modelData.texto || "")
                                                    }

                                                    MouseArea {
                                                        id: tCardMa; anchors.fill: parent; hoverEnabled: true
                                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: e => {
                                                            if (e.button === Qt.RightButton && tCard.modelData.ruta) {
                                                                EstadoSistema.abrirRuta(tCard.modelData.ruta);
                                                            } else {
                                                                if (tCard.modelData.ruta && String(tCard.modelData.ruta).indexOf("/") === 0) {
                                                                    EstadoSistema.copiarArchivo(tCard.modelData.ruta);
                                                                } else {
                                                                    EstadoSistema.copiarTexto(tCard.modelData.texto);
                                                                }
                                                                raiz.copiadoId = String(tCard.modelData.id);
                                                                copiadoTimer.restart();
                                                                Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/sonido-ui.sh", "clic"]);
                                                            }
                                                        }
                                                    }

                                                    // Confirmación breve al copiar
                                                    Rectangle {
                                                        visible: raiz.copiadoId === String(tCard.modelData.id)
                                                        anchors.centerIn: parent
                                                        width: copLbl.implicitWidth + 14; height: 22; radius: 11
                                                        color: TemaBarra.c.acento
                                                        ITxt {
                                                            id: copLbl; anchors.centerIn: parent
                                                            font.pixelSize: 10; font.bold: true; color: TemaBarra.c.sobre_acento
                                                            text: "\uf00c " + TemaBarra.t("Copiado", "Copied")
                                                        }
                                                    }

                                                    // Botón quitar en la esquina superior derecha al pasar el mouse
                                                    Rectangle {
                                                        visible: tCardMa.containsMouse || delMa.containsMouse
                                                        anchors { top: parent.top; right: parent.right; margins: 4 }
                                                        width: 18; height: 18; radius: 9
                                                        color: Qt.alpha("#000000", 0.65)
                                                        IIco { anchors.centerIn: parent; text: "\uf00d"; font.pixelSize: 9; color: "#ffffff" }
                                                        MouseArea { id: delMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.quitarShelf(tCard.modelData.id) }
                                                    }

                                                    ToolTip.visible: tCardMa.containsMouse && !delMa.containsMouse
                                                    ToolTip.delay: 450
                                                    ToolTip.text: String(tCard.modelData.ruta || tCard.modelData.texto || "") + "\n" + TemaBarra.t("Clic copia · Clic der. abre", "Click copies · Right-click opens")
                                                }
                                            }
                                        }
                                    }
                                }

                                // Portapapeles reciente en rejilla compacta 2×2
                                RowLayout {
                                    Layout.fillWidth: true
                                    ITxt { Layout.fillWidth: true; font.pixelSize: 11; font.bold: true; color: TemaBarra.textoIsla2; text: TemaBarra.t("Portapapeles reciente", "Recent clipboard") }
                                    IslaBtn { tam: 22; texto: TemaBarra.t("Ver todo", "View all"); onPulsado: { Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ClipManager.sh"]); raiz.cerrarTodo(); } }
                                }
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2; columnSpacing: 6; rowSpacing: 5
                                    Repeater {
                                        model: EstadoSistema.clipItems.slice(0, 4)
                                        Rectangle {
                                            id: clChip; required property var modelData
                                            Layout.fillWidth: true; Layout.preferredWidth: 1
                                            implicitHeight: 28; radius: 9
                                            color: clMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.12) : TemaBarra.cajaIsla
                                            border.width: 1; border.color: TemaBarra.bordeCajaIsla
                                            RowLayout {
                                                anchors { fill: parent; leftMargin: 8; rightMargin: 5 }
                                                spacing: 5
                                                Item {
                                                    Layout.fillWidth: true; Layout.fillHeight: true
                                                    ITxt { anchors.verticalCenter: parent.verticalCenter; width: parent.width; font.pixelSize: 11; color: TemaBarra.textoIsla2; text: String(clChip.modelData.texto || "") }
                                                    MouseArea { id: clMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.copiarClip(clChip.modelData.raw) }
                                                }
                                                IslaBtn { tam: 20; icono: "\uf08d"; onPulsado: EstadoSistema.fijarTexto(clChip.modelData.texto) }
                                            }
                                        }
                                    }
                                }
                            }

                            // ── Pestaña 3: CONTROL (horizontal 2 columnas) ──
                            RowLayout {
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "control"
                                spacing: 10

                                // Columna izquierda: sliders + desplegables + energía + métricas
                                ColumnLayout {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1
                                    spacing: 8
                                    CajaHub {
                                        Layout.fillWidth: true
                                        implicitHeight: slCol.implicitHeight + 14
                                        ColumnLayout {
                                            id: slCol
                                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                                            spacing: 4
                                            SliderRow {
                                                Layout.fillWidth: true
                                                icono: EstadoSistema.mute ? raiz.g(0xF075F) : raiz.g(0xF057E)
                                                mudo: EstadoSistema.mute; valor: EstadoSistema.volumen; iconoClicable: true
                                                onIconoPulsado: EstadoSistema.ejecutarControl(["pamixer", "-t"])
                                                onValorCambiado: (v, fin) => {
                                                    EstadoSistema.volumen = v; EstadoSistema.mute = false;
                                                    if (fin) Quickshell.execDetached(["pamixer", "--set-volume", String(v)]);
                                                }
                                            }
                                            SliderRow {
                                                visible: EstadoSistema.brillo >= 0; Layout.fillWidth: true
                                                icono: raiz.g(0xF00E0); minimo: 5; valor: Math.max(5, EstadoSistema.brillo)
                                                onValorCambiado: (v, fin) => {
                                                    EstadoSistema.brillo = v;
                                                    if (fin) Quickshell.execDetached(["brightnessctl", "set", v + "%"]);
                                                }
                                            }
                                        }
                                    }

                                    // Chips desplegables: Audio · Apps · Wi-Fi · BT
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 5
                                        Repeater {
                                            model: [
                                                ["audio", /bluez|bluetooth/i.test(EstadoSistema.sinkNombre + " " + EstadoSistema.sinkDesc) ? "\uf293" : "\uf028", "Audio ▾"],
                                                ["mixer", "\uf1de", TemaBarra.t("Apps ▾", "Mixer ▾")],
                                                ["wifi", "\uf1eb", "Wi-Fi ▾"],
                                                ["bt", "\uf293", "BT ▾"]
                                            ]
                                            Rectangle {
                                                id: drChip; required property var modelData
                                                readonly property bool abierto: raiz.subPanel === modelData[0]
                                                Layout.fillWidth: true; Layout.preferredWidth: 1
                                                implicitHeight: 26; radius: 13
                                                color: abierto ? Qt.alpha(TemaBarra.c.acento, 0.24) : (drMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.12) : TemaBarra.cajaIsla)
                                                border.width: 1; border.color: abierto ? TemaBarra.c.acento : TemaBarra.bordeCajaIsla
                                                Row {
                                                    anchors.centerIn: parent; spacing: 4
                                                    IIco { anchors.verticalCenter: parent.verticalCenter; text: drChip.modelData[1]; font.pixelSize: 10; color: drChip.abierto ? TemaBarra.c.acento : TemaBarra.textoIsla2 }
                                                    ITxt { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; color: drChip.abierto ? TemaBarra.c.acento : TemaBarra.textoIsla; text: drChip.modelData[2] }
                                                }
                                                MouseArea {
                                                    id: drMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        const k = drChip.modelData[0];
                                                        if (raiz.subPanel === k) raiz.subPanel = "";
                                                        else {
                                                            raiz.subPanel = k;
                                                            if (k === "audio") EstadoSistema.cargarSinks();
                                                            else if (k === "mixer") EstadoSistema.cargarMixer();
                                                            else if (k === "wifi") EstadoSistema.cargarWifi(false);
                                                            else if (k === "bt") EstadoSistema.cargarBluetooth();
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Lista desplegable inline (Audio / Wi-Fi / BT)
                                    CajaHub {
                                        Layout.fillWidth: true
                                        visible: raiz.subPanel !== ""
                                        implicitHeight: subCol.implicitHeight + 12
                                        ColumnLayout {
                                            id: subCol
                                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 6 }
                                            spacing: 2
                                            Repeater {
                                                model: raiz.subPanel === "audio" ? EstadoSistema.audioSinks : []
                                                Rectangle {
                                                    id: skRow; required property var modelData
                                                    Layout.fillWidth: true; implicitHeight: 26; radius: 8
                                                    color: skRow.modelData.activo ? Qt.alpha(TemaBarra.c.acento, 0.20) : (skMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.09) : "transparent")
                                                    RowLayout {
                                                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                                        spacing: 6
                                                        IIco { font.pixelSize: 11; color: skRow.modelData.activo ? TemaBarra.c.acento : TemaBarra.textoIsla2; text: skRow.modelData.bt ? "\uf293" : "\uf028" }
                                                        ITxt { Layout.fillWidth: true; font.pixelSize: 11; font.bold: Boolean(skRow.modelData.activo); text: String(skRow.modelData.desc || "") }
                                                        IIco { visible: Boolean(skRow.modelData.activo); font.pixelSize: 10; color: TemaBarra.c.acento; text: "\uf00c" }
                                                    }
                                                    MouseArea { id: skMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.elegirSink(skRow.modelData.name) }
                                                }
                                            }
                                            RowLayout {
                                                visible: raiz.subPanel === "wifi"; Layout.fillWidth: true
                                                ITxt { Layout.fillWidth: true; font.pixelSize: 10; color: TemaBarra.tenueIsla; text: EstadoSistema.wifiCargando ? TemaBarra.t("Buscando…", "Scanning…") : TemaBarra.t("Redes", "Networks") }
                                                IslaBtn { tam: 20; icono: "\uf021"; onPulsado: EstadoSistema.cargarWifi(true) }
                                            }
                                            Repeater {
                                                model: raiz.subPanel === "wifi" ? EstadoSistema.wifiRedes : []
                                                Rectangle {
                                                    id: wfRow; required property var modelData
                                                    Layout.fillWidth: true; implicitHeight: 26; radius: 8
                                                    color: wfRow.modelData.activo ? Qt.alpha(TemaBarra.c.acento, 0.20) : (wfMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.09) : "transparent")
                                                    RowLayout {
                                                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                                        spacing: 6
                                                        IIco { font.pixelSize: 11; color: wfRow.modelData.activo ? TemaBarra.c.acento : TemaBarra.textoIsla2; text: "\uf1eb" }
                                                        ITxt { Layout.fillWidth: true; font.pixelSize: 11; font.bold: Boolean(wfRow.modelData.activo); text: String(wfRow.modelData.ssid || "") }
                                                        ITxt { font.pixelSize: 10; color: TemaBarra.tenueIsla; text: wfRow.modelData.sig + "%" }
                                                    }
                                                    MouseArea { id: wfMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.conectarWifi(wfRow.modelData.ssid) }
                                                }
                                            }
                                            Repeater {
                                                model: raiz.subPanel === "bt" ? EstadoSistema.btDispositivos : []
                                                Rectangle {
                                                    id: btRow; required property var modelData
                                                    Layout.fillWidth: true; implicitHeight: 26; radius: 8
                                                    color: btRow.modelData.conectado ? Qt.alpha(TemaBarra.c.acento, 0.20) : (btMa.containsMouse ? Qt.alpha(TemaBarra.textoIsla, 0.09) : "transparent")
                                                    RowLayout {
                                                        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                                        spacing: 6
                                                        IIco { font.pixelSize: 11; color: btRow.modelData.conectado ? TemaBarra.c.acento : TemaBarra.textoIsla2; text: "\uf293" }
                                                        ITxt { Layout.fillWidth: true; font.pixelSize: 11; font.bold: Boolean(btRow.modelData.conectado); text: String(btRow.modelData.nombre || "") }
                                                        ITxt { font.pixelSize: 10; color: btRow.modelData.conectado ? TemaBarra.c.acento : TemaBarra.tenueIsla; text: btRow.modelData.conectado ? TemaBarra.t("Conectado", "On") : TemaBarra.t("Conectar", "Connect") }
                                                    }
                                                    MouseArea { id: btMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.alternarBtDisp(btRow.modelData.mac, btRow.modelData.conectado) }
                                                }
                                            }
                                            ITxt {
                                                visible: raiz.subPanel === "bt" && EstadoSistema.btDispositivos.length === 0
                                                Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 10; color: TemaBarra.tenueIsla
                                                text: TemaBarra.t("Sin dispositivos emparejados.", "No paired devices.")
                                            }
                                            Repeater {
                                                model: raiz.subPanel === "mixer" ? EstadoSistema.appStreams : []
                                                RowLayout {
                                                    id: mxRow; required property var modelData
                                                    Layout.fillWidth: true; spacing: 6
                                                    IslaBtn {
                                                        tam: 22
                                                        icono: mxRow.modelData.mute ? "\uf6a9" : "\uf028"
                                                        peligro: Boolean(mxRow.modelData.mute)
                                                        onPulsado: EstadoSistema.toggleStreamMute(mxRow.modelData.idx)
                                                    }
                                                    ITxt {
                                                        Layout.preferredWidth: 74
                                                        font.pixelSize: 10
                                                        color: mxRow.modelData.mute ? TemaBarra.tenueIsla : TemaBarra.textoIsla
                                                        text: String(mxRow.modelData.app || "App")
                                                    }
                                                    Item {
                                                        id: mxBar
                                                        Layout.fillWidth: true; implicitHeight: 16
                                                        Rectangle {
                                                            anchors.verticalCenter: parent.verticalCenter
                                                            width: parent.width; height: 4; radius: 2
                                                            color: Qt.alpha(TemaBarra.textoIsla, 0.16)
                                                            Rectangle {
                                                                height: 4; radius: 2
                                                                color: mxRow.modelData.mute ? TemaBarra.tenueIsla : TemaBarra.c.acento
                                                                width: parent.width * Math.max(0, Math.min(1, Number(mxRow.modelData.vol || 0) / 100))
                                                            }
                                                        }
                                                        MouseArea {
                                                            anchors.fill: parent
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: e => {
                                                                const pct = Math.max(0, Math.min(100, Math.round((e.x / Math.max(1, mxBar.width)) * 100)));
                                                                EstadoSistema.setStreamVol(mxRow.modelData.idx, pct);
                                                                EstadoSistema.cargarMixer();
                                                            }
                                                        }
                                                    }
                                                    ITxt { Layout.preferredWidth: 28; horizontalAlignment: Text.AlignRight; font.pixelSize: 10; color: TemaBarra.tenueIsla; text: mxRow.modelData.vol + "%" }
                                                }
                                            }
                                            ITxt {
                                                visible: raiz.subPanel === "mixer" && EstadoSistema.appStreams.length === 0
                                                Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 10; color: TemaBarra.tenueIsla
                                                text: TemaBarra.t("Sin apps reproduciendo audio.", "No active audio apps.")
                                            }
                                        }
                                    }

                                    // Perfiles de energía
                                    RowLayout {
                                        Layout.fillWidth: true
                                        visible: EstadoSistema.perfilesDisponibles.length > 0
                                        spacing: 5
                                        Repeater {
                                            model: EstadoSistema.perfilesDisponibles
                                            Rectangle {
                                                id: enPill; required property string modelData
                                                readonly property bool activo: EstadoSistema.perfilEnergia === modelData
                                                Layout.fillWidth: true; Layout.preferredWidth: 1
                                                implicitHeight: 24; radius: 12
                                                color: activo ? Qt.alpha(TemaBarra.c.acento, 0.24) : TemaBarra.cajaIsla
                                                border.width: 1; border.color: activo ? TemaBarra.c.acento : TemaBarra.bordeCajaIsla
                                                ITxt {
                                                    anchors.centerIn: parent; font.pixelSize: 10; font.bold: enPill.activo
                                                    color: enPill.activo ? TemaBarra.c.acento : TemaBarra.textoIsla2
                                                    text: enPill.modelData === "power-saver" ? TemaBarra.t("Eco", "Saver")
                                                        : enPill.modelData === "performance" ? TemaBarra.t("Rendimiento", "Performance")
                                                        : TemaBarra.t("Equilibrado", "Balanced")
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.elegirEnergia(enPill.modelData) }
                                            }
                                        }
                                    }

                                    // Métricas + actualizaciones
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 6
                                        Item {
                                            Layout.fillWidth: true; implicitHeight: 22
                                            ITxt {
                                                anchors.verticalCenter: parent.verticalCenter; width: parent.width; font.pixelSize: 11; color: TemaBarra.tenueIsla
                                                text: "CPU " + Math.round(EstadoSistema.cpu * 100) + "% · RAM " + EstadoSistema.ramTxt
                                                    + (EstadoSistema.temp > 0 ? " · " + EstadoSistema.temp + "°" : "")
                                                    + (EstadoSistema.bateria >= 0 ? " · " + EstadoSistema.bateria + "%" : "")
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["kitty", "-e", "btop"]); raiz.cerrarTodo(); } }
                                        }
                                        IslaBtn {
                                            visible: EstadoSistema.actualizaciones > 0
                                            tam: 22; icono: "\uf019"; texto: String(EstadoSistema.actualizaciones)
                                            onPulsado: { raiz.cerrarTodo(); Quickshell.execDetached(["kitty", "-e", "sh", "-c", "sudo pacman -Syu; echo; read -rp 'Enter...' _"]); }
                                        }
                                    }
                                }

                                // Columna derecha: 6 toggles + 4 ambientes + Fondos/Personalizar
                                ColumnLayout {
                                    Layout.fillWidth: true; Layout.preferredWidth: 1
                                    Layout.alignment: Qt.AlignTop
                                    spacing: 8
                                    GridLayout {
                                        Layout.fillWidth: true; columns: 3; columnSpacing: 5; rowSpacing: 5
                                        ToggleCard { icono: TemaBarra.c.mode === "claro" ? "\uf185" : "\uf186"; texto: TemaBarra.c.mode === "claro" ? TemaBarra.t("Claro", "Light") : TemaBarra.t("Oscuro", "Dark"); encendido: TemaBarra.c.mode === "claro"; onPulsado: EstadoSistema.ejecutarControl([TemaBarra.cfg + "/hypr/UserScripts/wallpaper-theme.py", "--toggle"]) }
                                        ToggleCard { icono: "\uf0eb"; texto: TemaBarra.t("Cálida", "Warm"); encendido: Boolean(EstadoSistema.estadoAmbiente.luz); onPulsado: EstadoSistema.ejecutarControl([TemaBarra.cfg + "/hypr/scripts/Hyprsunset.sh", "toggle"]) }
                                        ToggleCard { icono: "\uf1f6"; texto: TemaBarra.t("Silencio", "DND"); encendido: EstadoSistema.dnd; onPulsado: EstadoSistema.ejecutarControl(["swaync-client", "--toggle-dnd"]) }
                                        ToggleCard { icono: "\uf2c9"; texto: TemaBarra.t("Calor", "Heat"); encendido: Boolean(EstadoSistema.estadoAmbiente.calor); onPulsado: EstadoSistema.ejecutarControl([TemaBarra.alejo, "calor", EstadoSistema.estadoAmbiente.calor ? "apagar" : "encender"]) }
                                        ToggleCard { icono: "\uf1eb"; texto: "Wi-Fi"; encendido: EstadoSistema.wifiOn; onPulsado: EstadoSistema.ejecutarControl(["nmcli", "radio", "wifi", EstadoSistema.wifiOn ? "off" : "on"]) }
                                        ToggleCard { icono: "\uf293"; texto: "BT"; encendido: EstadoSistema.btOn; onPulsado: EstadoSistema.ejecutarControl(["bluetoothctl", "power", EstadoSistema.btOn ? "off" : "on"]) }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 5
                                        Repeater {
                                            model: [["normal", TemaBarra.t("Normal", "Normal")], ["estudio", TemaBarra.t("Estudio", "Study")], ["noche", TemaBarra.t("Noche", "Night")], ["ligero", TemaBarra.t("Ligero", "Light")]]
                                            Rectangle {
                                                id: ambPill; required property var modelData
                                                readonly property bool activo: EstadoSistema.estadoAmbiente.ambiente === modelData[0]
                                                Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 26; radius: 13
                                                color: activo ? TemaBarra.c.acento : TemaBarra.cajaIsla
                                                border.width: activo ? 0 : 1; border.color: TemaBarra.bordeCajaIsla
                                                ITxt { anchors.centerIn: parent; font.pixelSize: 11; font.bold: ambPill.activo; color: ambPill.activo ? TemaBarra.c.sobre_acento : TemaBarra.textoIsla; text: ambPill.modelData[1] }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.ejecutarControl([TemaBarra.alejo, "ambiente", ambPill.modelData[0]]) }
                                            }
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 6
                                        IslaBtn { Layout.fillWidth: true; tam: 28; icono: "\uf03e"; texto: TemaBarra.t("Fondos", "Walls"); onPulsado: { Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/alejo-shell.sh", "fondos", "abrir"]); raiz.cerrarTodo(); } }
                                        IslaBtn { tam: 28; icono: "\uf074"; onPulsado: Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/wallpaper-picker.sh", "random"]) }
                                        IslaBtn { Layout.fillWidth: true; tam: 28; icono: "\uf1de"; texto: TemaBarra.t("Personalizar", "Customize"); onPulsado: { Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/alejo-shell.sh", "personalizar", "abrir"]); raiz.cerrarTodo(); } }
                                    }
                                }
                            }

                            // ── Pestaña 4: CALENDARIO (horizontal 2 columnas) ──
                            RowLayout {
                                id: calTab
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "calendario"
                                spacing: 10
                                property int salto: 0
                                readonly property date mes: new Date(EstadoSistema.ahora.getFullYear(), EstadoSistema.ahora.getMonth() + salto, 1)
                                readonly property int hueco: (mes.getDay() + 6) % 7
                                readonly property string elegido: raiz.calElegido !== "" ? raiz.calElegido : raiz.isoFecha(EstadoSistema.ahora)
                                readonly property date diaElegido: new Date(+elegido.slice(0, 4), +elegido.slice(5, 7) - 1, +elegido.slice(8, 10))
                                readonly property string corto: TemaBarra.es
                                    ? diaElegido.getDate() + " " + TemaBarra.meses[diaElegido.getMonth()].slice(0, 3)
                                    : TemaBarra.meses[diaElegido.getMonth()].slice(0, 3) + " " + diaElegido.getDate()
                                function syncNotaInput() {
                                    if (!notaInput.activeFocus) notaInput.text = TemaBarra.notas[elegido] || "";
                                }
                                onElegidoChanged: { notaInput.focus = false; syncNotaInput(); }
                                Connections { target: TemaBarra; function onNotasChanged() { calTab.syncNotaInput(); } }

                                // Columna izquierda: fecha grande + clima + nota del día
                                CajaHub {
                                    Layout.preferredWidth: 238
                                    Layout.fillHeight: true
                                    ColumnLayout {
                                        anchors { fill: parent; margins: 13 }
                                        spacing: 8
                                        ITxt { Layout.fillWidth: true; font.family: TemaBarra.serif; font.pixelSize: 25; wrapMode: Text.Wrap; text: EstadoSistema.fechaLarga }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: Boolean(EstadoSistema.clima && EstadoSistema.clima.temp)
                                            spacing: 8
                                            IIco { font.pixelSize: 20; color: TemaBarra.c.acento; text: EstadoSistema.clima && EstadoSistema.clima.icono ? String(EstadoSistema.clima.icono) : "" }
                                            ITxt { font.family: TemaBarra.serif; font.pixelSize: 22; text: EstadoSistema.clima && EstadoSistema.clima.temp ? String(EstadoSistema.clima.temp) : "" }
                                            ITxt { Layout.fillWidth: true; font.pixelSize: 11; color: TemaBarra.textoIsla2; text: EstadoSistema.clima && EstadoSistema.clima.ciudad ? (EstadoSistema.clima.ciudad + " · " + (EstadoSistema.clima.estado || "")) : "" }
                                        }
                                        Item { Layout.fillHeight: true }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 34; radius: 10
                                            color: Qt.alpha(TemaBarra.textoIsla, 0.06)
                                            border.width: 1; border.color: notaInput.activeFocus ? TemaBarra.c.acento : TemaBarra.bordeCajaIsla
                                            RowLayout {
                                                anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                                spacing: 6
                                                ITxt { text: "✎ " + calTab.corto; color: TemaBarra.c.acento; font.bold: true; font.pixelSize: 11 }
                                                TextInput {
                                                    id: notaInput
                                                    Layout.fillWidth: true; maximumLength: 80; clip: true; selectByMouse: true
                                                    color: TemaBarra.textoIsla; selectionColor: TemaBarra.c.acento; selectedTextColor: TemaBarra.c.sobre_acento
                                                    font.family: TemaBarra.letra; font.pixelSize: 11
                                                    Component.onCompleted: calTab.syncNotaInput()
                                                    onAccepted: { TemaBarra.guardarNota(calTab.elegido, text); focus = false; }
                                                    ITxt {
                                                        anchors.fill: parent; visible: !notaInput.text && !notaInput.activeFocus
                                                        font.pixelSize: 11; color: TemaBarra.tenueIsla
                                                        text: TemaBarra.t("Nota (Enter guarda)…", "Note (Enter saves)…")
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Columna derecha: rejilla mensual
                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: hojaCal.implicitHeight + 16
                                    ColumnLayout {
                                        id: hojaCal
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                                        spacing: 4
                                        RowLayout {
                                            Layout.fillWidth: true
                                            IslaBtn { tam: 22; icono: "\uf053"; onPulsado: calTab.salto -= 1 }
                                            ITxt { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.family: TemaBarra.serif; font.pixelSize: 17; text: TemaBarra.meses[calTab.mes.getMonth()] + " " + calTab.mes.getFullYear() }
                                            IslaBtn { tam: 22; icono: "\uf054"; onPulsado: calTab.salto += 1 }
                                        }
                                        GridLayout {
                                            Layout.fillWidth: true; columns: 7; rowSpacing: 1; columnSpacing: 0
                                            Repeater {
                                                model: TemaBarra.es ? ["L", "M", "M", "J", "V", "S", "D"] : ["M", "T", "W", "T", "F", "S", "S"]
                                                ITxt {
                                                    required property string modelData
                                                    Layout.fillWidth: true; Layout.preferredWidth: 1; horizontalAlignment: Text.AlignHCenter
                                                    font.pixelSize: 10; font.bold: true; color: TemaBarra.tenueIsla; text: modelData
                                                }
                                            }
                                            Repeater {
                                                model: 42
                                                Item {
                                                    required property int index
                                                    readonly property date d: new Date(calTab.mes.getFullYear(), calTab.mes.getMonth(), index - calTab.hueco + 1)
                                                    readonly property string iso: raiz.isoFecha(d)
                                                    readonly property bool hoy: d.toDateString() === EstadoSistema.ahora.toDateString()
                                                    Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 22
                                                    Rectangle { anchors.centerIn: parent; width: 26; height: 20; radius: 8; visible: parent.hoy; color: TemaBarra.c.acento }
                                                    Rectangle { anchors.centerIn: parent; width: 26; height: 20; radius: 8; visible: !parent.hoy && parent.iso === calTab.elegido; color: "transparent"; border.width: 1; border.color: TemaBarra.c.acento }
                                                    ITxt {
                                                        anchors.centerIn: parent; anchors.verticalCenterOffset: -1; font.pixelSize: 11; font.bold: parent.hoy
                                                        color: parent.hoy ? TemaBarra.c.sobre_acento : parent.d.getMonth() === calTab.mes.getMonth() ? TemaBarra.textoIsla : TemaBarra.tenueIsla
                                                        text: String(parent.d.getDate())
                                                    }
                                                    Rectangle {
                                                        visible: Boolean(TemaBarra.notas[parent.iso])
                                                        width: 4; height: 4; radius: 2
                                                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
                                                        color: parent.hoy ? TemaBarra.c.sobre_acento : TemaBarra.c.acento
                                                    }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.calElegido = parent.iso }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Burbuja Dividida: aparece a la derecha cuando hay 2+ actividades vivas
                    Rectangle {
                        id: burbuja
                        visible: !porPantalla.esExpandidaAqui && !porPantalla.esAvisoAqui && raiz.actSecundaria !== ""
                        x: pildora.width + (TemaBarra.esNotch ? 18 : 8)
                        y: TemaBarra.esNotch ? 4 : 0
                        width: chipSec.implicitWidth + 20
                        height: 28
                        radius: 14
                        color: TemaBarra.fondoIsla
                        border.width: TemaBarra.esNotchNegro ? 0 : 1
                        border.color: TemaBarra.bordeIsla
                        ChipActividad {
                            id: chipSec
                            anchors.centerIn: parent
                            kind: raiz.actSecundaria
                            soloIcono: true
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: raiz.abrirHub(porPantalla.nombreMon, "ahora", false)
                        }
                    }
                }
            }
        }
    }
}
