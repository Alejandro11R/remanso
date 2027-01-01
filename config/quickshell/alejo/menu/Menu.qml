// La poza: el menú de elegir de Remanso (portapapeles, emojis, ajustes, música…).
// Lo abre UserScripts/menu-remanso.py, que manda las filas por un socket y espera la respuesta.
// Si el guion se muere, el socket se corta y la poza se cierra; si se cierra la poza, el guion lo sabe igual.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../comunes"
import "../comunes/agua.js" as A

Scope {
    id: menu
    property string monitor: ""
    property string ruta: ""
    property int vez: 0            // cambia con cada pedido, aunque la ruta se repita
    signal cerrar()

    property var datos: null       // lo que mandó el guion; null: no se ve nada
    property var claves: []
    property string busca: ""
    property int sel: 0            // posición en `visibles`
    property var enchufe: null
    readonly property var visibles: datos ? A.filtra(claves, busca) : []
    readonly property real filas: !datos ? 0 : datos.filas.length > 7 ? 6.5 : datos.filas.length   // la media fila dice que hay más

    Component.onCompleted: conecta()
    onVezChanged: conecta()
    property int atendida: 0       // al crearse, el cambio de `vez` también avisa: cada pedido se atiende una sola vez
    function conecta() {
        if (!ruta || vez === atendida) return;
        atendida = vez;
        const antes = enchufe;
        reposo.stop();
        datos = null;
        enchufe = hilo.createObject(menu, { path: ruta });
        if (antes) antes.destroy();
        enchufe.connected = true;
    }
    function llega(linea) {
        let d;
        try { d = JSON.parse(linea); } catch (e) { return termina(); }
        claves = d.filas.map(f => f.clave);   // ya sin tildes: las prepara el puente mientras esto abre
        campo.texto = "";
        busca = "";
        datos = d;
        sel = Math.max(0, Math.min(d.sel, d.filas.length - 1));
    }
    // Se oculta enseguida y espera un poco: el portapapeles vuelve a preguntar después de borrar algo
    function termina() {
        datos = null;
        claves = [];
        reposo.restart();
    }
    function responde(codigo, conTexto) {
        if (!datos) return;
        const i = conTexto || sel >= visibles.length ? -1 : visibles[sel];
        if (codigo === 0 && i < 0 && !datos.libre) return;
        enchufe.write(JSON.stringify({ codigo: codigo, fila: i, texto: busca }) + "\n");
        enchufe.flush();
        termina();
    }
    function mueve(n, vuelta) {
        const t = visibles.length;
        if (t) sel = vuelta ? (sel + n + t) % t : Math.max(0, Math.min(t - 1, sel + n));
    }
    function tecla(e) {
        const mods = (e.modifiers & Qt.ControlModifier ? "Control-" : "") + (e.modifiers & Qt.AltModifier ? "Alt-" : "") + (e.modifiers & Qt.ShiftModifier ? "Shift-" : "");
        const propia = e.key === Qt.Key_Delete && datos ? datos.teclas[mods + "Delete"] : undefined;
        e.accepted = true;
        if (propia) responde(propia, false);
        else if (e.key === Qt.Key_Escape) responde(1, false);
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) responde(0, (e.modifiers & Qt.ControlModifier) && datos.libre);
        else if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab) mueve(1, true);
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) mueve(-1, true);
        else if (e.key === Qt.Key_PageDown) mueve(6, false);
        else if (e.key === Qt.Key_PageUp) mueve(-6, false);
        else e.accepted = false;
    }

    Timer { id: reposo; interval: 1000; onTriggered: menu.cerrar() }
    Component {
        id: hilo
        Socket {
            id: s
            parser: SplitParser { onRead: linea => { if (menu.enchufe === s) menu.llega(linea); } }
            onConnectedChanged: if (!connected && menu.enchufe === s) menu.termina()
            onError: if (menu.enchufe === s) menu.termina()
        }
    }

    PanelWindow {
        id: ventana
        visible: menu.datos !== null
        screen: Quickshell.screens.find(s => s.name === menu.monitor) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.namespace: "remanso-menu"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: if (visible) { campo.enfoca(); entra.restart(); agua.onda(); }

        Rectangle {
            anchors.fill: parent
            color: Tema.c.mode === "claro" ? "#40e8e6ef" : "#5c07090d"
            MouseArea { anchors.fill: parent; onClicked: menu.responde(1, false) }
        }

        Item {
            id: poza
            readonly property real lado: 46
            readonly property real arriba: menu.filas ? 36 : 22
            anchors.centerIn: parent
            width: Math.min(menu.datos && menu.datos.mono ? 900 : 640, ventana.width - 64)
            height: arriba * 2 + contenido.implicitHeight
            NumberAnimation { id: entra; target: poza; property: "opacity"; from: 0; to: 1; duration: 180; easing.type: Easing.OutCubic }

            Agua { id: agua; anchors.fill: parent; forma: menu.filas ? 0.42 : 0.6 }
            MouseArea { anchors.fill: parent }   // tocar el agua no cierra

            Column {
                id: contenido
                x: poza.lado; y: poza.arriba
                width: poza.width - poza.lado * 2
                spacing: 12
                Campo {
                    id: campo
                    width: parent.width
                    pregunta: menu.datos ? menu.datos.pregunta : ""
                    nombre: menu.datos ? menu.datos.nombre : ""
                    onTextoChanged: if (menu.busca !== texto) { menu.busca = texto; menu.sel = 0; }
                    onTecla: e => menu.tecla(e)
                }
                ListView {
                    id: lista
                    visible: menu.filas > 0
                    x: -14
                    width: parent.width + 28
                    height: menu.filas * 44
                    clip: true
                    model: menu.visibles
                    currentIndex: menu.sel
                    highlightFollowsCurrentItem: false
                    boundsBehavior: Flickable.StopAtBounds
                    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                    onCountChanged: positionViewAtIndex(menu.sel, ListView.Contain)
                    delegate: Fila {
                        required property int modelData
                        required property int index
                        readonly property var f: menu.datos ? menu.datos.filas[modelData] : null
                        width: lista.width
                        titulo: f ? f.t.slice(0, 300) : ""
                        icono: f ? f.icono : ""
                        mono: menu.datos ? menu.datos.mono : false
                        elegida: index === menu.sel
                        onSenalada: menu.sel = index
                        onPulsada: { menu.sel = index; menu.responde(0, false); }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: lista.count === 0
                        text: menu.datos && menu.datos.libre ? Tema.t("Enter usa lo que escribiste", "Enter uses what you typed") : Tema.t("Nada con ese nombre", "Nothing by that name")
                        color: Tema.c.texto2
                        font.family: Tema.letra
                        font.pixelSize: 13
                    }
                }
                Text {
                    visible: text !== ""
                    width: parent.width
                    text: menu.datos ? menu.datos.mensaje : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                    color: Tema.c.texto2
                    font.family: Tema.letra
                    font.pixelSize: 12
                }
            }
        }
    }
}
