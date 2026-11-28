import QtQuick
import QtQuick.Controls

// "Run" page: a command line typed by hand.
Item {
    id: runPage

    property real s: 1.0

    signal runRequested(string commandLine)

    function focusInput() {
        input.forceActiveFocus()
    }

    Text {
        id: label
        text: qsTr("Enter the command you want to execute: ")
        anchors {
            top: parent.top
            left: parent.left
            topMargin: 80 * runPage.s
            leftMargin: 62 * runPage.s
        }
        font.pointSize: 15 * runPage.s
    }

    TextField {
        id: input
        anchors {
            top: label.bottom
            left: label.left
            right: runButton.left
            topMargin: 20 * runPage.s
            rightMargin: 20 * runPage.s
        }
        height: 48 * runPage.s
        font.pointSize: 15 * runPage.s
        inputMethodHints: Qt.ImhNoAutoUppercase | Qt.ImhNoPredictiveText
        onAccepted: runPage.runRequested(input.text)
    }

    Rectangle {
        id: runButton
        width: 110 * runPage.s
        height: input.height
        anchors {
            top: input.top
            right: parent.right
            rightMargin: 62 * runPage.s
        }
        border.color: "grey"
        radius: 5
        color: runArea.pressed ? "#fdf6d0" : "white"
        Text {
            anchors.centerIn: parent
            text: qsTr("Run")
            font.pointSize: 12 * runPage.s
        }
        MouseArea {
            id: runArea
            anchors.fill: parent
            onClicked: runPage.runRequested(input.text)
        }
    }
}
