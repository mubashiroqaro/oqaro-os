import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#080d1b"
    property string selectedUser: userModel.count > 0 ? userModel.lastUser : ""

    Image {
        anchors.fill: parent
        source: "background.svg"
        fillMode: Image.PreserveAspectCrop
        opacity: 0.9
    }
    Rectangle {
        anchors.centerIn: parent
        width: 440; height: 390; radius: 24
        color: "#e6101b2e"
        border.color: "#554f6bff"
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 34
            spacing: 18
            Label { text: "OQARO"; color: "#f2f5ff"; font.pixelSize: 38; font.bold: true; Layout.alignment: Qt.AlignHCenter }
            Label { text: "Beyond the Boundaries of Code"; color: "#aebbd6"; font.pixelSize: 13; Layout.alignment: Qt.AlignHCenter }
            ComboBox {
                id: users
                Layout.fillWidth: true
                model: userModel
                textRole: "name"
                currentIndex: Math.max(0, userModel.lastUser ? userModel.indexOf(userModel.lastUser) : 0)
                onActivated: selectedUser = currentText
            }
            TextField {
                id: password
                Layout.fillWidth: true
                placeholderText: "Password"
                echoMode: TextInput.Password
                onAccepted: sddm.login(users.currentText, password.text, session.currentIndex)
            }
            ComboBox { id: session; Layout.fillWidth: true; model: sessionModel; textRole: "name" }
            Button {
                Layout.fillWidth: true
                text: "Sign in"
                onClicked: sddm.login(users.currentText, password.text, session.currentIndex)
            }
            Label { text: "OQARO OS Developer Preview"; color: "#8290ad"; font.pixelSize: 11; Layout.alignment: Qt.AlignHCenter }
        }
    }
}
