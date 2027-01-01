// La orilla: el lanzador de Remanso. El agua sube desde abajo y abres algo.
// Modos: Apps, Ventanas abiertas, Portapapeles, Calculadora (`=`) y Acciones Remanso (`>`).
// Vive bajo demanda en quickshell/alejo: al cerrarse termina (0 MB en reposo).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../comunes"
import "../comunes/agua.js" as A

PanelWindow {
    id: lz
    property string monitor: ""
    property string inicio: "apps"        // "ventanas": abre en esa pestaña
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "alejo-lanzador"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var c: Tema.c
    readonly property string alejo: Tema.casa + "/.local/bin/remanso"
    property string modo: inicio          // apps | ventanas | clip | calc | acciones
    property string query: ""
    property int sel: 0
    property var ventanas: []
    property var apps: []
    property bool appsListas: false
    property var clipItems: []
    property bool clipCargado: false
    property string clipFiltro: "todo"    // todo | texto | img | link
    property string clipPrevImg: ""
    property string clipPrevRaw: ""
    readonly property string tmpClipPrev: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/remanso-clip-prev.png"
    property string calcRes: ""
    property string calcExpr: ""

    readonly property string modoEfectivo: {
        if (query.startsWith("=")) return "calc";
        if (query.startsWith(">")) return "acciones";
        return modo;
    }
    readonly property string filtro: {
        if (query.startsWith("=") || query.startsWith(">")) return query.slice(1).trim();
        return query.trim();
    }
    // Dice si un texto tiene todas las palabras buscadas, sin tildes ni mayúsculas
    readonly property var palabras: A.llano(filtro).split(/\s+/).filter(p => p !== "")
    function coincide(t) { const l = A.llano(t); return palabras.every(p => l.includes(p)); }

    readonly property var accionesBase: [
        { id: "tema", icono: "\uf186", titulo: Tema.t("Modo claro / oscuro", "Light / dark mode"), sub: "SUPER + SHIFT + T", cmd: [Tema.cfg + "/hypr/UserScripts/wallpaper-theme.py", "--toggle"] },
        { id: "fondos", icono: "\uf03e", titulo: Tema.t("Elegir fondo / Mundo", "Choose wallpaper / World"), sub: "SUPER + W", cmd: [Tema.cfg + "/hypr/UserScripts/alejo-shell.sh", "fondos", "abrir"] },
        { id: "per", icono: "\uf013", titulo: Tema.t("Personalizar Remanso", "Customize Remanso"), sub: "SUPER + ,", cmd: [Tema.cfg + "/hypr/UserScripts/alejo-shell.sh", "personalizar", "abrir"] },
        { id: "norm", icono: "\uf111", titulo: Tema.t("Ambiente: Normal", "Profile: Normal"), sub: "remanso ambiente normal", cmd: [lz.alejo, "ambiente", "normal"] },
        { id: "est", icono: "\uf02d", titulo: Tema.t("Ambiente: Estudio", "Profile: Study"), sub: "remanso ambiente estudio", cmd: [lz.alejo, "ambiente", "estudio"] },
        { id: "noc", icono: "\uf186", titulo: Tema.t("Ambiente: Noche", "Profile: Night"), sub: "remanso ambiente noche", cmd: [lz.alejo, "ambiente", "noche"] },
        { id: "lig", icono: "\uf0e7", titulo: Tema.t("Ambiente: Ligero", "Profile: Light"), sub: "remanso ambiente ligero", cmd: [lz.alejo, "ambiente", "ligero"] },
        { id: "s_notch", icono: "\uf2d0", titulo: Tema.t("Isla: Notch OLED", "Island: OLED Notch"), sub: "bar-style = notch", cmd: ["sh", "-c", "mkdir -p \"$1/alejodots\" && printf 'notch\\n' > \"$1/alejodots/bar-style\"", "_", Tema.cfg] },
        { id: "s_vid", icono: "\uf2d2", titulo: Tema.t("Isla: Notch Vidrio", "Island: Glass Notch"), sub: "bar-style = notch-vidrio", cmd: ["sh", "-c", "mkdir -p \"$1/alejodots\" && printf 'notch-vidrio\\n' > \"$1/alejodots/bar-style\"", "_", Tema.cfg] },
        { id: "s_pil", icono: "\uf205", titulo: Tema.t("Isla: Píldora flotante", "Island: Floating Pill"), sub: "bar-style = pildora", cmd: ["sh", "-c", "mkdir -p \"$1/alejodots\" && printf 'pildora\\n' > \"$1/alejodots/bar-style\"", "_", Tema.cfg] },
        { id: "gota", icono: "\uf1fb", titulo: Tema.t("Cuentagotas de color", "Color picker"), sub: "SUPER + ALT + K", cmd: [Tema.cfg + "/hypr/UserScripts/alejo-shell.sh", "cuentagotas", "abrir"] },
        { id: "lock", icono: "\uf023", titulo: Tema.t("Bloquear pantalla", "Lock screen"), sub: "hyprlock", cmd: [Tema.cfg + "/hypr/UserScripts/bloquear.sh"] },
        { id: "sesion", icono: "\uf011", titulo: Tema.t("Menú de apagado", "Power menu"), sub: Tema.t("Bloquear, suspender, reiniciar", "Lock, suspend, reboot"), cmd: [Tema.cfg + "/hypr/UserScripts/alejo-shell.sh", "sesion", "abrir"] },
        { id: "clean", icono: "\uf1f8", titulo: Tema.t("Limpiar caché", "Clean cache"), sub: "SUPER + SHIFT + C", cmd: [Tema.cfg + "/hypr/scripts/SystemClean.sh"] }
    ]

    readonly property var resultados: {
        const m = modoEfectivo;
        if (m === "calc") {
            if (filtro === "") return [];
            return [{
                tipo: "calc",
                titulo: calcRes !== "" ? calcRes : "…",
                sub: filtro + "  ·  " + Tema.t("Enter copia el resultado", "Enter copies result"),
                icono: "\uf1ec",
                badge: "CALC"
            }];
        }
        if (m === "clip") {
            const out = [];
            for (let i = 0; i < clipItems.length; i++) {
                const it = clipItems[i];
                if (clipFiltro === "img" && !it.esImg) continue;
                if (clipFiltro === "link" && !it.esLink) continue;
                if (clipFiltro === "texto" && (it.esImg || it.esLink)) continue;
                if (coincide(it.texto)) out.push(it);
                if (out.length >= 24) break;
            }
            return out;
        }
        if (m === "acciones") {
            const out = [];
            for (let i = 0; i < accionesBase.length; i++) {
                const a = accionesBase[i];
                if (coincide(a.titulo + " " + a.sub)) {
                    out.push({ tipo: "accion", titulo: a.titulo, sub: a.sub, icono: a.icono, cmd: a.cmd, badge: "" });
                }
            }
            return out;
        }
        if (m === "ventanas")
            return ventanas.filter(v => coincide(v.titulo + " " + v.clase))
                .map(v => ({ tipo: "ventana", titulo: v.titulo, sub: v.clase, icono: "\uf2d0", iconName: v.clase, addr: v.addr, badge: v.ws }));
        // Solo apps: con las ventanas mezcladas, buscar "brave" y dar Enter iba a una pestaña abierta. Antes, las que coinciden por su nombre
        const out = [], otras = [];
        for (const ap of apps) {
            const porNombre = coincide(ap.nombre);
            if (porNombre || coincide(ap.nombre + " " + ap.busca))
                (porNombre ? out : otras).push({ tipo: "app", titulo: ap.nombre, sub: ap.desc || ap.exec, icono: "\uf2d2", desktop: ap.id, exec: ap.exec, iconName: ap.icon, badge: "" });
        }
        out.push(...otras);
        if (out.length === 0 && filtro !== "" && appsListas)
            out.push({ tipo: "ejecutar", titulo: Tema.t("Ejecutar «%1»", "Run “%1”").arg(filtro), sub: Tema.t("Como una orden de la terminal", "As a terminal command"), icono: "\uf120", orden: filtro, badge: "" });
        return out;
    }

    onModoEfectivoChanged: {
        sel = 0;
        if (modoEfectivo === "clip" && !clipCargado) cargarClip();
        if (modoEfectivo === "calc" && filtro !== "") calcTimer.restart();
        programarPreview();
    }
    onSelChanged: programarPreview()
    onClipFiltroChanged: { sel = 0; programarPreview(); }
    function programarPreview() {
        if (modoEfectivo === "clip" && resultados[sel] && resultados[sel].esImg) {
            prevTimer.restart();
        } else {
            prevTimer.stop();
            clipPrevImg = "";
        }
    }
    Component.onDestruction: Quickshell.execDetached(["rm", "-f", lz.tmpClipPrev])
    onFiltroChanged: {
        sel = 0;
        if (modoEfectivo === "calc") {
            if (filtro === "") calcRes = "";
            else calcTimer.restart();
        }
    }

    function cambiarModo(nuevo) {
        if (query.startsWith("=") || query.startsWith(">")) campo.texto = "";
        modo = nuevo;
        sel = 0;
        if (nuevo === "clip" && !clipCargado) cargarClip();
        campo.enfoca();
    }
    function ciclarModo(dir) {
        const ms = ["apps", "ventanas", "clip", "calc", "acciones"];
        const idx = ms.indexOf(modoEfectivo);
        cambiarModo(ms[(idx + dir + ms.length) % ms.length]);
    }
    function mueve(a) {
        if (resultados.length === 0) return;
        sel = Math.max(0, a);
        lista.positionViewAtIndex(sel, ListView.Contain);
    }
    function cargarClip() {
        clipCargado = true;
        if (!leeClip.running) leeClip.running = true;
    }
    function ejecutar(it) {
        if (!it) return;
        if (it.tipo === "ventana") {
            // Espera a que esto suelte el teclado; si no, Hyprland devuelve el foco a la ventana de antes
            Quickshell.execDetached(["sh", "-c", "sleep 0.25; exec hyprctl dispatch \"$1\"", "sh", "hl.dsp.focus({ window = \"address:" + it.addr + "\" })"]);
        } else if (it.tipo === "app") {
            if (it.desktop) {
                Quickshell.execDetached(["gtk-launch", it.desktop]);
                Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/lanzador-datos.py", "uso", it.desktop]);
            }
            else if (it.exec) Quickshell.execDetached(["sh", "-c", it.exec]);
        } else if (it.tipo === "clip") {
            Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode | wl-copy", "_", it.raw]);
            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/isla.sh", "estado", Tema.t("Copiado", "Copied"), it.texto.slice(0, 40), "\uf0ea"]);
        } else if (it.tipo === "calc") {
            if (calcRes === "" || calcRes === "…") return;
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "_", calcRes]);
            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/isla.sh", "estado", Tema.t("Resultado copiado", "Result copied"), calcRes, "\uf1ec"]);
        } else if (it.tipo === "ejecutar") {
            Quickshell.execDetached(["sh", "-c", it.orden]);
        } else if (it.tipo === "accion") {
            Quickshell.execDetached(it.cmd);
        }
        lz.cerrar();
    }

    Component.onCompleted: {
        leeApps.running = true;
        campo.enfoca();
        agua.onda();
    }

    Timer {
        id: calcTimer
        interval: 120
        onTriggered: {
            const ex = lz.filtro.trim();
            if (ex === "") { lz.calcRes = ""; return; }
            lz.calcExpr = ex;
            leeCalc.running = false;
            leeCalc.running = true;
        }
    }
    Timer {
        id: prevTimer
        interval: 140
        onTriggered: {
            const it = lz.resultados[lz.sel];
            if (!it || !it.esImg || !it.raw) { lz.clipPrevImg = ""; return; }
            lz.clipPrevRaw = it.raw;
            decClipPrev.running = false;
            decClipPrev.running = true;
        }
    }
    Process {
        id: decClipPrev
        command: ["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode > \"$2\"", "_", lz.clipPrevRaw, lz.tmpClipPrev]
        onExited: code => {
            lz.clipPrevImg = code === 0 ? ("file://" + lz.tmpClipPrev + "?v=" + Date.now()) : "";
        }
    }

    Process {
        id: leeApps
        command: [Tema.cfg + "/hypr/UserScripts/lanzador-datos.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    lz.ventanas = Array.isArray(d.ventanas) ? d.ventanas : [];
                    lz.apps = Array.isArray(d.apps) ? d.apps : [];
                } catch (e) {}
                lz.appsListas = true;
            }
        }
    }

    Process {
        id: leeClip
        command: ["sh", "-c", "command -v cliphist >/dev/null 2>&1 && cliphist list | head -n 40 || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text || "").split("\n").filter(l => l.trim() !== "");
                const out = [];
                for (let i = 0; i < lines.length; i++) {
                    const raw = lines[i];
                    const tab = raw.indexOf("\t");
                    let label = (tab >= 0 ? raw.slice(tab + 1) : raw).trim();
                    const esImg = /^\[\[\s*binary data\b/i.test(label);
                    const esLink = !esImg && /^https?:\/\//i.test(label);
                    if (esImg) {
                        const res = label.match(/(\d+\s*[x×]\s*\d+)/);
                        const base = Tema.t("[Imagen]", "[Image]");
                        label = res ? (base.slice(0, -1) + " · " + res[1].replace("x", "×") + "]") : base;
                    }
                    out.push({ tipo: "clip", raw: raw, texto: label, titulo: label, esImg: esImg, esLink: esLink, sub: esImg ? Tema.t("Imagen en portapapeles", "Clipboard image") : esLink ? Tema.t("Enlace", "Link") : Tema.t("Enter para copiar", "Enter to copy"), icono: esImg ? "\uf03e" : esLink ? "\uf0c1" : "\uf0ea", badge: "" });
                }
                lz.clipItems = out;
            }
        }
    }

    Process {
        id: leeCalc
        command: ["python3", "-c",
            "import ast,math,operator,shutil,subprocess,sys\n" +
            "ex=sys.argv[1].strip()\n" +
            "if not ex: raise SystemExit\n" +
            "if shutil.which('qalc'):\n" +
            " r=subprocess.run(['qalc','-t','-set','ignore dot off',ex],capture_output=True,text=True,timeout=2)\n" +
            " out=r.stdout.strip().splitlines()[-1] if r.stdout.strip() else ''\n" +
            " if out: print(out); raise SystemExit\n" +
            "OPS={ast.Add:operator.add,ast.Sub:operator.sub,ast.Mult:operator.mul,ast.Div:operator.truediv,ast.Pow:operator.pow,ast.Mod:operator.mod,ast.USub:operator.neg,ast.UAdd:operator.pos}\n" +
            "def ev(n):\n" +
            " if isinstance(n,ast.Constant) and isinstance(n.value,(int,float)): return n.value\n" +
            " if isinstance(n,ast.BinOp) and type(n.op) in OPS: return OPS[type(n.op)](ev(n.left),ev(n.right))\n" +
            " if isinstance(n,ast.UnaryOp) and type(n.op) in OPS: return OPS[type(n.op)](ev(n.operand))\n" +
            " raise ValueError\n" +
            "try:\n" +
            " v=ev(ast.parse(ex.replace('^','**'),mode='eval').body)\n" +
            " print(f'{v:g}' if isinstance(v,float) else str(v))\n" +
            "except Exception: print('—')",
            lz.calcExpr
        ]
        stdout: StdioCollector {
            onStreamFinished: lz.calcRes = String(text || "").trim()
        }
    }

    component Txt: Text {
        color: lz.c.texto
        font.family: Tema.letra
        font.pixelSize: 13
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component Ico: Text {
        color: lz.c.texto2
        font.family: Tema.iconos
        font.pixelSize: 14
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // Fondo tenue clicable para cerrar
    Rectangle {
        anchors.fill: parent
        color: lz.c.mode === "claro" ? "#40e8e6ef" : "#5c07090d"
        MouseArea { anchors.fill: parent; onClicked: lz.cerrar() }
    }

    // El agua
    Item {
        id: card
        width: Math.min(900, lz.width - 40)
        height: Math.min(520, Math.round(lz.height * 0.72))
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        transform: Translate { id: sube }
        NumberAnimation { target: card; property: "opacity"; running: true; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
        NumberAnimation { target: sube; property: "y"; running: !Tema.ahorro; from: 40; to: 0; duration: 260; easing.type: Easing.OutCubic }

        Agua { id: agua; anchors.fill: parent; orilla: true }
        MouseArea { anchors.fill: parent }   // tocar el agua no cierra

        ColumnLayout {
            id: col
            anchors { fill: parent; topMargin: 38; bottomMargin: 14; leftMargin: card.width * 0.15; rightMargin: card.width * 0.15 }
            spacing: 10

            Campo {
                id: campo
                Layout.fillWidth: true
                onTextoChanged: lz.query = texto
                nombre: lz.modoEfectivo === "calc" ? Tema.t("calculadora", "calculator")
                    : lz.modoEfectivo === "clip" ? Tema.t("portapapeles", "clipboard")
                    : lz.modoEfectivo === "acciones" ? Tema.t("acciones", "actions")
                    : lz.modoEfectivo === "ventanas" ? Tema.t("ventanas", "windows") : "apps"
                pregunta: lz.modoEfectivo === "calc" ? Tema.t("Escribe una cuenta…", "Type a sum…")
                    : lz.modoEfectivo === "clip" ? Tema.t("Buscar en lo copiado…", "Search what you copied…")
                    : lz.modoEfectivo === "acciones" ? Tema.t("¿Qué hacemos?", "What shall we do?")
                    : lz.modoEfectivo === "ventanas" ? Tema.t("Buscar una ventana…", "Search a window…")
                    : Tema.t("¿Qué abrimos?", "What shall we open?")
                onTecla: e => {
                    const n = lz.resultados.length;
                    e.accepted = true;
                    if (e.key === Qt.Key_Escape) lz.cerrar();
                    else if (e.key === Qt.Key_Tab) lz.ciclarModo(1);
                    else if (e.key === Qt.Key_Backtab) lz.ciclarModo(-1);
                    else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) lz.ejecutar(lz.resultados[lz.sel]);
                    else if (e.key === Qt.Key_Down) lz.mueve((lz.sel + 1) % Math.max(1, n));
                    else if (e.key === Qt.Key_Up) lz.mueve((lz.sel - 1 + n) % Math.max(1, n));
                    else if (e.key === Qt.Key_PageDown) lz.mueve(Math.min(n - 1, lz.sel + 6));
                    else if (e.key === Qt.Key_PageUp) lz.mueve(Math.max(0, lz.sel - 6));
                    else e.accepted = false;
                }
            }

            // Pestañas de modo
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        ["apps", "\uf002", "Apps"],
                        ["ventanas", "\uf2d0", Tema.t("Ventanas", "Windows")],
                        ["clip", "\uf0ea", Tema.t("Portapapeles", "Clipboard")],
                        ["calc", "\uf1ec", Tema.t("Calc", "Calc")],
                        ["acciones", "\uf0e7", Tema.t("Acciones", "Actions")]
                    ]
                    Rectangle {
                        id: tabP
                        required property var modelData
                        readonly property bool activo: lz.modoEfectivo === modelData[0]
                        implicitWidth: tabRow.implicitWidth + 18
                        implicitHeight: 26
                        radius: 13
                        color: activo ? lz.c.acento : (tabMa.containsMouse ? Qt.alpha(lz.c.texto, 0.12) : Qt.alpha(lz.c.texto, 0.05))
                        Row {
                            id: tabRow
                            anchors.centerIn: parent
                            spacing: 6
                            Ico { anchors.verticalCenter: parent.verticalCenter; text: tabP.modelData[1]; font.pixelSize: 11; color: tabP.activo ? lz.c.sobre_acento : lz.c.texto2 }
                            Txt { anchors.verticalCenter: parent.verticalCenter; text: tabP.modelData[2]; font.pixelSize: 11; font.bold: tabP.activo; color: tabP.activo ? lz.c.sobre_acento : lz.c.texto2 }
                        }
                        MouseArea { id: tabMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: lz.cambiarModo(tabP.modelData[0]) }
                    }
                }
                Item { Layout.fillWidth: true }
                Txt { text: Tema.t("Tab cambia · ↑↓ mueve", "Tab switches · ↑↓ move"); font.pixelSize: 10; color: lz.c.tenue }
            }

            // Filtros del portapapeles
            RowLayout {
                Layout.fillWidth: true
                visible: lz.modoEfectivo === "clip"
                spacing: 5
                Repeater {
                    model: [
                        ["todo", Tema.t("Todo", "All")],
                        ["texto", Tema.t("Texto", "Text")],
                        ["img", Tema.t("Imágenes", "Images")],
                        ["link", Tema.t("Enlaces", "Links")]
                    ]
                    Rectangle {
                        id: cfChip; required property var modelData
                        readonly property bool activo: lz.clipFiltro === modelData[0]
                        implicitWidth: cfTxt.implicitWidth + 16; implicitHeight: 22; radius: 11
                        color: activo ? Qt.alpha(lz.c.acento, 0.24) : Qt.alpha(lz.c.texto, 0.05)
                        border.width: 1; border.color: activo ? lz.c.acento : Qt.alpha(lz.c.texto, 0.12)
                        Txt { id: cfTxt; anchors.centerIn: parent; font.pixelSize: 10; font.bold: cfChip.activo; color: cfChip.activo ? lz.c.acento : lz.c.texto2; text: cfChip.modelData[1] }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: lz.clipFiltro = cfChip.modelData[0] }
                    }
                }
                Item { Layout.fillWidth: true }
            }

            // Lista de resultados o vista de calculadora grande
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                // Vista calculadora
                Rectangle {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: 110
                    visible: lz.modoEfectivo === "calc"
                    radius: 15
                    color: Qt.alpha(lz.c.texto, 0.05)
                    border.width: 1
                    border.color: Qt.alpha(lz.c.texto, 0.10)
                    Column {
                        anchors.centerIn: parent
                        spacing: 3
                        Txt {
                            anchors.horizontalCenter: parent.horizontalCenter
                            font.family: Tema.serif
                            font.pixelSize: 38
                            color: lz.calcRes !== "" ? lz.c.acento : lz.c.tenue
                            text: lz.filtro === "" ? "=" : (lz.calcRes !== "" ? lz.calcRes : "…")
                        }
                        Txt {
                            anchors.horizontalCenter: parent.horizontalCenter
                            font.pixelSize: 11
                            color: lz.c.texto2
                            text: lz.filtro === ""
                                ? Tema.t("Escribe una expresión matemática", "Type a math expression")
                                : Tema.t("Enter copia el resultado al portapapeles", "Enter copies result to clipboard")
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: lz.calcRes !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: if (lz.resultados.length > 0) lz.ejecutar(lz.resultados[0])
                    }
                }

                // Lista normal
                ListView {
                    id: lista
                    anchors { top: parent.top; bottom: parent.bottom; left: parent.left; right: prevCard.visible ? prevCard.left : parent.right; rightMargin: prevCard.visible ? 8 : 0 }
                    visible: lz.modoEfectivo !== "calc"
                    clip: true
                    spacing: 2
                    model: lz.resultados
                    delegate: Fila {
                        required property var modelData
                        required property int index
                        width: lista.width
                        titulo: modelData.titulo || ""
                        sub: modelData.sub || ""
                        icono: modelData.iconName || ""
                        glifo: modelData.icono || "\uf111"
                        insignia: modelData.badge || ""
                        elegida: lz.sel === index
                        onSenalada: lz.sel = index
                        onPulsada: lz.ejecutar(modelData)
                    }
                }

                // Vista previa lateral de imagen del portapapeles
                Rectangle {
                    id: prevCard
                    visible: lz.modoEfectivo === "clip" && lz.clipPrevImg !== ""
                    anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
                    width: 180
                    radius: 14
                    color: Qt.alpha(lz.c.texto, 0.05)
                    border.width: 1; border.color: Qt.alpha(lz.c.texto, 0.12)
                    clip: true
                    Image {
                        anchors { fill: parent; margins: 8 }
                        source: lz.clipPrevImg
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        cache: false
                    }
                }

                // Vacío
                Txt {
                    anchors.centerIn: parent
                    visible: lz.modoEfectivo !== "calc" && lz.appsListas && lz.resultados.length === 0
                    color: lz.c.tenue
                    font.pixelSize: 13
                    text: Tema.t("Nada con ese nombre", "Nothing by that name")
                }
            }
        }
    }
}
