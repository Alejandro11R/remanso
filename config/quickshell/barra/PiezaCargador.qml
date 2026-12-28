// Cargador que avisa solo (UPower). Es solo el toque en el hombro: al enchufar o desenchufar, EstadoSistema
// relee /sys en ese momento. Sin UPower no avisa y el cambio se ve en la vuelta de cada 6 s, como siempre.
import QtQuick
import Quickshell.Services.UPower

QtObject {
    readonly property bool enBateria: UPower.onBattery
}
