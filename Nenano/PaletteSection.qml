// One palette, as in MuseScore's Palettes panel: a header that opens and closes it, the cells it shows, and
// "More" for the rest. The ⋯ menu edits it (+ shows a cell, − hides it), shows all, or goes back to the default.
// 0.0.13.3.cla: "Create +" beside "More" where the plugin offers it (the beat counts).
// host is the plugin: it gives the cells, acts on a click and keeps the choices.
import QtQuick 2.15
import QtQuick.Controls 2.15

Column {
    id: sec
    property var host: null
    property string key: ""
    property string title: ""
    property string family: ""
    readonly property bool open: host ? host.palIsOpen(key) : true
    readonly property bool editing: host ? !!host.palEdit[key] : false
    readonly property bool more: host ? (!!host.palMore[key] || editing) : false
    readonly property var shownItems: host ? host.palItems(key, true) : []
    readonly property var hiddenItems: host ? host.palItems(key, false) : []
    spacing: 0

    // header: ▾ name ……… ⋯
    Rectangle {
        width: sec.width
        height: 30
        color: headArea.containsMouse ? host.cField : "transparent"
        radius: 3
        Text {
            id: chevron
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            text: sec.open ? "▾" : "▸"
            font.pixelSize: 14
            color: host.cText
        }
        Text {
            anchors.left: chevron.right
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: sec.title + (sec.editing ? host.loc("  (editing)", "  (διόρθωσις)") : "")
            font.pixelSize: 13
            font.bold: true
            color: host.cText
        }
        MouseArea {
            id: headArea
            anchors.fill: parent
            anchors.rightMargin: 34
            hoverEnabled: true
            onClicked: host.palSetOpen(sec.key, !sec.open)
        }
        Rectangle {
            id: dots
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 24; radius: 3
            color: dotsArea.containsMouse ? host.cButton : "transparent"
            Text { anchors.centerIn: parent; text: sec.editing ? "✓" : "⋯"; font.pixelSize: 16; color: host.cText }
            MouseArea {
                id: dotsArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: { if (sec.editing) host.palSetEdit(sec.key, false); else host.palHeadMenuFor(sec.key, dots); }
            }
            ToolTip.visible: dotsArea.containsMouse
            ToolTip.delay: 450
            ToolTip.text: sec.editing ? host.loc("Done", "Τέλος") : host.loc("Palette options", "Ἐπιλογαὶ παλέτας")
        }
    }
    Rectangle { width: sec.width; height: 1; color: host.cStroke; opacity: 0.7 }
    Item { width: 1; height: 4; visible: sec.open }

    // the cells it shows, then "More"
    Flow {
        visible: sec.open
        width: sec.width
        spacing: 0
        Repeater {
            model: sec.shownItems
            delegate: PaletteCell {
                family: sec.family
                glyph: modelData.glyph
                tip: modelData.tip
                small: modelData.small
                mark: !!modelData.mark
                letter: modelData.letter || ""
                off: host.palOff(sec.key, modelData.id)
                lit: host.palLit(sec.key, modelData.id)
                badge: sec.editing ? "−" : ""
                textColor: host.cText; strokeColor: host.cStroke; hoverColor: host.cSel; accentColor: host.cAccent
                onActivated: sec.editing ? host.palToggle(sec.key, modelData.id) : host.palAct(sec.key, modelData.id)
                onBadgeClicked: host.palToggle(sec.key, modelData.id)
                onMenuRequested: host.palCellMenuFor(sec.key, modelData.id, true)
            }
        }
        Item {
            visible: sec.hiddenItems.length > 0 && !sec.editing
            width: 64; height: 58
            Rectangle {
                anchors.fill: parent; anchors.margins: 1; radius: 3
                color: moreArea.containsMouse ? host.cSel : "transparent"
                border.color: Qt.rgba(host.cStroke.r, host.cStroke.g, host.cStroke.b, 0.55)
            }
            Text {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: (sec.more ? host.loc("Less", "Ἧττον") + "\n▴" : host.loc("More", "Πλείονα") + "\n▾")
                font.pixelSize: 11
                color: host.cText
            }
            MouseArea { id: moreArea; anchors.fill: parent; hoverEnabled: true; onClicked: host.palSetMore(sec.key, !sec.more) }
        }
        // 0.0.13.3.cla: "Create +" beside "More", in the palettes that make their own cells (the beat counts)
        Item {
            objectName: "create_" + sec.key
            visible: !!host && host.palCanCreate(sec.key) && !sec.editing
            width: 64; height: 58
            Rectangle {
                anchors.fill: parent; anchors.margins: 1; radius: 3
                color: createArea.containsMouse ? host.cSel : "transparent"
                border.color: Qt.rgba(host.cStroke.r, host.cStroke.g, host.cStroke.b, 0.55)
            }
            Text {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: host.loc("Create", "Νέος") + "\n+"
                font.pixelSize: 11
                color: host.cText
            }
            MouseArea { id: createArea; anchors.fill: parent; hoverEnabled: true; onClicked: host.palCreate(sec.key) }
            ToolTip.visible: createArea.containsMouse
            ToolTip.delay: 450
            ToolTip.text: host.loc("A beat count of your own: it is added to the ones shown, for every score", "Ἀριθμὸς χρόνων ἰδικός σου· προστίθεται εἰς τοὺς δεικνυμένους, δι’ ὅλα τὰ ἔργα")
        }
    }

    // "More": the rest of this palette (click to write; + or right-click to show it in the palette)
    Item { width: 1; height: 4; visible: sec.open && sec.more && sec.hiddenItems.length > 0 }
    Rectangle {
        visible: sec.open && sec.more && sec.hiddenItems.length > 0
        width: sec.width
        height: moreCol.height + 12
        radius: 4
        color: host.cPanel
        border.color: host.cStroke
        Column {
            id: moreCol
            x: 6; y: 6
            width: parent.width - 12
            spacing: 4
            Text {
                text: sec.editing ? host.loc("More: + shows a character in the palette", "Πλείονα· τὸ + δεικνύει τὸν χαρακτῆρα ἐν τῇ παλέτᾳ")
                                  : host.loc("More: click to write; right-click to show it in the palette", "Πλείονα· κλίκ πρὸς γραφήν· δεξιὸν κλίκ πρὸς προσθήκην εἰς τὴν παλέταν")
                font.pixelSize: 11
                color: host.cDim
            }
            Flow {
                width: parent.width
                spacing: 0
                Repeater {
                    model: sec.hiddenItems
                    delegate: PaletteCell {
                        family: sec.family
                        glyph: modelData.glyph
                        tip: modelData.tip
                        small: modelData.small
                        mark: !!modelData.mark
                        letter: modelData.letter || ""
                        off: host.palOff(sec.key, modelData.id)
                        lit: host.palLit(sec.key, modelData.id)
                        badge: sec.editing ? "+" : ""
                        textColor: host.cText; strokeColor: host.cStroke; hoverColor: host.cSel; accentColor: host.cAccent
                        onActivated: sec.editing ? host.palToggle(sec.key, modelData.id) : host.palAct(sec.key, modelData.id)
                        onBadgeClicked: host.palToggle(sec.key, modelData.id)
                        onMenuRequested: host.palCellMenuFor(sec.key, modelData.id, false)
                    }
                }
            }
        }
    }
    Item { width: 1; height: 8 }
}
