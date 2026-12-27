// Sonido que avisa solo (PipeWire). EstadoSistema la carga aparte: si este módulo falta, o PipeWire no
// responde, "listo" queda en falso y la barra vuelve a preguntar con pamixer/pactl (SondaPartes.sonido).
import QtQuick
import Quickshell.Services.Pipewire

QtObject {
    readonly property PwNode salida: Pipewire.defaultAudioSink
    property PwObjectTracker seguidor: PwObjectTracker { objects: salida ? [salida] : [] }
    readonly property bool listo: Pipewire.ready && salida !== null && salida.audio !== null
    readonly property int volumen: listo ? Math.max(0, Math.min(100, Math.round(salida.audio.volume * 100))) : 0
    readonly property bool mute: listo && salida.audio.muted
    readonly property string nombre: salida ? salida.name : ""
    readonly property string descripcion: salida ? (salida.description || salida.nickname || salida.name) : ""
}
