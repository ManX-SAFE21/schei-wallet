// Easy Heirs (schȅi), "Bottega": a link under the page title: "‹ Indietro", Lexend (ehFsStrong * 1.15)
// bold wine with a 3 px wine underline; 48 px touch height. The back link of every page that scrolls
// is the FIXED EhBackBar (owner 17/12); this one stays for the pages that do not scroll (their top
// is fixed already) and for the small links ("Prefer to write the numbers?"). It pulls itself up
// 14 px (the old hand-made links used Layout.topMargin: -14 under EhPageTop): override it if needed.
//   EhBackLink { onClicked: app.stack.pop() }
//   EhBackLink { text: '‹ ' + qsTr('Movements'); onClicked: ... }
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

Item {
    id: root
    property string text: '‹ ' + qsTr('Back')
    property color color: S.wine
    signal clicked

    implicitWidth: lbl.implicitWidth
    implicitHeight: 48
    Layout.topMargin: -14
    Layout.preferredHeight: 48
    Layout.alignment: Qt.AlignLeft

    Label {
        id: lbl
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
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
    TapHandler {
        id: tap
        margin: 10
        onTapped: root.clicked()
    }
}
