// Easy Heirs (schȅi), "Bottega": a short bulleted list for a reading page (owner 17/12, like a book).
// Small wine dot hanging in the left margin, the text aligned after it and wrapping under itself.
//   EhBullets { items: [qsTr('the wallet'), qsTr('the words')] }
// items: list of strings (StyledText allowed). fontSize: only app tokens (default app.ehFsStrong).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

ColumnLayout {
    id: root
    property var items: []
    property real fontSize: app.ehFsStrong
    property color textColor: S.ink
    property color dotColor: S.wine
    property real lineSpacing: 1.4

    Layout.fillWidth: true
    spacing: 6

    Repeater {
        model: root.items
        RowLayout {
            id: item
            required property var modelData
            Layout.fillWidth: true
            spacing: 0
            // the dot sits on the first line: its centre at about half of one line
            Item {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 22
                Layout.preferredHeight: Math.round(root.fontSize * root.lineSpacing)
                Rectangle {
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7; height: 7; radius: 3.5
                    color: root.dotColor
                }
            }
            Label {
                Layout.fillWidth: true
                text: item.modelData
                textFormat: Text.StyledText
                wrapMode: Text.WordWrap
                color: root.textColor
                font.family: BodyFont ? BodyFont : font.family
                font.pixelSize: root.fontSize
                lineHeight: root.lineSpacing
            }
        }
    }
}
