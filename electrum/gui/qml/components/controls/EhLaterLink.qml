// Schȅi: the underlined "Later" at the bottom of a sheet.
//   EhLaterLink { onClicked: root.close() }
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

Item {
    id: root
    signal clicked

    Layout.fillWidth: true
    Layout.preferredHeight: 34
    Label {
        id: later
        anchors.centerIn: parent
        text: qsTr('Later')
        color: S.wine
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        font.bold: true
        opacity: laterTap.pressed ? 0.6 : 1
    }
    Rectangle {
        x: later.x
        y: later.y + later.height + 1
        width: later.width
        height: 2
        color: S.wine
        opacity: later.opacity
    }
    TapHandler { id: laterTap; margin: 8; onTapped: root.clicked() }
}
