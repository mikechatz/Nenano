// A sign that Neanes writes above a character (a φθορά), drawn on its own and centred in this item.
// Such a sign has no width and is placed by the font on the character under it; written alone, Qt draws nothing.
// So it is written on the martyria note "low Ni", whose ink lies wholly below the baseline (the font gives that
// note an anchor for the sign, 0.515 em from its start), and everything below the baseline is cut away.
// The sign's middle is about 0.82 em above the baseline.
import QtQuick 2.15
import "engine.js" as Engine

Item {
    id: mg
    property string glyph: ""
    property string family: ""
    property int size: 50
    property color color: "black"
    implicitWidth: size
    implicitHeight: size * 0.6
    Item {
        width: mg.width
        height: mg.height / 2 + 0.82 * mg.size
        clip: true
        Text {
            x: mg.width / 2 - 0.515 * mg.size
            y: parent.height - baselineOffset
            text: mg.glyph.length ? Engine.glyphOf("Note", "NiLow") + mg.glyph : ""
            font.family: mg.family
            font.pixelSize: mg.size
            color: mg.color
        }
    }
}
