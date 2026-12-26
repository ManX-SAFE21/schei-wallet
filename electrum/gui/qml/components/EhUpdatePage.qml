import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import "controls"
import "controls/EhStyle.js" as S

// Easy Heirs (schȅi), owner 17/12 (preview versione-aggiornamenti.html, then testi-leggibili.html):
// how to install a newer Schȅi. One text on the parchment, like a book; the steps have a small
// wine circle with the number, no boxes. Nothing is downloaded here: the button opens the Schȅi
// page written in the app (EhUpdate.page), never a link that came from the internet.
Item {
    id: page
    property bool ehHideHeader: true
    Material.theme: Material.Light
    Material.foreground: S.ink
    Rectangle { anchors.fill: parent; color: S.parch }

    component Para: Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        textFormat: Text.StyledText
        color: S.ink
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsStrong
        lineHeight: 1.45
    }

    // a step: wine circle with the number, then the text
    component Step: RowLayout {
        id: step
        property int num: 1
        property alias body: stepText.text
        Layout.fillWidth: true
        spacing: 12
        Rectangle {
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: 1
            implicitWidth: 26; implicitHeight: 26; radius: 13
            color: S.wine
            Label {
                anchors.centerIn: parent
                text: step.num
                color: 'white'
                font.family: BodyFont ? BodyFont : font.family
                font.pixelSize: app.ehFsText
                font.bold: true
            }
        }
        Para { id: stepText }
    }

    EhBackBar {
        id: bar
        title: qsTr('Update Schȅi')
        text: '‹ ' + qsTr('Back')
        onClicked: app.stack.pop()
    }

    Flickable {
        id: ehScroll
        EhScrollHint { flickable: ehScroll }
        anchors.fill: parent
        contentHeight: col.implicitHeight + 30
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ColumnLayout {
            id: col
            width: parent.width - 32
            x: 16
            spacing: 14
            Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }
            EhTitle { visible: !bar.titleInRow; text: bar.title }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                spacing: 14
                Para {
                    text: EhUpdate.latest !== ''
                          ? qsTr('Schȅi <b>%1</b> is out. You have %2.').arg(EhUpdate.latest).arg(EhUpdate.current)
                          : ''
                    visible: text !== ''
                }
                Para { text: qsTr('Updating is free. With the update these stay:') }
                EhBullets {
                    Layout.topMargin: -6
                    items: [qsTr('the wallet'), qsTr('the words of the Seed'), qsTr('the inheritance')]
                }
                Step { Layout.topMargin: 6; num: 1; body: qsTr('Tap <b>Open the Schȅi page</b>. safe21.io/schei opens.') }
                Step { num: 2; body: qsTr('Download the new <b>Schȅi APK</b>. Then open it.') }
                Step { num: 3; body: qsTr('Confirm the installation. It goes <b>over</b> the one you have now.') }
            }

            EhInfoBox {
                kind: 'warn'
                Layout.topMargin: 4
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Para { text: qsTr('Download Schȅi <b>only</b> from here:'); lineHeight: 1.4 }
                    EhBullets { items: ['safe21.io', 'GitHub ManX-SAFE21'] }
                    Para { text: qsTr('Never from links received in a message.'); lineHeight: 1.4 }
                }
            }
            EhStitchButton {
                Layout.fillWidth: true
                Layout.topMargin: 4
                kind: 'wine'
                text: qsTr('Open the Schȅi page')
                endIcon: 'open'
                onClicked: Qt.openUrlExternally(EhUpdate.page)
            }
        }
    }
}
