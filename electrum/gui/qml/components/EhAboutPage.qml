import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import "controls"
import "controls/EhStyle.js" as S

// Easy Heirs (schȅi): information: logo, version, "few schei" note,
// credit to Electrum (MIT licence, as the licence requires).
// Look: "Bottega", read like a book (owner 17/12): one text on the parchment, gold lines between topics, warn box,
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
        font.pixelSize: app.ehFsStrong
        lineHeight: 1.45
    }

    EhBackBar {
        id: bar
        text: '‹ ' + qsTr('Settings')
        onClicked: app.stack.pop()
    }

    Flickable {
        id: ehScroll
        EhScrollHint { flickable: ehScroll }
        anchors.fill: parent
        contentHeight: col.implicitHeight + 30
        clip: true
        ColumnLayout {
            id: col
            width: parent.width - 32
            x: 16
            spacing: 12
            Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }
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
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Para { text: '<b>' + qsTr('Schȅi is like the wallet in your pocket.') + '</b>'; lineHeight: 1.4 }
                    Para { text: qsTr('Keep only a few schei in it, the ones for spending.'); lineHeight: 1.4 }
                    Para { text: qsTr('It is not a safe. For big savings use a safer system.'); lineHeight: 1.4 }
                }
            }
            // owner 17/12: a reading page is one text, no boxes; topics divided by a gold line
            // (only the warning above and the buttons below stay in their own box).
            // Like a book (testi-leggibili.html): short sentences, roomy lines, lists with a wine dot.
            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                spacing: 14
                Para {
                    text: qsTr('Schȅi is <b>based on Electrum</b>.')
                }
                Para {
                    text: qsTr('Electrum is the open source Bitcoin wallet, created by Thomas Voegtlin and the Electrum developers.')
                }
                Para {
                    text: qsTr('The code of Schȅi is free and public on GitHub.')
                }
                Para {
                    text: qsTr('Nobody can see your words (SEED). Nobody can touch your money. Not even who made the app.')
                }
                Para {
                    color: S.muted
                    font.pixelSize: app.ehFsText
                    lineHeight: 1.4
                    text: qsTr('MIT licence') + '<br>Copyright © 2011-2024 The Electrum developers, Thomas Voegtlin.'
                }

                // what Schȅi changes and what stays Electrum's (owner 2026-11-11)
                EhDiamondRule { Layout.topMargin: 0; Layout.bottomMargin: 0 }
                EhCaption { text: qsTr('WHAT SCHÈI CHANGES'); Layout.topMargin: 6; Layout.bottomMargin: -6 }
                Para {
                    text: qsTr('Schȅi is a <b>new look</b> of the Electrum mobile wallet. It is made simpler for everyone. What changes:')
                }
                EhBullets {
                    Layout.topMargin: -6
                    items: [qsTr('the screens'), qsTr('the words'), qsTr('the buttons, bigger')]
                }
                Para {
                    text: qsTr('All the parts that protect your money are the <b>original ones of Electrum</b>. They are not changed. They are:')
                }
                EhBullets {
                    Layout.topMargin: -6
                    items: [qsTr('the cryptography'), qsTr('the creation of the 12 words (SEED)'), qsTr('the signature of the payments'), qsTr('the keys')]
                }
                Para {
                    color: S.muted
                    text: qsTr('Schȅi only adds the <b>PIN</b>.')
                }
                Para {
                    color: S.muted
                    text: qsTr('It keeps the wallet password in the safe of the phone (Android Keystore). It does the same as Electrum with the fingerprint.')
                }

                // support: e-mail and GitHub
                EhDiamondRule { Layout.topMargin: 0; Layout.bottomMargin: 0 }
                EhCaption { text: qsTr('HELP AND PROBLEMS'); Layout.topMargin: 6; Layout.bottomMargin: -6 }
                Para {
                    text: qsTr('Something does not work, or you have an idea? Write to us.')
                }
                Para {
                    text: qsTr('Do not <b>ever</b> send your words (SEED) or your PIN. Nobody will ever ask for them.')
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

                // owner 19-20/12: the free offer, always here (also after «Do not ask me again»)
                EhDiamondRule { Layout.topMargin: 0; Layout.bottomMargin: 0 }
                EhCaption { text: qsTr('SUPPORT SCHÈI'); Layout.topMargin: 6; Layout.bottomMargin: -6 }
                Para {
                    text: qsTr('Schȅi is free. If it is useful to you, you can make a free offer whenever you want: it goes to SAFE21, which keeps it and makes it better.')
                }
                EhStitchButton {
                    visible: EhDonate.available
                    Layout.fillWidth: true
                    kind: 'paper'
                    text: qsTr('Make an offer')
                    Label { anchors.centerIn: parent; text: '♥'; color: S.wine; font.pixelSize: app.ehFsBox; font.bold: true }
                    onClicked: app.ehDonateOpen()
                }
                Para {
                    visible: !EhDonate.available
                    color: S.muted
                    text: qsTr('This version no longer shows the offer button. Look at safe21.io/schei.')
                }
                EhSheet {
                    visible: EhDonate.available
                    EhRow {
                        text: qsTr('Remind me every 3 months')
                        showSwitch: true
                        last: true
                        checked: !app.ehOption('don_never')
                        onToggled: (on) => { app.ehSetOption('don_never', !on); EhDonate.refresh() }
                    }
                }            }
        }
    }
}
