// Lanzador unificado de Remanso (Spotlight en Quickshell).
// Modos: Apps + Ventanas abiertas, Portapapeles, Calculadora (`=`) y Acciones Remanso (`>`).
// Vive bajo demanda en quickshell/alejo: al cerrarse termina (0 MB en reposo).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: lz
    property string monitor: ""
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
    property string modo: "apps"          // apps | clip | calc | acciones
    property string query: ""
    property int sel: 0
    property var ventanas: []
    property var apps: []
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
    readonly property string fLow: filtro.toLowerCase()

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
        const q = fLow;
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
                if (q === "" || it.texto.toLowerCase().indexOf(q) >= 0) out.push(it);
                if (out.length >= 24) break;
            }
            return out;
        }
        if (m === "acciones") {
            const out = [];
            for (let i = 0; i < accionesBase.length; i++) {
                const a = accionesBase[i];
                if (q === "" || a.titulo.toLowerCase().indexOf(q) >= 0 || a.sub.toLowerCase().indexOf(q) >= 0) {
                    out.push({ tipo: "accion", titulo: a.titulo, sub: a.sub, icono: a.icono, cmd: a.cmd, badge: "" });
                }
            }
            return out;
        }
        // apps + ventanas abiertas primero
        const out = [];
        for (let i = 0; i < ventanas.length; i++) {
            const v = ventanas[i];
            const hay = (v.titulo + " " + v.clase).toLowerCase();
            if (q === "" || hay.indexOf(q) >= 0) {
                out.push({ tipo: "ventana", titulo: v.titulo, sub: v.clase, icono: "\uf2d0", addr: v.addr, badge: v.ws });
            }
            if (out.length >= (q === "" ? 5 : 8)) break;
        }
        for (let j = 0; j < apps.length; j++) {
            const ap = apps[j];
            const hay = (ap.nombre + " " + ap.exec + " " + ap.cat).toLowerCase();
            if (q === "" || hay.indexOf(q) >= 0) {
                out.push({ tipo: "app", titulo: ap.nombre, sub: ap.desc || ap.exec, icono: "\uf013", desktop: ap.id, exec: ap.exec, iconName: ap.icon, badge: "" });
            }
            if (out.length >= 28) break;
        }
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
        if (query.startsWith("=") || query.startsWith(">")) query = "";
        modo = nuevo;
        sel = 0;
        if (nuevo === "clip" && !clipCargado) cargarClip();
        entrada.forceActiveFocus();
    }
    function ciclarModo(dir) {
        const ms = ["apps", "clip", "calc", "acciones"];
        const idx = ms.indexOf(modoEfectivo);
        cambiarModo(ms[(idx + dir + ms.length) % ms.length]);
    }
    function cargarClip() {
        clipCargado = true;
        if (!leeClip.running) leeClip.running = true;
    }
    function ejecutar(it) {
        if (!it) return;
        if (it.tipo === "ventana") {
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + it.addr + "\" })"]);
        } else if (it.tipo === "app") {
            if (it.desktop) Quickshell.execDetached(["gtk-launch", it.desktop]);
            else if (it.exec) Quickshell.execDetached(["sh", "-c", it.exec]);
        } else if (it.tipo === "clip") {
            Quickshell.execDetached(["sh", "-c", "printf '%s\\n' \"$1\" | cliphist decode | wl-copy", "_", it.raw]);
            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/isla.sh", "estado", Tema.t("Copiado", "Copied"), it.texto.slice(0, 40), "\uf0ea"]);
        } else if (it.tipo === "calc") {
            if (calcRes === "" || calcRes === "…") return;
            Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "_", calcRes]);
            Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/isla.sh", "estado", Tema.t("Resultado copiado", "Result copied"), calcRes, "\uf1ec"]);
        } else if (it.tipo === "accion") {
            Quickshell.execDetached(it.cmd);
        }
        lz.cerrar();
    }

    Component.onCompleted: {
        leeApps.running = true;
        entrada.forceActiveFocus();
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
        command: ["python3", "-c",
            "import glob,json,os,re,subprocess\n" +
            "wins=[]\n" +
            "try:\n" +
            " r=subprocess.run(['hyprctl','clients','-j'],capture_output=True,text=True,timeout=2)\n" +
            " for w in json.loads(r.stdout or '[]'):\n" +
            "  if not w.get('mapped') or not w.get('title'): continue\n" +
            "  ws_obj=w.get('workspace',{}) or {}\n" +
            "  ws_name=str(ws_obj.get('name','') or '')\n" +
            "  ws_id=ws_obj.get('id',0)\n" +
            "  if ws_name.startswith('special:'):\n" +
            "   ws_lbl='Scratch' if 'scratch' in ws_name else ws_name.split(':',1)[1][:10]\n" +
            "  else:\n" +
            "   ws_lbl='WS '+str(ws_id)\n" +
            "  wins.append({'addr':w.get('address',''),'titulo':str(w.get('title',''))[:80],'clase':str(w.get('class','')),'ws':ws_lbl})\n" +
            "except Exception: pass\n" +
            "dirs=[os.path.expanduser('~/.local/share/applications'),'/usr/local/share/applications','/usr/share/applications']\n" +
            "apps=[]; seen=set()\n" +
            "for d in dirs:\n" +
            " if not os.path.isdir(d): continue\n" +
            " for p in sorted(glob.glob(os.path.join(d,'*.desktop'))):\n" +
            "  did=os.path.basename(p)\n" +
            "  try: txt=open(p,encoding='utf8',errors='replace').read()\n" +
            "  except OSError: continue\n" +
            "  if '[Desktop Entry]' not in txt: continue\n" +
            "  sec=txt.split('[Desktop Entry]',1)[1].split('\\n[',1)[0]\n" +
            "  kv={}\n" +
            "  for ln in sec.splitlines():\n" +
            "   if '=' in ln and not ln.lstrip().startswith('#'):\n" +
            "    k,v=ln.split('=',1); kv[k.strip()]=v.strip()\n" +
            "  if kv.get('NoDisplay','').lower()=='true' or kv.get('Hidden','').lower()=='true': continue\n" +
            "  if kv.get('Type','Application')!='Application': continue\n" +
            "  nom=kv.get('Name','').strip()\n" +
            "  ex=re.sub(r'\\s+%[fFuUdDnNickvm]','',kv.get('Exec','')).strip()\n" +
            "  if not nom or not ex or nom.lower() in seen: continue\n" +
            "  seen.add(nom.lower())\n" +
            "  apps.append({'id':did,'nombre':nom,'desc':kv.get('GenericName','') or kv.get('Comment','')[:60],'exec':ex,'icon':kv.get('Icon',''),'cat':kv.get('Categories','')})\n" +
            "apps.sort(key=lambda x:x['nombre'].lower())\n" +
            "print(json.dumps({'ventanas':wins,'apps':apps},ensure_ascii=False))"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    lz.ventanas = Array.isArray(d.ventanas) ? d.ventanas : [];
                    lz.apps = Array.isArray(d.apps) ? d.apps : [];
                } catch (e) {}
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
            " r=subprocess.run(['qalc','-t',ex],capture_output=True,text=True,timeout=2)\n" +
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

    // Tarjeta central Spotlight
    Rectangle {
        id: card
        width: Math.min(600, lz.width - 32)
        implicitHeight: Math.min(480, col.implicitHeight + 24)
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(46, Math.round(lz.height * 0.16))
        radius: 22
        color: Tema.vidrioDenso
        border.width: 1
        border.color: Tema.bordeVidrio
        clip: true

        // Brillo superior fino (vidrio falso)
        Rectangle {
            anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 22; rightMargin: 22 }
            height: 1
            color: Qt.alpha(lz.c.texto, 0.24)
        }

        ColumnLayout {
            id: col
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            spacing: 10

            // Barra de búsqueda
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: 15
                color: Qt.alpha(lz.c.texto, 0.06)
                border.width: 1
                border.color: Qt.alpha(lz.c.acento, 0.42)

                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                    spacing: 10
                    Ico {
                        font.pixelSize: 16
                        color: lz.c.acento
                        text: lz.modoEfectivo === "calc" ? "\uf1ec"
                            : lz.modoEfectivo === "clip" ? "\uf0ea"
                            : lz.modoEfectivo === "acciones" ? "\uf0e7"
                            : "\uf002"
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        TextInput {
                            id: entrada
                            anchors { fill: parent; topMargin: 11; bottomMargin: 11 }
                            color: lz.c.texto
                            selectionColor: lz.c.acento
                            selectedTextColor: lz.c.sobre_acento
                            font.family: Tema.letra
                            font.pixelSize: 15
                            clip: true
                            text: lz.query
                            onTextChanged: lz.query = text
                            Keys.onEscapePressed: lz.cerrar()
                            Keys.onTabPressed: e => { lz.ciclarModo(1); e.accepted = true; }
                            Keys.onBacktabPressed: e => { lz.ciclarModo(-1); e.accepted = true; }
                            Keys.onDownPressed: {
                                if (lz.resultados.length > 0) {
                                    lz.sel = (lz.sel + 1) % lz.resultados.length;
                                    lista.positionViewAtIndex(lz.sel, ListView.Contain);
                                }
                            }
                            Keys.onUpPressed: {
                                if (lz.resultados.length > 0) {
                                    lz.sel = (lz.sel - 1 + lz.resultados.length) % lz.resultados.length;
                                    lista.positionViewAtIndex(lz.sel, ListView.Contain);
                                }
                            }
                            Keys.onReturnPressed: lz.ejecutar(lz.resultados[lz.sel])
                            Keys.onEnterPressed: lz.ejecutar(lz.resultados[lz.sel])
                        }
                        Txt {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: entrada.text === ""
                            color: lz.c.tenue
                            font.pixelSize: 15
                            text: lz.modoEfectivo === "calc" ? Tema.t("Ej: 1280 * 1.19 o 2^10", "Ex: 1280 * 1.19 or 2^10")
                                : lz.modoEfectivo === "clip" ? Tema.t("Filtrar portapapeles…", "Filter clipboard…")
                                : lz.modoEfectivo === "acciones" ? Tema.t("Buscar acción de Remanso…", "Search Remanso action…")
                                : Tema.t("Apps, ventanas, =calc o >acciones…", "Apps, windows, =calc or >actions…")
                        }
                    }
                    Txt {
                        visible: entrada.text !== ""
                        text: "ESC"
                        font.pixelSize: 10
                        color: lz.c.tenue
                    }
                }
            }

            // Pestañas de modo
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        ["apps", "\uf002", Tema.t("Apps", "Apps")],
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
                implicitHeight: lz.modoEfectivo === "calc" ? 96 : Math.min(340, Math.max(64, lz.resultados.length * 46))

                // Vista calculadora
                Rectangle {
                    anchors.fill: parent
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
                    delegate: Rectangle {
                        id: rowItem
                        required property var modelData
                        required property int index
                        readonly property bool sel: lz.sel === index
                        width: lista.width
                        height: 44
                        radius: 12
                        color: sel ? Qt.alpha(lz.c.acento, 0.22) : (rMa.containsMouse ? Qt.alpha(lz.c.texto, 0.08) : "transparent")
                        border.width: sel ? 1 : 0
                        border.color: Qt.alpha(lz.c.acento, 0.45)

                        RowLayout {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            spacing: 10
                            Rectangle {
                                implicitWidth: 28; implicitHeight: 28; radius: 8
                                color: rowItem.sel ? lz.c.acento : Qt.alpha(lz.c.texto, 0.07)
                                Image {
                                    anchors.centerIn: parent
                                    width: 18; height: 18
                                    visible: Boolean(rowItem.modelData.tipo === "app" && rowItem.modelData.iconName) && status === Image.Ready
                                    source: (rowItem.modelData.tipo === "app" && rowItem.modelData.iconName) ? ("image://icon/" + rowItem.modelData.iconName) : ""
                                    asynchronous: true
                                    sourceSize: Qt.size(20, 20)
                                }
                                Ico {
                                    anchors.centerIn: parent
                                    visible: !(rowItem.modelData.tipo === "app" && rowItem.modelData.iconName) || parent.children[0].status !== Image.Ready
                                    font.pixelSize: 13
                                    color: rowItem.sel ? lz.c.sobre_acento : lz.c.acento
                                    text: rowItem.modelData.icono || "\uf111"
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Txt {
                                    Layout.fillWidth: true
                                    font.pixelSize: 13
                                    font.bold: rowItem.sel
                                    text: rowItem.modelData.titulo || ""
                                }
                                Txt {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    font.pixelSize: 11
                                    color: lz.c.texto2
                                    text: rowItem.modelData.sub || ""
                                }
                            }
                            Rectangle {
                                visible: Boolean(rowItem.modelData.badge)
                                implicitWidth: bTxt.implicitWidth + 12
                                implicitHeight: 20
                                radius: 10
                                color: Qt.alpha(lz.c.acento, 0.18)
                                Txt { id: bTxt; anchors.centerIn: parent; font.pixelSize: 10; font.bold: true; color: lz.c.acento; text: rowItem.modelData.badge || "" }
                            }
                        }
                        MouseArea {
                            id: rMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: lz.sel = rowItem.index
                            onClicked: lz.ejecutar(rowItem.modelData)
                        }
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
                    visible: lz.modoEfectivo !== "calc" && lz.resultados.length === 0
                    color: lz.c.tenue
                    font.pixelSize: 13
                    text: Tema.t("Sin resultados", "No results")
                }
            }
        }
    }
}
