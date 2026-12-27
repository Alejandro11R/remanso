// Espejo rápido de cámara bajo demanda para la Isla Dinámica (NotchNook).
// Solo se instancia dentro de un Loader cuando el usuario pulsa "Espejo" y se destruye al cerrar:
// 0 % CPU, 0 RAM y LED de cámara apagado en reposo.
import QtQuick
import QtMultimedia

Item {
    id: camRoot
    readonly property bool disponible: dispositivos.videoInputs.length > 0

    MediaDevices { id: dispositivos }

    CaptureSession {
        camera: Camera {
            id: cam
            cameraDevice: dispositivos.defaultVideoInput
            active: camRoot.disponible
        }
        videoOutput: salida
    }

    VideoOutput {
        id: salida
        anchors.fill: parent
        visible: camRoot.disponible
        fillMode: VideoOutput.PreserveAspectCrop
        transform: Scale {
            origin.x: salida.width / 2
            xScale: -1
        }
    }

    Text {
        anchors.centerIn: parent
        visible: !camRoot.disponible
        color: "#a4a4b2"
        font.family: "Inter"
        font.pixelSize: 11
        text: TemaBarra.t("Sin cámara", "No camera")
    }
}
