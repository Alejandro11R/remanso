// Notas rápidas nativas de Remanso (SUPER + ALT + N).
// Vive bajo demanda en quickshell/alejo: al cerrarse termina (0 MB en reposo).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../comunes"

PanelWindow {
    id: nt
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "alejo-notas"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var c: Tema.c
    readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || (Tema.casa + "/.local/state")) + "/alejodots/quicknotes.json"
    property var notas: []

    function guardarNota() {
        const tit = titInput.text.trim();
        const txt = txtInput.text.trim();
        if (tit === "" && txt === "") return;
        notaMod.accion = "add";
        notaMod.dato = JSON.stringify({ titulo: tit, texto: txt });
        notaMod.running = false;
        notaMod.running = true;
        titInput.text = "";
        txtInput.text = "";
        txtInput.forceActiveFocus();
        Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/sonido-ui.sh", "listo"]);
    }
    function borrarNota(id) {
        notaMod.accion = "del";
        notaMod.dato = String(id);
        notaMod.running = false;
        notaMod.running = true;
    }
    function copiarNota(n) {
        const contenido = n.titulo ? (n.titulo + "\n" + (n.texto || "")) : String(n.texto || "");
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "_", contenido]);
        Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/isla.sh", "estado", Tema.t("Nota copiada", "Note copied"), (n.titulo || n.texto || "").slice(0, 40), "\uf249"]);
        Quickshell.execDetached([Tema.cfg + "/hypr/UserScripts/sonido-ui.sh", "clic"]);
    }

    Component.onCompleted: {
        leeNotas.running = true;
        txtInput.forceActiveFocus();
    }

    Process {
        id: leeNotas
        command: ["python3", "-c",
            "import json,sys\n" +
            "try: d=json.load(open(sys.argv[1],encoding='utf8'))\n" +
            "except Exception: d=[]\n" +
            "print(json.dumps(d if isinstance(d,list) else [],ensure_ascii=False))",
            nt.statePath
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    nt.notas = Array.isArray(arr) ? arr : [];
                } catch (e) { nt.notas = []; }
            }
        }
    }

    Process {
        id: notaMod
        property string accion: ""
        property string dato: ""
        command: ["python3", "-c",
            "import json,os,sys,time\n" +
            "p,acc,dato=sys.argv[1],sys.argv[2],sys.argv[3]\n" +
            "os.makedirs(os.path.dirname(p),exist_ok=True)\n" +
            "try: items=json.load(open(p,encoding='utf8'))\n" +
            "except Exception: items=[]\n" +
            "if not isinstance(items,list): items=[]\n" +
            "if acc=='add':\n" +
            " obj=json.loads(dato)\n" +
            " items.insert(0,{'id':str(int(time.time()*1000)),'titulo':str(obj.get('titulo',''))[:80],'texto':str(obj.get('texto',''))[:600],'ts':time.strftime('%Y-%m-%d %H:%M')})\n" +
            " items=items[:40]\n" +
            "elif acc=='del':\n" +
            " items=[x for x in items if str(x.get('id'))!=dato]\n" +
            "tmp=p+'.tmp'; open(tmp,'w',encoding='utf8').write(json.dumps(items,ensure_ascii=False,indent=1)); os.replace(tmp,p)\n" +
            "print(json.dumps(items,ensure_ascii=False))",
            nt.statePath, accion, dato
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const arr = JSON.parse(text);
                    if (Array.isArray(arr)) nt.notas = arr;
                } catch (e) {}
            }
        }
    }

    component Txt: Text {
        color: nt.c.texto
        font.family: Tema.letra
        font.pixelSize: 13
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }
    component Ico: Text {
        color: nt.c.texto2
        font.family: Tema.iconos
        font.pixelSize: 13
    }

    Rectangle {
        anchors.fill: parent
        color: nt.c.mode === "claro" ? "#40e8e6ef" : "#5c07090d"
        MouseArea { anchors.fill: parent; onClicked: nt.cerrar() }
    }

    Rectangle {
        width: Math.min(540, nt.width - 32)
        implicitHeight: Math.min(520, ntCol.implicitHeight + 32)
        anchors.centerIn: parent
        radius: 22
        color: Tema.vidrioDenso
        border.width: 1
        border.color: Tema.bordeVidrio
        clip: true

        Rectangle {
            anchors { top: parent.top; topMargin: 1; left: parent.left; right: parent.right; leftMargin: 22; rightMargin: 22 }
            height: 1
            color: Qt.alpha(nt.c.texto, 0.24)
        }

        ColumnLayout {
            id: ntCol
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 16 }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    color: nt.c.texto
                    font.family: Tema.serif
                    font.pixelSize: 28
                    text: Tema.t("Notas rápidas", "Quick notes")
                }
                Rectangle {
                    width: 30; height: 30; radius: 15
                    color: xMa.containsMouse ? Qt.alpha(nt.c.texto, 0.14) : Qt.alpha(nt.c.texto, 0.06)
                    Ico { anchors.centerIn: parent; text: "\uf00d"; font.pixelSize: 12; color: nt.c.texto2 }
                    MouseArea { id: xMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nt.cerrar() }
                }
            }

            // Formulario de nota nueva
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: 11
                color: Qt.alpha(nt.c.texto, 0.06)
                border.width: 1
                border.color: titInput.activeFocus ? nt.c.acento : Qt.alpha(nt.c.texto, 0.12)
                TextInput {
                    id: titInput
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12; topMargin: 7; bottomMargin: 7 }
                    color: nt.c.texto
                    font.family: Tema.letra
                    font.pixelSize: 13
                    font.bold: true
                    clip: true
                    Keys.onEscapePressed: nt.cerrar()
                    Keys.onTabPressed: txtInput.forceActiveFocus()
                    Keys.onReturnPressed: txtInput.forceActiveFocus()
                }
                Txt {
                    visible: titInput.text === ""
                    anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 12 }
                    color: nt.c.tenue
                    font.pixelSize: 12
                    text: Tema.t("Título (opcional)", "Title (optional)")
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 82
                radius: 13
                color: Qt.alpha(nt.c.texto, 0.06)
                border.width: 1
                border.color: txtInput.activeFocus ? nt.c.acento : Qt.alpha(nt.c.texto, 0.12)
                TextEdit {
                    id: txtInput
                    anchors { fill: parent; margins: 11 }
                    color: nt.c.texto
                    font.family: Tema.letra
                    font.pixelSize: 13
                    wrapMode: TextEdit.Wrap
                    clip: true
                    Keys.onEscapePressed: nt.cerrar()
                    Keys.onPressed: e => {
                        if ((e.modifiers & Qt.ControlModifier) && (e.key === Qt.Key_Return || e.key === Qt.Key_Enter)) {
                            nt.guardarNota();
                            e.accepted = true;
                        }
                    }
                }
                Txt {
                    visible: txtInput.text === ""
                    anchors { left: parent.left; top: parent.top; margins: 11 }
                    color: nt.c.tenue
                    font.pixelSize: 13
                    text: Tema.t("Escribe una nota… (Ctrl+Enter guarda)", "Write a note… (Ctrl+Enter saves)")
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Txt { Layout.fillWidth: true; font.pixelSize: 11; color: nt.c.tenue; text: Tema.t("Clic copia una nota · Ctrl+Enter guarda", "Click copies a note · Ctrl+Enter saves") }
                Rectangle {
                    implicitWidth: gRow.implicitWidth + 24
                    implicitHeight: 30
                    radius: 15
                    color: nt.c.acento
                    Row {
                        id: gRow
                        anchors.centerIn: parent
                        spacing: 6
                        Ico { anchors.verticalCenter: parent.verticalCenter; text: "\uf0c7"; font.pixelSize: 12; color: nt.c.sobre_acento }
                        Txt { anchors.verticalCenter: parent.verticalCenter; text: Tema.t("Guardar", "Save"); font.pixelSize: 12; font.bold: true; color: nt.c.sobre_acento }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: nt.guardarNota() }
                }
            }

            // Lista de notas guardadas
            ListView {
                Layout.fillWidth: true
                implicitHeight: Math.min(240, Math.max(46, nt.notas.length * 56))
                clip: true
                spacing: 6
                model: nt.notas
                delegate: Rectangle {
                    id: nRow
                    required property var modelData
                    width: ListView.view.width
                    implicitHeight: 50
                    radius: 12
                    color: nrMa.containsMouse ? Qt.alpha(nt.c.texto, 0.10) : Qt.alpha(nt.c.texto, 0.04)
                    border.width: 1
                    border.color: Qt.alpha(nt.c.texto, 0.10)

                    ColumnLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 38; topMargin: 7; bottomMargin: 7 }
                        spacing: 1
                        RowLayout {
                            Layout.fillWidth: true
                            Txt { Layout.fillWidth: true; font.pixelSize: 12; font.bold: true; text: String(nRow.modelData.titulo || nRow.modelData.texto || "") }
                            Txt { font.pixelSize: 10; color: nt.c.tenue; text: String(nRow.modelData.ts || "") }
                        }
                        Txt {
                            Layout.fillWidth: true
                            visible: Boolean(nRow.modelData.titulo && nRow.modelData.texto)
                            font.pixelSize: 11
                            color: nt.c.texto2
                            text: String(nRow.modelData.texto || "")
                        }
                    }

                    MouseArea {
                        id: nrMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: nt.copiarNota(nRow.modelData)
                    }

                    Rectangle {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 8 }
                        width: 24; height: 24; radius: 12
                        color: dMa.containsMouse ? Qt.alpha(nt.c.alerta, 0.25) : "transparent"
                        Ico { anchors.centerIn: parent; text: "\uf1f8"; font.pixelSize: 11; color: dMa.containsMouse ? nt.c.alerta : nt.c.tenue }
                        MouseArea { id: dMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: nt.borrarNota(nRow.modelData.id) }
                    }
                }
            }
        }
    }
}
