// A large, coloured button for the main actions of the Characters tab (Martyria, Snap to scale, Delete): a sign and
// a bold name on a filled background, so they stand out from the small buttons and the palettes.
import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: btn
    property string text: ""
    property string icon: ""                   // a sign drawn before the name
    property string iconFamily: ""
    property int iconSize: 18
    property int iconShift: 0                  // a neume font sits low or high: move its sign up (−) or down (+)
    property color fill: "#3b7dd8"
    property color ink: "white"
    property string tip: ""
    signal clicked()
    implicitWidth: row.implicitWidth + 30
    implicitHeight: 40
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45
    Rectangle {
        anchors.fill: parent
        radius: 5
        color: area.pressed ? Qt.darker(btn.fill, 1.22) : (area.containsMouse ? Qt.lighter(btn.fill, 1.1) : btn.fill)
        border.color: Qt.darker(btn.fill, 1.35)
        border.width: 1
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Item {
            visible: btn.icon.length > 0
            width: iconText.implicitWidth
            height: 24
            anchors.verticalCenter: parent.verticalCenter
            Text {
                id: iconText
                anchors.centerIn: parent
                anchors.verticalCenterOffset: btn.iconShift
                text: btn.icon
                font.family: btn.iconFamily.length ? btn.iconFamily : Qt.application.font.family
                font.pixelSize: btn.iconSize
                color: btn.ink
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: btn.text
            font.pixelSize: 14
            font.bold: true
            color: btn.ink
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
    ToolTip.visible: area.containsMouse && btn.tip.length > 0
    ToolTip.delay: 400
    ToolTip.text: btn.tip
}
