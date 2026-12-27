// Schȅi: up to three big keys with the words that begin with the letters written (the first, best one
// has a wine border). Used where the words (SEED) are written, with EhWordTiles.
//   EhWordSuggestions { suggestions: page.suggestions; onPicked: (word) => page.pick(word) }
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

RowLayout {
    id: root
    property var suggestions: []
    signal picked(string word)

    Layout.fillWidth: true
    Layout.preferredHeight: 51
    spacing: 6
    Repeater {
        model: root.suggestions
        delegate: Item {
            id: sg
            required property string modelData
            required property int index
            Layout.fillWidth: true
            Layout.preferredHeight: 51
            Rectangle { visible: !st.pressed; y: 3; width: parent.width; height: parent.height - 3; radius: 16; color: S.edgeShadow }
            Rectangle {
                y: st.pressed ? 2 : 0
                width: parent.width
                height: parent.height - 3
                radius: 16
                color: st.pressed ? S.sand : S.paper
                border.width: sg.index === 0 ? 2.5 : 1.5
                border.color: sg.index === 0 ? S.wine : S.edge
                Label {
                    anchors.centerIn: parent
                    width: parent.width - 10
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: sg.modelData
                    color: S.wineDark
                    font.family: BodyFont ? BodyFont : font.family
                    font.pixelSize: app.ehFsText
                    font.bold: true
                }
            }
            TapHandler { id: st; onTapped: root.picked(sg.modelData) }
        }
    }
    Item { visible: root.suggestions.length === 0; Layout.fillWidth: true; Layout.preferredHeight: 51 }
}
