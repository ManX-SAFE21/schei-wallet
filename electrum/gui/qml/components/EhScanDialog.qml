// Easy Heirs (schȅi), "Bottega": the camera that reads a QR code (owner 18/12: the same look as the camera of
// INVIA, step 1). Used by "Leggi QR" of the heir page. Parchment page: fixed back bar, title, the camera box
// (EhCameraBox), a hint under it and a big paper "Cancel" button at the bottom.
// Same API as the generic ScanDialog: foundText(data); title and hint can be set.
// Safety as ScanDialog: the camera is stopped when the page hides or closes, and the screen is secured
// (black in screenshots and recordings) while it is visible.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import org.electrum 1.0

import "controls"
import "controls/EhStyle.js" as S

ElDialog {
    id: scanDialog
    Material.theme: Material.Light
    Material.foreground: S.ink
    Material.accent: S.wine
    font.family: BodyFont ? BodyFont : Qt.application.font.family

    property string pageTitle: qsTr('Read the heir’s address')
    property string hint: qsTr('Point the camera at the QR code of the address the heir gave you.')

    signal foundText(data: string)

    width: parent.width
    height: parent.height
    padding: 0
    topPadding: 0
    header: null
    needsSystemBarPadding: false
    background: Rectangle { color: S.parch }

    onAboutToHide: cam.stop()

    function doClose() {
        cam.stop()
        Qt.callLater(doReject)
    }

    // a code was read: green corners and a vibration for a moment, then the page goes on
    property string _found: ''
    function ehQrFound(data) {
        if (_found !== '') return
        _found = data
        AppController.haptic()
        foundTimer.restart()
    }
    Timer {
        id: foundTimer
        interval: 300
        onTriggered: { var d = scanDialog._found; scanDialog._found = ''; scanDialog.foundText(d) }
    }

    EhBackBar {
        id: bar
        title: scanDialog.pageTitle
        onClicked: scanDialog.doClose()
    }

    Flickable {
        id: flick
        EhScrollHint { flickable: flick }
        anchors.fill: parent
        anchors.bottomMargin: app.navigationBarHeight
        contentHeight: Math.max(height, col.implicitHeight + 16)
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height + 1
        clip: true

        ColumnLayout {
            id: col
            x: S.margin
            width: flick.width - 2 * S.margin
            height: Math.max(flick.height - 16, implicitHeight)
            spacing: 10

            Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }

            EhTitle { visible: !bar.titleInRow; text: bar.title }

            EhCameraBox {
                id: cam
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 200
                found: scanDialog._found !== ''
                onFoundText: (data) => scanDialog.ehQrFound(data)
            }

            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.pixelSize: app.ehFsText
                color: S.ink
                text: scanDialog.hint
            }

            EhStitchButton {
                Layout.topMargin: 6
                kind: 'paper'
                icon: 'eh_cross.svg'
                text: qsTr('Cancel')
                onClicked: scanDialog.doClose()
            }
        }
    }

    // Keep the camera preview out of screenshots and screen recordings.
    Binding {
        target: AppController
        property: 'secureWindow'
        when: scanDialog.visible  // enables stacking multiple secureWindow dialogs
        value: true
    }

    onClosed: destroy()
}
