// A ComboBox whose entries are named in the window's language. Its model is only a count, which stays the same when
// the language changes; only the names change. (Qt shows the first entry again whenever a ComboBox gets a new model,
// so a model made of the translated names would lose the choice on every change of language.)
// Use: LocCombo { model: 3; names: [loc(…), loc(…), loc(…)]; currentIndex: …; onActivated: … }
import QtQuick 2.15
import QtQuick.Controls 2.15

ComboBox {
    id: box
    focusPolicy: Qt.NoFocus                 // the keyboard stays with the window (Space plays, arrows move in the score)
    property var names: []
    property var breaks: []                 // entries with a double line above them
    displayText: (currentIndex >= 0 && currentIndex < names.length) ? names[currentIndex] : ""
    delegate: ItemDelegate {
        width: ListView.view ? ListView.view.width : box.width
        text: index < box.names.length ? box.names[index] : ""
        highlighted: box.highlightedIndex === index
        font: box.font
        Rectangle { visible: box.breaks.indexOf(index) >= 0; anchors.top: parent.top; width: parent.width; height: 1; color: box.palette.mid }
        Rectangle { visible: box.breaks.indexOf(index) >= 0; anchors.top: parent.top; anchors.topMargin: 3; width: parent.width; height: 1; color: box.palette.mid }
    }
}
