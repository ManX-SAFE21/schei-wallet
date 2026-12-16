import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "controls"
import "controls/EhStyle.js" as S

// Easy Heirs (schȅi), owner 17/12 (preview versione-aggiornamenti.html): on the home, when a newer
// Schȅi is out. "Later" hides it for a day. It also asks EhUpdate to check (at most once a day,
// the timer only retries when there was no internet).
Rectangle {
    id: root
    visible: EhUpdate.showNotice
    Layout.fillWidth: true
    Layout.leftMargin: 16
    Layout.rightMargin: 16
    Layout.preferredHeight: visible ? box.implicitHeight + 20 : 0
    radius: 14
    color: S.paper
    border.width: 2
    border.color: S.gold

    Timer {
        interval: 10 * 60 * 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: EhUpdate.check()
    }

    ColumnLayout {
        id: box
        anchors.fill: parent
        anchors.margins: 10
        spacing: 6
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            color: S.ink
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            text: '<b>' + qsTr('Schȅi %1 is out').arg(EhUpdate.latest) + '</b> · '
                  + qsTr('you have %1').arg(EhUpdate.current)
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: 10
                color: tapHow.pressed ? S.wineDark : S.wine
                Label {
                    anchors.centerIn: parent
                    text: qsTr('How to update')
                    color: 'white'
                    font.family: BodyFont ? BodyFont : font.family
                    font.bold: true
                    font.pixelSize: app.ehFsText
                }
                TapHandler { id: tapHow; onTapped: app.stack.push(Qt.resolvedUrl('EhUpdatePage.qml')) }
            }
            Rectangle {
                Layout.preferredWidth: laterLabel.implicitWidth + 28
                Layout.preferredHeight: 38
                radius: 10
                color: tapLater.pressed ? S.parch : S.paper
                border.width: 2
                border.color: S.wine
                Label {
                    id: laterLabel
                    anchors.centerIn: parent
                    text: qsTr('Later')
                    color: S.wine
                    font.family: BodyFont ? BodyFont : font.family
                    font.bold: true
                    font.pixelSize: app.ehFsText
                }
                TapHandler { id: tapLater; onTapped: EhUpdate.later() }
            }
        }
    }
}
