// One part of a custom martyria (its letter, its sign or its ticks): a large cell that shows the part chosen;
// a click drops down the choices of that part alone; a choice closes them and shows in the cell.
import QtQuick 2.15
import QtQuick.Controls 2.15

Column {
    id: pk
    property var host: null
    property string title: ""
    property string family: ""
    property var glyphs: []                    // the choices, each drawn alone
    property var tips: []
    property int current: -1
    property int cellSize: 110
    property int glyphSize: 90
    property string under: ""                  // see PaletteCell
    signal chosen(int index)
    objectName: "partPicker"
    function openDrop() { drop.open(); }
    spacing: 2
    Text { text: pk.title; font.pixelSize: 13; font.bold: true; color: host.cText }
    PaletteCell {
        id: head
        family: pk.family
        glyph: pk.current >= 0 && pk.current < pk.glyphs.length ? pk.glyphs[pk.current] : ""
        tip: pk.current >= 0 && pk.current < pk.tips.length ? pk.tips[pk.current] : pk.title
        small: "▾"
        under: pk.under
        cellWidth: pk.cellSize * 1.6; cellHeight: pk.cellSize; glyphSize: pk.glyphSize
        lit: drop.opened
        textColor: host.cText; strokeColor: host.cStroke; hoverColor: host.cSel; accentColor: host.cAccent
        onActivated: drop.opened ? drop.close() : drop.open()
    }
    Popup {
        id: drop
        y: head.y + head.height + 2
        padding: 6
        width: Math.min(7, pk.glyphs.length) * pk.cellSize + 14
        background: Rectangle { color: host.cPanel; border.color: host.cStroke; radius: 4 }
        contentItem: Flow {
            spacing: 0
            Repeater {
                model: pk.glyphs
                delegate: PaletteCell {
                    family: pk.family
                    glyph: modelData
                    tip: index < pk.tips.length ? pk.tips[index] : ""
                    small: index < pk.tips.length ? pk.tips[index] : ""
                    under: pk.under
                    cellWidth: pk.cellSize; cellHeight: pk.cellSize; glyphSize: pk.glyphSize
                    lit: index === pk.current
                    textColor: host.cText; strokeColor: host.cStroke; hoverColor: host.cSel; accentColor: host.cAccent
                    onActivated: { pk.chosen(index); drop.close(); }
                }
            }
        }
    }
}
