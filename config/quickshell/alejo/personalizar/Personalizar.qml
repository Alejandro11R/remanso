// Asistente visual de personalización de Remanso (`remanso personalizar`).
// Vive bajo demanda en quickshell/alejo: al cerrarse con Esc o clic afuera termina (0 MB en reposo).
// Sin desenfoques de GPU ni timers corriendo en segundo plano.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: per
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "alejo-personalizar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var c: Tema.c
    readonly property string alejo: Tema.casa + "/.local/bin/remanso"
    readonly property var mundoActual: Tema.c.mundo && Tema.c.mundo[Tema.es ? "es" : "en"] ? Tema.c.mundo[Tema.es ? "es" : "en"] : null
    property var estado: ({ ambiente: "normal", luz: false, dnd: false, calor: true, efectos: Tema.efectos })
    property bool widgetsOn: true
    property bool bateriaOn: true
    property bool fastfetchOn: true
    property bool btopOn: false
    property bool barraIsla: true
    property bool climaBarraOn: true
    property bool hoverBarraOn: false
    property string estiloBarra: "notch"
    property string paletaActual: "fondo"
    property bool sonidosOn: false
    property bool cursorOscuroOn: true

    // Mundos según la hora: su propia vista, en el lugar de los demás ajustes (juntos no caben en 768 de alto)
    property bool verHoras: false
    property var horas: null          // lo que dice mundos-hora.py --json
    property var fondos: []           // lo que dice thumbnails.py --json
    property var cambios: ({})        // momento → { ruta, hora } sin guardar todavía
    readonly property string mundosHora: Tema.cfg + "/hypr/UserScripts/mundos-hora.py"
    function abrirHoras() { verHoras = true; leeHoras.running = true; }
    function fondoDe(ruta) { return fondos.find(f => f.ruta === ruta) ?? null; }
    function nombreDe(ruta) {
        const f = fondoDe(ruta), m = f?.mundo?.[Tema.es ? "es" : "en"];
        return m?.nombre ?? String(ruta).split("/").pop().replace(/\.[^.]+$/, "");
    }
    // Se guarda cuando dejas de tocar: pasar por diez fondos no cambia el escritorio diez veces
    function cambiar(id, que, valor) {
        const n = Object.assign({}, cambios); n[id] = Object.assign({}, n[id]); n[id][que] = valor;
        cambios = n; guardaHoras.restart();
    }
    function otroFondo(m, paso) {
        if (!fondos.length) return;
        const i = fondos.findIndex(f => f.ruta === m.ruta);
        cambiar(m.id, "ruta", fondos[((i < 0 ? 0 : i + paso) + fondos.length) % fondos.length].ruta);
    }
    function minutos(h) { const p = h.split(":").map(Number); return p[0] * 60 + p[1]; }
    // Media hora antes o después, sin pasar al momento de al lado
    function otraHora(i, paso) {
        const l = momentos, v = minutos(l[i].hora) + paso * 30;
        if (v < 0 || v > 1439 || (i > 0 && v <= minutos(l[i - 1].hora)) || (i < l.length - 1 && v >= minutos(l[i + 1].hora))) return;
        cambiar(l[i].id, "hora", String(Math.floor(v / 60)).padStart(2, "0") + ":" + String(v % 60).padStart(2, "0"));
    }
    readonly property var momentos: (horas?.momentos ?? []).map(m => Object.assign({}, m, cambios[m.id]))
    function guardarHoras() {
        guardaHoras.stop();
        const ordenes = [];
        // Las horas de una en una podrían cruzarse a medio camino: van primero las que se alejan
        for (const m of (horas?.momentos ?? [])) {
            const n = cambios[m.id]; if (!n) continue;
            const a = [m.id]; if (n.hora && n.hora !== m.hora) a.push(n.hora); if (n.ruta && n.ruta !== m.ruta) a.push(n.ruta);
            if (a.length > 1) ordenes.push({ a: a, sube: !!n.hora && n.hora > m.hora });
        }
        const bajan = ordenes.filter(o => !o.sube), suben = ordenes.filter(o => o.sube).reverse();
        const todo = bajan.concat(suben).map(o => o.a);
        if (!todo.length) return;
        const args = ["sh", "-c", "p=$1; shift; while [ $# -gt 0 ]; do n=$1; shift; case $n in 2) python3 \"$p\" \"$1\" \"$2\"; shift 2 ;; 3) python3 \"$p\" \"$1\" \"$2\" \"$3\"; shift 3 ;; esac; done", "_", mundosHora];
        for (const a of todo) args.push(String(a.length), ...a);
        Quickshell.execDetached(args);
        // Lo guardado pasa a ser lo leído, sin esperar al disco
        horas = Object.assign({}, horas, { momentos: momentos });
        cambios = {};
    }
    Timer { id: guardaHoras; interval: 1200; onTriggered: per.guardarHoras() }
    Component.onDestruction: guardarHoras()
    Process {
        id: leeHoras
        command: ["python3", per.mundosHora, "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { per.horas = JSON.parse(text); } catch (e) { return; }
                leeFondos.running = true;
            }
        }
    }
    Process {
        id: leeFondos
        command: ["python3", Tema.cfg + "/hypr/UserScripts/thumbnails.py", per.horas?.carpeta ?? "", "--json"]
        stdout: StdioCollector { onStreamFinished: { try { per.fondos = JSON.parse(text); } catch (e) {} } }
    }

    function refrescar() {
        leeEstado.running = false;
        leeEstado.running = true;
        leeAjustes.running = false;
        leeAjustes.running = true;
    }
    function ejecutar(cmd) {
        Quickshell.execDetached(cmd);
        relee.restart();
    }
    function guardarArchivo(ruta, contenido) {
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1\"", "_", ruta, contenido]);
        relee.restart();
    }

    Component.onCompleted: refrescar()

    Timer { id: relee; interval: 320; onTriggered: per.refrescar() }

    Process {
        id: leeEstado
        command: [per.alejo, "ambiente", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { per.estado = Object.assign({}, per.estado, JSON.parse(text)); } catch (e) {}
            }
        }
    }
    Process {
        id: leeAjustes
        command: ["sh", "-c",
            "w=$(cat \"$1/alejodots/widgets\" 2>/dev/null | tr -d ' \\n'); " +
            "b=$(cat \"$1/alejodots/battery-care\" 2>/dev/null | tr -d ' \\n'); " +
            "f=$(cat \"$1/alejodots/fastfetch\" 2>/dev/null | tr -d ' \\n'); " +
            "bt=no; [ -f \"$1/btop/btop.conf\" ] && grep -q 'remanso.theme' \"$1/btop/btop.conf\" 2>/dev/null && bt=si; " +
            "bar=$(cat \"$1/alejodots/bar\" 2>/dev/null | tr -d ' \\n'); " +
            "bw=$(cat \"$1/alejodots/bar-weather\" 2>/dev/null | tr -d ' \\n'); " +
            "bh=$(cat \"$1/alejodots/bar-hover\" 2>/dev/null | tr -d ' \\n'); " +
            "bs=$(cat \"$1/alejodots/bar-style\" 2>/dev/null | tr -d ' \\n'); " +
            "pl=$(cat \"$1/alejodots/palette\" 2>/dev/null | tr -d ' \\n'); " +
            "sn=$(cat \"$1/alejodots/ui-sounds\" 2>/dev/null | tr -d ' \\n'); " +
            "cu=$(cat \"$1/alejodots/cursor\" 2>/dev/null | tr -d ' \\n'); " +
            "printf '%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s\\n' \"${w:-si}\" \"${b:-on}\" \"${f:-si}\" \"$bt\" \"${bar:-isla}\" \"${bw:-si}\" \"${bh:-no}\" \"${bs:-notch}\" \"${pl:-fondo}\" \"${sn:-no}\" \"${cu:-oscuro}\"", "_", Tema.cfg]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("|");
                per.widgetsOn = parts[0] !== "no";
                per.bateriaOn = parts[1] !== "off";
                per.fastfetchOn = parts[2] !== "no";
                per.btopOn = parts[3] === "si";
                per.barraIsla = parts[4] !== "waybar" && !Tema.ahorro;
                per.climaBarraOn = parts[5] !== "no";
                per.hoverBarraOn = parts[6] === "si";
                per.estiloBarra = parts[7] || "notch";
                per.paletaActual = parts[8] || "fondo";
                per.sonidosOn = parts[9] === "si";
                per.cursorOscuroOn = parts[10] !== "claro";
            }
        }
    }

    component Txt: Text {
        color: per.c.texto
        font.family: Tema.letra
        font.pixelSize: 13
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component Ico: Text {
        color: per.c.texto2
        font.family: Tema.iconos
        font.pixelSize: 14
    }
    component Pill: Rectangle {
        id: p
        property string icono: ""
        property string texto: ""
        property bool activo: false
        signal pulsado()
        implicitWidth: pRow.implicitWidth + 24
        implicitHeight: 34
        radius: 17
        color: activo ? per.c.acento : (pMa.containsMouse ? Qt.alpha(per.c.texto, 0.14) : Qt.alpha(per.c.texto, 0.06))
        border.width: activo ? 0 : 1
        border.color: Qt.alpha(per.c.texto, 0.14)
        Behavior on color { enabled: !Tema.ahorro; ColorAnimation { duration: 140 } }
        Row {
            id: pRow
            anchors.centerIn: parent
            spacing: 7
            Ico { visible: p.icono !== ""; anchors.verticalCenter: parent.verticalCenter; text: p.icono; color: p.activo ? per.c.sobre_acento : per.c.texto2; font.pixelSize: 13 }
            Txt { anchors.verticalCenter: parent.verticalCenter; text: p.texto; font.pixelSize: 12; font.bold: p.activo; color: p.activo ? per.c.sobre_acento : per.c.texto }
        }
        MouseArea { id: pMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.pulsado() }
    }
    // Botón chico de anterior, siguiente, menos y más
    component Paso: Rectangle {
        id: pa
        property string texto: ""
        property string nombre: ""
        signal pulsado()
        implicitWidth: 30; implicitHeight: 30; radius: 15
        color: paMa.containsMouse ? Qt.alpha(per.c.texto, 0.14) : Qt.alpha(per.c.texto, 0.06)
        Accessible.role: Accessible.Button; Accessible.name: nombre
        Ico { anchors.centerIn: parent; text: pa.texto; font.pixelSize: 11 }
        MouseArea { id: paMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pa.pulsado() }
    }
    component NivelCard: Rectangle {
        id: nc
        property string nivel: ""
        property string titulo: ""
        property string detalle: ""
        readonly property bool activo: Tema.efectos === nivel
        signal pulsado()
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: ncCol.implicitHeight + 20
        radius: 14
        color: activo ? Qt.alpha(per.c.acento, 0.16) : (ncMa.containsMouse ? Qt.alpha(per.c.texto, 0.10) : Qt.alpha(per.c.texto, 0.04))
        border.width: activo ? 1.5 : 1
        border.color: activo ? per.c.acento : Qt.alpha(per.c.texto, 0.12)
        Behavior on color { enabled: !Tema.ahorro; ColorAnimation { duration: 140 } }
        Column {
            id: ncCol
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
            spacing: 3
            Txt { width: parent.width; text: nc.titulo; font.pixelSize: 13; font.bold: nc.activo; color: nc.activo ? per.c.acento : per.c.texto }
            Txt { width: parent.width; text: nc.detalle; font.pixelSize: 11; color: per.c.texto2; wrapMode: Text.Wrap; maximumLineCount: 3 }
        }
        MouseArea { id: ncMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nc.pulsado() }
    }
    component SwitchRow: Rectangle {
        id: sr
        property string icono: ""
        property string titulo: ""
        property string detalle: ""
        property bool encendido: false
        signal alternar()
        Layout.fillWidth: true
        implicitHeight: 32
        radius: 12
        color: srMa.containsMouse ? Qt.alpha(per.c.texto, 0.07) : "transparent"
        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            spacing: 12
            Ico { text: sr.icono; color: sr.encendido ? per.c.acento : per.c.texto2; font.pixelSize: 15; Layout.preferredWidth: 18; horizontalAlignment: Text.AlignHCenter }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Txt { Layout.fillWidth: true; text: sr.titulo; font.pixelSize: 13 }
                Txt { Layout.fillWidth: true; text: sr.detalle; font.pixelSize: 11; color: per.c.tenue }
            }
            Rectangle {
                implicitWidth: 38; implicitHeight: 22; radius: 11
                color: sr.encendido ? per.c.acento : Qt.alpha(per.c.texto, 0.16)
                Behavior on color { enabled: !Tema.ahorro; ColorAnimation { duration: 150 } }
                Rectangle {
                    width: 16; height: 16; radius: 8
                    y: 3
                    x: sr.encendido ? 19 : 3
                    color: sr.encendido ? per.c.sobre_acento : per.c.texto
                    Behavior on x { enabled: !Tema.ahorro; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                }
            }
        }
        MouseArea { id: srMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sr.alternar() }
    }

    // Velo suave: clic afuera cierra
    Rectangle {
        id: velo
        anchors.fill: parent
        color: Qt.alpha(per.c.fondo, 0.42)
        opacity: 0
        Component.onCompleted: opacity = 1
        Behavior on opacity { enabled: !Tema.ahorro; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: per.cerrar() }
    }

    Rectangle {
        id: tarjeta
        anchors.centerIn: parent
        width: Math.min(596, parent.width - 36)
        height: cuerpo.implicitHeight + 36
        radius: 24
        color: Tema.vidrioDenso
        border.width: 1; border.color: Tema.bordeVidrio
        opacity: velo.opacity
        transform: Translate {
            id: entra
            y: Tema.ahorro ? 0 : 12
            Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }
        Component.onCompleted: entra.y = 0

        // Brillo fino superior
        Rectangle {
            anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 24; rightMargin: 24 }
            height: 1
            color: Qt.alpha(per.c.texto, 0.22)
        }
        MouseArea { anchors.fill: parent } // los clics dentro no cierran

        Item {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: per.cerrar()

            ColumnLayout {
                id: cuerpo
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 18 }
                spacing: 14

                // 1) Encabezado
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Txt {
                            text: "Remanso"
                            font.family: Tema.serif
                            font.pixelSize: 32
                        }
                        Txt {
                            Layout.fillWidth: true
                            color: per.c.texto2
                            font.pixelSize: 12
                            text: per.mundoActual
                                ? per.mundoActual.nombre + " · " + per.mundoActual.frase
                                : Tema.t("Ajustes visuales y de rendimiento en un solo lugar.", "Visual and performance settings in one place.")
                        }
                    }
                    Rectangle {
                        implicitWidth: 32; implicitHeight: 32; radius: 16
                        color: cerrarMa.containsMouse ? Qt.alpha(per.c.texto, 0.14) : Qt.alpha(per.c.texto, 0.06)
                        Ico { anchors.centerIn: parent; text: "\uf00d"; font.pixelSize: 13; color: per.c.texto2 }
                        MouseArea { id: cerrarMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: per.cerrar() }
                    }
                }

                // 2) Apariencia: modo claro/oscuro y selector de fondos/mundos
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Pill {
                        icono: per.c.mode === "claro" ? "\uf185" : "\uf186"
                        texto: per.c.mode === "claro" ? Tema.t("Modo claro activo", "Light mode on") : Tema.t("Modo oscuro activo", "Dark mode on")
                        activo: per.c.mode === "claro"
                        onPulsado: per.ejecutar([Tema.cfg + "/hypr/UserScripts/wallpaper-theme.py", "--toggle"])
                    }
                    Pill {
                        icono: "\uf03e"
                        texto: Tema.t("Cambiar fondo / Mundo", "Change wallpaper / World")
                        onPulsado: {
                            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/alejo-shell.sh", "fondos", "abrir"]);
                            per.cerrar();
                        }
                    }
                    Pill {
                        icono: "\uf017"
                        texto: per.verHoras ? Tema.t("Volver a los ajustes", "Back to settings") : Tema.t("Según la hora", "By the hour")
                        activo: per.verHoras
                        onPulsado: { if (per.verHoras) { per.guardarHoras(); per.verHoras = false; } else per.abrirHoras(); }
                    }
                    Item { Layout.fillWidth: true }
                }

                // 2a) Mundos según la hora
                ColumnLayout {
                    id: horasCol
                    visible: per.verHoras
                    Layout.fillWidth: true
                    spacing: 10
                    SwitchRow {
                        icono: "\uf017"
                        implicitHeight: 40
                        titulo: Tema.t("Mundos según la hora", "Worlds by the hour")
                        detalle: Tema.t("Un fondo por momento. Uno puesto a mano se queda hasta el siguiente.", "A wallpaper per moment. One set by hand stays until the next.")
                        encendido: per.horas?.encendido ?? false
                        onAlternar: {
                            if (!per.horas) return;
                            per.guardarHoras();
                            const e = !per.horas.encendido;
                            per.horas = Object.assign({}, per.horas, { encendido: e });
                            Quickshell.execDetached(["python3", per.mundosHora, e ? "encender" : "apagar"]);
                        }
                    }
                    Repeater {
                        model: per.momentos.length
                        Rectangle {
                            id: mo
                            required property int index
                            readonly property var m: per.momentos[index] ?? ({ id: "", nombre: "", hora: "00:00", ruta: "" })
                            readonly property bool ahora: (per.horas?.encendido ?? false) && per.horas.ahora === m.id
                            Layout.fillWidth: true
                            implicitHeight: 84
                            radius: 14
                            color: Qt.alpha(per.c.texto, 0.04)
                            border.width: ahora ? 1.5 : 1
                            border.color: ahora ? per.c.acento : Qt.alpha(per.c.texto, 0.12)
                            RowLayout {
                                anchors { fill: parent; margins: 8; rightMargin: 12 }
                                spacing: 12
                                Rectangle {
                                    Layout.preferredWidth: 121; Layout.fillHeight: true
                                    radius: 8; clip: true
                                    color: Qt.alpha(per.c.texto, 0.08)
                                    Image {
                                        anchors.fill: parent
                                        source: per.fondoDe(mo.m.ruta) ? "file://" + per.fondoDe(mo.m.ruta).miniatura : ""
                                        sourceSize.width: 242; fillMode: Image.PreserveAspectCrop; asynchronous: true
                                    }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Txt { Layout.fillWidth: true; text: mo.m.nombre; color: mo.ahora ? per.c.acento : per.c.texto2; font.pixelSize: 12 }
                                    Txt { Layout.fillWidth: true; text: per.nombreDe(mo.m.ruta); font.family: Tema.serif; font.pixelSize: 21 }
                                }
                                Paso { texto: "\uf053"; nombre: Tema.t("Fondo anterior", "Previous wallpaper"); onPulsado: per.otroFondo(mo.m, -1) }
                                Paso { texto: "\uf054"; nombre: Tema.t("Fondo siguiente", "Next wallpaper"); onPulsado: per.otroFondo(mo.m, 1) }
                                Item { implicitWidth: 6 }
                                Paso { texto: "\uf068"; nombre: Tema.t("Media hora antes", "Half an hour earlier"); onPulsado: per.otraHora(mo.index, -1) }
                                Txt { text: mo.m.hora; font.family: Tema.serif; font.pixelSize: 21; horizontalAlignment: Text.AlignHCenter; Layout.preferredWidth: 50 }
                                Paso { texto: "\uf067"; nombre: Tema.t("Media hora después", "Half an hour later"); onPulsado: per.otraHora(mo.index, 1) }
                            }
                        }
                    }
                }

                // 2b) Paleta de color: extraída del fondo o 7 paletas propias (incluye Nocturno)
                Flow {
                    visible: !per.verHoras
                    Layout.fillWidth: true
                    spacing: 5
                    Txt { height: 24; verticalAlignment: Text.AlignVCenter; text: Tema.t("Paleta:", "Palette:"); color: per.c.tenue; font.pixelSize: 11 }
                    Repeater {
                        model: [
                            ["fondo", Tema.t("Del fondo", "Wallpaper")],
                            ["nocturno", Tema.t("Nocturno", "Nocturne")],
                            ["musgo", Tema.t("Musgo", "Moss")],
                            ["glaciar", Tema.t("Glaciar", "Glacier")],
                            ["tinta", Tema.t("Tinta", "Ink")],
                            ["ciruela", Tema.t("Ciruela", "Plum")],
                            ["arena", Tema.t("Arena", "Sand")],
                            ["coral", Tema.t("Coral", "Coral")]
                        ]
                        Rectangle {
                            id: palChip
                            required property var modelData
                            readonly property bool activo: per.paletaActual === modelData[0]
                            implicitWidth: palTxt.implicitWidth + 12
                            implicitHeight: 24
                            radius: 12
                            color: activo ? per.c.acento : (palMa.containsMouse ? Qt.alpha(per.c.texto, 0.14) : Qt.alpha(per.c.texto, 0.06))
                            border.width: activo ? 0 : 1
                            border.color: Qt.alpha(per.c.texto, 0.14)
                            Txt { id: palTxt; anchors.centerIn: parent; text: palChip.modelData[1]; font.pixelSize: 11; font.bold: palChip.activo; color: palChip.activo ? per.c.sobre_acento : per.c.texto }
                            MouseArea {
                                id: palMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    per.paletaActual = palChip.modelData[0];
                                    per.ejecutar([Tema.cfg + "/hypr/UserScripts/wallpaper-theme.py", "--palette", palChip.modelData[0]]);
                                }
                            }
                        }
                    }
                }

                // 3) Nivel de efectos + estilo de Isla
                ColumnLayout {
                    visible: !per.verHoras
                    Layout.fillWidth: true
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Txt { text: Tema.t("Nivel de efectos", "Effects level"); color: per.c.texto2; font.pixelSize: 12; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Txt { text: Tema.t("Isla:", "Island:"); color: per.c.tenue; font.pixelSize: 11 }
                        Repeater {
                            model: [["notch", Tema.t("Notch", "Notch")], ["notch-vidrio", Tema.t("Vidrio", "Glass")], ["pildora", Tema.t("Píldora", "Pill")]]
                            Rectangle {
                                id: esChip
                                required property var modelData
                                readonly property bool activo: per.estiloBarra === modelData[0]
                                implicitWidth: esTxt.implicitWidth + 18
                                implicitHeight: 24
                                radius: 12
                                color: activo ? per.c.acento : (esMa.containsMouse ? Qt.alpha(per.c.texto, 0.14) : Qt.alpha(per.c.texto, 0.06))
                                border.width: activo ? 0 : 1
                                border.color: Qt.alpha(per.c.texto, 0.14)
                                Txt { id: esTxt; anchors.centerIn: parent; text: esChip.modelData[1]; font.pixelSize: 11; font.bold: esChip.activo; color: esChip.activo ? per.c.sobre_acento : per.c.texto }
                                MouseArea { id: esMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: per.guardarArchivo(Tema.cfg + "/alejodots/bar-style", esChip.modelData[0]) }
                            }
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        NivelCard {
                            nivel: "ahorro"
                            titulo: Tema.t("Ahorro", "Saver")
                            detalle: Tema.t("Sin isla, desenfoque ni animaciones.", "No island, blur or animations.")
                            onPulsado: per.ejecutar([per.alejo, "efectos", "ahorro"])
                        }
                        NivelCard {
                            nivel: "equilibrado"
                            titulo: Tema.t("Equilibrado", "Balanced")
                            detalle: Tema.t("Vidrio falso e isla interactiva. Pensado para Celeron.", "Faux glass & interactive island. Built for Celeron.")
                            onPulsado: per.ejecutar([per.alejo, "efectos", "equilibrado"])
                        }
                        NivelCard {
                            nivel: "completo"
                            titulo: Tema.t("Completo", "Full")
                            detalle: Tema.t("Desenfoque fuerte, sombras amplias y transiciones largas.", "Strong blur, deep shadows and slow transitions.")
                            onPulsado: per.ejecutar([per.alejo, "efectos", "completo"])
                        }
                    }
                }

                // 4) Módulos y cuidados
                Rectangle {
                    visible: !per.verHoras
                    Layout.fillWidth: true
                    implicitHeight: swCol.implicitHeight + 10
                    radius: 16
                    color: Qt.alpha(per.c.texto, 0.04)
                    border.width: 1; border.color: Qt.alpha(per.c.texto, 0.10)
                    ColumnLayout {
                        id: swCol
                        anchors { fill: parent; margins: 5 }
                        spacing: 0
                        SwitchRow {
                            icono: "\uf2d0"
                            titulo: Tema.t("Barra con Isla Dinámica", "Dynamic Island Bar")
                            detalle: Tema.t("Barra unificada de Quickshell con Hub de 4 pestañas. Apagado usa Waybar.", "Unified Quickshell bar with 4-tab Hub. Off uses Waybar.")
                            encendido: per.barraIsla
                            onAlternar: per.ejecutar(["bash", Tema.cfg + "/hypr/UserScripts/barra.sh", per.barraIsla ? "waybar" : "isla"])
                        }
                        SwitchRow {
                            icono: "\uf0c2"
                            titulo: Tema.t("Clima en la píldora", "Weather in pill")
                            detalle: Tema.t("Muestra la temperatura junto a la fecha en la Isla compacta.", "Shows temperature beside the date in the compact Island.")
                            encendido: per.climaBarraOn
                            onAlternar: per.guardarArchivo(Tema.cfg + "/alejodots/bar-weather", per.climaBarraOn ? "no" : "si")
                        }
                        SwitchRow {
                            icono: "\uf245"
                            titulo: Tema.t("Abrir Isla al pasar el mouse", "Open Island on hover")
                            detalle: Tema.t("Despliega el Hub tras mantener el cursor sobre la píldora.", "Opens the Hub after hovering over the pill.")
                            encendido: per.hoverBarraOn
                            onAlternar: per.guardarArchivo(Tema.cfg + "/alejodots/bar-hover", per.hoverBarraOn ? "no" : "si")
                        }
                        SwitchRow {
                            icono: "\uf0ac"
                            titulo: Tema.t("Mundos en escritorio vacío", "Worlds on empty desktop")
                            detalle: Tema.t("Muestra el nombre y frase del fondo cuando no hay ventanas.", "Shows the wallpaper's world name and phrase when empty.")
                            encendido: per.widgetsOn
                            onAlternar: per.guardarArchivo(Tema.cfg + "/alejodots/widgets", per.widgetsOn ? "no" : "si")
                        }
                        SwitchRow {
                            icono: "\uf2c9"
                            titulo: Tema.t("Cuidar el calor", "Heat care")
                            detalle: Tema.t("Baja efectos automáticamente si el equipo supera 88 °C.", "Lowers effects automatically if the PC passes 88 °C.")
                            encendido: per.estado.calor
                            onAlternar: per.ejecutar([per.alejo, "calor", per.estado.calor ? "apagar" : "encender"])
                        }
                        SwitchRow {
                            icono: "\uf242"
                            titulo: Tema.t("Cuidar la batería", "Battery care")
                            detalle: Tema.t("Pasa a modo Ligero al bajar del 20 % sin cargador.", "Switches to Light below 20% when unplugged.")
                            encendido: per.bateriaOn
                            onAlternar: per.ejecutar([per.alejo, "bateria", per.bateriaOn ? "apagar" : "encender"])
                        }
                        SwitchRow {
                            icono: "\uf0eb"
                            titulo: Tema.t("Luz cálida", "Warm light")
                            detalle: Tema.t("Filtro nocturno para descansar la vista.", "Night filter to rest your eyes.")
                            encendido: per.estado.luz
                            onAlternar: per.ejecutar([Tema.cfg + "/hypr/scripts/Hyprsunset.sh", "toggle"])
                        }
                        SwitchRow {
                            icono: "\uf1f6"
                            titulo: Tema.t("No molestar", "Do not disturb")
                            detalle: Tema.t("Silencia las notificaciones temporalmente.", "Temporarily silences notifications.")
                            encendido: per.estado.dnd
                            onAlternar: per.ejecutar(["swaync-client", "--toggle-dnd"])
                        }
                        SwitchRow {
                            icono: "\uf120"
                            titulo: Tema.t("Fastfetch al abrir terminal", "Fastfetch on terminal open")
                            detalle: Tema.t("Muestra el resumen ligero de Remanso (35 ms).", "Shows the light Remanso summary (35 ms).")
                            encendido: per.fastfetchOn
                            onAlternar: per.guardarArchivo(Tema.cfg + "/alejodots/fastfetch", per.fastfetchOn ? "no" : "si")
                        }
                        SwitchRow {
                            icono: "\uf080"
                            titulo: Tema.t("Tema dinámico en btop", "Dynamic theme in btop")
                            detalle: Tema.t("Usa la paleta del fondo en el monitor de sistema.", "Uses your wallpaper palette in the system monitor.")
                            encendido: per.btopOn
                            onAlternar: per.ejecutar(["sh", "-c",
                                "f=\"$1/btop/btop.conf\"; [ -f \"$f\" ] || exit 0; " +
                                "if [ \"$2\" = si ]; then sed -i 's|^color_theme = .*|color_theme = \"$HOME/.config/btop/themes/remanso.theme\"|' \"$f\"; " +
                                "else sed -i 's|^color_theme = .*|color_theme = \"Default\"|' \"$f\"; fi",
                                "_", Tema.cfg, per.btopOn ? "no" : "si"])
                        }
                        SwitchRow {
                            icono: "\uf028"
                            titulo: Tema.t("Sonidos sutiles de interfaz", "Subtle UI sounds")
                            detalle: Tema.t("Tonos suaves al abrir la Isla, copiar o capturar.", "Soft tones when opening the Island, copying or capturing.")
                            encendido: per.sonidosOn
                            onAlternar: per.guardarArchivo(Tema.cfg + "/alejodots/ui-sounds", per.sonidosOn ? "no" : "si")
                        }
                        SwitchRow {
                            icono: "\uf245"
                            titulo: Tema.t("Cursor obsidiana", "Obsidian cursor")
                            detalle: Tema.t("Puntero oscuro acorde al tema (apagado usa cursor claro).", "Dark pointer matching the theme (off uses light cursor).")
                            encendido: per.cursorOscuroOn
                            onAlternar: per.ejecutar(["bash", Tema.cfg + "/hypr/UserScripts/cursor.sh", per.cursorOscuroOn ? "claro" : "oscuro"])
                        }
                    }
                }

                // 5) Ambiente e idioma
                RowLayout {
                    visible: !per.verHoras
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [["normal", Tema.t("Normal", "Normal")], ["estudio", Tema.t("Estudio", "Study")],
                                ["noche", Tema.t("Noche", "Night")], ["ligero", Tema.t("Ligero", "Light")]]
                        Pill {
                            required property var modelData
                            texto: modelData[1]
                            activo: per.estado.ambiente === modelData[0]
                            onPulsado: per.ejecutar([per.alejo, "ambiente", modelData[0]])
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Pill {
                        icono: "\uf1ab"
                        texto: Tema.es ? "Español" : "English"
                        onPulsado: per.guardarArchivo(Tema.cfg + "/alejodots/language", Tema.es ? "en" : "es")
                    }
                }
            }
        }
    }
}
