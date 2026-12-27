// Pantalla compartida (PipeWire). Mientras alguien recibe la pantalla, el portal de Hyprland tiene abierto en PipeWire
// un flujo de video; PipeWire le pone de nombre el del programa (xdg-desktop-portal-hyprland, con "-wrapped" en Nix),
// y el portal no abre otros nodos. Sin PipeWire no se puede compartir la pantalla por el portal: no hay plan B.
import QtQuick
import Quickshell.Services.Pipewire

QtObject {
    readonly property bool compartiendo: Pipewire.nodes.values.some(n => String(n.name).indexOf("xdg-desktop-portal-hyprland") >= 0)
}
