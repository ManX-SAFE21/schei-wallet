// Easy Heirs (schȅi): "update the inheritance" (inheritance, screen 8). Opened over the home
// by main.qml ehHeirDecide when the envelope no longer covers the coins: money received,
// a payment made (owner 9.1), or an inheritance left unfinished. The PIN, then bal.update():
// free, the delivery moves one day earlier (owner 9.2). It closes when the update is done.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "controls"
import "controls/EhStyle.js" as S

EhBottomSheet {
    id: root
    property string reason: 'received'         // received | spent | changed | unfinished | no_heirs
    readonly property var bal: AppController.plugin('bal')
    readonly property var st: app.ehHeirState(bal)   // M1: only the wallet open
    property string error: ''
    property bool _mine: false
    property bool sent: false                  // done: the green leaves open, then the sheet goes on
    readonly property bool working: sent || (bal !== null && bal.busy && _mine)
    // 22/12: every heir removed: nothing to update, the old envelope is cancelled or made again
    readonly property bool noHeirs: reason === 'no_heirs'
    // 22/12: shares not at 100%: the update would fail after the PIN, so say it before
    readonly property int total: st && st.total !== undefined ? st.total : 100
    readonly property bool badTotal: !noHeirs && !!(st && st.heirs && st.heirs.length) && total !== 100

    readonly property bool finishing: reason === 'unfinished'

    // the title of a box, inside it (owner 22/12: one box = one subject, with its title)
    component Head: Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        font.letterSpacing: 0.5
        font.capitalization: Font.AllUppercase
        font.bold: true
        color: S.olive
    }
    component Kv: RowLayout {
        id: kv
        property string key
        property string value
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(36, implicitHeight)
        spacing: 10
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: kv.key
            color: S.ink
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
        }
        Label {
            text: kv.value
            color: S.wineDark
            font.family: SerifFont ? SerifFont : font.family
            font.weight: Font.ExtraBold
            font.pixelSize: app.ehFsStrong * 1.2
        }
    }

    dimOpacity: 0.32
    closable: !(bal && bal.busy && _mine)

    onClosed: destroy()

    Connections {
        target: root.bal
        function onDone(op, result) {
            if (op !== 'update') return
            root._mine = false
            // owner 22/12: say it is done, but only if the envelope really covers everything now
            app.ehHeirUpdatedNext = root.st.phase === 'active' || root.st.phase === 'due'
            if (app.ehHeirUpdatedNext) root.sent = true      // the sheet closes when the leaves are open
            else root.close()
        }
        function onFailed(op, code, message) {
            if (op !== 'update') return
            root._mine = false
            root.error = app.ehHeirErrorText(code, message)
        }
    }

    // owner 22/11: bigger, with a title; after a payment the risk said at once, in red
    EhTitle {
        text: root.noHeirs ? qsTr('You removed all the heirs')
              : root.finishing ? qsTr('Finish the inheritance') : qsTr('Update the inheritance')
        fontSize: app.ehFsTitle
        Layout.bottomMargin: 0
    }
    // owner 22/12: two boxes: above what happened and what one risks, below what to do
    EhSheet {
        visible: !root.noHeirs
        topPadding: 12
        bottomPadding: 12
        spacing: 8
        Head {
            text: root.reason === 'received' ? qsTr('New money')
                  : root.reason === 'unfinished' ? qsTr('The last step is missing')
                  : root.reason === 'changed' ? qsTr('Something has changed')
                  : qsTr('You made a payment')
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            EhIconRing {
                Layout.alignment: Qt.AlignVCenter
                implicitWidth: 50
                color: S.paper
                ringColor: root.reason === 'received' ? S.olive : S.wine
                iconSize: 28
                icon: root.reason === 'received' ? 'eh_rx_olive.svg'
                    : root.reason === 'spent' ? 'eh_tx_wine.svg' : 'eh_will.svg'
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    textFormat: Text.StyledText
                    font.family: BodyFont ? BodyFont : font.family
                    font.pixelSize: app.ehFsStrong
                    lineHeight: 1.15
                    color: S.ink
                    text: root.reason === 'received' ? qsTr('You received')
                          : root.reason === 'unfinished' ? qsTr('The keepers do not have the new envelope yet.')
                          : root.reason === 'changed' ? qsTr('The envelope no longer matches what you chose: heirs, shares or keepers.')
                          : '<b>' + qsTr('The inheritance is no longer valid.') + '</b>'
                }
                Label {
                    visible: root.reason === 'received'
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    font.family: BodyFont ? BodyFont : font.family
                    font.pixelSize: app.ehFsTitle
                    font.bold: true
                    color: S.oliveInk
                    text: app.ehHeirSats(root.st.uncoveredSats || 0)
                }
            }
        }
        EhInfoBox {
            kind: root.reason === 'spent' ? 'danger' : 'warn'
            showIcon: false
            fontSize: app.ehFsStrong
            // true in every case: also when only the shares or a keeper changed, nobody removed
            text: root.reason === 'received' ? qsTr('If you do not update, the heirs receive everything <b>except this money</b>.')
                  : root.reason === 'unfinished' ? qsTr('Until you finish, <b>the inheritance is not safe</b>.')
                  : root.reason === 'changed' ? qsTr('Until you update, <b>the old envelope counts</b>, with the heirs and the shares of before.')
                  : qsTr('If you do not update, the heirs <b>receive nothing</b>.')
        }
    }
    // 22/12: what happens if one does nothing, said at once
    EhInfoBox {
        visible: root.noHeirs
        kind: 'danger'
        showIcon: false
        fontSize: app.ehFsStrong
        text: qsTr('The keepers still have the envelope made before.') + ' '
              + qsTr('<b>If you do nothing, on %1 your money goes to the heirs you removed.</b>')
                .arg(app.ehHeirDate(root.st.delivery || 0))
    }
    // the two ways out when there are no heirs: one box each, what it does said inside (owner 22/12)
    EhSheet {
        visible: root.noHeirs
        topPadding: 12
        bottomPadding: 14
        spacing: 6
        Head { text: qsTr("I don't want the inheritance any more") }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            color: S.muted
            text: qsTr('The old envelope is no longer valid. It costs like a payment.')
        }
        EhStitchButton {
            Layout.topMargin: 4
            kind: 'wine'
            icon: 'eh_undo_white.svg'
            text: qsTr('Cancel the inheritance')
            enabled: !(root.bal && root.bal.busy)
            onClicked: { app.ehHeirCancelNext = true; root.close() }
        }
    }
    EhSheet {
        visible: root.noHeirs
        topPadding: 12
        bottomPadding: 14
        spacing: 6
        Head { text: qsTr("I want other heirs") }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            color: S.muted
            text: qsTr('The new envelope takes the place of the old one. It costs nothing.')
        }
        EhStitchButton {
            Layout.topMargin: 4
            kind: 'paper'
            icon: 'eh_pen_wine.svg'
            text: qsTr('Choose new heirs')
            enabled: !(root.bal && root.bal.busy)
            onClicked: { root.close(); app.stack.push(Qt.resolvedUrl('EhHeirWhoPage.qml')) }
        }
    }

    // second box: what to do, with its cost and its date, or first the shares to put right
    EhSheet {
        visible: !root.noHeirs
        topPadding: 12
        bottomPadding: 14
        spacing: 4
        Head {
            text: root.badTotal ? qsTr('First put the shares right')
                  : root.finishing ? qsTr('Finish now') : qsTr('Update now')
        }
        EhInfoBox {
            visible: root.badTotal
            Layout.topMargin: 4
            kind: 'danger'
            showIcon: false
            fontSize: app.ehFsStrong
            text: root.total < 100
                  ? qsTr('%1 is still to be given to someone.').arg('<b>' + (100 - root.total) + '%</b>')
                  : qsTr('There is %1 too much.').arg('<b>' + (root.total - 100) + '%</b>')
        }
        Kv { visible: !root.badTotal; key: qsTr('Cost'); value: qsTr('nothing') }
        EhDotLine { visible: !root.badTotal }
        Kv {
            visible: !root.badTotal
            key: qsTr('Delivery')
            // each free update dates the envelope one day earlier (an unfinished one keeps its date);
            // owner 18/11: after a payment that spent the envelope's coins the old envelope is already
            // dead: the new one starts again from today, for the whole period (newDelivery)
            value: app.ehHeirDate(root.reason === 'spent'
                                  // Opus review 18/11: a fixed-date will (no period) keeps its date
                                  ? ((root.st.newDelivery || 0) > 0 ? root.st.newDelivery : (root.st.delivery || 0))
                                  : (root.st.delivery || 0) - (root.finishing ? 0 : 86400))
        }
        EhWaitBox {
            visible: root.working
            step: root.bal ? app.ehHeirStepText(root.bal.step) : ''
            done: root.sent
            onFinished: root.close()
        }
        EhInfoBox {
            visible: root.error !== '' && !(root.bal && root.bal.busy)
            kind: 'danger'
            text: root.error
        }
        EhStitchButton {
            visible: !root.badTotal && !root.working
            Layout.topMargin: 4
            kind: 'wine'
            icon: 'eh_lock_white.svg'
            endIcon: 'next'
            text: root.finishing ? qsTr('Finish with the PIN') : qsTr('Update with the PIN')
            enabled: !(root.bal && root.bal.busy) && !root.badTotal
            onClicked: app.ehAskPin(root.finishing ? qsTr('Type the PIN to finish the inheritance')
                                                   : qsTr('Type the PIN to update the inheritance'), function() {
                if (!root.bal) return
                root.error = ''
                root._mine = true
                root.bal.update()
            })
        }
        EhStitchButton {
            visible: root.badTotal
            Layout.topMargin: 4
            kind: 'wine'
            icon: 'eh_pen_ivory.svg'
            endIcon: 'next'
            text: qsTr('Change heirs or period')
            enabled: !(root.bal && root.bal.busy)
            onClicked: { root.close(); app.stack.push(Qt.resolvedUrl('EhHeirWhoPage.qml')) }
        }
    }
    Label {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 2
        text: '<u>' + qsTr('More information') + '</u>'
        textFormat: Text.StyledText
        color: S.wine
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsStrong
        font.bold: true
        TapHandler { onTapped: app.ehShowHeirUpdateInfo() }
    }
}
