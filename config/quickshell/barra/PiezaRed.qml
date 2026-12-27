// Red que avisa sola (NetworkManager por Quickshell.Networking). Sin NetworkManager (Remanso también acepta
// systemd-networkd, iwd o dhcpcd) o sin este módulo, "listo" queda en falso y se pregunta como antes (SondaPartes.red).
import QtQuick
import Quickshell.Networking

QtObject {
    readonly property var dispositivos: Networking.devices.values
    readonly property bool listo: Networking.backend === NetworkBackendType.NetworkManager && dispositivos.length > 0
    readonly property bool wifiOn: Networking.wifiEnabled
    // Como nmcli: el cable va primero; del Wi-Fi, la red conectada y su señal
    readonly property var cable: dispositivos.find(d => d.type === DeviceType.Wired && d.connected) || null
    readonly property var wifi: dispositivos.find(d => d.type === DeviceType.Wifi && d.connected) || null
    readonly property var redWifi: wifi && wifi.networks ? (wifi.networks.values.find(n => n.connected) || null) : null
    readonly property string tipo: cable ? "eth" : (wifi ? "wifi" : "off")
    readonly property string nombre: cable ? ((cable.network && cable.network.name) || cable.name) : (redWifi ? redWifi.name : (wifi ? wifi.name : ""))
    readonly property int senal: !cable && redWifi ? Math.round(redWifi.signalStrength * 100) : 0
}
