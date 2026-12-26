// Cuentagotas con lupa 8× e historial de colores para Remanso (SUPER + ALT + K).
// Vive bajo demanda en quickshell/alejo: captura la pantalla antes de mostrarse,
// lee píxeles con un proceso Python ligero y al cerrarse borra el PNG temporal (0 MB en reposo).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../comunes"

PanelWindow {
    id: cg
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "alejo-cuentagotas"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var c: Tema.c
    readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || (Tema.casa + "/.local/state")) + "/alejodots/colores.json"
    readonly property string tmpImg: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/remanso-cuentagotas.png"
    property bool listo: true
    property real mx: width / 2
    property real my: height / 2
    property int r: 24
    property int g: 24
    property int b: 36
    property int fmtIdx: 0                // 0=HEX 1=RGB 2=HSL
    property var historial: []
    property bool consultaPendiente: false
    property string ultimaCoord: ""

    readonly property string hexStr: "#" + [r, g, b].map(v => Math.max(0, Math.min(255, v)).toString(16).padStart(2, "0")).join("")
    readonly property string rgbStr: "rgb(" + r + ", " + g + ", " + b + ")"
    readonly property string hslStr: {
        const rn = r / 255, gn = g / 255, bn = b / 255;
        const mxv = Math.max(rn, gn, bn), mnv = Math.min(rn, gn, bn);
        const l = (mxv + mnv) / 2;
        let h = 0, s = 0;
        if (mxv !== mnv) {
            const d = mxv - mnv;
            s = l > 0.5 ? d / (2 - mxv - mnv) : d / (mxv + mnv);
            if (mxv === rn) h = (gn - bn) / d + (gn < bn ? 6 : 0);
            else if (mxv === gn) h = (bn - rn) / d + 2;
            else h = (rn - gn) / d + 4;
            h *= 60;
        }
        return "hsl(" + Math.round(h) + ", " + Math.round(s * 100) + "%, " + Math.round(l * 100) + "%)";
    }
    readonly property string colorActual: fmtIdx === 0 ? hexStr : fmtIdx === 1 ? rgbStr : hslStr

    function pedirPixel(px, py) {
        if (!lector.running) return;
        const sx = Math.max(0, Math.round(px));
        const sy = Math.max(0, Math.round(py));
        const key = sx + " " + sy;
        if (key === ultimaCoord) return;
        ultimaCoord = key;
        lector.write(key + "\n");
    }

    function copiarYGuardar(texto, hexGuardar) {
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "_", texto]);
        if (hexGuardar) {
            guardaHist.hex = hexGuardar;
            guardaHist.running = false;
            guardaHist.running = true;
        }
        Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/isla.sh", "estado", Tema.t("Color copiado", "Color copied"), texto, "\uf1fb"]);
        Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/sonido-ui.sh", "captura"]);
        cg.cerrar();
    }

    Component.onCompleted: {
        leeHist.running = true;
        lector.running = true;
        foco.forceActiveFocus();
    }
    Component.onDestruction: {
        lector.running = false;
        Quickshell.execDetached(["rm", "-f", cg.tmpImg]);
    }

    Process {
        id: lector
        stdinEnabled: true
        command: ["python3", "-u", "-c",
            "import os,sys\n" +
            "if not os.path.exists(sys.argv[1]): raise SystemExit\n" +
            "from PIL import Image\n" +
            "im=Image.open(sys.argv[1]).convert('RGB')\n" +
            "w,h=im.size; px=im.load()\n" +
            "for ln in sys.stdin:\n" +
            " parts=ln.split()\n" +
            " if len(parts)!=2: continue\n" +
            " x=max(0,min(w-1,int(parts[0]))); y=max(0,min(h-1,int(parts[1])))\n" +
            " r,g,b=px[x,y]\n" +
            " print(f'{r},{g},{b}',flush=True)",
            cg.tmpImg
        ]
        stdout: SplitParser {
            onRead: line => {
                const p = String(line || "").trim().split(",");
                if (p.length === 3) {
                    cg.r = parseInt(p[0], 10) || 0;
                    cg.g = parseInt(p[1], 10) || 0;
                    cg.b = parseInt(p[2], 10) || 0;
                }
            }
        }
    }

    Process {
        id: leeHist
        command: ["python3", "-c",
            "import json,sys\n" +
            "try: d=json.load(open(sys.argv[1],encoding='utf8'))\n" +
            "except Exception: d=[]\n" +
            "print(json.dumps(d[:12] if isinstance(d,list) else []))",
            cg.statePath
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    cg.historial = Array.isArray(arr) ? arr : [];
                } catch (e) { cg.historial = []; }
            }
        }
    }

    Process {
        id: guardaHist
        property string hex: ""
        command: ["python3", "-c",
            "import json,os,sys\n" +
            "p,h=sys.argv[1],sys.argv[2].lower()\n" +
            "os.makedirs(os.path.dirname(p),exist_ok=True)\n" +
            "try: d=json.load(open(p,encoding='utf8'))\n" +
            "except Exception: d=[]\n" +
            "if not isinstance(d,list): d=[]\n" +
            "d=[h]+[x for x in d if str(x).lower()!=h]\n" +
            "d=d[:12]\n" +
            "tmp=p+'.tmp'; open(tmp,'w',encoding='utf8').write(json.dumps(d)); os.replace(tmp,p)",
            cg.statePath, hex
        ]
    }

    Item {
        id: foco
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) { cg.cerrar(); e.accepted = true; }
            else if (e.key === Qt.Key_Tab) { cg.fmtIdx = (cg.fmtIdx + 1) % 3; e.accepted = true; }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { cg.copiarYGuardar(cg.colorActual, cg.hexStr); e.accepted = true; }
        }

        // Fondo congelado con la captura exacta de este monitor
        Image {
            id: fondoCap
            anchors.fill: parent
            source: cg.listo ? ("file://" + cg.tmpImg) : ""
            cache: false
            smooth: false
            fillMode: Image.Stretch
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.CrossCursor
            onPositionChanged: m => {
                cg.mx = m.x;
                cg.my = m.y;
                cg.pedirPixel(m.x * (fondoCap.sourceSize.width > 0 ? fondoCap.sourceSize.width / Math.max(1, cg.width) : 1),
                              m.y * (fondoCap.sourceSize.height > 0 ? fondoCap.sourceSize.height / Math.max(1, cg.height) : 1));
            }
            onClicked: e => {
                if (e.button === Qt.RightButton) cg.cerrar();
                else cg.copiarYGuardar(cg.colorActual, cg.hexStr);
            }
        }

        // Lupa flotante 8×
        Item {
            id: lupaWrap
            readonly property bool flipX: cg.mx + 168 > cg.width
            readonly property bool flipY: cg.my + 178 > cg.height
            x: flipX ? (cg.mx - 146) : (cg.mx + 22)
            y: flipY ? (cg.my - 168) : (cg.my + 22)
            width: 128
            height: 158
            visible: cg.listo

            Rectangle {
                anchors.fill: parent
                radius: 18
                color: Tema.vidrioDenso
                border.width: 1
                border.color: Tema.bordeVidrio
            }

            ClippingRectangle {
                x: 6; y: 6
                width: 116; height: 116
                radius: 13
                color: "#000000"
                border.width: 1
                border.color: Qt.alpha(cg.c.texto, 0.25)

                Image {
                    readonly property real zoom: 8
                    source: fondoCap.source
                    cache: false
                    smooth: false
                    width: cg.width * zoom
                    height: cg.height * zoom
                    x: 58 - cg.mx * zoom
                    y: 58 - cg.my * zoom
                }

                // Retícula central del píxel exacto
                Rectangle {
                    anchors.centerIn: parent
                    width: 10; height: 10
                    color: "transparent"
                    border.width: 1
                    border.color: "#ffffff"
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 12; height: 12
                    color: "transparent"
                    border.width: 1
                    border.color: "#000000"
                }
            }

            Row {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: 8 }
                spacing: 6
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16; height: 16; radius: 5
                    color: cg.hexStr
                    border.width: 1; border.color: Qt.alpha(cg.c.texto, 0.3)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 88
                    elide: Text.ElideRight
                    color: cg.c.texto
                    font.family: Tema.iconos
                    font.pixelSize: 11
                    font.bold: true
                    text: cg.colorActual
                }
            }
        }

        // Barra inferior con historial reciente y ayuda
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 22 }
            width: barRow.implicitWidth + 28
            height: 40
            radius: 20
            color: Tema.vidrioDenso
            border.width: 1
            border.color: Tema.bordeVidrio

            Row {
                id: barRow
                anchors.centerIn: parent
                spacing: 10

                Repeater {
                    model: cg.historial.slice(0, 8)
                    Rectangle {
                        id: sw
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20; height: 20; radius: 10
                        color: String(modelData)
                        border.width: swMa.containsMouse ? 2 : 1
                        border.color: swMa.containsMouse ? cg.c.texto : Qt.alpha(cg.c.texto, 0.3)
                        MouseArea {
                            id: swMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: cg.copiarYGuardar(String(sw.modelData), String(sw.modelData))
                        }
                    }
                }

                Rectangle {
                    visible: cg.historial.length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1; height: 16
                    color: Qt.alpha(cg.c.texto, 0.2)
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    color: cg.c.texto2
                    font.family: Tema.letra
                    font.pixelSize: 11
                    text: Tema.t("Tab: formato · Clic: copiar · Esc: salir", "Tab: format · Click: copy · Esc: quit")
                }
            }
        }
    }
}
