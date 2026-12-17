import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import "controls"
import "controls/EhStyle.js" as S

// Easy Heirs (schȅi): information: logo, version, "few schei" note,
// credit to Electrum (MIT licence, as the licence requires).
// Look: "Bottega": one text on the parchment, gold lines between topics, warn box,
// stitched paper buttons for the links.
Item {
    id: page
    property bool ehHideHeader: true
    Material.theme: Material.Light
    Material.foreground: S.ink
    Rectangle { anchors.fill: parent; color: S.parch }

    // a paragraph of a sheet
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
        clip: true
        ColumnLayout {
            id: col
            width: parent.width - 32
            x: 16
            spacing: 12
            EhPageTop { title: ''; Layout.leftMargin: 6; Layout.rightMargin: 6 }
            EhBackLink { text: '‹ ' + qsTr('Settings'); Layout.topMargin: -18; onClicked: app.stack.pop() }
            Image {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 170
                Layout.preferredHeight: 170 * 345 / 756
                source: Qt.resolvedUrl('../../icons/eh_logo_wine.png')
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                textFormat: Text.StyledText
                text: 'Bitcoin Wallet · <b>' + qsTr('version %1').arg(BUILD.schei_version) + '</b> (Electrum ' + BUILD.electrum_version + ')'
                color: S.muted
                font.family: BodyFont ? BodyFont : font.family
                font.pixelSize: app.ehFsText
            }
            // owner 17/12: is it the latest version? (only after an answer from GitHub)
            RowLayout {
                visible: EhUpdate.upToDate
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: -6
                spacing: 8
                Rectangle { implicitWidth: 12; implicitHeight: 12; radius: 6; color: '#8fbf3a' }
                Label {
                    text: qsTr('It is the latest version')
                    color: S.oliveInk
                    font.family: BodyFont ? BodyFont : font.family
                    font.pixelSize: app.ehFsText
                }
            }
            EhStitchButton {
                visible: EhUpdate.newer
                Layout.fillWidth: true
                Layout.topMargin: -4
                kind: 'wine'
                text: qsTr('Schȅi %1 is out').arg(EhUpdate.latest)
                sub: qsTr('How to update')
                endIcon: 'next'
                onClicked: app.stack.push(Qt.resolvedUrl('EhUpdatePage.qml'))
            }
            EhInfoBox {
                kind: 'warn'
                icon: 'eh_wallet.svg'
                text: '<b>' + qsTr('Schȅi is like the wallet in your pocket:') + '</b> ' + qsTr('keep only a few schei in it, the ones for spending. It is not a safe: for big savings use a safer system.')
            }
            // owner 17/12: a reading page is one text, no boxes; topics divided by a gold line
            // (only the warning above and the buttons below stay in their own box)
            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.leftMargin: 2
                Layout.rightMargin: 2
                spacing: 10
                Para {
                    text: '<b>' + qsTr('Based on Electrum') + '</b>, ' + qsTr('the open source Bitcoin wallet created by Thomas Voegtlin and the Electrum developers.')
                }
                Para {
                    text: qsTr('The code of Schȅi is free and public on GitHub. Nobody, not even who made the app, can see your words (SEED) or touch your money.')
                }
                Para {
                    color: S.muted
                    text: qsTr('MIT licence') + ' · Copyright © 2011-2024 The Electrum developers, Thomas Voegtlin.'
                }

                // what Schȅi changes and what stays Electrum's (owner 2026-11-11)
                EhDiamondRule {}
                EhCaption { text: qsTr('WHAT SCHÈI CHANGES'); Layout.topMargin: 0; Layout.bottomMargin: -2 }
                Para {
                    text: qsTr('Schȅi is a <b>new look</b> of the Electrum mobile wallet, made simpler for everyone: screens, words, big buttons.')
                }
                Para {
                    text: qsTr('All the parts that protect your money are the <b>original ones of Electrum</b>, not changed: the cryptography, the creation of the 12 words (SEED), the signature of the payments, the keys.')
                }
                Para {
                    color: S.muted
                    text: qsTr('Schȅi only adds the PIN and keeps the wallet password in the safe of the phone (Android Keystore), the same way Electrum does with the fingerprint.')
                }

                // support: e-mail and GitHub
                EhDiamondRule {}
                EhCaption { text: qsTr('HELP AND PROBLEMS'); Layout.topMargin: 0; Layout.bottomMargin: -2 }
                Para {
                    text: qsTr('Something does not work, or you have an idea? Write to us. Never send your words (SEED) or your PIN: nobody will ever ask for them.')
                }
                Repeater {
                    model: [
                        { 'icon': 'eh_mail_wine.svg', 'title': qsTr('Write an e-mail'), 'sub': 'schei@safe21.io',
                          'url': 'mailto:schei@safe21.io?subject=' + encodeURIComponent('Schȅi Wallet ' + BUILD.schei_version) },
                        { 'icon': 'eh_github_wine.svg', 'title': qsTr('Report a problem on GitHub'), 'sub': 'github.com/ManX-SAFE21/schei-wallet',
                          'url': 'https://github.com/ManX-SAFE21/schei-wallet/issues' }
                    ]
                    EhStitchButton {
                        id: sp
                        required property var modelData
                        Layout.fillWidth: true
                        kind: 'paper'
                        icon: sp.modelData.icon
                        text: sp.modelData.title
                        // the button has one line of title when it has a sub-line: the long GitHub
                        // title needs its two lines, so only the e-mail shows its address under it
                        sub: sp.modelData.sub
                        endIcon: 'open'
                        onClicked: Qt.openUrlExternally(sp.modelData.url)
                    }
                }
            }
        }
    }
}
