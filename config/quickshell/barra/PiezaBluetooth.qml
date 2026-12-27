// Bluetooth que avisa solo (BlueZ por Quickshell.Bluetooth). Sin bluetoothd o sin este módulo, "listo" queda
// en falso y se pregunta con bluetoothctl (SondaPartes.bluetooth).
import QtQuick
import Quickshell.Bluetooth

QtObject {
    readonly property var adaptador: Bluetooth.defaultAdapter
    readonly property bool listo: adaptador !== null
    readonly property bool encendido: listo && adaptador.enabled
}
