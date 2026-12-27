// Schȅi: the foot of the inheritance pages (who, person, when): always in view above the Android keys,
// a line over the whole width and under it the button of the page; while the bridge works, its step.
//   EhHeirFoot { id: foot; stepText: ...; EhStitchButton { ... } }
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

ColumnLayout {
    id: root
    property string stepText: ''          // what the bridge is doing now, '' = nothing

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.leftMargin: S.margin
    anchors.rightMargin: S.margin
    spacing: 10

    RowLayout {
        visible: root.stepText !== ''
        Layout.alignment: Qt.AlignHCenter
        spacing: 8
        BusyIndicator { Layout.preferredWidth: 28; Layout.preferredHeight: 28; running: parent.visible }
        Label {
            text: root.stepText
            color: S.muted
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            font.bold: true
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: -S.margin
        Layout.rightMargin: -S.margin
        Layout.preferredHeight: 1.5
        color: S.edge
    }
}
