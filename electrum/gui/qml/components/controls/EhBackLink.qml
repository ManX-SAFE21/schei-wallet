// Easy Heirs (schȅi), "Bottega": a link under the page title: "‹ Indietro", Lexend (ehFsStrong * 1.15)
// bold wine with a 3 px wine underline; 48 px touch height. The back link of every page that scrolls
// is the FIXED EhBackBar (owner 17/12); this one stays for the pages that do not scroll (their top
// is fixed already) and for the small links ("Prefer to write the numbers?"). It pulls itself up
// 14 px (the old hand-made links used Layout.topMargin: -14 under EhPageTop): override it if needed.
//   EhBackLink { onClicked: app.stack.pop() }
// title (owner 26/12): at the right of the link when it fits (titleInRow), as in EhBackBar:
//   EhBackLink { id: back; title: qsTr('Movements'); ... }  EhTitle { visible: !back.titleInRow; text: back.title }
//   EhBackLink { text: '‹ ' + qsTr('Movements'); onClicked: ... }
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

Item {
    id: root
    property string text: '‹ ' + qsTr('Back')
    property color color: S.wine
    property string title: ''
    property string titleIcon: ''
    readonly property bool titleInRow: rowTitle.level > 0
    property real ruleExtra: 0             // the gold rule goes on under what the page puts at the right
    signal clicked

    implicitWidth: rowTitle.linkW          // never from the label: it changes with the width
    implicitHeight: titleInRow ? 52 : 48
    Layout.topMargin: -14
    Layout.preferredHeight: implicitHeight
    Layout.fillWidth: title !== ''
    Layout.alignment: Qt.AlignLeft

    Label {
        id: lbl
        y: (48 - height) / 2
        text: root.titleInRow ? rowTitle.link : root.text
        color: root.color
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsStrong * 1.15
        font.bold: true
        opacity: tap.pressed ? 0.6 : 1
    }
    Rectangle {
        x: lbl.x
        y: lbl.y + lbl.height + 1
        width: lbl.width
        height: 3
        color: root.color
        opacity: lbl.opacity
    }
    EhBarTitle {
        id: rowTitle
        visible: root.titleInRow
        anchors.right: parent.right
        anchors.rightMargin: 2
        y: (48 - height) / 2
        text: root.title
        icon: root.titleIcon
        linkText: root.text
        room: root.width - 2
    }
    ColumnLayout {
        visible: root.titleInRow
        y: 49
        width: parent.width + root.ruleExtra
        EhRule {}
    }
    Item {                       // only the words are the link, not the title
        width: lbl.width
        height: 48
        TapHandler {
            id: tap
            margin: 10
            onTapped: root.clicked()
        }
    }
}
