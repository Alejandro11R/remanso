pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "functions"

Singleton {
    id: root
    property QtObject m3colors
    property QtObject animation
    property QtObject animationCurves
    property QtObject colors
    property QtObject rounding
    property QtObject font
    property QtObject sizes

    // Remanso: la paleta del fondo y el modo (oscuro o claro) que escribe wallpaper-theme.py.
    // Si falta o está dañada, se quedan los colores de siempre.
    property var pal: ({})
    function leerPaleta(txt) {
        try { const d = JSON.parse(txt); root.pal = (d && typeof d === "object") ? d : {}; }
        catch (e) { root.pal = {}; }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/alejodots/colors.json"; blockLoading: true; printErrors: false; watchChanges: true
        onFileChanged: reload()
        onLoaded: root.leerPaleta(text())
    }

    // Remanso: modo, mundo del fondo, idioma y efectos, para el overview de calma
    readonly property bool claro: root.pal.mode === "claro"
    readonly property var mundo: (root.pal.mundo && root.pal.mundo[root.es ? "es" : "en"]) || null
    property bool es: false
    property bool ahorro: false
    FileView {
        path: Quickshell.env("HOME") + "/.config/alejodots/language"; blockLoading: true; printErrors: false
        Component.onCompleted: { const l = text().trim() || Quickshell.env("LC_ALL") || Quickshell.env("LANG") || "en"; root.es = l.startsWith("es"); }
    }
    FileView {
        path: Quickshell.env("HOME") + "/.config/alejodots/effects"; blockLoading: true; printErrors: false
        Component.onCompleted: root.ahorro = text().trim().startsWith("ahorro")
    }

    m3colors: QtObject {
        property bool darkmode: true
        property color m3primary: root.pal.acento ?? "#E5B6F2"
        property color m3onPrimary: root.pal.sobre_acento ?? "#452152"
        property color m3primaryContainer: root.pal.fondo3 ?? "#5D386A"
        property color m3onPrimaryContainer: root.pal.texto ?? "#F9D8FF"
        property color m3secondary: root.pal.acento2 ?? "#D5C0D7"
        property color m3onSecondary: root.pal.sobre_acento ?? "#392C3D"
        property color m3secondaryContainer: root.pal.fondo3 ?? "#534457"
        property color m3onSecondaryContainer: root.pal.texto ?? "#F2DCF3"
        property color m3background: root.pal.fondo ?? "#161217"
        property color m3onBackground: root.pal.texto ?? "#EAE0E7"
        property color m3surface: root.pal.fondo ?? "#161217"
        property color m3surfaceContainerLow: root.pal.fondo2 ?? "#1F1A1F"
        property color m3surfaceContainer: root.pal.fondo2 ?? "#231E23"
        property color m3surfaceContainerHigh: root.pal.fondo3 ?? "#2D282E"
        property color m3surfaceContainerHighest: root.pal.fondo3 ?? "#383339"
        property color m3onSurface: root.pal.texto ?? "#EAE0E7"
        property color m3surfaceVariant: root.pal.fondo3 ?? "#4C444D"
        property color m3onSurfaceVariant: root.pal.texto2 ?? "#CFC3CD"
        property color m3inverseSurface: root.pal.texto ?? "#EAE0E7"
        property color m3inverseOnSurface: root.pal.fondo ?? "#342F34"
        property color m3outline: root.pal.tenue ?? "#988E97"
        property color m3outlineVariant: root.pal.fondo3 ?? "#4C444D"
        property color m3shadow: "#000000"
    }

    colors: QtObject {
        property color colSubtext: m3colors.m3outline
        property color colLayer0: m3colors.m3background
        property color colOnLayer0: m3colors.m3onBackground
        property color colLayer0Border: ColorUtils.mix(root.m3colors.m3outlineVariant, colLayer0, 0.4)
        property color colLayer1: m3colors.m3surfaceContainerLow
        property color colOnLayer1: m3colors.m3onSurfaceVariant
        property color colOnLayer1Inactive: ColorUtils.mix(colOnLayer1, colLayer1, 0.45)
        property color colLayer1Hover: ColorUtils.mix(colLayer1, colOnLayer1, 0.92)
        property color colLayer1Active: ColorUtils.mix(colLayer1, colOnLayer1, 0.85)
        property color colLayer2: m3colors.m3surfaceContainer
        property color colOnLayer2: m3colors.m3onSurface
        property color colLayer2Hover: ColorUtils.mix(colLayer2, colOnLayer2, 0.90)
        property color colLayer2Active: ColorUtils.mix(colLayer2, colOnLayer2, 0.80)
        property color colPrimary: m3colors.m3primary
        property color colOnPrimary: m3colors.m3onPrimary
        property color colSecondary: m3colors.m3secondary
        property color colSecondaryContainer: m3colors.m3secondaryContainer
        property color colOnSecondaryContainer: m3colors.m3onSecondaryContainer
        property color colTooltip: m3colors.m3inverseSurface
        property color colOnTooltip: m3colors.m3inverseOnSurface
        property color colShadow: ColorUtils.transparentize(m3colors.m3shadow, 0.7)
        property color colOutline: m3colors.m3outline
    }

    rounding: QtObject {
        property int unsharpen: 2
        property int verysmall: 8
        property int small: 12
        property int normal: 17
        property int large: 23
        property int full: 9999
        property int screenRounding: large
        property int windowRounding: 18
    }

    font: QtObject {
        property QtObject family: QtObject {
            property string main: "Inter"
            property string title: "Instrument Serif"
            property string expressive: "Instrument Serif"
        }
        property QtObject pixelSize: QtObject {
            property int smaller: 12
            property int small: 15
            property int normal: 16
            property int larger: 19
            property int huge: 22
        }
    }

    animationCurves: QtObject {
        readonly property list<real> expressiveDefaultSpatial: [0.38, 1.21, 0.22, 1.00, 1, 1]
        readonly property list<real> expressiveEffects: [0.34, 0.80, 0.34, 1.00, 1, 1]
        readonly property list<real> emphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
        readonly property real expressiveDefaultSpatialDuration: 500
        readonly property real expressiveEffectsDuration: 200
    }

    animation: QtObject {
        property QtObject elementMove: QtObject {
            property int duration: animationCurves.expressiveDefaultSpatialDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveDefaultSpatial
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: root.animation.elementMove.duration
                    easing.type: root.animation.elementMove.type
                    easing.bezierCurve: root.animation.elementMove.bezierCurve
                }
            }
        }

        property QtObject elementMoveEnter: QtObject {
            property int duration: 400
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.emphasizedDecel
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: root.animation.elementMoveEnter.duration
                    easing.type: root.animation.elementMoveEnter.type
                    easing.bezierCurve: root.animation.elementMoveEnter.bezierCurve
                }
            }
        }

        property QtObject elementMoveFast: QtObject {
            property int duration: animationCurves.expressiveEffectsDuration
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: animationCurves.expressiveEffects
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: root.animation.elementMoveFast.duration
                    easing.type: root.animation.elementMoveFast.type
                    easing.bezierCurve: root.animation.elementMoveFast.bezierCurve
                }
            }
        }
    }

    sizes: QtObject {
        property real elevationMargin: 10
    }
}
