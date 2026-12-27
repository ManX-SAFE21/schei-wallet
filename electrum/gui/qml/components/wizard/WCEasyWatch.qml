// Schȅi, owner 27/12: «Solo da guardare». Replaces Electrum's dark page (WCHaveMasterKey) for a standard
// wallet: only a PUBLIC master key (zpub / ypub / xpub) is accepted. A private one (zprv...) could spend:
// it is refused, with the reason, and never kept.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import org.electrum 1.0

import "../controls"
import "../controls/EhStyle.js" as S

WizardComponent {
    id: root
    Material.theme: Material.Light
    Material.foreground: '#2a2220'
    Material.accent: '#5e1a33'
    securePage: true
    valid: key !== ''
    property bool hideWizardButtons: true

    property string key: ''          // the public key, only when it is right
    property string error: ''
    // the first letter says which addresses the wallet has
    readonly property string kind: key === '' ? '' : 'zv'.indexOf(key[0]) >= 0 ? 'modern' : 'yu'.indexOf(key[0]) >= 0 ? 'compat' : 'old'
    readonly property string starts: kind === 'modern' ? (Network.isTestNet ? 'tb1q' : 'bc1q')
                                   : kind === 'compat' ? (Network.isTestNet ? '2' : '3') : (Network.isTestNet ? 'm / n' : '1')

    background: Rectangle { color: S.parch }
    topPadding: 0
    leftPadding: 16
    rightPadding: 16
    bottomPadding: 14   // the wizard (ElDialog) already leaves room for the Android keys

    function apply() { wizard_data['master_key'] = key }

    function useKey(text) {
        var t = (text || '').trim()
        key = ''
        error = ''
        if (t === '')
            error = qsTr('There is nothing to paste. Copy the public key in the other wallet first.')
        else if (/^[a-zA-Z]prv/.test(t))
            error = qsTr('<b>What you entered is the private key:</b> whoever has it can take the bitcoin. It is not needed here and Schȅi has not kept it. Use the public key.')
        else if (/^[xyztuv]pub[A-Za-z0-9]+$/.test(t) && bitcoin.verifyMasterKey(t, 'standard'))
            key = t
        else
            error = qsTr('What you entered is not a public key. It is long and starts with <b>zpub</b>, <b>ypub</b> or <b>xpub</b>.')
    }
    function goOn() {
        if (!valid)
            return
        checkIsLast()
        if (root.last) wizard.pages.finish()
        else wizard.pages.next()
    }
    Bitcoin { id: bitcoin }

    Flickable {
        id: ehFlick
        EhScrollHint { flickable: ehFlick }
        anchors.fill: parent
        anchors.leftMargin: -16
        anchors.rightMargin: -16
        contentHeight: ehCol.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
    ColumnLayout {
        id: ehCol
        x: 16
        width: ehFlick.width - 32
        height: Math.max(implicitHeight, ehFlick.height)
        spacing: 10

        EhPageTop {
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            title: qsTr('Watch only')
        }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: qsTr('You see the balance of another wallet and receive bitcoin in it. From here you cannot spend.')
            color: S.ink
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            lineHeight: 1.1
        }

        EhCaption { text: qsTr('PUBLIC KEY OF THE OTHER WALLET'); Layout.topMargin: 4; Layout.bottomMargin: -4 }
        EhSheet {
            topPadding: 14; bottomPadding: 14; spacing: 12
            Label {
                Layout.fillWidth: true
                Layout.minimumHeight: 44
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
                text: root.key === '' ? qsTr('Paste it or read its QR code')
                      : '<b>' + root.key.substring(0, 4) + '</b> ' + root.key.substring(4, 12) + ' … ' + root.key.slice(-8)
                color: root.key === '' ? S.muted : S.wineDark
                font.family: root.key === '' ? (BodyFont ? BodyFont : font.family) : FixedFont
                font.pixelSize: app.ehFsText
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                EhStitchButton {
                    Layout.preferredWidth: 1
                    kind: 'paper'; compact: true
                    icon: 'data:image/svg+xml;base64,' + Qt.btoa('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g fill="none" stroke="#5e1a33" stroke-width="2" stroke-linejoin="round"><rect x="3.5" y="3.5" width="7" height="7" rx="1.5"/><rect x="13.5" y="3.5" width="7" height="7" rx="1.5"/><rect x="3.5" y="13.5" width="7" height="7" rx="1.5"/></g><g fill="#5e1a33"><rect x="13.5" y="13.5" width="3" height="3" rx=".6"/><rect x="18" y="13.5" width="2.5" height="2.5" rx=".6"/><rect x="13.5" y="18" width="2.5" height="2.5" rx=".6"/><rect x="17.5" y="17.5" width="3" height="3" rx=".6"/></g></svg>')
                    text: qsTr('Read QR')
                    onClicked: {
                        var d = app.ehScanDialog.createObject(app, { pageTitle: qsTr('Read the public key'),
                                                                     hint: qsTr('Point the camera at the QR code of the public key.') })
                        d.onFoundText.connect(function(data) { root.useKey(data); d.close() })
                        d.open()
                    }
                }
                EhStitchButton {
                    Layout.preferredWidth: 1
                    kind: 'paper'; compact: true
                    icon: 'eh_paste.svg'
                    text: qsTr('Paste')
                    onClicked: root.useKey(AppController.clipboardToText())
                }
            }
        }

        EhInfoBox { visible: root.error !== ''; kind: 'danger'; text: root.error }
        EhInfoBox {
            visible: root.key !== ''
            kind: root.kind === 'old' ? 'warn' : 'tip'
            text: qsTr('The key is right. The addresses start with <b>%1</b>: check that it is so in the other wallet too.').arg(root.starts)
        }
        EhInfoBox {
            visible: root.key === '' && root.error === ''
            kind: 'warn'
            title: qsTr('Where do I find it?')
            text: qsTr('In the other wallet, look for «public key». It starts with <b>zpub</b>, <b>ypub</b> or <b>xpub</b>.<br>In Electrum: Wallet, then Information.')
        }

        Item { Layout.fillHeight: true; Layout.minimumHeight: 4 }
        EhStitchButton {
            enabled: root.valid
            kind: 'wine'
            text: qsTr('Next')
            endIcon: 'next'
            onClicked: root.goOn()
        }
    }
    }
}
