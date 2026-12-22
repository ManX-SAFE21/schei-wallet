// Easy Heirs (schȅi): "Eredità attiva" (inheritance, screen 6). The countdown to "Sei ancora
// qui?", the heirs with their share, the keepers (Will Executor) holding the envelope; "Renew
// now" opens the same question as the home (EhHeirAskSheet), "Change heirs or period" the
// wizard (WP-B). An inheritance made with Àncòra on the computer (phase foreign): read only.
// Owner 15/11 (points 4, 4d, 7, 8): the keepers' row and its warning follow custodians.status
// (ok / some / low / none / invalid, preview anteprima/custode-spento/proposta.html cases A-D;
// P6: 'some' = at least the chosen minus 1 answer, quiet), with "Replace the ones that do not
// answer" (EhHeirReplaceSheet) for 'low'; at the bottom "How it works" and
// "Cancel the inheritance" (EhHeirCancelSheet).
// Owner 15/11 (P1): a tap on the "Keepers" row opens the list of the keepers
// (EhHeirKeeperListSheet). P4: "Renew now" only from the day of the reminder (phase due /
// expired): before it, renewing would not move the delivery and would cost a fee.
// Owner 16/11 (Q1): the box of the dates shows the delivery big ("Inheritance delivery")
// and "Are you still here?" small above it, in every phase with a will (also "to renew").
// Owner 22/12 (preview anteprima/eredita-pagina.html): the badge says the truth, and what there is to
// do is the FIRST box, with its button; then "When it reaches the heirs", "Who receives", "Who keeps
// the envelope", each with its title inside.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import "controls"
import "controls/EhStyle.js" as S

Item {
    id: page
    property bool ehHideHeader: true
    property bool ehHeirPage: true
    Material.theme: Material.Light
    Material.foreground: S.ink

    readonly property var bal: AppController.plugin('bal')
    readonly property var st: app.ehHeirState(bal)   // M1: only the wallet open
    readonly property string phase: st.phase || 'none'
    readonly property bool foreign: phase === 'foreign'
    readonly property bool toRenew: phase === 'due' || phase === 'expired'
    readonly property bool noHeirs: phase === 'needs_update' && st.updateReason === 'no_heirs'
    // 22/12: shares not at 100%: the update would fail after the PIN, so say it before
    readonly property int total: st.total !== undefined ? st.total : 100
    readonly property bool badTotal: !noHeirs && !!(st.heirs && st.heirs.length) && total !== 100
    readonly property string reason: phase === 'unfinished' ? 'unfinished'
                                    : (phase === 'needs_update' ? (st.updateReason || 'received') : '')
    readonly property bool spent: reason === 'spent'      // the envelope of the keepers is worth nothing
    // what there is to do, one thing at a time, the first box: no_heirs | percent | spent | unfinished |
    // received | changed | renew | '' (all fine)
    readonly property string todo: foreign ? '' : noHeirs ? 'no_heirs' : badTotal ? 'percent'
                                   : reason !== '' ? reason : toRenew ? 'renew' : ''
    readonly property var cust: st.custodians || ({ ok: 0, total: 0 })
    readonly property bool ehHeirStatus: true       // EhHeirCancelSheet pops this page when done
    // the keepers (owner P6, W = keepers chosen): ok (all answer) | some (W-1 or more answer:
    // quiet, nothing to do) | low (1 to W-2 answer: replace them) | none | invalid (none for days)
    // unfinished: nothing was sent to them yet, so nobody can fail to answer
    readonly property string kst: foreign || phase === 'unfinished' ? '' : (cust.status || '')
    readonly property int lost: Math.max(0, (cust.total || 0) - (cust.ok || 0))
    readonly property bool keepersBad: kst === 'none' || kst === 'invalid'
    readonly property bool keepersAlarm: kst === 'low' || keepersBad
    // the badge: red = the heirs would receive nothing (or the wrong people would), yellow = something
    // to do, green = all fine
    readonly property string badgeKind: spent || noHeirs || keepersBad ? 'red'
                                        : (todo !== '' || kst === 'low' ? 'yellow' : 'green')
    readonly property string badgeText: spent ? qsTr('No longer valid') : noHeirs ? qsTr('Without heirs')
        : kst === 'invalid' ? qsTr('Not valid') : kst === 'none' ? qsTr('At risk')
        : badTotal ? qsTr('To put right') : todo === 'unfinished' ? qsTr('To finish')
        : todo === 'renew' ? qsTr('To renew') : todo !== '' ? qsTr('To update') : qsTr('Active')
    readonly property bool canCancel: !foreign && ['active', 'due', 'needs_update', 'expired'].indexOf(phase) >= 0

    // P1: the keepers' list (not through app._ehHeirOpenSheet: its "Replace the ones that do not answer" opens
    // EhHeirReplaceSheet that way, while this one closes)
    property var keeperList: null
    function openKeepers() {
        if (keeperList) return
        var comp = Qt.createComponent(Qt.resolvedUrl('EhHeirKeeperListSheet.qml'))
        if (comp.status !== Component.Ready) { console.log('keepers sheet: ' + comp.errorString()); return }
        keeperList = comp.createObject(app)
        keeperList.closed.connect(function() { page.keeperList = null })
        keeperList.open()
    }

    // the keepers have no envelope that counts yet (after a payment, or an inheritance never finished)
    readonly property bool keepersWait: spent || kst === ''
    // they have one, but the heirs or the shares are not the ones chosen now
    readonly property bool keepersOld: !keepersWait && (noHeirs || badTotal || reason === 'changed')
    function keeperText() {
        return keepersWait ? qsTr('They wait for the new envelope')
             : keepersOld ? qsTr('They have the old envelope') : qsTr('They have the envelope')
    }
    function keeperHint() {
        // owner 18/11: a payment spent the envelope's coins: it is not "safe", so nothing is said of it
        if (keepersWait) return ''
        if (kst === 'some' || kst === 'low')
            return lost === 1 ? qsTr('one does not answer') : qsTr('%1 do not answer').arg(lost)
        if (kst === 'none') return qsTr('nobody answers')
        if (kst === 'invalid') return qsTr('nobody answers for days')
        return ''
    }
    function todoTitle() {
        switch (todo) {
        case 'no_heirs': return qsTr('You removed all the heirs')
        case 'percent': return qsTr('First put the shares right')
        case 'spent': return qsTr('You made a payment')
        case 'unfinished': return qsTr('The last step is missing')
        case 'received': return qsTr('New money')
        case 'changed': return qsTr('Something has changed')
        case 'renew': return qsTr('Are you still here?')
        }
        return ''
    }
    function todoText() {
        switch (todo) {
        case 'no_heirs':
            return qsTr('The keepers still have the envelope made before.') + ' '
                 + qsTr('<b>If you do nothing, on %1 your money goes to the heirs you removed.</b>').arg(app.ehHeirDate(st.delivery || 0))
        case 'percent':
            return (total < 100 ? qsTr('%1 is still to be given to someone.').arg('<b>' + (100 - total) + '%</b>')
                                : qsTr('There is %1 too much.').arg('<b>' + (total - 100) + '%</b>')) + ' '
                 // after a payment, or with the last step missing, no old envelope is there to count
                 + (spent ? qsTr('Meanwhile <b>the inheritance is not valid</b>: the heirs receive nothing.')
                    : reason === 'unfinished' ? qsTr('Until you finish, <b>the inheritance is not safe</b>.')
                    : qsTr('Meanwhile <b>the old envelope counts</b>, with the shares of before.'))
        case 'spent': return '<b>' + qsTr('The inheritance is no longer valid.') + '</b> ' + qsTr('If you do not update, the heirs <b>receive nothing</b>.')
        case 'unfinished': return qsTr('Until you finish, <b>the inheritance is not safe</b>.')
        case 'received': return qsTr('If you do not update, the heirs receive everything <b>except %1</b>.').arg(app.ehHeirSats(st.uncoveredSats || 0).replace(/ /g, '&nbsp;'))
        case 'changed': return qsTr('Until you update, <b>the old envelope counts</b>, with the heirs and the shares of before.')
        case 'renew':
            return phase === 'expired' ? qsTr('The delivery date has passed: <b>the inheritance can leave at any moment</b>.')
                                       : qsTr('If you do not renew, on <b>%1</b> the inheritance leaves by itself.').arg(app.ehHeirDate(st.delivery || 0))
        }
        return ''
    }
    function todoButton() {
        switch (todo) {
        case 'no_heirs': return qsTr('See what to do')
        case 'percent': return qsTr('Change heirs or period')
        case 'unfinished': return qsTr('Finish the inheritance')
        case 'renew': return qsTr('Renew now')
        }
        return qsTr('Update the inheritance')
    }
    function todoGo() {
        if (todo === 'percent') app.stack.push(Qt.resolvedUrl('EhHeirWhoPage.qml'))
        else if (todo === 'renew') app.ehHeirAsk()
        else app.ehHeirUpdate(todo)
    }
    function keeperWarn() {
        var other = cust.ok || 0
        // P6: too few keepers answer (below the chosen ones minus 1)
        if (kst === 'low')
            return (lost === 1 ? qsTr('<b>1 keeper does not answer.</b>') : qsTr('<b>%1 keepers do not answer.</b>').arg(lost)) + ' '
                 + (other === 1 ? qsTr('The envelope is still safe with 1 keeper.') : qsTr('The envelope is still safe with %1 keepers.').arg(other))
        if (kst === 'none') return qsTr('<b>Today no keeper answers.</b> If they do not come back, the envelope will not reach the heirs. Your money is safe: send it to other keepers.')
        if (kst === 'invalid') return qsTr('<b>For days no keeper has answered.</b> So the envelope will not reach the heirs: the inheritance is not valid. Your money is safe: send it to other keepers.')
        return ''
    }

    // the title of a box, inside it (owner 22/12: one box = one subject)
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
    // a link in wine, underlined (as "Later" of EhHeirAskSheet)
    component LinkLine: Item {
        id: lk
        property string text
        property color color: S.wine
        signal clicked
        Layout.fillWidth: true
        Layout.preferredHeight: 36
        Label {
            id: lkText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, lk.width)
            horizontalAlignment: Text.AlignHCenter
            text: lk.text
            color: lk.color
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            font.bold: true
            elide: Text.ElideRight
            opacity: !lk.enabled ? 0.35 : (lkTap.pressed ? 0.6 : 1)
        }
        Rectangle {
            x: lkText.x
            y: lkText.y + lkText.height + 1
            width: lkText.width
            height: 2
            color: lk.color
            opacity: lkText.opacity
        }
        TapHandler { id: lkTap; margin: 8; onTapped: lk.clicked() }
    }

    Component.onCompleted: if (bal && !bal.busy && !foreign) bal.checkCustodians()

    Rectangle { anchors.fill: parent; color: S.parch }

    EhBackBar {
        id: bar
        onClicked: app.stack.pop()
    }

    Flickable {
        id: flick
        EhScrollHint { flickable: flick }
        anchors.fill: parent
        contentHeight: col.height + 12
        clip: true
        ColumnLayout {
            id: col
            width: parent.width - 2 * S.margin
            x: S.margin
            height: Math.max(implicitHeight, flick.height - 12)
            spacing: S.gap

            Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }

            // title with the badge on the right ("✓ Active" / "to renew")
            ColumnLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Image {
                        Layout.alignment: Qt.AlignVCenter
                        source: Qt.resolvedUrl('../../icons/eh_will.svg')
                        sourceSize.width: 32
                        sourceSize.height: 32
                    }
                    Label {
                        Layout.fillWidth: true
                        text: qsTr('Inheritance')
                        color: S.wine
                        font.family: SerifFont ? SerifFont : font.family
                        font.weight: Font.ExtraBold
                        font.pixelSize: app.ehFsBox
                        fontSizeMode: Text.HorizontalFit     // a long badge ("✕ Not valid") at 360 px
                        minimumPixelSize: 22
                        elide: Text.ElideRight
                    }
                    Rectangle {
                        visible: !page.foreign
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: badgeRow.implicitWidth + 20
                        implicitHeight: 30
                        radius: 12
                        color: page.badgeKind === 'red' ? S.dangerBg : (page.badgeKind === 'yellow' ? '#fbefc4' : S.tipBg)
                        border.width: 1.5
                        border.color: page.badgeKind === 'red' ? '#d99aa8' : (page.badgeKind === 'yellow' ? '#e2c46a' : S.tipEdge)
                        Row {
                            id: badgeRow
                            anchors.centerIn: parent
                            spacing: 6
                            Label {
                                visible: page.keepersAlarm || (page.todo !== 'renew' && page.todo !== 'unfinished')
                                text: page.noHeirs ? '⚠' : page.badgeKind === 'red' ? '✕' : (page.badgeKind === 'yellow' ? '⚠' : '✓')
                                color: badgeText.color
                                font.pixelSize: app.ehFsText
                                font.bold: true
                            }
                            Label {
                                id: badgeText
                                text: page.badgeText
                                color: page.badgeKind === 'red' ? S.wine : (page.badgeKind === 'yellow' ? '#7a5a00' : S.oliveInk)
                                font.family: BodyFont ? BodyFont : font.family
                                font.pixelSize: app.ehFsText
                                font.bold: true
                            }
                        }
                    }
                }
                EhRule {}
            }

            EhInfoBox {
                visible: page.foreign
                kind: 'warn'
                text: qsTr('This inheritance was made with Àncòra on the computer: change it there.')
            }

            // what there is to do, with its button, before everything else (owner 22/12)
            EhSheet {
                visible: page.todo !== ''
                topPadding: 12
                bottomPadding: 14
                spacing: 8
                Head { text: page.todoTitle() }
                EhInfoBox {
                    kind: page.todo === 'spent' || page.todo === 'percent' || page.todo === 'no_heirs' ? 'danger' : 'warn'
                    showIcon: false
                    text: page.todoText()
                }
                EhStitchButton {
                    Layout.topMargin: 2
                    kind: page.todo === 'renew' ? 'olive' : 'wine'
                    icon: page.todo === 'renew' ? 'eh_refresh_white.svg' : page.todo === 'percent' ? 'eh_pen_ivory.svg'
                        : page.todo === 'no_heirs' ? 'eh_will_white.svg' : 'eh_lock_white.svg'
                    endIcon: 'next'
                    text: page.todoButton()
                    enabled: !(page.bal && page.bal.busy)
                    onClicked: page.todoGo()
                }
            }

            // the DELIVERY, big, and when "Are you still here?" comes. Hidden when it would not be true:
            // after a payment (the new date comes with the update) and without heirs (said above)
            EhSheet {
                visible: !page.foreign && !page.spent && !page.noHeirs && (page.st.months || 0) > 0 && (page.st.delivery || 0) > 0
                topPadding: 12
                bottomPadding: 12
                spacing: 2
                Head { text: qsTr('When it reaches the heirs') }
                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    horizontalAlignment: Text.AlignHCenter
                    text: app.ehHeirDate(page.st.delivery)
                    color: S.wineDark
                    font.family: SerifFont ? SerifFont : font.family
                    font.weight: Font.ExtraBold
                    font.pixelSize: app.ehFsFigure
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 30
                }
                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    readonly property int days: page.st.daysToWarn || 0
                    textFormat: Text.StyledText
                    text: page.phase === 'expired' ? qsTr('the date has passed')
                        : page.toRenew || days <= 0 ? app.ehHeirIn(page.st.delivery, page.st.now)
                        : qsTr('I will ask you "Are you still here?"<br>on %1, %2.').arg(app.ehHeirDate(page.st.warnAt))
                              .arg(days === 1 ? qsTr('in 1 day') : qsTr('in %1 days').arg(days))
                    color: page.phase === 'expired' ? S.wine : S.muted
                    font.family: BodyFont ? BodyFont : font.family
                    font.pixelSize: app.ehFsText
                    font.bold: page.phase === 'expired'
                    wrapMode: Text.WordWrap
                }
            }

            EhSheet {
                visible: !page.noHeirs
                topPadding: 12
                bottomPadding: page.foreign || page.badTotal ? 4 : 14
                Head { text: page.badTotal ? qsTr('Who receives · not in the envelope yet') : qsTr('Who receives') }
                Repeater {
                    id: heirRows
                    model: page.st.heirs || []
                    delegate: EhRow {
                        required property var modelData
                        required property int index
                        minHeight: 52
                        icon: 'eh_person.svg'
                        text: modelData.name
                        chevron: false
                        last: index === heirRows.count - 1
                        Label {
                            text: modelData.percent + '%'
                            color: S.oliveInk
                            font.family: SerifFont ? SerifFont : font.family
                            font.weight: Font.ExtraBold
                            font.pixelSize: app.ehFsStrong
                        }
                    }
                }
                // with the shares to put right the same button is already in the first box
                EhStitchButton {
                    visible: !page.foreign && !page.badTotal
                    Layout.topMargin: 6
                    kind: 'paper'
                    icon: 'eh_pen_wine.svg'
                    text: qsTr('Change heirs or period')
                    enabled: !(page.bal && page.bal.busy)
                    onClicked: app.stack.push(Qt.resolvedUrl('EhHeirWhoPage.qml'))
                }
            }

            EhSheet {
                visible: !page.foreign
                topPadding: 12
                bottomPadding: 4
                Head { text: qsTr('Who keeps the envelope') }
                EhRow {
                    minHeight: 52
                    icon: page.keepersBad ? 'eh_shield.svg' : 'eh_shield_olive.svg'
                    iconColor: page.keepersBad ? S.wine : S.olive
                    text: page.keeperText()
                    hint: page.keeperHint()
                    chevron: (page.cust.total || 0) > 0
                    last: true
                    onClicked: if ((page.cust.total || 0) > 0) page.openKeepers()
                    Label {
                        readonly property string count: qsTr('%1 out of %2').arg(page.cust.ok || 0).arg(page.cust.total || 0)
                        text: page.keepersBad || page.keepersWait || page.keepersOld ? count
                            : (page.kst === 'ok' ? '✓ ' : '') + qsTr('%1 of %2 ok').arg(page.cust.ok || 0).arg(page.cust.total || 0)
                        color: page.keepersBad || (page.cust.ok || 0) <= 0 ? S.wine
                             : (page.kst === 'low' || page.keepersOld ? '#7a5a00' : S.oliveInk)
                        font.family: BodyFont ? BodyFont : font.family
                        font.pixelSize: app.ehFsText
                        font.bold: true
                    }
                }
            }

            // too few keepers answer (P6 'low') or none: what it means, and the button to send the
            // envelope to new keepers ('some' is quiet: only the hint of the row)
            EhInfoBox {
                visible: page.keepersAlarm
                Layout.topMargin: 2
                kind: page.keepersBad ? 'danger' : 'warn'
                icon: 'eh_warn.svg'
                text: page.keeperWarn()
            }
            EhStitchButton {
                visible: page.keepersAlarm
                kind: 'wine'
                icon: 'eh_lock_white.svg'
                text: page.kst === 'low' ? qsTr('Replace the ones that do not answer') : qsTr('Send the envelope to other keepers')
                enabled: !(page.bal && page.bal.busy)
                onClicked: app._ehHeirOpenSheet('EhHeirReplaceSheet.qml')
            }
            Label {
                visible: page.keepersAlarm
                Layout.fillWidth: true
                Layout.topMargin: -6
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.family: BodyFont ? BodyFont : font.family
                font.pixelSize: app.ehFsSmall
                color: S.muted
                text: page.keepersBad ? qsTr('Free · the PIN is enough. If it finds none, try again later.') : qsTr('Free · the PIN is enough')
            }

            // while a job runs (e.g. the keepers' check): one line with the step
            Label {
                visible: page.bal !== null && page.bal.busy
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.family: BodyFont ? BodyFont : font.family
                font.pixelSize: app.ehFsText
                color: S.muted
                text: page.bal ? app.ehHeirStepText(page.bal.step) : ''
            }

            // owner 22/12 (his audio notes): the cancel was a grey link nobody saw, and people think that
            // removing the heirs is enough. A pale button: it is not the thing to do, only easy to find
            EhSheet {
                visible: page.canCancel && !page.noHeirs
                topPadding: 12
                bottomPadding: 14
                spacing: 6
                Head { text: qsTr("Don't want the inheritance any more?") }
                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    font.family: BodyFont ? BodyFont : font.family
                    font.pixelSize: app.ehFsText
                    lineHeight: 1.15
                    color: S.muted
                    // after a payment the envelope is worth nothing any more: do not say the keepers have it
                    text: page.spent ? qsTr('Cancel it from here: you see the cost before you confirm.')
                        : qsTr('Removing the heirs is not enough: the keepers still have the envelope. Cancel it from here. It costs like a payment.')
                }
                EhStitchButton {
                    Layout.topMargin: 4
                    kind: 'paper'
                    icon: 'eh_undo.svg'
                    endIcon: 'next'
                    text: qsTr('Cancel the inheritance')
                    enabled: !(page.bal && page.bal.busy)
                    onClicked: app._ehHeirOpenSheet('EhHeirCancelSheet.qml')
                }
            }

            Item { Layout.fillHeight: true; Layout.minimumHeight: 4 }

            LinkLine {
                Layout.topMargin: -4
                text: qsTr('How it works')
                onClicked: app.stack.push(Qt.resolvedUrl('EhHeirHowPage.qml'))
            }
        }
    }
}
