import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1920; height: 1080
    color: "#070b1b"
    property string selectedUser: userModel.count > 0 ? userModel.lastUser : ""
    Image { anchors.fill: parent; source: "background.svg"; fillMode: Image.PreserveAspectCrop }
    Rectangle {
        anchors.centerIn: parent
        width: 470; height: 500; radius: 28
        color: "#e90b142b"; border.color: "#557baaff"; border.width: 1
        ColumnLayout {
            anchors.fill: parent; anchors.margins: 38; spacing: 17
            Label { text: "✦  OQARO"; color: "#f4f7ff"; font.pixelSize: 42; font.bold: true; Layout.alignment: Qt.AlignHCenter }
            Label { text: "ORION EDITION"; color: "#9b83ff"; font.pixelSize: 13; font.letterSpacing: 5; Layout.alignment: Qt.AlignHCenter }
            Rectangle { Layout.alignment: Qt.AlignHCenter; width: 70; height: 3; radius: 2; color: "#338cff" }
            Label { text: "Welcome back"; color: "#dce8ff"; font.pixelSize: 20; Layout.alignment: Qt.AlignHCenter }
            ComboBox { id: users; Layout.fillWidth: true; model: userModel; textRole: "name"; currentIndex: Math.max(0, userModel.lastUser ? userModel.indexOf(userModel.lastUser) : 0); onActivated: selectedUser = currentText }
            TextField { id: password; Layout.fillWidth: true; placeholderText: "Password"; echoMode: TextInput.Password; onAccepted: sddm.login(users.currentText, password.text, session.currentIndex) }
            ComboBox { id: session; Layout.fillWidth: true; model: sessionModel; textRole: "name" }
            Button { Layout.fillWidth: true; text: "Sign in"; onClicked: sddm.login(users.currentText, password.text, session.currentIndex) }
            Label { text: "Beyond the Boundaries of Computing"; color: "#91a5c8"; font.pixelSize: 11; Layout.alignment: Qt.AlignHCenter }
        }
    }
}
