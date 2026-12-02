import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: hotCornersScope

    Variants {
        model: Quickshell.screens

        // Top-Left Corner: Quickshell Overview (Mission Control)
        PanelWindow {
            id: topLeftCorner
            required property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
            }

            implicitWidth: 3
            implicitHeight: 3
            color: "transparent"

            WlrLayershell.namespace: "hotcorner:topleft"
            WlrLayershell.layer: WlrLayer.Overlay

            Timer {
                id: triggerTimerTopLeft
                interval: 160
                repeat: false
                onTriggered: {
                    Hyprland.dispatch("exec $HOME/.config/hypr/scripts/OverviewToggle.sh")
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: triggerTimerTopLeft.start()
                onExited: triggerTimerTopLeft.stop()
            }
        }

        // Top-Right Corner: SwayNC Notification & Control Center
        PanelWindow {
            id: topRightCorner
            required property var modelData
            screen: modelData

            anchors {
                top: true
                right: true
            }

            implicitWidth: 3
            implicitHeight: 3
            color: "transparent"

            WlrLayershell.namespace: "hotcorner:topright"
            WlrLayershell.layer: WlrLayer.Overlay

            Timer {
                id: triggerTimerTopRight
                interval: 160
                repeat: false
                onTriggered: {
                    Hyprland.dispatch("exec swaync-client -t -sw")
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: triggerTimerTopRight.start()
                onExited: triggerTimerTopRight.stop()
            }
        }
    }
}
