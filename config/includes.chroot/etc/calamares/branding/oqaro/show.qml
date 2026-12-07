import QtQuick
import QtQuick.Controls

Rectangle {
    color: "#071326"
    implicitWidth: 640
    implicitHeight: 420

    Column {
        anchors.centerIn: parent
        spacing: 18
        Text {
            text: "✦  OQARO"
            color: "#FFFFFF"
            font.pixelSize: 42
            font.bold: true
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Text {
            text: "ORION EDITION"
            color: "#72B7FF"
            font.pixelSize: 18
            font.letterSpacing: 4
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Text {
            text: "Install your new desktop experience"
            color: "#D8E5F5"
            font.pixelSize: 16
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }
}
