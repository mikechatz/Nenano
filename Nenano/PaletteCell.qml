// One cell of the characters palette, drawn like a MuseScore palette cell: the neume alone, its steps small in
// the corner, the name on hover. Right-click asks for the menu; in edit mode a badge adds (+) or hides (−) it.
import QtQuick 2.15
import QtQuick.Controls 2.15

Item {
    id: cell
    property string glyph: ""
    property string family: ""
    property string tip: ""
    property string small: ""
    property bool lit: false
    // not offered on the selected note (an enharmonic φθορά or a γενική away from its notes): greyed, no click
    property bool off: false
    // the letter a soft chromatic φθορά carries (a martyria letter of the font), drawn above on the left
    property string letter: ""
    property string badge: ""                  // "", "+" or "−"
    property color textColor: "black"
    property color strokeColor: "#cccccc"
    property color hoverColor: "#dde8f5"
    property color accentColor: "#4a90d9"
    property int glyphSize: 26
    // a sign written above a character (a φθορά), drawn alone (see MarkGlyph.qml)
    property bool mark: false
    property int markSize: 50
    opacity: cell.off ? 0.28 : 1
    signal activated()
    signal badgeClicked()
    signal menuRequested()
    // a sign the font hangs under a letter (a martyria's sign): written on that letter (under) and only what
    // lies below the baseline is shown
    property string under: ""
    property int cellWidth: 56
    property int cellHeight: 58
    width: Math.max(cell.cellWidth, cell.mark ? 0 : glyphText.implicitWidth + 16)
    height: cell.cellHeight
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: 3
        color: area.pressed ? Qt.darker(cell.hoverColor, 1.12) : ((area.containsMouse || cell.lit) ? cell.hoverColor : "transparent")
        border.color: cell.lit ? cell.accentColor : Qt.rgba(cell.strokeColor.r, cell.strokeColor.g, cell.strokeColor.b, 0.55)
        border.width: cell.lit ? 2 : 1
    }
    MarkGlyph {
        visible: cell.mark
        x: 0; y: 2; width: cell.width; height: 44
        glyph: cell.mark ? cell.glyph : ""
        family: cell.family
        size: cell.markSize
        color: cell.textColor
    }
    Item {
        visible: cell.under.length > 0
        x: 0; y: 2; width: cell.width; height: cell.height - 14
        clip: true
        Text {
            id: underText
            anchors.horizontalCenter: parent.horizontalCenter
            y: -baselineOffset + 4
            text: cell.under.length ? cell.under + cell.glyph : ""
            font.family: cell.family
            font.pixelSize: cell.glyphSize
            color: cell.textColor
        }
    }
    Text {
        id: glyphText
        visible: !cell.mark && cell.under.length === 0
        anchors.horizontalCenter: parent.horizontalCenter
        y: 2
        height: cell.cellHeight - 14
        verticalAlignment: Text.AlignVCenter
        text: cell.mark ? "" : cell.glyph
        font.family: cell.family
        font.pixelSize: cell.glyphSize
        color: cell.textColor
    }
    Text {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 4
        anchors.bottomMargin: 2
        text: cell.small
        font.pixelSize: 9
        color: cell.textColor
        opacity: 0.6
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function (mouse) { if (mouse.button === Qt.RightButton) cell.menuRequested(); else if (!cell.off) cell.activated(); }
    }
    Text {
        visible: cell.letter.length > 0
        x: cell.width / 2 - 26          // on the left, as the font's note indicator in the score
        y: -4
        text: cell.letter
        font.family: cell.family
        font.pixelSize: 26
        color: cell.textColor
    }
    ToolTip.visible: area.containsMouse && cell.tip.length > 0
    ToolTip.delay: 450
    ToolTip.text: cell.tip
    Rectangle {
        visible: cell.badge.length > 0
        width: 17; height: 17; radius: 8.5
        anchors.top: parent.top; anchors.right: parent.right
        anchors.topMargin: 1; anchors.rightMargin: 1
        color: cell.badge === "+" ? cell.accentColor : "#c0392b"
        Text { anchors.centerIn: parent; text: cell.badge; color: "white"; font.pixelSize: 13; font.bold: true }
        MouseArea { anchors.fill: parent; onClicked: cell.badgeClicked() }
    }
}
