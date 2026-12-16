import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import "controls"
import "controls/EhStyle.js" as S

// Easy Heirs (schȅi), owner 17/12 (preview versione-aggiornamenti.html): how to install a newer
// Schȅi. Nothing is downloaded here: the button opens the Schȅi page written in the app
// (EhUpdate.page), never a link that came from the internet.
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
        font.pixelSize: app.ehFsText
        lineHeight: 1.1
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight + 30
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ColumnLayout {
            id: col
            width: parent.width - 32
            x: 16
            spacing: 12
            EhPageTop { title: ''; Layout.leftMargin: 6; Layout.rightMargin: 6 }
            EhBackLink { text: '‹ ' + qsTr('Back'); Layout.topMargin: -18; onClicked: app.stack.pop() }
            EhTitle { text: qsTr('Update Schȅi') }
            Para {
                text: (EhUpdate.latest !== ''
                       ? qsTr('Schȅi %1 is out, you have %2.').arg(EhUpdate.latest).arg(EhUpdate.current) + ' '
                       : '')
                      + qsTr('Updating is free: the wallet, the words and the inheritance stay.')
            }
            EhSheet {
                topPadding: 12
                bottomPadding: 12
                spacing: 8
                Para { text: '1. ' + qsTr('Tap <b>Open the Schȅi page</b>: safe21.io/schei opens.') }
                EhDotLine {}
                Para { text: '2. ' + qsTr('Download the new <b>Schei APK</b> and open it.') }
                EhDotLine {}
                Para { text: '3. ' + qsTr('Confirm the installation: it goes <b>over</b> the one you have now.') }
            }
            EhInfoBox {
                kind: 'warn'
                text: qsTr('Download Schȅi <b>only</b> from safe21.io or from GitHub ManX-SAFE21. Never from links received in a message.')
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
