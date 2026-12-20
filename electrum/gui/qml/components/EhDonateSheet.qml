// Easy Heirs (schȅi), owner 19-20/12/2026 (preview donazioni.html): «Ti piace Schȅi?», the free
// offer for Schȅi. Opened over the home by main.qml (about every 3 months, never in the first
// 30 days, never when something else is open) or from «Informazioni e aiuto» › «Fai un'offerta»
// (always). Six paper buttons (≈ 5, 10, 20, 30, 50, 100 € in round satoshi, from the exchange
// rate of the app) or, without a rate, a field to write the satoshi. «Continua» does NOT send
// anything itself: main.qml ehDonateGo opens the normal payment («Controlla bene», two bars,
// countdown) as if a bitcoin: link had been scanned.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

import "controls"
import "controls/EhStyle.js" as S

EhBottomSheet {
    id: root

    property int picked: 1              // the button chosen (10 € at the start)
    property bool userManual: false     // «Un'altra cifra»
    property string typed: '10000'      // satoshi written by hand
    property bool padOpen: false

    // the rate of the app: satoshi for one unit of the currency; 0 = not known / bitcoin only
    property int fxRev: 0
    Connections { target: Daemon.fx; function onQuotesUpdated() { root.fxRev++ } }
    property real satsPerUnit: {
        root.fxRev
        if (app.ehBtcOnly() || !Daemon.fx.enabled) return 0
        var s = parseFloat(Daemon.fx.satoshiValue('1000', true))
        return isNaN(s) || s <= 0 ? 0 : s / 1000
    }
    readonly property var props: EhDonate.proposals(satsPerUnit, app.ehCcyMult())
    readonly property bool hasRate: props.length === 6
    readonly property bool manual: !hasRate || userManual
    readonly property real typedSats: {
        var n = parseInt(typed)
        return isNaN(n) ? 0 : n
    }
    readonly property real chosenSats: manual ? typedSats : (props.length > picked ? props[picked].sats : 0)
    readonly property bool valid: chosenSats >= 500

    function satsText(n) { return app.ehGroup(String(Math.round(Number(n)))) }
    // what these satoshi are worth now, from the same rate the buttons come from ('' without a rate)
    function eurosText(sats) {
        return satsPerUnit > 0 ? app.ehEuroNumber((Number(sats) / satsPerUnit).toFixed(2)) : ''
    }
    function press(k) {
        var t = typed
        if (k === 'del') t = t.slice(0, -1)
        else {
            if (t === '0') t = ''
            if (t.length >= 9) return
            t += k
        }
        typed = t
    }
    function go() {
        if (!root.valid) return
        var s = root.chosenSats
        var sup = !root.manual && root.props[root.picked].super === true
        root.close()
        app.ehDonateGo(s, sup)
    }

    onClosed: destroy()

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        EhIconRing {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 40
            color: S.paper
            ringColor: S.wine
            Label {
                anchors.centerIn: parent
                text: '♥'
                color: S.wine
                font.pixelSize: app.ehFsStrong
                font.bold: true
            }
        }
        Label {
            Layout.fillWidth: true
            text: qsTr('Do you like Schȅi?')
            color: S.wine
            font.family: SerifFont ? SerifFont : font.family
            font.weight: Font.ExtraBold
            font.pixelSize: app.ehFsBox
            wrapMode: Text.WordWrap
        }
    }
    EhRule { Layout.topMargin: -6 }
    Label {
        visible: !root.padOpen
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        lineHeight: 1.15
        color: S.ink
        text: qsTr('Schȅi is free, without ads and without subscriptions. We keep it updated and safe with the work of SAFE21. If you want, you can help us with a free offer.')
    }

    // ---- the six buttons ----
    GridLayout {
        visible: !root.manual
        Layout.fillWidth: true
        columns: 3
        rowSpacing: 8
        columnSpacing: 8
        Repeater {
            model: root.props
            delegate: Item {
                id: tile
                required property int index
                required property var modelData
                readonly property bool sel: root.picked === index
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(88 * app.ehFs)   // owner 20/12: room for «★ Superdonatore»
                Rectangle {
                    y: 3
                    width: parent.width
                    height: parent.height - 3
                    radius: 15
                    color: S.edgeShadow
                }
                Rectangle {
                    id: face
                    width: parent.width
                    height: parent.height - 3
                    radius: 15
                    border.width: 1.5
                    border.color: tile.sel ? S.wineDark : S.edge
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: tile.sel ? S.leatherWine1 : S.paper }
                        GradientStop { position: 1.0; color: tile.sel ? S.leatherWine3 : S.paper }
                    }
                }
                EhDashedBorder {
                    anchors.fill: face
                    inset: 3
                    radius: face.radius - 3
                    lineWidth: 1.6
                    color: tile.sel ? S.stitch : S.wine
                }
                ColumnLayout {
                    anchors.fill: face
                    anchors.topMargin: 8
                    anchors.bottomMargin: 9
                    spacing: 0
                    Label {
                        Layout.fillWidth: true
                        Layout.leftMargin: 6
                        Layout.rightMargin: 6
                        horizontalAlignment: Text.AlignHCenter
                        text: root.satsText(tile.modelData.sats) + ' sat'
                        color: tile.sel ? S.ivory : S.wineDark
                        font.family: SerifFont ? SerifFont : font.family
                        font.weight: Font.ExtraBold
                        font.pixelSize: app.ehFsStrong
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 11
                    }
                    Label {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: '≈ ' + root.eurosText(tile.modelData.sats)
                        color: tile.sel ? S.stitch : S.muted
                        font.family: BodyFont ? BodyFont : font.family
                        font.pixelSize: app.ehFsSmall
                    }
                    Label {
                        visible: tile.modelData.super === true
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: '★ ' + qsTr('Super donor')
                        Layout.leftMargin: 9
                        Layout.rightMargin: 9
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 8
                        color: tile.sel ? S.stitch : S.brassDark
                        font.family: BodyFont ? BodyFont : font.family
                        font.pixelSize: app.ehFsSmall
                        font.bold: true
                    }
                }
                TapHandler { onTapped: root.picked = tile.index }
            }
        }
    }

    // ---- by hand: «Quanti satoshi?» ----
    ColumnLayout {
        visible: root.manual
        Layout.fillWidth: true
        spacing: 6
        Label {
            text: qsTr('How many satoshi?')
            color: S.wine
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            font.bold: true
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            radius: 14
            color: S.paper
            border.width: 2
            border.color: S.wine
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8
                Label {
                    Layout.fillWidth: true
                    text: root.typed === '' ? '0' : root.satsText(root.typedSats)
                    color: S.wineDark
                    font.family: SerifFont ? SerifFont : font.family
                    font.weight: Font.ExtraBold
                    font.pixelSize: app.ehFsBox
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 18
                }
                Label { text: 'sat'; color: S.muted; font.pixelSize: app.ehFsText; font.bold: true }
            }
            TapHandler { onTapped: root.padOpen = !root.padOpen }
        }
        Label {
            visible: !root.hasRate
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            color: S.muted
            text: qsTr('I cannot read the exchange rate now: write the amount in satoshi yourself.')
        }
        Label {
            visible: root.hasRate && root.valid && root.eurosText(root.typedSats) !== ''
            text: '≈ ' + root.eurosText(root.typedSats)
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            color: S.muted
        }
        Label {
            visible: root.typed !== '' && !root.valid
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.pixelSize: app.ehFsText
            font.bold: true
            color: S.wine
            text: qsTr('At least 500 sat.')
        }
    }
    GridLayout {
        visible: root.manual && root.padOpen
        Layout.fillWidth: true
        columns: 3; rowSpacing: 8; columnSpacing: 8
        Repeater {
            model: ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', 'del']
            delegate: EhKey {
                required property string modelData
                implicitHeight: 52
                visible: modelData !== ''
                opacity: modelData === '' ? 0 : 1
                text: modelData
                isDelete: modelData === 'del'
                onActivated: root.press(modelData)
            }
        }
    }

    // «Un'altra cifra» / back to the six buttons (only when the rate is known)
    Label {
        visible: root.hasRate
        Layout.alignment: Qt.AlignHCenter
        text: '<u>' + (root.userManual ? qsTr('Choose an amount') : qsTr('Another amount')) + '</u>'
        textFormat: Text.StyledText
        color: S.wine
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsStrong
        font.bold: true
        TapHandler {
            margin: 8
            onTapped: { root.userManual = !root.userManual; root.padOpen = root.userManual }
        }
    }

    EhStitchButton {
        kind: 'wine'
        enabled: root.valid
        text: qsTr('Continue')
        endIcon: 'next'
        onClicked: root.go()
    }
    EhStitchButton {
        kind: 'paper'
        text: qsTr('Not now')
        onClicked: root.close()
    }
    Label {
        Layout.alignment: Qt.AlignHCenter
        text: '<u>' + qsTr('Do not ask me again') + '</u>'
        textFormat: Text.StyledText
        color: S.wine
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        font.bold: true
        TapHandler {
            margin: 8
            onTapped: { EhDonate.setNever(); root.close() }
        }
    }
    Label {
        visible: !root.padOpen
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsSmall
        color: S.muted
        text: qsTr('We ask you at most once every 3 months. The address is the same published on safe21.io/schei.')
    }
}
