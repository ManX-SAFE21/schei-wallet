// Easy Heirs (schȅi): "Sei ancora qui?" (inheritance, screen 7). From the day of the
// reminder (phase due) and after the delivery date (phase expired) it opens over the home once
// per opening of the app (main.qml ehHeirDecide); the Status page opens it with "Renew now".
// "Yes, renew" asks the PIN, then bal.renew(); "Later" just closes.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "controls"
import "controls/EhStyle.js" as S

EhBottomSheet {
    id: root
    readonly property var bal: AppController.plugin('bal')
    readonly property var st: app.ehHeirState(bal)   // M1: only the wallet open
    property var kept: null                    // the state when «Yes, renew» started: the dates of the text do not change under «Done!»
    readonly property var told: kept || st
    property string error: ''
    property bool _mine: false                 // the job running is ours (renew)
    property bool sent: false                  // done: the green leaves open, then the sheet goes on
    readonly property bool working: sent || (bal !== null && bal.busy && _mine)

    closable: !(bal && bal.busy && _mine)

    onClosed: destroy()

    Connections {
        target: root.bal
        function onDone(op, result) {
            if (op !== 'renew') return
            root._mine = false
            root.sent = true
        }
        function onFailed(op, code, message) {
            if (op !== 'renew') return
            root._mine = false
            root.kept = null
            cost.release()
            root.error = app.ehHeirErrorText(code, message)
        }
    }

    EhTitle {
        text: qsTr('Are you still here?')
        fontSize: app.ehFsBox
        Layout.bottomMargin: 0
    }
    Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        textFormat: Text.StyledText
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        lineHeight: 1.15
        color: S.ink
        text: qsTr('<b>%1 months</b> to the delivery. If you renew, the inheritance starts again from today for %2: delivery on <b>%3</b>.')
                .arg(root.told.monthsToDelivery || 0)
                .arg(app.ehHeirYears(root.told.months || 0))
                .arg(app.ehHeirDate(root.told.newDelivery))
    }
    EhInfoBox {
        kind: 'warn'
        text: qsTr('The renewal makes a small operation on the bitcoin network, paid like a payment.')
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            lineHeight: 1.15
            color: S.ink
            text: qsTr('When you renew, Schȅi joins all the coins into one.')
        }
    }

    // owner 17/11: the cost of the renewal, chosen like a payment
    EhHeirCostRow { id: cost; heirSt: root.st; visible: coins.length > 0 || frozen }

    // while it works: the wait in the place of the buttons; a failure: the reason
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
        visible: !root.working
        kind: 'olive'
        icon: 'eh_check_white.svg'
        text: qsTr('Yes, renew')
        enabled: !(root.bal && root.bal.busy)
        onClicked: if (cost.ensure()) app.ehAskPin(qsTr('Type the PIN to renew the inheritance'), function() {
            if (!root.bal) return
            root.error = ''
            if (!cost.commit(root.bal)) { root.error = qsTr('First choose the cost of the operation.'); return }
            root._mine = true
            root.kept = root.st
            root.bal.renew()
        })
    }
    EhStitchButton {
        visible: !root.working
        kind: 'paper'
        icon: 'eh_pen_wine.svg'
        text: qsTr('Change heirs or period')
        enabled: !(root.bal && root.bal.busy)
        onClicked: {
            root.close()
            app.stack.push(Qt.resolvedUrl('EhHeirWhoPage.qml'))
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        visible: root.closable && !root.working
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            Label {
                id: later
                anchors.centerIn: parent
                text: qsTr('Later')
                color: S.wine
                font.family: BodyFont ? BodyFont : font.family
                font.pixelSize: app.ehFsText
                font.bold: true
                opacity: laterTap.pressed ? 0.6 : 1
            }
            Rectangle {
                x: later.x
                y: later.y + later.height + 1
                width: later.width
                height: 2
                color: S.wine
                opacity: later.opacity
            }
            TapHandler { id: laterTap; margin: 8; onTapped: root.close() }
        }
        Label {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            color: S.muted
            // owner 27/12: as Àncòra, "Later" changes nothing (not said once the date has passed)
            text: root.st.phase === 'due'
                  ? qsTr('Nothing changes: the inheritance of now stays valid. I ask you again next time you open Schȅi.')
                  : qsTr('I ask you again next time you open Schȅi')
        }
    }
}
