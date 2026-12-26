import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import "controls"
import "controls/EhStyle.js" as S

// Easy Heirs (schȅi): change the 4-digit PIN: old PIN, new PIN, repeat.
ElDialog {
    id: root
    Material.theme: Material.Light
    Material.foreground: '#2a2220'
    property string phase: 'old'
    property string first: ''
    width: parent.width
    height: parent.height
    padding: 0
    topPadding: 0
    header: null
    needsSystemBarPadding: false
    background: Rectangle { color: S.parch }
    // owner 16/11 + controllo-mainnet: the PIN / the payment are important data: black on mainnet
    Binding { target: AppController; property: 'secureWindow'; value: true; when: root.visible }

    function bad(msg) { pad.clear(); pad.message = msg; pad.messageBad = true; AppController.haptic() }
    function onPin(p) {
        if (phase === 'old') {
            if (app.ehCheckPin(p)) { pad.clear(); pad.message = ''; phase = 'new' }
            else bad(app.ehPinLockMessage() || qsTr('Wrong PIN, try again.'))
        } else if (phase === 'new') {
            first = p; pad.clear(); pad.message = ''; phase = 'repeat'
        } else {
            if (p !== first) { first = ''; phase = 'new'; bad(qsTr('The two PINs are different. Try again.')); return }
            // with the phone's safe the wallet password does not change: only the PIN
            var ok = true
            if (Daemon.ehVaultReady()) Daemon.ehPinSet(p)
            else ok = Daemon.singlePasswordEnabled ? Daemon.setPassword(p + '00') : Daemon.currentWallet.setPassword(p + '00')
            if (ok) {
                var d = app.messageDialog.createObject(app, { title: qsTr('PIN changed'), text: qsTr('From now on use the new PIN.') })
                d.open()
                root.doAccept()
            } else {
                bad(qsTr('The PIN could not be changed.'))
            }
        }
    }

    // "Bottega" (WP6): the page scrolls when the phone is short (nothing under the Android keys)
    EhBackBar {
        id: bar
        title: root.phase === 'old' ? qsTr('Your current PIN') : (root.phase === 'new' ? qsTr('Choose the new PIN') : qsTr('Repeat the PIN'))
        text: '‹ ' + qsTr('Cancel')
        onClicked: root.doReject()
    }

    Flickable {
        id: ehFlick
        anchors.fill: parent
        anchors.bottomMargin: app.navigationBarHeight
        contentHeight: ehCol.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
    ColumnLayout {
        id: ehCol
        x: 22
        width: ehFlick.width - 44
        height: Math.max(implicitHeight, ehFlick.height)
        spacing: 8
        Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }
        EhTitle { visible: !bar.titleInRow; text: bar.title }
        EhPinPad {
            id: pad
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.bottomMargin: 22
            onCompleted: (p) => root.onPin(p)
            onPinChanged: if (pin.length > 0 && messageBad) { message = ''; messageBad = false }
        }
    }
    }
}
