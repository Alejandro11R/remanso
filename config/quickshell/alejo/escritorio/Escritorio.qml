// Widgets del escritorio: hora, fecha, clima y la canción que suena, abajo a la izquierda, sobre el
// fondo y debajo de las ventanas. Solo existen con el escritorio vacío: los abre y cierra
// UserScripts/escritorio-vigia.sh. No reciben clics ni teclado. El clima es el que guardó el panel
// (~/.cache/alejodots/weather.json, si tiene menos de 3 horas), sin el nombre de la ciudad.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import "../comunes"

PanelWindow {
    id: esc
    property string monitor: ""
    signal cerrar()

    screen: Quickshell.screens.find(s => s.name === monitor) ?? Quickshell.screens[0]
    anchors { bottom: true; left: true }
    margins { bottom: 40; left: 40 }
    implicitWidth: tarjeta.width
    implicitHeight: tarjeta.height
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.namespace: "alejo-escritorio"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property var c: Tema.c
    property date ahora: new Date()
    function g(n) { return String.fromCodePoint(n); }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: esc.ahora = new Date() }

    readonly property string hora: {
        const h = ahora.getHours() % 12 || 12, m = String(ahora.getMinutes()).padStart(2, "0");
        return String(h).padStart(2, "0") + ":" + m;
    }
    readonly property string ampm: ahora.getHours() < 12 ? "AM" : "PM"
    readonly property string fecha: {
        const d = Tema.es ? ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
                          : ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
        const m = Tema.es ? ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
                          : ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
        return Tema.es ? d[ahora.getDay()] + ", " + ahora.getDate() + " de " + m[ahora.getMonth()]
                       : d[ahora.getDay()] + ", " + m[ahora.getMonth()] + " " + ahora.getDate();
    }

    // Clima guardado por el panel
    property var clima: null
    FileView {
        path: Tema.casa + "/.cache/alejodots/weather.json"
        blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { const j = JSON.parse(text()); esc.clima = j && j.temp ? j : null; } catch (e) { esc.clima = null; } }
        onLoadFailed: esc.clima = null
    }
    readonly property bool hayClima: clima !== null && (ahora.getTime() / 1000 - (clima.t || 0)) < 10800

    // La canción: el reproductor que suena, o el primero en pausa
    readonly property var jugador: {
        const ps = Mpris.players.values;
        return ps.find(p => p.isPlaying && p.trackTitle) ?? ps.find(p => p.trackTitle && p.playbackState === MprisPlaybackState.Paused) ?? null;
    }

    Rectangle {
        id: tarjeta
        width: Math.max(260, col.implicitWidth + 44)
        height: col.implicitHeight + 36
        radius: 22
        // translúcida (#AARRGGBB): se lee sobre cualquier fondo y deja verlo
        color: "#9e" + String(esc.c.fondo).replace("#", "")
        border.width: 1; border.color: "#cc" + String(esc.c.fondo3).replace("#", "")
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: Tema.ahorro ? 0 : 350; easing.type: Easing.OutCubic }

        Column {
            id: col
            x: 22; y: 18
            spacing: 4
            Row {
                spacing: 8
                Text {
                    id: horaGrande
                    text: esc.hora
                    font.family: Tema.letra; font.pixelSize: 64; font.weight: Font.Bold
                    color: esc.c.texto
                }
                Text {
                    anchors.baseline: horaGrande.baseline
                    text: esc.ampm
                    font.family: Tema.letra; font.pixelSize: 18; font.weight: Font.DemiBold
                    color: esc.c.texto2
                }
            }
            Text {
                text: esc.fecha
                font.family: Tema.letra; font.pixelSize: 17; font.weight: Font.DemiBold
                color: esc.c.acento
            }
            Item { width: 1; height: 6; visible: esc.hayClima || esc.jugador !== null }
            Row {
                visible: esc.hayClima
                spacing: 10
                Text { text: esc.hayClima ? String(esc.clima.icono || "") : ""; font.family: Tema.iconos; font.pixelSize: 17; color: esc.c.acento2 }
                Text {
                    text: esc.hayClima ? esc.clima.temp + "  " + (esc.clima.estado || "") : ""
                    font.family: Tema.letra; font.pixelSize: 15
                    color: esc.c.texto
                }
            }
            Row {
                visible: esc.jugador !== null
                spacing: 10
                Text {
                    text: esc.jugador && esc.jugador.isPlaying ? esc.g(0xF040A) : esc.g(0xF03E4)
                    font.family: Tema.iconos; font.pixelSize: 15; color: esc.c.acento
                }
                Text {
                    width: Math.min(implicitWidth, 300); elide: Text.ElideRight
                    text: esc.jugador ? esc.jugador.trackTitle + (esc.jugador.trackArtist ? " · " + esc.jugador.trackArtist : "") : ""
                    font.family: Tema.letra; font.pixelSize: 15
                    color: esc.c.texto
                }
            }
        }
    }
}
