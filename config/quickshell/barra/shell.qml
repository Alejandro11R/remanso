// Barra unificada e Isla Dinámica completa de Remanso (Quickshell).
// Fase 1: barra superior de vidrio falso en todos los monitores (islas izquierda y derecha + píldora
// central con Burbuja Dividida para actividades simultáneas).
// Fase 2: Hub expandible de 4 pestañas (Ahora · Bandeja · Control · Calendario) con avisos
// interactivos integrados en la misma píldora.
// Sin desenfoque de GPU, sin animaciones infinitas y con Waybar intacto como respaldo en Ahorro.
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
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
    property bool listoEventos: false
    property string monitorActivo: ""
    property var avisoDatos: null
    property bool avisoVisible: false
    property int avisoVez: 0
    property bool avisoHover: false
    property int volLocal: -1
    property int briLocal: -1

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
        if (tipo === "estado") return 2800;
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
        raiz.avisoVisible = true;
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
        raiz.expandida = true;
        cargarDatosTab(targetTab);
    }
    function cambiarTab(tab) {
        raiz.tabActiva = tab;
        raiz.subPanel = "";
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
        else EstadoSistema.refrescar();
    }
    function cerrarTodo() {
        raiz.expandida = false;
        raiz.subPanel = "";
        raiz.avisoVisible = false;
        avisoTimer.stop();
    }
    function quitarAviso() {
        raiz.avisoVisible = false;
        avisoTimer.stop();
    }

    onAvisoHoverChanged: programarAvisoTimer()

    Timer {
        id: avisoTimer
        onTriggered: raiz.avisoVisible = false
    }

    Connections {
        target: EstadoSistema
        function onEvento(datos) {
            raiz.mostrarAvisoObj(datos, "");
        }
    }

    // Guardia de arranque para evitar OSD de teclado al iniciar sesión
    Timer {
        interval: 2000
        running: true
        repeat: false
        onTriggered: raiz.listoEventos = true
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
            }
        }
    }

    IpcHandler {
        target: "barra"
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

    // Actividades vivas ordenadas por prioridad: grabacion > reloj > musica > privacidad
    readonly property var actividadesVivas: {
        const lista = [];
        if (EstadoSistema.grabando) lista.push("grabacion");
        if (TemaBarra.relojHay) lista.push("reloj");
        if (EstadoSistema.player && (EstadoSistema.player.isPlaying || EstadoSistema.player.trackTitle)) lista.push("musica");
        if (EstadoSistema.micActivo || EstadoSistema.camActivo) lista.push("privacidad");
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
        const base = function(x) {
            const id = String(x && x.identity ? x.identity : "Player");
            const dups = ps.filter(y => String(y && y.identity ? y.identity : "Player") === id).length;
            if (dups <= 1) return id;
            const tit = String(x && x.trackTitle ? x.trackTitle : "").trim();
            return tit !== "" ? id + " · " + (tit.length > 14 ? tit.slice(0, 14) + "…" : tit) : id;
        };
        const mia = base(p);
        const iguales = ps.filter(x => base(x) === mia).length;
        return iguales > 1 ? (mia + " #" + (idx + 1)) : mia;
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

    // Componentes reutilizables
    component Txt: Text {
        color: TemaBarra.c.texto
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
    component IslaBtn: Rectangle {
        id: ib
        property string icono: ""
        property string texto: ""
        property bool acento: false
        property bool peligro: false
        property bool activo: true
        property int tam: 30
        property int radio: tam / 2
        signal pulsado()
        implicitWidth: texto !== "" ? ibRow.implicitWidth + 20 : tam
        implicitHeight: tam
        radius: radio
        opacity: activo ? 1 : 0.4
        color: acento ? TemaBarra.c.acento
            : peligro ? Qt.alpha(TemaBarra.c.alerta, ibMa.containsMouse ? 0.32 : 0.20)
            : (ibMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.16) : Qt.alpha(TemaBarra.c.texto, 0.08))
        Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 120 } }
        Row {
            id: ibRow
            anchors.centerIn: parent
            spacing: 6
            Ico {
                visible: ib.icono !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: ib.icono
                font.pixelSize: ib.acento ? 14 : 13
                color: ib.acento ? TemaBarra.c.sobre_acento : ib.peligro ? TemaBarra.c.alerta : TemaBarra.c.texto
            }
            Txt {
                visible: ib.texto !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: ib.texto
                font.pixelSize: 12
                font.bold: ib.acento || ib.peligro
                color: ib.acento ? TemaBarra.c.sobre_acento : ib.peligro ? TemaBarra.c.alerta : TemaBarra.c.texto
            }
        }
        MouseArea {
            id: ibMa
            anchors.fill: parent
            enabled: ib.activo
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: ib.pulsado()
        }
    }
    component CajaHub: Rectangle {
        radius: 16
        color: Qt.alpha(TemaBarra.c.texto, 0.045)
        border.width: 1
        border.color: Qt.alpha(TemaBarra.c.texto, 0.09)
    }
    component ToggleCard: Rectangle {
        id: tc
        property string icono: ""
        property string texto: ""
        property bool encendido: false
        signal pulsado()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 40
        radius: 12
        color: encendido ? TemaBarra.c.acento : (tcMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.13) : Qt.alpha(TemaBarra.c.texto, 0.06))
        border.width: encendido ? 0 : 1
        border.color: Qt.alpha(TemaBarra.c.texto, 0.10)
        Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 130 } }
        Row {
            anchors.centerIn: parent
            spacing: 7
            Ico {
                anchors.verticalCenter: parent.verticalCenter
                text: tc.icono
                font.pixelSize: 13
                color: tc.encendido ? TemaBarra.c.sobre_acento : TemaBarra.c.texto2
            }
            Txt {
                anchors.verticalCenter: parent.verticalCenter
                text: tc.texto
                font.pixelSize: 11
                font.bold: tc.encendido
                color: tc.encendido ? TemaBarra.c.sobre_acento : TemaBarra.c.texto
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
        implicitHeight: 28
        RowLayout {
            anchors.fill: parent
            spacing: 10
            Item {
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                Ico {
                    anchors.centerIn: parent
                    text: sr.icono
                    font.pixelSize: 15
                    color: sr.mudo ? TemaBarra.c.tenue : TemaBarra.c.acento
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
                Layout.preferredHeight: 22
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 6
                    radius: 3
                    color: TemaBarra.c.fondo3
                    Rectangle {
                        height: parent.height
                        radius: 3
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
            Txt {
                Layout.preferredWidth: 42
                horizontalAlignment: Text.AlignRight
                font.pixelSize: 12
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

            // Grabación
            Rectangle {
                visible: ca.kind === "grabacion"
                anchors.verticalCenter: parent.verticalCenter
                width: 8; height: 8; radius: 4
                color: TemaBarra.c.alerta
            }
            Txt {
                visible: ca.kind === "grabacion"
                anchors.verticalCenter: parent.verticalCenter
                text: TemaBarra.mmss(EstadoSistema.recSeg)
                color: TemaBarra.c.alerta
                font.pixelSize: 11
                font.bold: true
            }

            // Reloj / Pomodoro
            Ico {
                visible: ca.kind === "reloj"
                anchors.verticalCenter: parent.verticalCenter
                text: raiz.g(0xF051B)
                font.pixelSize: 12
                color: TemaBarra.relojPausado ? TemaBarra.c.tenue : TemaBarra.c.acento
            }
            Txt {
                visible: ca.kind === "reloj"
                anchors.verticalCenter: parent.verticalCenter
                text: TemaBarra.relojTexto(TemaBarra.relojSegundos)
                font.pixelSize: 11
                font.bold: true
                color: TemaBarra.relojPausado ? TemaBarra.c.texto2 : TemaBarra.c.acento
            }

            // Música
            Rectangle {
                visible: ca.kind === "musica"
                anchors.verticalCenter: parent.verticalCenter
                width: 18; height: 18; radius: 5
                color: TemaBarra.c.fondo2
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
                Ico {
                    anchors.centerIn: parent
                    visible: chipArt.status !== Image.Ready
                    text: EstadoSistema.player && EstadoSistema.player.isPlaying ? "\uf001" : "\uf04c"
                    font.pixelSize: 10
                    color: TemaBarra.c.acento
                }
            }
            Txt {
                visible: ca.kind === "musica" && !ca.soloIcono
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(132, implicitWidth)
                text: EstadoSistema.player ? String(EstadoSistema.player.trackTitle || EstadoSistema.player.identity || "") : ""
                font.pixelSize: 11
                color: EstadoSistema.player && EstadoSistema.player.isPlaying ? TemaBarra.c.texto : TemaBarra.c.texto2
            }

            // Privacidad (micrófono naranja / cámara verde)
            Rectangle {
                visible: ca.kind === "privacidad" && EstadoSistema.micActivo
                anchors.verticalCenter: parent.verticalCenter
                width: 7; height: 7; radius: 3.5
                color: "#f59e0b"
            }
            Rectangle {
                visible: ca.kind === "privacidad" && EstadoSistema.camActivo
                anchors.verticalCenter: parent.verticalCenter
                width: 7; height: 7; radius: 3.5
                color: "#22c55e"
            }
        }
    }

    // Instancia por monitor: barra fija + overlay de Isla Dinámica
    Variants {
        model: Quickshell.screens

        Item {
            id: porPantalla
            required property var modelData
            readonly property string nombreMon: modelData.name
            readonly property bool esExpandidaAqui: raiz.expandida && raiz.monitorActivo === nombreMon
            readonly property bool esAvisoAqui: raiz.avisoVisible && !raiz.expandida && raiz.monitorActivo === nombreMon

            // Workspaces persistentes por monitor (igual que Catppuccin-Pills)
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

                    Rectangle {
                        anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 14; rightMargin: 14 }
                        height: 1
                        color: Qt.alpha(TemaBarra.c.texto, 0.22)
                    }

                    Row {
                        id: derRow
                        anchors.centerIn: parent
                        spacing: 9

                        // Chip opcional genérico ($HOME/.local/bin/remanso-chip)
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

                        // Cápsula de vitales: calor ≥ 80 °C + batería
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

                        // Volumen (clic silencio, clic der pavucontrol, rueda sube/baja)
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
                                    if (e.button === Qt.RightButton) {
                                        Quickshell.execDetached(["pavucontrol"]);
                                    } else {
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

                        // Red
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

                        // Bandeja del sistema nativa (SystemTray, sin duplicar nm-applet)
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

                        // Notificaciones (SwayNC)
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

                        // Apagar / Salir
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

            // ─── 2. Isla Dinámica completa (overlay con morphing, Burbuja Dividida y Hub) ───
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
                        color: Qt.alpha(TemaBarra.c.fondo, 0.18)
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.AllButtons
                        onPressed: raiz.cerrarTodo()
                    }
                }

                // Contenedor exacto de la máscara (píldora + Burbuja Dividida opcional)
                Item {
                    id: islaMask
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 6
                    width: burbuja.visible ? (pildora.width + 8 + burbuja.width) : pildora.width
                    height: pildora.height

                    // Píldora principal (compacta / aviso / Hub 4 pestañas)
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

                        width: porPantalla.esExpandidaAqui ? Math.min(456, islaWin.width - 24)
                            : dropArea.containsDrag ? Math.max(220, compactContent.implicitWidth + 28)
                            : porPantalla.esAvisoAqui ? Math.min(400, Math.max(204, avisoContent.implicitWidth + 34))
                            : Math.min(360, compactContent.implicitWidth + 28)
                        height: porPantalla.esExpandidaAqui ? (hubCol.implicitHeight + 28)
                            : porPantalla.esAvisoAqui ? (
                                aTipo === "musica" ? 56
                                : aTipo === "reloj" ? 52
                                : aTipo === "grabacion" ? 48
                                : aTipo === "estado" ? (String(raiz.avisoDatos && raiz.avisoDatos.texto || "") !== "" ? 52 : 44)
                                : 44)
                            : 30
                        radius: porPantalla.esExpandidaAqui ? 26 : Math.min(24, height / 2)
                        color: porPantalla.esExpandidaAqui ? TemaBarra.vidrioDenso : TemaBarra.vidrio
                        border.width: dropArea.containsDrag ? 1.5 : 1
                        border.color: dropArea.containsDrag ? TemaBarra.c.acento : TemaBarra.bordeVidrio
                        clip: true

                        Behavior on width { enabled: !TemaBarra.ahorro; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on height { enabled: !TemaBarra.ahorro; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on radius { enabled: !TemaBarra.ahorro; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                        Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 160 } }

                        // Brillo fino superior
                        Rectangle {
                            anchors {
                                top: parent.top; topMargin: 1
                                left: parent.left; right: parent.right
                                leftMargin: pildora.radius; rightMargin: pildora.radius
                            }
                            height: 1
                            color: Qt.alpha(TemaBarra.c.texto, 0.24)
                        }

                        // Línea de progreso ultra-fina (2 px) en reposo para Pomodoro o música
                        Rectangle {
                            visible: !porPantalla.esExpandidaAqui && !porPantalla.esAvisoAqui && !dropArea.containsDrag && raiz.progresoCompacto > 0
                            anchors {
                                bottom: parent.bottom; bottomMargin: 1
                                left: parent.left; leftMargin: pildora.radius
                            }
                            height: 2
                            radius: 1
                            width: Math.max(0, (pildora.width - pildora.radius * 2) * raiz.progresoCompacto)
                            color: TemaBarra.c.acento
                            opacity: 0.85
                        }

                        // Arrastrar archivos, enlaces o texto sobre la píldora para fijarlos en el Estante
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
                                            titulo: TemaBarra.t("Fijado en Estante", "Pinned to Shelf"),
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

                        // Absorbe clics internos y detecta hover en avisos
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            propagateComposedEvents: true
                            onEntered: if (porPantalla.esAvisoAqui) raiz.avisoHover = true
                            onExited: if (porPantalla.esAvisoAqui) raiz.avisoHover = false
                            onClicked: e => {
                                if (porPantalla.esAvisoAqui && e.button === Qt.RightButton) {
                                    raiz.quitarAviso();
                                } else {
                                    e.accepted = false;
                                }
                            }
                        }

                        // ── A) Modo compacto (reposo / actividad viva) ──
                        Item {
                            id: compactWrap
                            anchors.fill: parent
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
                                    const flag = w.angleDelta.y > 0 ? "--inc" : "--dec";
                                    Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/Volume.sh", flag]);
                                }
                            }

                            Row {
                                id: dropPrompt
                                visible: dropArea.containsDrag
                                anchors.centerIn: parent
                                spacing: 8
                                Ico { anchors.verticalCenter: parent.verticalCenter; text: "\uf08d"; font.pixelSize: 12; color: TemaBarra.c.acento }
                                Txt { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.bold: true; color: TemaBarra.c.acento; text: TemaBarra.t("Soltar en Estante", "Drop to Shelf") }
                            }

                            Row {
                                id: compactContent
                                visible: !dropArea.containsDrag
                                anchors.centerIn: parent
                                spacing: 9
                                Txt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.family: TemaBarra.serif
                                    font.pixelSize: 19
                                    text: EstadoSistema.horaTxt
                                }
                                Txt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.pixelSize: 11
                                    color: TemaBarra.c.texto2
                                    text: EstadoSistema.fechaCorta
                                }
                                Txt {
                                    visible: TemaBarra.climaEnBarra && Boolean(EstadoSistema.clima && EstadoSistema.clima.temp)
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.pixelSize: 11
                                    color: TemaBarra.c.texto2
                                    text: (raiz.actPrincipal === "" && EstadoSistema.clima && EstadoSistema.clima.icono
                                        ? (EstadoSistema.clima.icono + " ") : "")
                                        + (EstadoSistema.clima && EstadoSistema.clima.temp ? EstadoSistema.clima.temp : "")
                                }
                                Rectangle {
                                    visible: raiz.actPrincipal !== ""
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 1; height: 12
                                    color: Qt.alpha(TemaBarra.c.texto, 0.16)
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
                            visible: porPantalla.esAvisoAqui
                            implicitWidth: pildora.aTipo === "musica" ? avMus.implicitWidth
                                : pildora.aTipo === "reloj" ? avRel.implicitWidth
                                : pildora.aTipo === "grabacion" ? avRec.implicitWidth
                                : pildora.aTipo === "estado" ? avEst.implicitWidth
                                : avBar.implicitWidth

                            // Volumen / brillo interactivo
                            Row {
                                id: avBar
                                visible: pildora.aTipo === "volumen" || pildora.aTipo === "brillo"
                                anchors.centerIn: parent
                                spacing: 12
                                Item {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22; height: 22
                                    Ico {
                                        anchors.centerIn: parent
                                        font.pixelSize: 16
                                        color: pildora.aMudo ? TemaBarra.c.tenue : TemaBarra.c.acento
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
                                        color: TemaBarra.c.fondo3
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
                                Txt {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 38
                                    horizontalAlignment: Text.AlignRight
                                    font.pixelSize: 13
                                    font.bold: true
                                    text: pildora.aMudo ? TemaBarra.t("Mudo", "Mute") : pildora.aNivel + "%"
                                }
                            }

                            // Aviso música
                            Row {
                                id: avMus
                                visible: pildora.aTipo === "musica"
                                anchors.centerIn: parent
                                spacing: 11
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 34; height: 34; radius: 9
                                    color: TemaBarra.c.fondo2
                                    clip: true
                                    Image {
                                        id: avArt
                                        anchors.fill: parent
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true; cache: false
                                        sourceSize.width: 68; sourceSize.height: 68
                                        readonly property string u: raiz.avisoDatos && raiz.avisoDatos.imagen ? String(raiz.avisoDatos.imagen) : ""
                                        source: u === "" ? "" : u.startsWith("/") ? "file://" + u : u
                                        visible: status === Image.Ready
                                    }
                                    Ico {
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
                                        Txt {
                                            id: avMt
                                            width: parent.width
                                            font.pixelSize: 13; font.bold: true
                                            text: raiz.avisoDatos ? String(raiz.avisoDatos.titulo || "") : ""
                                        }
                                        Txt {
                                            id: avMa
                                            width: parent.width
                                            font.pixelSize: 11; color: TemaBarra.c.texto2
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

                            // Aviso reloj
                            Row {
                                id: avRel
                                visible: pildora.aTipo === "reloj"
                                anchors.centerIn: parent
                                spacing: 11
                                Ico {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: raiz.g(0xF051B); font.pixelSize: 16; color: TemaBarra.c.acento
                                }
                                Item {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: avRelCol.width; height: avRelCol.implicitHeight
                                    Column {
                                        id: avRelCol
                                        width: Math.min(240, Math.max(avRt.implicitWidth, avRx.implicitWidth))
                                        Txt {
                                            id: avRt; width: parent.width; font.pixelSize: 13; font.bold: true
                                            text: raiz.avisoDatos ? String(raiz.avisoDatos.titulo || "") : ""
                                        }
                                        Txt {
                                            id: avRx; visible: text !== ""; width: parent.width; font.pixelSize: 11; color: TemaBarra.c.texto2
                                            text: raiz.avisoDatos ? String(raiz.avisoDatos.texto || "") : ""
                                        }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: raiz.abrirHub(porPantalla.nombreMon, "ahora", true)
                                    }
                                }
                            }

                            // Aviso grabación
                            Row {
                                id: avRec
                                visible: pildora.aTipo === "grabacion"
                                anchors.centerIn: parent
                                spacing: 11
                                Rectangle {
                                    visible: pildora.aGrabando
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 10; height: 10; radius: 5
                                    color: TemaBarra.c.alerta
                                }
                                Ico {
                                    visible: !pildora.aGrabando
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: raiz.g(0xF012C); font.pixelSize: 16; color: TemaBarra.c.bien || TemaBarra.c.acento
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    Txt {
                                        font.pixelSize: 12; font.bold: true
                                        text: pildora.aGrabando
                                            ? TemaBarra.t("Grabando pantalla", "Recording screen")
                                            : TemaBarra.t("Grabación guardada", "Recording saved")
                                    }
                                    Txt {
                                        visible: !pildora.aGrabando && Boolean(raiz.avisoDatos && raiz.avisoDatos.archivo)
                                        width: Math.min(220, implicitWidth)
                                        elide: Text.ElideMiddle
                                        font.pixelSize: 11; color: TemaBarra.c.texto2
                                        text: raiz.avisoDatos ? String(raiz.avisoDatos.archivo || "") : ""
                                    }
                                }
                                IslaBtn {
                                    visible: pildora.aGrabando
                                    anchors.verticalCenter: parent.verticalCenter
                                    tam: 26; peligro: true
                                    texto: TemaBarra.t("Detener", "Stop")
                                    onPulsado: {
                                        Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenRecord.sh"]);
                                        raiz.quitarAviso();
                                    }
                                }
                            }

                            // Aviso estado (ambiente, efectos, tema, cargador)
                            Row {
                                id: avEst
                                visible: pildora.aTipo === "estado"
                                anchors.centerIn: parent
                                spacing: 11
                                Ico {
                                    anchors.verticalCenter: parent.verticalCenter
                                    font.pixelSize: 16; color: TemaBarra.c.acento
                                    text: (raiz.avisoDatos && raiz.avisoDatos.icono) ? String(raiz.avisoDatos.icono) : raiz.g(0xF05E0)
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(290, Math.max(avEt.implicitWidth, avEx.implicitWidth))
                                    Txt {
                                        id: avEt; width: parent.width
                                        font.family: TemaBarra.serif; font.pixelSize: 19
                                        text: raiz.avisoDatos ? String(raiz.avisoDatos.titulo || "") : ""
                                    }
                                    Txt {
                                        id: avEx; visible: text !== ""; width: parent.width
                                        font.pixelSize: 11; color: TemaBarra.c.texto2
                                        text: raiz.avisoDatos ? String(raiz.avisoDatos.texto || "") : ""
                                    }
                                }
                            }
                        }

                        // ── C) Hub expandido de 4 pestañas ──
                        ColumnLayout {
                            id: hubCol
                            visible: porPantalla.esExpandidaAqui
                            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 14 }
                            spacing: 12

                            // Barra de pestañas
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Repeater {
                                    model: [
                                        ["ahora", TemaBarra.t("Ahora", "Now")],
                                        ["bandeja", TemaBarra.t("Bandeja", "Shelf")],
                                        ["control", TemaBarra.t("Control", "Control")],
                                        ["calendario", TemaBarra.t("Calendario", "Calendar")]
                                    ]
                                    Rectangle {
                                        id: tabBtn
                                        required property var modelData
                                        readonly property bool activa: raiz.tabActiva === modelData[0]
                                        Layout.fillWidth: true
                                        implicitHeight: 30
                                        radius: 15
                                        color: activa ? TemaBarra.c.acento : (tabMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.12) : "transparent")
                                        Behavior on color { enabled: !TemaBarra.ahorro; ColorAnimation { duration: 130 } }
                                        Txt {
                                            anchors.centerIn: parent
                                            text: tabBtn.modelData[1]
                                            font.pixelSize: 12
                                            font.bold: tabBtn.activa
                                            color: tabBtn.activa ? TemaBarra.c.sobre_acento : TemaBarra.c.texto2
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
                                IslaBtn {
                                    tam: 28
                                    icono: "\uf00d"
                                    onPulsado: raiz.cerrarTodo()
                                }
                            }

                            // ── Pestaña 1: AHORA ──
                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "ahora"
                                spacing: 10

                                // Música o Mundo de Remanso
                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: musCol.implicitHeight + 24

                                    ColumnLayout {
                                        id: musCol
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                                        spacing: 10

                                        // Cuando no hay reproductor: Mundo del fondo
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            visible: !EstadoSistema.player
                                            spacing: 2
                                            Txt {
                                                Layout.fillWidth: true
                                                font.family: TemaBarra.serif; font.italic: true; font.pixelSize: 24
                                                text: TemaBarra.mundo ? TemaBarra.mundo.nombre : TemaBarra.t("Todo en calma", "All is calm")
                                            }
                                            Txt {
                                                Layout.fillWidth: true
                                                font.family: TemaBarra.serif; font.pixelSize: 15
                                                color: TemaBarra.c.texto2
                                                wrapMode: Text.Wrap; maximumLineCount: 2
                                                text: TemaBarra.mundo ? TemaBarra.mundo.frase : TemaBarra.t("No suena nada ahora mismo.", "Nothing is playing right now.")
                                            }
                                        }

                                        // Selector de reproductor si hay >1
                                        Row {
                                            visible: EstadoSistema.players.length > 1
                                            spacing: 6
                                            Repeater {
                                                model: EstadoSistema.players
                                                Rectangle {
                                                    id: plPill
                                                    required property var modelData
                                                    required property int index
                                                    readonly property bool sel: EstadoSistema.player === modelData
                                                    width: plLbl.implicitWidth + 14; height: 20; radius: 10
                                                    color: sel ? Qt.alpha(TemaBarra.c.acento, 0.25) : Qt.alpha(TemaBarra.c.texto, 0.08)
                                                    Txt {
                                                        id: plLbl; anchors.centerIn: parent; font.pixelSize: 10
                                                        color: plPill.sel ? TemaBarra.c.acento : TemaBarra.c.texto2
                                                        text: raiz.etiquetaReproductor(plPill.modelData, plPill.index)
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                        onClicked: EstadoSistema.elegirReproductor(plPill.index)
                                                    }
                                                }
                                            }
                                        }

                                        // Reproductor activo
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: Boolean(EstadoSistema.player)
                                            spacing: 12
                                            ClippingRectangle {
                                                implicitWidth: 64; implicitHeight: 64; radius: 12
                                                color: TemaBarra.c.fondo3
                                                Ico { anchors.centerIn: parent; text: "\uf001"; font.pixelSize: 22; color: TemaBarra.c.tenue }
                                                Image {
                                                    anchors.fill: parent
                                                    fillMode: Image.PreserveAspectCrop
                                                    asynchronous: true; cache: false
                                                    sourceSize.width: 128; sourceSize.height: 128
                                                    source: EstadoSistema.player && EstadoSistema.player.trackArtUrl ? String(EstadoSistema.player.trackArtUrl) : ""
                                                }
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 3
                                                Txt {
                                                    Layout.fillWidth: true
                                                    font.family: TemaBarra.serif; font.pixelSize: 21
                                                    text: EstadoSistema.player ? (EstadoSistema.player.trackTitle || TemaBarra.t("Sin título", "Untitled")) : ""
                                                }
                                                Txt {
                                                    Layout.fillWidth: true
                                                    font.pixelSize: 12; color: TemaBarra.c.texto2
                                                    text: EstadoSistema.player ? (EstadoSistema.player.trackArtist || EstadoSistema.player.identity || "") : ""
                                                }
                                                Item { Layout.preferredHeight: 2 }
                                                RowLayout {
                                                    spacing: 8
                                                    IslaBtn {
                                                        tam: 28; icono: raiz.g(0xF04AE)
                                                        activo: Boolean(EstadoSistema.player && EstadoSistema.player.canGoPrevious)
                                                        onPulsado: if (EstadoSistema.player) EstadoSistema.player.previous()
                                                    }
                                                    IslaBtn {
                                                        tam: 34; acento: true
                                                        icono: (EstadoSistema.player && EstadoSistema.player.isPlaying) ? raiz.g(0xF03E4) : raiz.g(0xF040A)
                                                        activo: Boolean(EstadoSistema.player && EstadoSistema.player.canTogglePlaying)
                                                        onPulsado: if (EstadoSistema.player) EstadoSistema.player.togglePlaying()
                                                    }
                                                    IslaBtn {
                                                        tam: 28; icono: raiz.g(0xF04AD)
                                                        activo: Boolean(EstadoSistema.player && EstadoSistema.player.canGoNext)
                                                        onPulsado: if (EstadoSistema.player) EstadoSistema.player.next()
                                                    }
                                                }
                                            }
                                        }

                                        // Barra de progreso interactiva (seek relativo)
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            visible: Boolean(EstadoSistema.player && EstadoSistema.player.positionSupported && EstadoSistema.player.length > 0)
                                            spacing: 3
                                            Item {
                                                id: seekBar
                                                Layout.fillWidth: true
                                                implicitHeight: 14
                                                Rectangle {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width; height: 4; radius: 2
                                                    color: TemaBarra.c.fondo3
                                                    Rectangle {
                                                        height: 4; radius: 2; color: TemaBarra.c.acento
                                                        width: (EstadoSistema.player && EstadoSistema.player.length > 0)
                                                            ? parent.width * Math.max(0, Math.min(1, EstadoSistema.player.position / EstadoSistema.player.length))
                                                            : 0
                                                    }
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    enabled: Boolean(EstadoSistema.player && EstadoSistema.player.canSeek && EstadoSistema.player.length > 0)
                                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                    onClicked: e => {
                                                        const p = EstadoSistema.player;
                                                        if (!p || !p.canSeek || p.length <= 0) return;
                                                        const destino = Math.max(0, Math.min(p.length, (e.x / Math.max(1, seekBar.width)) * p.length));
                                                        p.seek(destino - p.position);
                                                    }
                                                }
                                            }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Txt {
                                                    font.pixelSize: 10; color: TemaBarra.c.tenue
                                                    text: EstadoSistema.player ? TemaBarra.mmss(EstadoSistema.player.position) : "0:00"
                                                }
                                                Item { Layout.fillWidth: true }
                                                Txt {
                                                    font.pixelSize: 10; color: TemaBarra.c.tenue
                                                    text: EstadoSistema.player ? TemaBarra.mmss(EstadoSistema.player.length) : "0:00"
                                                }
                                            }
                                        }
                                    }
                                }

                                // Pomodoro / Temporizador
                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: relCol.implicitHeight + 20
                                    ColumnLayout {
                                        id: relCol
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                                        spacing: 8
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: TemaBarra.relojHay
                                            spacing: 10
                                            Txt {
                                                font.family: TemaBarra.serif; font.pixelSize: 28
                                                color: TemaBarra.relojPausado ? TemaBarra.c.texto2 : TemaBarra.c.texto
                                                text: TemaBarra.relojTexto(TemaBarra.relojSegundos)
                                            }
                                            ColumnLayout {
                                                Layout.fillWidth: true; spacing: 0
                                                Txt { font.bold: true; text: TemaBarra.relojEstado ? String(TemaBarra.relojEstado.etiqueta || TemaBarra.t("Reloj", "Timer")) : "" }
                                                Txt { font.pixelSize: 11; color: TemaBarra.c.texto2; text: TemaBarra.relojPausado ? TemaBarra.t("En pausa", "Paused") : TemaBarra.t("En marcha", "Running") }
                                            }
                                            IslaBtn {
                                                acento: true; tam: 28
                                                texto: TemaBarra.relojPausado ? TemaBarra.t("Seguir", "Resume") : TemaBarra.t("Pausar", "Pause")
                                                onPulsado: TemaBarra.mandarReloj(["alternar"])
                                            }
                                            IslaBtn {
                                                tam: 28
                                                texto: TemaBarra.t("Parar", "Stop")
                                                onPulsado: TemaBarra.mandarReloj(["detener"])
                                            }
                                        }
                                        Rectangle {
                                            visible: TemaBarra.relojHay && TemaBarra.relojCuenta
                                            Layout.fillWidth: true; height: 4; radius: 2
                                            color: TemaBarra.c.fondo3
                                            Rectangle {
                                                height: 4; radius: 2
                                                width: parent.width * TemaBarra.relojAvance
                                                color: TemaBarra.relojPausado ? TemaBarra.c.tenue : TemaBarra.c.acento
                                            }
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            visible: !TemaBarra.relojHay
                                            spacing: 6
                                            Ico { text: raiz.g(0xF051B); color: TemaBarra.c.acento; font.pixelSize: 14 }
                                            Txt { text: TemaBarra.t("Enfoque", "Focus"); color: TemaBarra.c.texto2; Layout.fillWidth: true }
                                            IslaBtn { tam: 26; texto: "25m"; onPulsado: TemaBarra.mandarReloj(["empezar", "pomodoro", "25", "Pomodoro"]) }
                                            IslaBtn { tam: 26; texto: "10m"; onPulsado: TemaBarra.mandarReloj(["empezar", "temporizador", "10", TemaBarra.t("Descanso", "Break")]) }
                                            IslaBtn { tam: 26; texto: TemaBarra.t("Crono", "Watch"); onPulsado: TemaBarra.mandarReloj(["cronometro"]) }
                                            IslaBtn { tam: 26; icono: "\uf055"; onPulsado: { Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/PomodoroTimer.sh"]); raiz.cerrarTodo(); } }
                                        }
                                    }
                                }

                                // Notificaciones pendientes (solo si hay avisos sin leer)
                                CajaHub {
                                    Layout.fillWidth: true
                                    visible: EstadoSistema.notifCount > 0
                                    implicitHeight: notifBanner.implicitHeight + 14
                                    RowLayout {
                                        id: notifBanner
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 10 }
                                        spacing: 8
                                        Ico { text: "\uf0f3"; font.pixelSize: 13; color: TemaBarra.c.acento }
                                        Txt {
                                            Layout.fillWidth: true
                                            font.pixelSize: 11
                                            text: EstadoSistema.notifCount === 1
                                                ? TemaBarra.t("1 notificación pendiente", "1 pending notification")
                                                : (EstadoSistema.notifCount + TemaBarra.t(" notificaciones pendientes", " pending notifications"))
                                        }
                                        IslaBtn {
                                            tam: 24; texto: TemaBarra.t("Ver", "View")
                                            onPulsado: { Quickshell.execDetached(["swaync-client", "-t", "-sw"]); raiz.cerrarTodo(); }
                                        }
                                        IslaBtn {
                                            tam: 24; texto: TemaBarra.t("Limpiar", "Clear")
                                            onPulsado: EstadoSistema.limpiarNotificaciones()
                                        }
                                    }
                                }

                                // Grabación, captura y privacidad
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8
                                    IslaBtn {
                                        tam: 30
                                        peligro: EstadoSistema.grabando
                                        icono: EstadoSistema.grabando ? "\uf04d" : "\uf03d"
                                        texto: EstadoSistema.grabando
                                            ? TemaBarra.t("Detener ", "Stop ") + TemaBarra.mmss(EstadoSistema.recSeg)
                                            : TemaBarra.t("Grabar pantalla", "Record screen")
                                        onPulsado: {
                                            Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenRecord.sh"]);
                                            raiz.cerrarTodo();
                                        }
                                    }
                                    IslaBtn {
                                        tam: 30
                                        icono: "\uf030"
                                        texto: TemaBarra.t("Captura", "Shot")
                                        onPulsado: {
                                            raiz.cerrarTodo();
                                            Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenShot.sh", "--area"]);
                                        }
                                    }
                                    IslaBtn {
                                        tam: 30
                                        icono: "\uf06e"
                                        texto: "OCR"
                                        onPulsado: {
                                            raiz.cerrarTodo();
                                            Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ScreenOCR.sh"]);
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Rectangle {
                                        visible: EstadoSistema.micActivo
                                        implicitWidth: micRow.implicitWidth + 14; implicitHeight: 24; radius: 12
                                        color: Qt.alpha("#f59e0b", 0.18)
                                        Row {
                                            id: micRow; anchors.centerIn: parent; spacing: 5
                                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: "#f59e0b" }
                                            Txt { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 10; color: "#f59e0b"; text: TemaBarra.t("Micrófono", "Mic") }
                                        }
                                    }
                                    Rectangle {
                                        visible: EstadoSistema.camActivo
                                        implicitWidth: camRow.implicitWidth + 14; implicitHeight: 24; radius: 12
                                        color: Qt.alpha("#22c55e", 0.18)
                                        Row {
                                            id: camRow; anchors.centerIn: parent; spacing: 5
                                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: "#22c55e" }
                                            Txt { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 10; color: "#22c55e"; text: TemaBarra.t("Cámara", "Camera") }
                                        }
                                    }
                                }
                            }

                            // ── Pestaña 2: BANDEJA (Estante + cliphist) ──
                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "bandeja"
                                spacing: 10

                                RowLayout {
                                    Layout.fillWidth: true
                                    Txt { text: TemaBarra.t("Estante fijado", "Pinned shelf"); color: TemaBarra.c.texto2; font.bold: true; Layout.fillWidth: true }
                                    IslaBtn {
                                        tam: 26; acento: true
                                        icono: "\uf08d"
                                        texto: TemaBarra.t("Fijar portapapeles", "Pin clipboard")
                                        onPulsado: EstadoSistema.fijarPortapapeles()
                                    }
                                }

                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: shelfCol.implicitHeight + 16
                                    ColumnLayout {
                                        id: shelfCol
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
                                        spacing: 4
                                        Txt {
                                            visible: EstadoSistema.shelfItems.length === 0
                                            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                            color: TemaBarra.c.tenue; font.pixelSize: 11
                                            text: TemaBarra.t("Fija enlaces, rutas o notas rápidas aquí.", "Pin links, paths or quick notes here.")
                                        }
                                        Repeater {
                                            model: EstadoSistema.shelfItems.slice(0, 5)
                                            Rectangle {
                                                id: shRow
                                                required property var modelData
                                                Layout.fillWidth: true; implicitHeight: 30; radius: 9
                                                color: shMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.10) : "transparent"
                                                RowLayout {
                                                    anchors { fill: parent; leftMargin: 8; rightMargin: 6 }
                                                    spacing: 6
                                                    Ico {
                                                        font.pixelSize: 11
                                                        color: shRow.modelData.ruta ? TemaBarra.c.acento : TemaBarra.c.tenue
                                                        text: String(shRow.modelData.ruta || "").indexOf("http") === 0 ? "\uf0c1"
                                                            : String(shRow.modelData.ruta || "") !== "" ? "\uf15b" : "\uf0f6"
                                                    }
                                                    Item {
                                                        Layout.fillWidth: true; Layout.fillHeight: true
                                                        Txt { anchors.verticalCenter: parent.verticalCenter; width: parent.width; text: String(shRow.modelData.texto || "") }
                                                        MouseArea {
                                                            id: shMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                            onClicked: EstadoSistema.copiarTexto(shRow.modelData.texto)
                                                        }
                                                    }
                                                    IslaBtn {
                                                        visible: Boolean(shRow.modelData.ruta)
                                                        tam: 22; icono: "\uf08e"
                                                        onPulsado: EstadoSistema.abrirRuta(shRow.modelData.ruta)
                                                    }
                                                    IslaBtn {
                                                        tam: 22; icono: "\uf00d"
                                                        onPulsado: EstadoSistema.quitarShelf(shRow.modelData.id)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Txt { text: TemaBarra.t("Recientes", "Recent"); color: TemaBarra.c.texto2; font.bold: true; Layout.fillWidth: true }
                                    IslaBtn {
                                        tam: 24
                                        texto: TemaBarra.t("Ver todo", "View all")
                                        onPulsado: {
                                            Quickshell.execDetached([TemaBarra.cfg + "/hypr/scripts/ClipManager.sh"]);
                                            raiz.cerrarTodo();
                                        }
                                    }
                                }

                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: clipCol.implicitHeight + 16
                                    ColumnLayout {
                                        id: clipCol
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
                                        spacing: 4
                                        Txt {
                                            visible: EstadoSistema.clipItems.length === 0
                                            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                            color: TemaBarra.c.tenue; font.pixelSize: 11
                                            text: TemaBarra.t("Historial vacío.", "Clipboard history is empty.")
                                        }
                                        Repeater {
                                            model: EstadoSistema.clipItems
                                            Rectangle {
                                                id: clRow
                                                required property var modelData
                                                Layout.fillWidth: true; implicitHeight: 28; radius: 9
                                                color: clMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.10) : "transparent"
                                                RowLayout {
                                                    anchors { fill: parent; leftMargin: 8; rightMargin: 6 }
                                                    spacing: 6
                                                    Item {
                                                        Layout.fillWidth: true; Layout.fillHeight: true
                                                        Txt { anchors.verticalCenter: parent.verticalCenter; width: parent.width; font.pixelSize: 11; color: TemaBarra.c.texto2; text: String(clRow.modelData.texto || "") }
                                                        MouseArea {
                                                            id: clMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                            onClicked: EstadoSistema.copiarClip(clRow.modelData.raw)
                                                        }
                                                    }
                                                    IslaBtn {
                                                        tam: 22; icono: "\uf08d"
                                                        onPulsado: EstadoSistema.fijarTexto(clRow.modelData.texto)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ── Pestaña 3: CONTROL ──
                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "control"
                                spacing: 10

                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: slCol.implicitHeight + 18
                                    ColumnLayout {
                                        id: slCol
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
                                        spacing: 6
                                        SliderRow {
                                            Layout.fillWidth: true
                                            icono: EstadoSistema.mute ? raiz.g(0xF075F) : raiz.g(0xF057E)
                                            mudo: EstadoSistema.mute
                                            valor: EstadoSistema.volumen
                                            iconoClicable: true
                                            onIconoPulsado: EstadoSistema.ejecutarControl(["pamixer", "-t"])
                                            onValorCambiado: (v, fin) => {
                                                EstadoSistema.volumen = v;
                                                EstadoSistema.mute = false;
                                                if (fin) Quickshell.execDetached(["pamixer", "--set-volume", String(v)]);
                                            }
                                        }
                                        SliderRow {
                                            visible: EstadoSistema.brillo >= 0
                                            Layout.fillWidth: true
                                            icono: raiz.g(0xF00E0)
                                            minimo: 5
                                            valor: Math.max(5, EstadoSistema.brillo)
                                            onValorCambiado: (v, fin) => {
                                                EstadoSistema.brillo = v;
                                                if (fin) Quickshell.execDetached(["brightnessctl", "set", v + "%"]);
                                            }
                                        }
                                    }
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 3
                                    columnSpacing: 6
                                    rowSpacing: 6
                                    ToggleCard {
                                        icono: TemaBarra.c.mode === "claro" ? "\uf185" : "\uf186"
                                        texto: TemaBarra.c.mode === "claro" ? TemaBarra.t("Claro", "Light") : TemaBarra.t("Oscuro", "Dark")
                                        encendido: TemaBarra.c.mode === "claro"
                                        onPulsado: EstadoSistema.ejecutarControl([TemaBarra.cfg + "/hypr/UserScripts/wallpaper-theme.py", "--toggle"])
                                    }
                                    ToggleCard {
                                        icono: "\uf0eb"
                                        texto: TemaBarra.t("Luz cálida", "Warm")
                                        encendido: Boolean(EstadoSistema.estadoAmbiente.luz)
                                        onPulsado: EstadoSistema.ejecutarControl([TemaBarra.cfg + "/hypr/scripts/Hyprsunset.sh", "toggle"])
                                    }
                                    ToggleCard {
                                        icono: "\uf1f6"
                                        texto: TemaBarra.t("No molestar", "DND")
                                        encendido: EstadoSistema.dnd
                                        onPulsado: EstadoSistema.ejecutarControl(["swaync-client", "--toggle-dnd"])
                                    }
                                    ToggleCard {
                                        icono: "\uf2c9"
                                        texto: TemaBarra.t("Calor", "Heat")
                                        encendido: Boolean(EstadoSistema.estadoAmbiente.calor)
                                        onPulsado: EstadoSistema.ejecutarControl([TemaBarra.alejo, "calor", EstadoSistema.estadoAmbiente.calor ? "apagar" : "encender"])
                                    }
                                    ToggleCard {
                                        icono: "\uf1eb"
                                        texto: "Wi-Fi"
                                        encendido: EstadoSistema.wifiOn
                                        onPulsado: EstadoSistema.ejecutarControl(["nmcli", "radio", "wifi", EstadoSistema.wifiOn ? "off" : "on"])
                                    }
                                    ToggleCard {
                                        icono: "\uf293"
                                        texto: "Bluetooth"
                                        encendido: EstadoSistema.btOn
                                        onPulsado: EstadoSistema.ejecutarControl(["bluetoothctl", "power", EstadoSistema.btOn ? "off" : "on"])
                                    }
                                }

                                // Chips desplegables en línea: Audio · Wi-Fi · Bluetooth
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: [
                                            ["audio", /bluez|bluetooth/i.test(EstadoSistema.sinkNombre + " " + EstadoSistema.sinkDesc) ? "\uf293" : "\uf028",
                                                TemaBarra.t("Audio", "Audio") + " ▾"],
                                            ["wifi", "\uf1eb", "Wi-Fi ▾"],
                                            ["bt", "\uf293", "BT ▾"]
                                        ]
                                        Rectangle {
                                            id: drChip
                                            required property var modelData
                                            readonly property bool abierto: raiz.subPanel === modelData[0]
                                            Layout.fillWidth: true; Layout.preferredWidth: 1
                                            implicitHeight: 26; radius: 13
                                            color: abierto ? Qt.alpha(TemaBarra.c.acento, 0.24)
                                                : (drMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.12) : Qt.alpha(TemaBarra.c.texto, 0.05))
                                            border.width: 1
                                            border.color: abierto ? TemaBarra.c.acento : Qt.alpha(TemaBarra.c.texto, 0.10)
                                            Row {
                                                anchors.centerIn: parent; spacing: 5
                                                Ico { anchors.verticalCenter: parent.verticalCenter; text: drChip.modelData[1]; font.pixelSize: 11; color: drChip.abierto ? TemaBarra.c.acento : TemaBarra.c.texto2 }
                                                Txt { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; color: drChip.abierto ? TemaBarra.c.acento : TemaBarra.c.texto; text: drChip.modelData[2] }
                                            }
                                            MouseArea {
                                                id: drMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    const key = drChip.modelData[0];
                                                    if (raiz.subPanel === key) {
                                                        raiz.subPanel = "";
                                                    } else {
                                                        raiz.subPanel = key;
                                                        if (key === "audio") EstadoSistema.cargarSinks();
                                                        else if (key === "wifi") EstadoSistema.cargarWifi(false);
                                                        else if (key === "bt") EstadoSistema.cargarBluetooth();
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Panel desplegable bajo demanda (Audio / Wi-Fi / BT)
                                CajaHub {
                                    Layout.fillWidth: true
                                    visible: raiz.subPanel !== ""
                                    implicitHeight: subCol.implicitHeight + 14
                                    ColumnLayout {
                                        id: subCol
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 8 }
                                        spacing: 3

                                        // Salidas de audio
                                        Repeater {
                                            model: raiz.subPanel === "audio" ? EstadoSistema.audioSinks : []
                                            Rectangle {
                                                id: skRow; required property var modelData
                                                Layout.fillWidth: true; implicitHeight: 28; radius: 9
                                                color: skRow.modelData.activo ? Qt.alpha(TemaBarra.c.acento, 0.20)
                                                    : (skMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.09) : "transparent")
                                                RowLayout {
                                                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                                    spacing: 7
                                                    Ico { font.pixelSize: 12; color: skRow.modelData.activo ? TemaBarra.c.acento : TemaBarra.c.texto2; text: skRow.modelData.bt ? "\uf293" : "\uf028" }
                                                    Txt { Layout.fillWidth: true; font.pixelSize: 11; font.bold: Boolean(skRow.modelData.activo); text: String(skRow.modelData.desc || "") }
                                                    Ico { visible: Boolean(skRow.modelData.activo); font.pixelSize: 11; color: TemaBarra.c.acento; text: "\uf00c" }
                                                }
                                                MouseArea { id: skMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.elegirSink(skRow.modelData.name) }
                                            }
                                        }
                                        Txt {
                                            visible: raiz.subPanel === "audio" && EstadoSistema.audioSinks.length === 0
                                            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                            font.pixelSize: 11; color: TemaBarra.c.tenue
                                            text: TemaBarra.t("Sin salidas de audio detectadas.", "No audio outputs found.")
                                        }

                                        // Redes Wi-Fi
                                        RowLayout {
                                            visible: raiz.subPanel === "wifi"
                                            Layout.fillWidth: true
                                            Txt { Layout.fillWidth: true; font.pixelSize: 10; color: TemaBarra.c.tenue; text: EstadoSistema.wifiCargando ? TemaBarra.t("Buscando redes…", "Scanning…") : TemaBarra.t("Redes cercanas", "Nearby networks") }
                                            IslaBtn { tam: 20; icono: "\uf021"; onPulsado: EstadoSistema.cargarWifi(true) }
                                        }
                                        Repeater {
                                            model: raiz.subPanel === "wifi" ? EstadoSistema.wifiRedes : []
                                            Rectangle {
                                                id: wfRow; required property var modelData
                                                Layout.fillWidth: true; implicitHeight: 28; radius: 9
                                                color: wfRow.modelData.activo ? Qt.alpha(TemaBarra.c.acento, 0.20)
                                                    : (wfMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.09) : "transparent")
                                                RowLayout {
                                                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                                    spacing: 7
                                                    Ico { font.pixelSize: 12; color: wfRow.modelData.activo ? TemaBarra.c.acento : TemaBarra.c.texto2; text: "\uf1eb" }
                                                    Txt { Layout.fillWidth: true; font.pixelSize: 11; font.bold: Boolean(wfRow.modelData.activo); text: String(wfRow.modelData.ssid || "") }
                                                    Txt { font.pixelSize: 10; color: TemaBarra.c.tenue; text: wfRow.modelData.sig + "%" }
                                                }
                                                MouseArea { id: wfMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.conectarWifi(wfRow.modelData.ssid) }
                                            }
                                        }

                                        // Dispositivos Bluetooth emparejados
                                        Repeater {
                                            model: raiz.subPanel === "bt" ? EstadoSistema.btDispositivos : []
                                            Rectangle {
                                                id: btRow; required property var modelData
                                                Layout.fillWidth: true; implicitHeight: 28; radius: 9
                                                color: btRow.modelData.conectado ? Qt.alpha(TemaBarra.c.acento, 0.20)
                                                    : (btMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.09) : "transparent")
                                                RowLayout {
                                                    anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
                                                    spacing: 7
                                                    Ico { font.pixelSize: 12; color: btRow.modelData.conectado ? TemaBarra.c.acento : TemaBarra.c.texto2; text: "\uf293" }
                                                    Txt { Layout.fillWidth: true; font.pixelSize: 11; font.bold: Boolean(btRow.modelData.conectado); text: String(btRow.modelData.nombre || "") }
                                                    Txt { font.pixelSize: 10; color: btRow.modelData.conectado ? TemaBarra.c.acento : TemaBarra.c.tenue; text: btRow.modelData.conectado ? TemaBarra.t("Conectado", "Connected") : TemaBarra.t("Conectar", "Connect") }
                                                }
                                                MouseArea { id: btMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: EstadoSistema.alternarBtDisp(btRow.modelData.mac, btRow.modelData.conectado) }
                                            }
                                        }
                                        Txt {
                                            visible: raiz.subPanel === "bt" && EstadoSistema.btDispositivos.length === 0
                                            Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                            font.pixelSize: 11; color: TemaBarra.c.tenue
                                            text: TemaBarra.t("Sin dispositivos emparejados.", "No paired devices.")
                                        }
                                    }
                                }

                                // Perfil de energía (solo los que soporta este equipo)
                                RowLayout {
                                    Layout.fillWidth: true
                                    visible: EstadoSistema.perfilesDisponibles.length > 0
                                    spacing: 6
                                    Repeater {
                                        model: EstadoSistema.perfilesDisponibles
                                        Rectangle {
                                            id: enPill
                                            required property string modelData
                                            readonly property bool activo: EstadoSistema.perfilEnergia === modelData
                                            Layout.fillWidth: true; Layout.preferredWidth: 1
                                            implicitHeight: 26; radius: 13
                                            color: activo ? Qt.alpha(TemaBarra.c.acento, 0.24) : (enMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.11) : Qt.alpha(TemaBarra.c.texto, 0.045))
                                            border.width: 1; border.color: activo ? TemaBarra.c.acento : Qt.alpha(TemaBarra.c.texto, 0.09)
                                            Txt {
                                                anchors.centerIn: parent
                                                font.pixelSize: 10; font.bold: enPill.activo
                                                color: enPill.activo ? TemaBarra.c.acento : TemaBarra.c.texto2
                                                text: enPill.modelData === "power-saver" ? TemaBarra.t("Eco", "Saver")
                                                    : enPill.modelData === "performance" ? TemaBarra.t("Rendimiento", "Performance")
                                                    : TemaBarra.t("Equilibrado", "Balanced")
                                            }
                                            MouseArea {
                                                id: enMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: EstadoSistema.elegirEnergia(enPill.modelData)
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Repeater {
                                        model: [
                                            ["normal", TemaBarra.t("Normal", "Normal")],
                                            ["estudio", TemaBarra.t("Estudio", "Study")],
                                            ["noche", TemaBarra.t("Noche", "Night")],
                                            ["ligero", TemaBarra.t("Ligero", "Light")]
                                        ]
                                        Rectangle {
                                            id: ambPill
                                            required property var modelData
                                            readonly property bool activo: EstadoSistema.estadoAmbiente.ambiente === modelData[0]
                                            Layout.fillWidth: true; Layout.preferredWidth: 1
                                            implicitHeight: 28; radius: 14
                                            color: activo ? TemaBarra.c.acento : (ambMa.containsMouse ? Qt.alpha(TemaBarra.c.texto, 0.12) : Qt.alpha(TemaBarra.c.texto, 0.05))
                                            border.width: activo ? 0 : 1; border.color: Qt.alpha(TemaBarra.c.texto, 0.10)
                                            Txt {
                                                anchors.centerIn: parent
                                                font.pixelSize: 11; font.bold: ambPill.activo
                                                color: ambPill.activo ? TemaBarra.c.sobre_acento : TemaBarra.c.texto
                                                text: ambPill.modelData[1]
                                            }
                                            MouseArea {
                                                id: ambMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: EstadoSistema.ejecutarControl([TemaBarra.alejo, "ambiente", ambPill.modelData[0]])
                                            }
                                        }
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Item {
                                        Layout.fillWidth: true; implicitHeight: 18
                                        Txt {
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width; font.pixelSize: 11; color: TemaBarra.c.tenue
                                            text: "CPU " + Math.round(EstadoSistema.cpu * 100) + "% · RAM " + EstadoSistema.ramTxt
                                                + (EstadoSistema.temp > 0 ? " · " + EstadoSistema.temp + "°" : "")
                                                + (EstadoSistema.bateria >= 0 ? " · " + EstadoSistema.bateria + "%" : "")
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: { Quickshell.execDetached(["kitty", "-e", "btop"]); raiz.cerrarTodo(); }
                                        }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        IslaBtn {
                                            visible: EstadoSistema.actualizaciones > 0
                                            tam: 26; icono: "\uf019"
                                            texto: String(EstadoSistema.actualizaciones)
                                            onPulsado: {
                                                raiz.cerrarTodo();
                                                Quickshell.execDetached(["kitty", "-e", "sh", "-c", "sudo pacman -Syu; echo; read -rp 'Enter...' _"]);
                                            }
                                        }
                                        Item { Layout.fillWidth: true }
                                        IslaBtn {
                                            tam: 26; icono: "\uf03e"
                                            texto: TemaBarra.t("Fondos", "Walls")
                                            onPulsado: {
                                                Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/alejo-shell.sh", "fondos", "abrir"]);
                                                raiz.cerrarTodo();
                                            }
                                        }
                                        IslaBtn {
                                            tam: 26; icono: "\uf1de"
                                            texto: TemaBarra.t("Personalizar", "Customize")
                                            onPulsado: {
                                                Quickshell.execDetached([TemaBarra.cfg + "/hypr/UserScripts/alejo-shell.sh", "personalizar", "abrir"]);
                                                raiz.cerrarTodo();
                                            }
                                        }
                                    }
                                }
                            }

                            // ── Pestaña 4: CALENDARIO ──
                            ColumnLayout {
                                id: calTab
                                Layout.fillWidth: true
                                visible: raiz.tabActiva === "calendario"
                                property int salto: 0
                                readonly property date mes: new Date(EstadoSistema.ahora.getFullYear(), EstadoSistema.ahora.getMonth() + salto, 1)
                                readonly property int hueco: (mes.getDay() + 6) % 7
                                property string elegido: raiz.isoFecha(EstadoSistema.ahora)
                                readonly property date diaElegido: new Date(+elegido.slice(0, 4), +elegido.slice(5, 7) - 1, +elegido.slice(8, 10))
                                readonly property string corto: TemaBarra.es
                                    ? diaElegido.getDate() + " " + TemaBarra.meses[diaElegido.getMonth()].slice(0, 3)
                                    : TemaBarra.meses[diaElegido.getMonth()].slice(0, 3) + " " + diaElegido.getDate()
                                function syncNotaInput() {
                                    if (!notaInput.activeFocus) notaInput.text = TemaBarra.notas[elegido] || "";
                                }
                                onElegidoChanged: { notaInput.focus = false; syncNotaInput(); }
                                Connections {
                                    target: TemaBarra
                                    function onNotasChanged() { calTab.syncNotaInput(); }
                                }
                                spacing: 10

                                // Fecha + clima
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 12
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 0
                                        Txt { Layout.fillWidth: true; font.family: TemaBarra.serif; font.pixelSize: 23; text: EstadoSistema.fechaLarga }
                                        Txt {
                                            Layout.fillWidth: true
                                            visible: Boolean(EstadoSistema.clima && EstadoSistema.clima.ciudad)
                                            font.pixelSize: 11; color: TemaBarra.c.texto2
                                            text: EstadoSistema.clima && EstadoSistema.clima.ciudad
                                                ? EstadoSistema.clima.ciudad + " · " + (EstadoSistema.clima.estado || "")
                                                : ""
                                        }
                                    }
                                    Row {
                                        visible: Boolean(EstadoSistema.clima && EstadoSistema.clima.temp)
                                        Layout.alignment: Qt.AlignVCenter
                                        spacing: 10
                                        Ico {
                                            anchors.verticalCenter: parent.verticalCenter
                                            font.pixelSize: 19; color: TemaBarra.c.acento
                                            rightPadding: 2
                                            text: EstadoSistema.clima && EstadoSistema.clima.icono ? String(EstadoSistema.clima.icono) : ""
                                        }
                                        Txt {
                                            anchors.verticalCenter: parent.verticalCenter
                                            font.family: TemaBarra.serif; font.pixelSize: 24
                                            text: EstadoSistema.clima && EstadoSistema.clima.temp ? String(EstadoSistema.clima.temp) : ""
                                        }
                                    }
                                }

                                CajaHub {
                                    Layout.fillWidth: true
                                    implicitHeight: hojaCal.implicitHeight + 20
                                    ColumnLayout {
                                        id: hojaCal
                                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 10 }
                                        spacing: 6
                                        RowLayout {
                                            Layout.fillWidth: true
                                            IslaBtn { tam: 24; icono: "\uf053"; onPulsado: calTab.salto -= 1 }
                                            Txt {
                                                Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter
                                                font.family: TemaBarra.serif; font.pixelSize: 17
                                                text: TemaBarra.meses[calTab.mes.getMonth()] + " " + calTab.mes.getFullYear()
                                            }
                                            IslaBtn { tam: 24; icono: "\uf054"; onPulsado: calTab.salto += 1 }
                                        }
                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 7; rowSpacing: 2; columnSpacing: 0
                                            Repeater {
                                                model: TemaBarra.es ? ["L", "M", "M", "J", "V", "S", "D"] : ["M", "T", "W", "T", "F", "S", "S"]
                                                Txt {
                                                    required property string modelData
                                                    Layout.fillWidth: true; Layout.preferredWidth: 1
                                                    horizontalAlignment: Text.AlignHCenter
                                                    font.pixelSize: 10; font.bold: true; color: TemaBarra.c.tenue
                                                    text: modelData
                                                }
                                            }
                                            Repeater {
                                                model: 42
                                                Item {
                                                    required property int index
                                                    readonly property date d: new Date(calTab.mes.getFullYear(), calTab.mes.getMonth(), index - calTab.hueco + 1)
                                                    readonly property string iso: raiz.isoFecha(d)
                                                    readonly property bool hoy: d.toDateString() === EstadoSistema.ahora.toDateString()
                                                    Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 24
                                                    Rectangle {
                                                        anchors.centerIn: parent; width: 26; height: 22; radius: 8
                                                        visible: parent.hoy; color: TemaBarra.c.acento
                                                    }
                                                    Rectangle {
                                                        anchors.centerIn: parent; width: 26; height: 22; radius: 8
                                                        visible: !parent.hoy && parent.iso === calTab.elegido
                                                        color: "transparent"; border.width: 1; border.color: TemaBarra.c.acento
                                                    }
                                                    Txt {
                                                        anchors.centerIn: parent; anchors.verticalCenterOffset: -1
                                                        font.pixelSize: 11; font.bold: parent.hoy
                                                        color: parent.hoy ? TemaBarra.c.sobre_acento
                                                            : parent.d.getMonth() === calTab.mes.getMonth() ? TemaBarra.c.texto : TemaBarra.c.tenue
                                                        text: String(parent.d.getDate())
                                                    }
                                                    Rectangle {
                                                        visible: Boolean(TemaBarra.notas[parent.iso])
                                                        width: 4; height: 4; radius: 2
                                                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
                                                        color: parent.hoy ? TemaBarra.c.sobre_acento : TemaBarra.c.acento
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                        onClicked: calTab.elegido = parent.iso
                                                    }
                                                }
                                            }
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: 8
                                            Txt { text: "✎ " + calTab.corto; color: TemaBarra.c.acento; font.bold: true; font.pixelSize: 11 }
                                            TextInput {
                                                id: notaInput
                                                Layout.fillWidth: true; maximumLength: 80; clip: true; selectByMouse: true
                                                color: TemaBarra.c.texto; selectionColor: TemaBarra.c.acento; selectedTextColor: TemaBarra.c.sobre_acento
                                                font.family: TemaBarra.letra; font.pixelSize: 12
                                                Component.onCompleted: calTab.syncNotaInput()
                                                onAccepted: {
                                                    TemaBarra.guardarNota(calTab.elegido, text);
                                                    focus = false;
                                                }
                                                Txt {
                                                    anchors.fill: parent
                                                    visible: !notaInput.text && !notaInput.activeFocus
                                                    font.pixelSize: 12; color: TemaBarra.c.tenue
                                                    text: TemaBarra.t("Escribe una nota (Enter guarda)…", "Write a note (Enter saves)…")
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Burbuja Dividida: aparece 8 px a la derecha cuando hay 2+ actividades vivas
                    Rectangle {
                        id: burbuja
                        visible: !porPantalla.esExpandidaAqui && !porPantalla.esAvisoAqui && raiz.actSecundaria !== ""
                        x: pildora.width + 8
                        y: 0
                        width: chipSec.implicitWidth + 20
                        height: 30
                        radius: 15
                        color: TemaBarra.vidrio
                        border.width: 1
                        border.color: TemaBarra.bordeVidrio
                        Rectangle {
                            anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12 }
                            height: 1; color: Qt.alpha(TemaBarra.c.texto, 0.22)
                        }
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
