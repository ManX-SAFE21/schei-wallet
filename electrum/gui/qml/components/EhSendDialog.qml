// Easy Heirs (schȅi): INVIA step 1 - "A chi mandi?". Camera already on, or
// paste a bitcoin address. Found data goes to the usual Electrum resolver
// (piResolver -> invoiceParser), then our EhInvoiceDialog opens.
// "Bottega": parchment page, the pasted address on a paper sheet, stitched buttons.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import org.electrum 1.0

import "controls"
import "controls/EhStyle.js" as S

ElDialog {
    id: root
    Material.theme: Material.Light
    Material.foreground: S.ink
    Material.accent: S.wine
    font.family: BodyFont ? BodyFont : Qt.application.font.family

    property var invoiceParser  // type: InvoiceParser
    property var piResolver  // type: PIResolver

    signal txFound(data: string)
    signal channelBackupFound(data: string)

    width: parent.width
    height: parent.height
    padding: 0
    topPadding: 0
    header: null
    needsSystemBarPadding: false
    background: Rectangle { color: S.parch }

    function restart() { cam.restart() }

    // pasted address: shown big first, so a wrong paste is seen before going on
    property string pasted: ''
    property bool pasteError: false
    property bool pasteEmpty: false  // owner 17/11: nothing copied; said until the next paste
    property bool pasteSame: false   // T23: pasted again the address already shown
    function clearPasted() {
        root.pasted = ''; root.pasteError = false; root.pasteSame = false; root.pasteEmpty = false
        cam.start()
    }
    function addrOf(s) { return s.replace(/^bitcoin:/i, '').split('?')[0] }

    // viewfinder: green corners and a vibration for a moment, then the code is used as before
    property string _ehFound: ''
    function ehQrFound(data) {
        if (_ehFound !== '') return
        _ehFound = data
        AppController.haptic()
        ehFoundTimer.restart()
    }
    Timer {
        id: ehFoundTimer
        interval: 300
        onTriggered: { var d = root._ehFound; root._ehFound = ''; root.dispatch(d) }
    }

    function dispatch(data) {
        data = data.trim()
        // review 2026-11-11: nobody listened to txFound / channelBackupFound, the QR was ignored.
        // Schȅi does not use these codes: say it, instead of doing nothing.
        if (bitcoin.isRawTx(data) || Daemon.currentWallet.isValidChannelBackup(data)) {
            cam.stop()
            var info = app.ehInfoDialog.createObject(app, {
                pageTitle: qsTr('This code is not an address'),
                bodyText: qsTr('This QR code holds a whole transaction or a backup, not a bitcoin address to pay. Schȅi cannot use it.')
                          + '<br><br>' + qsTr('Ask the person you pay for their bitcoin address.')
            })
            // second review (F1): the camera starts again only when the page is closed, and with
            // restart(): start() alone kept the old code and never read another one
            info.closed.connect(root.restart)
            info.open()
        } else {
            piResolver.recipient = data
        }
    }

    function doClose() {
        cam.stop()
        Qt.callLater(doReject)
    }

    // every page scrolls: nothing under the phone keys, also with the big phone font
    EhBackBar {
        id: bar
        title: qsTr('Who are you sending to?')
        titleIcon: 'eh_tx_wine.svg'
        onClicked: { app._ehDraft = null; root.doClose() }
        EhPageTop { title: ''; steps: app.ehSendSteps(); stepNow: 1 }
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

        Label {
            text: qsTr('STEP %1 OF %2').arg(1).arg(3)
            visible: false   // the steps bar at the top says it now
            color: S.olive
            font.pixelSize: app.ehFsText
            font.bold: true
        }

        EhTitle { visible: !bar.titleInRow; text: bar.title; icon: bar.titleIcon }

        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.pixelSize: app.ehFsText
            color: S.ink
            text: qsTr('Scan the bitcoin QR code of the person you have to pay.')
            visible: root.pasted === ''
        }

        EhCameraBox {
            id: cam
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 200
            Layout.maximumHeight: 360
            visible: root.pasted === ''
            found: root._ehFound !== ''
            onFoundText: (data) => root.ehQrFound(data)
        }

        // ---- after "Paste": the address, big, to check it ----
        EhSheet {
            visible: root.pasted !== ''
            Layout.topMargin: 8
            topPadding: 12
            bottomPadding: 14
            spacing: 10
            Label {
                Layout.fillWidth: true
                text: qsTr('YOU PASTED THIS ADDRESS')
                color: S.wine
                font.pixelSize: app.ehFsText
                font.bold: true
                font.letterSpacing: 0.5
                wrapMode: Text.WordWrap
            }
            EhDotLine { Layout.topMargin: -4 }
            Label {
                id: pAddr
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.RichText
                text: app.ehAddressRich(root.addrOf(root.pasted), S.wineDark, S.highlight,
                                        Math.max(1, Math.floor((width + pFm.averageCharacterWidth) / (pFm.averageCharacterWidth * 5))))
                font.family: FixedFont
                font.bold: true
                font.pixelSize: app.ehFsText
                lineHeight: 1.25
                color: S.ink
                FontMetrics { id: pFm; font: pAddr.font }
            }
            EhInfoBox {
                id: tipL
                kind: 'warn'
                readonly property var parts: app.ehAddressParts(root.addrOf(root.pasted))
                text: parts.prefix !== ''
                      ? qsTr('Check that after <b>%1</b> there is <b>%2</b> and that it ends with <b>%3</b>, like the one you were given.').arg(parts.prefix).arg(parts.first).arg(parts.last)
                      : qsTr('Check that it starts with <b>%1</b> and ends with <b>%2</b>, like the one you were given.').arg(parts.first).arg(parts.last)
            }
        }

        Item { visible: root.pasted !== ''; Layout.fillHeight: true }

        // T23: the same address as before (still in the clipboard)
        EhInfoBox {
            id: sameL
            visible: root.pasteSame && root.pasted !== ''
            kind: 'warn'
            text: qsTr('<b>It is the same address as before.</b> In the phone memory there is still that one: copy the new address and paste again.')
        }

        Label {
            visible: root.pasteError
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            text: qsTr('This is not a bitcoin address. Copy it again and retry.')
            color: S.red
            font.pixelSize: app.ehFsText
            font.bold: true
        }
        Label {
            visible: root.pasteEmpty
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            text: qsTr('There is nothing to paste: copy the address first.')
            color: S.red
            font.pixelSize: app.ehFsText
            font.bold: true
        }

        EhStitchButton {
            visible: root.pasted !== ''
            kind: 'wine'
            endIcon: 'next'
            text: qsTr('Yes, it is right: next')
            onClicked: root.dispatch(root.pasted)
        }

        // T23: a wrong paste can be thrown away
        EhStitchButton {
            visible: root.pasted !== ''
            kind: 'paper'
            icon: 'eh_cross.svg'
            text: qsTr('Clear this address')
            onClicked: root.clearPasted()
        }

        EhStitchButton {
            id: pasteBtn
            kind: 'paper'
            icon: 'eh_paste.svg'
            text: root.pasted !== '' ? qsTr('Paste another one') : qsTr('Paste a bitcoin address')
            onClicked: {
                var cliptext = AppController.clipboardToText().trim()
                root.pasteEmpty = !cliptext
                if (!cliptext) {
                    root.pasteError = false
                    return
                }
                cam.stop()
                if (bitcoin.isRawTx(cliptext) || Daemon.currentWallet.isValidChannelBackup(cliptext)) {
                    root.dispatch(cliptext)
                    return
                }
                if (!bitcoin.isAddress(root.addrOf(cliptext))) {
                    root.pasted = ''
                    root.pasteError = true
                    root.pasteSame = false
                    return
                }
                root.pasteError = false
                // T23: same address again: say it, so it does not look like nothing happened
                root.pasteSame = root.pasted !== '' && root.addrOf(cliptext) === root.addrOf(root.pasted)
                if (root.pasteSame) AppController.haptic()
                root.pasted = cliptext
            }
        }
    }
    }

    Bitcoin { id: bitcoin }
    Toaster { id: toaster }

    Binding {
        target: AppController
        property: 'secureWindow'
        value: true
        when: root.visible
    }
}
