// La Isla de Remanso: píldora dinámica arriba al centro, en vidrio falso (sin desenfoque ni GPU en reposo).
// Muestra avisos interactivos: volumen y brillo (con slider clicable/arrastrable), canción (expandible con
// controles reales), Pomodoro/temporizador (expandible con pausa/detener), grabación de pantalla, cambios
// de estado (ambiente, efectos, tema) y vista rápida (`hub`) al abrirla bajo demanda (`isla.sh abrir`,
// SUPER + I o clic en la barra). Al recogerse se destruye (0 MB en reposo).
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: isla
    property string monitor: ""
    property var datos: ({})
    property int vez: 0
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true }
    implicitWidth: 460
    implicitHeight: 184
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    color: "transparent"
    mask: Region { item: pildora }
    WlrLayershell.namespace: "alejo-isla"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property var c: Tema.c
    readonly property string tipo: datos && datos.tipo ? datos.tipo : ""
    readonly property bool esHub: tipo === "hub"
    readonly property bool hubConBrillo: esHub && Number(datos.brillo) >= 0
    readonly property bool mudo: tipo === "volumen" && nivelLocal < 0 && (datos.valor === "mudo" || Number(datos.valor) === 0)
    readonly property int nivel: nivelLocal >= 0 ? nivelLocal : Math.max(0, Math.min(100, Number(datos && datos.valor) || 0))
    readonly property int hubVolNivel: hubVolLocal >= 0 ? hubVolLocal : Math.max(0, Math.min(100, Number(datos && datos.volumen) || 0))
    readonly property bool hubVolMudo: hubVolLocal < 0 && Boolean(datos && datos.mudo)
    readonly property int hubBriNivel: hubBriLocal >= 0 ? hubBriLocal : Math.max(5, Math.min(100, Number(datos && datos.brillo) || 50))
    readonly property bool expandible: tipo === "musica" || (tipo === "reloj" && Reloj.hay)
    readonly property bool grabando: tipo === "grabacion" && datos.estado === "inicio"
    property bool activa: false
    property bool expandida: false
    property bool usandoReloj: false
    property int nivelLocal: -1
    property int hubVolLocal: -1
    property int hubBriLocal: -1
    readonly property bool sobre: hoverArea.containsMouse

    function g(n) { return String.fromCodePoint(n); }
    function duracionOcultar() {
        if (esHub) return 5000;
        if (grabando) return 4500;
        if (tipo === "musica") return 4000;
        if (tipo === "reloj") return 4500;
        if (tipo === "estado") return 2800;
        return 1800;
    }
    function programarOcultar() {
        if (!activa || sobre || (expandida && !esHub)) { ocultar.stop(); return; }
        ocultar.interval = duracionOcultar();
        ocultar.restart();
    }
    function syncReloj() {
        const quiero = activa && expandida && tipo === "reloj";
        if (quiero === usandoReloj) return;
        usandoReloj = quiero;
        if (quiero) { Reloj.usuarios++; Reloj.leer(); }
        else { Reloj.usuarios = Math.max(0, Reloj.usuarios - 1); }
    }
    function mostrar() {
        if (Tema.ahorro || tipo === "") { isla.cerrar(); return; }
        nivelLocal = -1;
        hubVolLocal = -1;
        hubBriLocal = -1;
        if (esHub) expandida = true;
        else if (expandible && datos && datos.expandir === true) expandida = true;
        else if (!expandible) expandida = false;
        activa = true;
        syncReloj();
        programarOcultar();
    }
    function aplicarNivel(pct, final) {
        const min = tipo === "brillo" ? 5 : 0;
        const v = Math.max(min, Math.min(100, Math.round(pct)));
        nivelLocal = v;
        if (!final) return;
        if (tipo === "volumen") Quickshell.execDetached(["pamixer", "--set-volume", String(v)]);
        else if (tipo === "brillo") Quickshell.execDetached(["brightnessctl", "set", v + "%"]);
    }
    function aplicarHubVol(pct, final) {
        const v = Math.max(0, Math.min(100, Math.round(pct)));
        hubVolLocal = v;
        if (final) Quickshell.execDetached(["pamixer", "--set-volume", String(v)]);
    }
    function aplicarHubBri(pct, final) {
        const v = Math.max(5, Math.min(100, Math.round(pct)));
        hubBriLocal = v;
        if (final) Quickshell.execDetached(["brightnessctl", "set", v + "%"]);
    }

    onVezChanged: mostrar()
    onSobreChanged: programarOcultar()
    onExpandidaChanged: { syncReloj(); programarOcultar(); }
    onTipoChanged: syncReloj()
    onActivaChanged: {
        syncReloj();
        if (!activa) { ocultar.stop(); fin.restart(); }
        else fin.stop();
    }
    Component.onCompleted: mostrar()
    Component.onDestruction: {
        if (usandoReloj) {
            usandoReloj = false;
            Reloj.usuarios = Math.max(0, Reloj.usuarios - 1);
        }
    }

    Timer { id: ocultar; onTriggered: { isla.expandida = false; isla.activa = false; } }
    Timer { id: fin; interval: 260; onTriggered: isla.cerrar() }

    component MiniBtn: Rectangle {
        id: mb
        property string icono: ""
        property string texto: ""
        property bool acento: false
        property int tam: 32
        signal pulsado()
        width: texto !== "" ? mbRow.implicitWidth + 22 : tam
        height: tam
        radius: height / 2
        color: acento ? isla.c.acento : (mbMa.containsMouse ? Qt.alpha(isla.c.texto, 0.16) : Qt.alpha(isla.c.texto, 0.08))
        Behavior on color { ColorAnimation { duration: 130 } }
        Row {
            id: mbRow
            anchors.centerIn: parent
            spacing: 6
            Text {
                visible: mb.icono !== ""
                anchors.verticalCenter: parent.verticalCenter
                font.family: Tema.iconos; font.pixelSize: mb.acento ? 14 : 13
                color: mb.acento ? isla.c.sobre_acento : isla.c.texto
                text: mb.icono
            }
            Text {
                visible: mb.texto !== ""
                anchors.verticalCenter: parent.verticalCenter
                font.family: Tema.letra; font.pixelSize: 12; font.weight: Font.DemiBold
                color: mb.acento ? isla.c.sobre_acento : isla.c.texto
                text: mb.texto
            }
        }
        MouseArea {
            id: mbMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton
            onClicked: mb.pulsado()
        }
    }

    Rectangle {
        id: pildora
        anchors.horizontalCenter: parent.horizontalCenter
        y: isla.activa ? 8 : -height - 8
        opacity: isla.activa ? 1 : 0
        width: isla.esHub ? 380
            : isla.expandida ? (isla.tipo === "musica" ? 396 : 360)
            : Math.min(parent.width - 16, contenido.implicitWidth + 36)
        height: isla.esHub ? (isla.hubConBrillo ? 148 : 114)
            : isla.expandida ? (isla.tipo === "musica" ? 140 : 128)
            : isla.tipo === "musica" ? 58
            : isla.tipo === "reloj" ? 56
            : isla.grabando ? 48
            : isla.tipo === "grabacion" ? 54
            : isla.tipo === "estado" ? (String(isla.datos.texto || "") !== "" ? 56 : 46)
            : 44
        radius: (isla.expandida || isla.esHub) ? 26 : height / 2
        color: (isla.expandida || isla.esHub) ? Tema.vidrioDenso : Tema.vidrio
        border.width: 1; border.color: Tema.bordeVidrio
        clip: true

        Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on radius { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 180 } }

        // Brillo fino superior para igualar las islas de vidrio de Waybar
        Rectangle {
            anchors {
                top: parent.top; topMargin: 1
                left: parent.left; right: parent.right
                leftMargin: pildora.radius; rightMargin: pildora.radius
            }
            height: 1
            color: Qt.alpha(isla.c.texto, 0.22)
        }

        // Hover global y clic derecho para descartar sin bloquear clics internos
        MouseArea {
            id: hoverArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.RightButton
            propagateComposedEvents: true
            onClicked: e => { if (e.button === Qt.RightButton) { isla.expandida = false; isla.activa = false; } }
        }

        Item {
            id: contenido
            anchors.fill: parent
            implicitWidth: isla.tipo === "musica" ? musicaCompacta.implicitWidth
                : isla.tipo === "reloj" ? relojCompacto.implicitWidth
                : isla.tipo === "grabacion" ? grabacionVista.implicitWidth
                : isla.tipo === "estado" ? estadoVista.implicitWidth
                : barra.implicitWidth

            // 1) Volumen y brillo: icono clicable (silencio en volumen) + slider arrastrable
            Row {
                id: barra
                visible: isla.tipo === "volumen" || isla.tipo === "brillo"
                anchors.centerIn: parent
                spacing: 12
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24; height: 24
                    Text {
                        anchors.centerIn: parent
                        font.family: Tema.iconos; font.pixelSize: 18
                        color: isla.mudo ? isla.c.tenue : isla.c.acento
                        text: isla.tipo === "brillo" ? isla.g(0xF00E0) : isla.mudo ? isla.g(0xF075F) : isla.g(0xF057E)
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: isla.tipo === "volumen"
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            isla.nivelLocal = -1;
                            Quickshell.execDetached(["pamixer", "-t"]);
                            isla.programarOcultar();
                        }
                    }
                }
                Item {
                    id: slider
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170; height: 18
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 6; radius: 3
                        color: isla.c.fondo3
                        Rectangle {
                            height: parent.height; radius: 3
                            width: isla.mudo ? 0 : parent.width * Math.min(100, isla.nivel) / 100
                            color: isla.c.acento
                            Behavior on width { enabled: !sliderMa.pressed; NumberAnimation { duration: 120 } }
                        }
                    }
                    MouseArea {
                        id: sliderMa
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onPressed: e => isla.aplicarNivel(e.x / slider.width * 100, false)
                        onPositionChanged: e => { if (pressed) isla.aplicarNivel(e.x / slider.width * 100, false); }
                        onReleased: e => { isla.aplicarNivel(e.x / slider.width * 100, true); isla.programarOcultar(); }
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 46; horizontalAlignment: Text.AlignRight
                    font.family: Tema.letra; font.pixelSize: 14; font.weight: Font.DemiBold
                    color: isla.c.texto
                    text: isla.mudo ? Tema.t("Mudo", "Muted") : isla.nivel + "%"
                }
            }

            // 2a) Música compacta: clic en el cuerpo expande; botón rápido pausa/reanuda
            Row {
                id: musicaCompacta
                visible: isla.tipo === "musica" && !isla.expandida
                anchors.centerIn: parent
                spacing: 12
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 38; height: 38; radius: 10
                    color: isla.c.fondo2
                    clip: true
                    Image {
                        id: portadaMini
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true; cache: false
                        sourceSize.width: 76; sourceSize.height: 76
                        readonly property string ruta: isla.tipo === "musica" && isla.datos.imagen ? String(isla.datos.imagen) : ""
                        source: ruta === "" ? "" : ruta.startsWith("/") ? "file://" + ruta : ruta
                        visible: status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: portadaMini.status !== Image.Ready
                        font.family: Tema.iconos; font.pixelSize: 18
                        color: isla.c.acento
                        text: isla.g(0xF075A)
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: isla.expandida = true
                    }
                }
                Item {
                    anchors.verticalCenter: parent.verticalCenter
                    width: txtMini.width; height: txtMini.implicitHeight
                    Column {
                        id: txtMini
                        width: Math.min(230, Math.max(tituloMini.implicitWidth, artistaMini.implicitWidth))
                        Text {
                            id: tituloMini
                            width: parent.width; elide: Text.ElideRight
                            font.family: Tema.letra; font.pixelSize: 14; font.weight: Font.DemiBold
                            color: isla.c.texto
                            text: isla.tipo === "musica" ? String(isla.datos.titulo || "") : ""
                        }
                        Text {
                            id: artistaMini
                            width: parent.width; elide: Text.ElideRight
                            font.family: Tema.letra; font.pixelSize: 12
                            color: isla.c.texto2
                            text: isla.tipo === "musica" ? String(isla.datos.artista || "") : ""
                        }
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: isla.expandida = true
                    }
                }
                MiniBtn {
                    anchors.verticalCenter: parent.verticalCenter
                    tam: 30
                    icono: isla.tipo !== "musica" ? "" : isla.datos.estado === "Playing" ? isla.g(0xF03E4) : isla.g(0xF040A)
                    onPulsado: Quickshell.execDetached(["playerctl", "play-pause"])
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Tema.iconos; font.pixelSize: 12
                    color: isla.c.tenue
                    text: isla.g(0xF0140)
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                        onClicked: isla.expandida = true
                    }
                }
            }

            // 2b) Música expandida: carátula grande, título en Instrument Serif y controles reales
            Column {
                id: musicaExpandida
                visible: isla.tipo === "musica" && isla.expandida
                anchors.fill: parent; anchors.margins: 16
                spacing: 12
                Row {
                    width: parent.width
                    spacing: 14
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 64; height: 64; radius: 14
                        color: isla.c.fondo2
                        clip: true
                        Image {
                            id: portadaBig
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true; cache: false
                            sourceSize.width: 128; sourceSize.height: 128
                            readonly property string ruta: isla.tipo === "musica" && isla.datos.imagen ? String(isla.datos.imagen) : ""
                            source: ruta === "" ? "" : ruta.startsWith("/") ? "file://" + ruta : ruta
                            visible: status === Image.Ready
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: portadaBig.status !== Image.Ready
                            font.family: Tema.iconos; font.pixelSize: 24
                            color: isla.c.acento
                            text: isla.g(0xF075A)
                        }
                    }
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 64 - 14 - 28 - 14
                        height: txtBig.implicitHeight
                        Column {
                            id: txtBig
                            width: parent.width
                            spacing: 2
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                font.family: Tema.serif; font.pixelSize: 22
                                color: isla.c.texto
                                text: isla.tipo === "musica" ? String(isla.datos.titulo || "") : ""
                            }
                            Text {
                                width: parent.width; elide: Text.ElideRight
                                font.family: Tema.letra; font.pixelSize: 12
                                color: isla.c.texto2
                                text: isla.tipo === "musica" ? String(isla.datos.artista || "") : ""
                            }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: isla.expandida = false }
                    }
                    MiniBtn {
                        anchors.top: parent.top
                        tam: 26
                        icono: isla.g(0xF0143)
                        onPulsado: isla.expandida = false
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    MiniBtn { icono: isla.g(0xF04AE); onPulsado: Quickshell.execDetached(["playerctl", "previous"]) }
                    MiniBtn {
                        tam: 36; acento: true
                        icono: isla.datos.estado === "Playing" ? isla.g(0xF03E4) : isla.g(0xF040A)
                        onPulsado: Quickshell.execDetached(["playerctl", "play-pause"])
                    }
                    MiniBtn { icono: isla.g(0xF04AD); onPulsado: Quickshell.execDetached(["playerctl", "next"]) }
                    MiniBtn {
                        tam: 32
                        texto: Tema.t("Panel", "Panel")
                        onPulsado: {
                            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/panel.sh", "musica"]);
                            isla.expandida = false;
                            isla.activa = false;
                        }
                    }
                }
            }

            // 3a) Reloj compacto (Item envuelve Row + MouseArea para evitar aviso QML)
            Item {
                id: relojCompacto
                visible: isla.tipo === "reloj" && !isla.expandida
                anchors.centerIn: parent
                implicitWidth: relojRow.implicitWidth
                implicitHeight: relojRow.implicitHeight
                Row {
                    id: relojRow
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Tema.iconos; font.pixelSize: 18
                        color: isla.c.acento
                        text: isla.g(0xF051B)
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(260, Math.max(rt.implicitWidth, rx.implicitWidth))
                        Text {
                            id: rt
                            width: parent.width; elide: Text.ElideRight
                            font.family: Tema.letra; font.pixelSize: 14; font.weight: Font.DemiBold
                            color: isla.c.texto
                            text: isla.tipo === "reloj" ? String(isla.datos.titulo || "") : ""
                        }
                        Text {
                            id: rx
                            visible: text !== ""
                            width: parent.width; elide: Text.ElideRight
                            font.family: Tema.letra; font.pixelSize: 12
                            color: isla.c.texto2
                            text: isla.tipo === "reloj" ? String(isla.datos.texto || "") : ""
                        }
                    }
                    Text {
                        visible: isla.expandible
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Tema.iconos; font.pixelSize: 12
                        color: isla.c.tenue
                        text: isla.g(0xF0140)
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: isla.expandible
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: isla.expandida = true
                }
            }

            // 3b) Reloj expandido: cuenta atrás viva + Pausar/Seguir + Detener
            Column {
                id: relojExpandido
                visible: isla.tipo === "reloj" && isla.expandida
                anchors.fill: parent; anchors.margins: 16
                spacing: 10
                Row {
                    width: parent.width
                    spacing: 12
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: Tema.serif; font.pixelSize: 34
                        color: Reloj.pausado ? isla.c.texto2 : isla.c.texto
                        text: Reloj.texto(Reloj.segundos)
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 130
                        Text {
                            width: parent.width; elide: Text.ElideRight
                            font.family: Tema.letra; font.pixelSize: 13; font.weight: Font.DemiBold
                            color: isla.c.texto
                            text: Reloj.hay ? String(Reloj.estado.etiqueta || "") : ""
                        }
                        Text {
                            font.family: Tema.letra; font.pixelSize: 11
                            color: isla.c.texto2
                            text: Reloj.pausado ? Tema.t("En pausa", "Paused") : Tema.t("En marcha", "Running")
                        }
                    }
                    MiniBtn { anchors.top: parent.top; tam: 26; icono: isla.g(0xF0143); onPulsado: isla.expandida = false }
                }
                Rectangle {
                    visible: Reloj.cuenta
                    width: parent.width; height: 5; radius: 3
                    color: isla.c.fondo3
                    Rectangle {
                        width: parent.width * Reloj.avance; height: parent.height; radius: 3
                        color: Reloj.pausado ? isla.c.tenue : isla.c.acento
                        Behavior on width { NumberAnimation { duration: 900 } }
                    }
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10
                    MiniBtn {
                        acento: true; tam: 30
                        texto: Reloj.pausado ? Tema.t("Seguir", "Resume") : Tema.t("Pausar", "Pause")
                        onPulsado: Reloj.mandar(["alternar"])
                    }
                    MiniBtn {
                        tam: 30
                        texto: Tema.t("Detener", "Stop")
                        onPulsado: { Reloj.mandar(["detener"]); isla.expandida = false; isla.activa = false; }
                    }
                }
            }

            // 4) Grabación de pantalla: punto rojo + botón Detener, o confirmación al guardar
            Row {
                id: grabacionVista
                visible: isla.tipo === "grabacion"
                anchors.centerIn: parent
                spacing: 12
                Rectangle {
                    visible: isla.grabando
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10; height: 10; radius: 5
                    color: isla.c.alerta
                }
                Text {
                    visible: !isla.grabando
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Tema.iconos; font.pixelSize: 16
                    color: isla.c.bien || isla.c.acento
                    text: isla.g(0xF012C)
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        font.family: Tema.letra; font.pixelSize: 13; font.weight: Font.DemiBold
                        color: isla.c.texto
                        text: isla.grabando
                            ? Tema.t("Grabando pantalla", "Recording screen")
                            : Tema.t("Grabación guardada", "Recording saved")
                    }
                    Text {
                        visible: !isla.grabando && String(isla.datos.archivo || "") !== ""
                        width: Math.min(240, implicitWidth); elide: Text.ElideMiddle
                        font.family: Tema.letra; font.pixelSize: 11
                        color: isla.c.texto2
                        text: String(isla.datos.archivo || "")
                    }
                }
                MiniBtn {
                    visible: isla.grabando
                    anchors.verticalCenter: parent.verticalCenter
                    tam: 28; acento: true
                    texto: Tema.t("Detener", "Stop")
                    onPulsado: {
                        Quickshell.execDetached([Tema.cfg + "/hypr/scripts/ScreenRecord.sh"]);
                        isla.activa = false;
                    }
                }
            }

            // 5) Cambios de estado: ambiente, nivel de efectos, modo claro/oscuro
            Row {
                id: estadoVista
                visible: isla.tipo === "estado"
                anchors.centerIn: parent
                spacing: 12
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Tema.iconos; font.pixelSize: 17
                    color: isla.c.acento
                    text: isla.tipo === "estado" && String(isla.datos.icono || "") !== ""
                        ? String(isla.datos.icono)
                        : isla.g(0xF05E0)
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(310, Math.max(estTit.implicitWidth, estTxt.implicitWidth))
                    Text {
                        id: estTit
                        width: parent.width; elide: Text.ElideRight
                        font.family: Tema.serif; font.pixelSize: 19
                        color: isla.c.texto
                        text: isla.tipo === "estado" ? String(isla.datos.titulo || "") : ""
                    }
                    Text {
                        id: estTxt
                        visible: text !== ""
                        width: parent.width; elide: Text.ElideRight
                        font.family: Tema.letra; font.pixelSize: 12
                        color: isla.c.texto2
                        text: isla.tipo === "estado" ? String(isla.datos.texto || "") : ""
                    }
                }
            }

            // 6) Vista rápida (`hub`): se abre con `isla.sh abrir` / SUPER + I / clic en la barra
            Column {
                id: hubVista
                visible: isla.esHub
                anchors.fill: parent; anchors.margins: 16
                spacing: 11

                // Volumen
                Row {
                    width: parent.width
                    spacing: 10
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22; height: 22
                        Text {
                            anchors.centerIn: parent
                            font.family: Tema.iconos; font.pixelSize: 16
                            color: isla.hubVolMudo ? isla.c.tenue : isla.c.acento
                            text: isla.hubVolMudo ? isla.g(0xF075F) : isla.g(0xF057E)
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { isla.hubVolLocal = -1; Quickshell.execDetached(["pamixer", "-t"]); isla.programarOcultar(); }
                        }
                    }
                    Item {
                        id: hubVolSlider
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 22 - 42 - 20
                        height: 18
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 6; radius: 3
                            color: isla.c.fondo3
                            Rectangle {
                                height: parent.height; radius: 3
                                width: isla.hubVolMudo ? 0 : parent.width * isla.hubVolNivel / 100
                                color: isla.c.acento
                                Behavior on width { enabled: !hubVolMa.pressed; NumberAnimation { duration: 120 } }
                            }
                        }
                        MouseArea {
                            id: hubVolMa
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onPressed: e => isla.aplicarHubVol(e.x / hubVolSlider.width * 100, false)
                            onPositionChanged: e => { if (pressed) isla.aplicarHubVol(e.x / hubVolSlider.width * 100, false); }
                            onReleased: e => { isla.aplicarHubVol(e.x / hubVolSlider.width * 100, true); isla.programarOcultar(); }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 42; horizontalAlignment: Text.AlignRight
                        font.family: Tema.letra; font.pixelSize: 12; font.weight: Font.DemiBold
                        color: isla.c.texto
                        text: isla.hubVolMudo ? Tema.t("Mudo", "Mute") : isla.hubVolNivel + "%"
                    }
                }

                // Brillo (solo si hay backlight)
                Row {
                    visible: isla.hubConBrillo
                    width: parent.width
                    spacing: 10
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22; horizontalAlignment: Text.AlignHCenter
                        font.family: Tema.iconos; font.pixelSize: 16
                        color: isla.c.acento
                        text: isla.g(0xF00E0)
                    }
                    Item {
                        id: hubBriSlider
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 22 - 42 - 20
                        height: 18
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width; height: 6; radius: 3
                            color: isla.c.fondo3
                            Rectangle {
                                height: parent.height; radius: 3
                                width: parent.width * isla.hubBriNivel / 100
                                color: isla.c.acento
                                Behavior on width { enabled: !hubBriMa.pressed; NumberAnimation { duration: 120 } }
                            }
                        }
                        MouseArea {
                            id: hubBriMa
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onPressed: e => isla.aplicarHubBri(e.x / hubBriSlider.width * 100, false)
                            onPositionChanged: e => { if (pressed) isla.aplicarHubBri(e.x / hubBriSlider.width * 100, false); }
                            onReleased: e => { isla.aplicarHubBri(e.x / hubBriSlider.width * 100, true); isla.programarOcultar(); }
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 42; horizontalAlignment: Text.AlignRight
                        font.family: Tema.letra; font.pixelSize: 12; font.weight: Font.DemiBold
                        color: isla.c.texto
                        text: isla.hubBriNivel + "%"
                    }
                }

                // Accesos rápidos
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    MiniBtn {
                        tam: 30
                        icono: "\uf1de"
                        texto: Tema.t("Personalizar", "Customize")
                        onPulsado: {
                            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/alejo-shell.sh", "personalizar", "abrir"]);
                            isla.expandida = false; isla.activa = false;
                        }
                    }
                    MiniBtn {
                        tam: 30
                        texto: Tema.t("Panel", "Panel")
                        onPulsado: {
                            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/panel.sh", "todo"]);
                            isla.expandida = false; isla.activa = false;
                        }
                    }
                    MiniBtn {
                        tam: 30
                        texto: Tema.t("Fondos", "Walls")
                        onPulsado: {
                            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/alejo-shell.sh", "fondos", "abrir"]);
                            isla.expandida = false; isla.activa = false;
                        }
                    }
                    MiniBtn {
                        tam: 30
                        icono: "\uf00d"
                        onPulsado: { isla.expandida = false; isla.activa = false; }
                    }
                }
            }
        }
    }
}
