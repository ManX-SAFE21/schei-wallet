// Schȅi: the words (SEED) written so far, one tile each with its number. Used by the restore page
// (WCEasyHaveSeed) and by "Forgot the PIN?" (EhForgotPinDialog). It only draws: what is written and
// whether it is right stays in the page.
//   EhWordTiles { tokens: page.tokens; typing: page.typing; error: ...; isWord: page.isWord }
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

Rectangle {
    id: root
    property var tokens: []                 // the words written so far
    property bool typing: false             // the last one is still being written
    property bool error: false              // wine border: something is wrong
    property var isWord: (w) => true        // is it a word of the list?

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.minimumHeight: 56
    radius: 16
    color: S.paper
    border.width: 2
    border.color: root.error ? S.wine : S.edge
    Flickable {
        id: wordsFlick
        anchors.fill: parent
        anchors.margins: 8
        clip: true
        contentHeight: wordsFlow.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
        Flow {
            id: wordsFlow
            width: parent.width
            spacing: 5
            Repeater {
                model: root.tokens
                // a word tile (number in brass, word in bold); the word being typed is
                // underlined in wine; a word not in the list is rose with a wine border
                delegate: Rectangle {
                    id: chip
                    required property string modelData
                    required property int index
                    readonly property bool current: root.typing && index === root.tokens.length - 1
                    readonly property bool bad: !current && !root.isWord(modelData)
                    width: chipRow.implicitWidth + 16
                    height: 34
                    radius: current ? 0 : 10
                    color: current ? 'transparent' : (bad ? S.dangerBg : S.parch)
                    border.width: current ? 0 : 1.5
                    border.color: bad ? S.wine : S.edge
                    Row {
                        id: chipRow
                        anchors.centerIn: parent
                        spacing: 4
                        Label {
                            text: (chip.index + 1)
                            color: S.brassRing
                            font.family: SerifFont ? SerifFont : font.family
                            font.weight: Font.ExtraBold
                            font.pixelSize: app.ehFsText
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Label {
                            text: chip.modelData
                            color: chip.bad ? S.wine : S.ink
                            font.family: BodyFont ? BodyFont : font.family
                            font.pixelSize: app.ehFsText
                            font.bold: true
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    Rectangle { visible: chip.current; anchors.bottom: parent.bottom; width: parent.width; height: 3; color: S.wine }
                }
            }
        }
    }
    Label {
        visible: root.tokens.length === 0
        anchors.centerIn: parent
        width: parent.width - 20
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        text: qsTr('tap the letters, then the word')
        color: S.muted
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
    }
}
