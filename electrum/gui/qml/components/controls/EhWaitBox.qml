// Easy Heirs (schȅi): the wait of the inheritance, big and clear, in the place of the button (owner 26/12):
// the Bitcoin After Life logo that turns (EhBalWait) and what Schȅi is doing. done: true = "Done!" and
// the green leaves, then finished().
//   EhWaitBox { visible: root.working; step: app.ehHeirStepText(root.bal.step); done: root.sent; onFinished: root.close() }
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "EhStyle.js" as S

Rectangle {
    id: root
    property string step: ''
    property string note: qsTr('Wait, do not close Schȅi.')
    property alias done: logo.done
    signal finished

    Layout.fillWidth: true
    Layout.topMargin: 6
    implicitHeight: Math.max(104, row.implicitHeight + 24)
    Layout.preferredHeight: implicitHeight
    radius: 18
    color: S.ivory
    border.width: 2
    border.color: S.gold
    Accessible.role: Accessible.StaticText
    Accessible.name: title.text + ' ' + (done ? '' : note)

    RowLayout {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 12
        EhBalWait {
            id: logo
            Layout.preferredWidth: 72
            Layout.preferredHeight: 74
            onFinished: root.finished()
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Label {
                id: title
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: root.done ? qsTr('Done!') : root.step !== '' ? root.step : qsTr('One moment…')
                color: root.done ? S.oliveInk : S.wineDark
                font.family: SerifFont ? SerifFont : font.family
                font.weight: Font.ExtraBold
                font.pixelSize: app.ehFsBox
                lineHeight: 0.95
            }
            Label {
                visible: !root.done && text !== ''
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: root.note
                color: S.ink
                font.family: BodyFont ? BodyFont : font.family
                font.pixelSize: app.ehFsStrong
            }
        }
    }
}
