import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    color: "#070b1b"
    implicitWidth: 760
    implicitHeight: 520
    gradient: Gradient {
        GradientStop { position: 0.0; color: "#101b3d" }
        GradientStop { position: 1.0; color: "#070b1b" }
    }
    ColumnLayout {
        anchors.centerIn: parent
        spacing: 20
        Label { text: "✦  OQARO"; color: "#f4f7ff"; font.pixelSize: 48; font.bold: true; Layout.alignment: Qt.AlignHCenter }
        Label { text: "ORION EDITION"; color: "#9b83ff"; font.pixelSize: 17; font.letterSpacing: 6; Layout.alignment: Qt.AlignHCenter }
        Rectangle { Layout.alignment: Qt.AlignHCenter; width: 100; height: 3; radius: 2; color: "#338cff" }
        Label { text: "A desktop designed around you"; color: "#dce8ff"; font.pixelSize: 20; Layout.alignment: Qt.AlignHCenter }
        Label { text: "Install OQARO OS and discover a new computing experience."; color: "#a9bad7"; font.pixelSize: 14; Layout.alignment: Qt.AlignHCenter }
        Label { text: "DEVELOPER PREVIEW  ·  VERSION 1.3.0"; color: "#83c7ff"; font.pixelSize: 11; font.letterSpacing: 2; Layout.alignment: Qt.AlignHCenter }
    }
}
