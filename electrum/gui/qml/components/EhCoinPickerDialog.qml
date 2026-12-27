// Easy Heirs (schȅi), 1.0.8: "Quali monete usi?" (owner 27/12, preview paga-con-monete).
// The gold coins (UTXOs) of the wallet above, the crucible and the press below: a tap or a drag
// puts a coin in the crucible. Schȅi first shows the coins it would take by itself. "Payment
// preview" shows where the gold goes; only its "Continue" uses the coins. NOTHING leaves from
// here: the payment starts from "Check carefully", as always.
// Every number comes from Electrum (finalizer.ehTry): this page only shows it.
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
    Material.accent: S.olive

    property var finalizer
    property real needSats: 0          // amount + current sending cost (real: no 21 BTC limit)

    property var coins: []             // all: { outpoint, sats, held, label }
    property var sats: ({})            // outpoint -> sats
    property var chosen: []            // the outpoints in the crucible, in the order they went in
    property var auto_: []             // the ones Electrum takes by itself
    property var r: ({ ok: false, pay: 0, fee: 0, change: 0, sum: 0, need: 0, missing: 0, enoughMoney: true, small: false, extra: 0 })
    // 'pick' the person chooses | 'auto' Schȅi is choosing | 'melt' the preview runs | 'done' its last sheet
    property string phase: 'pick'
    property bool changed: false       // the coins of the wallet changed during the preview
    property string lit: ''            // the coin Schȅi is about to take
    property int shown: 3              // in the preview: how many of the new coins have arrived
    property real sink: 0              // the coins going down in the gold
    readonly property bool still: !!app.ehOption('no_anim')
    readonly property bool tight: height - app.statusBarHeight - app.navigationBarHeight < 730   // small phones (360 x 740)
    readonly property bool hasNotes: coins.some(function(c) { return c.label !== '' })

    width: parent.width
    height: parent.height
    padding: 0
    topPadding: 0
    header: null
    needsSystemBarPadding: false
    background: Rectangle { color: S.parch }

    function money(n) { return app.ehMoney(app.ehSatsAmount(n)) }
    // on a coin there is little room: with bitcoin amounts only the number (the unit is said everywhere else)
    function onCoin(n) { return twoLines ? money(n) : money(n).replace(' ' + app.ehBtcUnit(), '') }
    function btc(n) { return app.ehBtc(app.ehSatsAmount(n)) }
    readonly property bool twoLines: money(100000) !== btc(100000)   // euro, and bitcoin under it
    function coinIcon(n) { return Qt.resolvedUrl('../../icons/eh_goldcoin_' + (n < 100000 ? 1 : (n < 1000000 ? 2 : 3)) + '.svg') }
    function coinSize(n) { return Math.round(34 + 34 * Math.min(1, Math.max(0, (Math.log(Math.max(1000, n)) / Math.LN10 - 3) / 5))) }

    // ---- the choice ----
    function count() { r = finalizer.ehTry(chosen) }
    function load() {
        coins = finalizer.ehCoinTray()
        var s = {}
        for (var i = 0; i < coins.length; i++) if (!coins[i].held) s[coins[i].outpoint] = coins[i].sats
        sats = s
        chosen = chosen.filter(function(o) { return s[o] !== undefined })
        auto_ = finalizer.ehAutoCoins()
        count()
    }
    // one thing after the other; stopping it stops everything that was to come
    Timer { id: seq; property var next: null; onTriggered: { var f = next; next = null; if (f) f() } }
    function later(ms, f) { seq.next = f; seq.interval = Math.max(1, ms); seq.restart() }
    function halt() {
        seq.stop(); seq.next = null; lit = ''
        for (var i = sky.children.length - 1; i >= 0; i--) if (sky.children[i].flying) sky.children[i].destroy()
    }
    function hands() { if (phase === 'auto') { halt(); phase = 'pick' } }   // the person takes over

    function chooseAlone() {
        halt()
        chosen = []
        auto_ = finalizer.ehAutoCoins()
        if (still || auto_.length === 0) { chosen = auto_.slice(); phase = 'pick'; count(); return }
        count()
        phase = 'auto'
        var todo = auto_.slice(), q = Math.min(1, 4 / Math.min(12, todo.length))
        function step() {
            if (todo.length === 0) { root.phase = 'pick'; return }
            var o = todo.shift()
            // many coins: some go in together, or it would never end
            for (var i = Math.ceil(root.auto_.length / 12) - 1; i > 0 && todo.length > 0; i--) root.chosen = root.chosen.concat([todo.shift()])
            list.positionViewAtIndex(root.indexOf(o), ListView.Contain)
            root.lit = o
            root.later(650 * q, function() { root.lit = ''; root.move(o, 700 * q); root.later(1000 * q, step) })
        }
        later(700, step)
    }
    function indexOf(o) { for (var i = 0; i < coins.length; i++) if (coins[i].outpoint === o) return i; return -1 }
    function cellPoint(o) {
        var it = list.itemAtIndex(indexOf(o))
        if (!it) return null
        var p = it.mapToItem(sky, it.width / 2, 28)
        return Qt.point(Math.max(20, Math.min(sky.width - 20, p.x)), p.y)
    }
    function potPoint() { return mint.stage.mapToItem(sky, mint.mouth.x, mint.mouth.y) }
    function move(o, ms) {
        var into = chosen.indexOf(o) < 0, a = into ? cellPoint(o) : potPoint(), b = into ? potPoint() : cellPoint(o)
        set(o, into)
        if (!still && a && b)
            flyC.createObject(sky, { sats: sats[o], ax: a.x, ay: a.y, bx: b.x, by: b.y, hop: 30, ms: ms || 320, size: coinSize(sats[o]), fades: true })
    }
    function set(o, into) {
        if (sats[o] === undefined) return
        var c = chosen.filter(function(x) { return x !== o })
        if (into) c.push(o)
        chosen = c
        count()
    }
    function tapped(o) { if (phase === 'auto' || phase === 'pick') { hands(); move(o) } }
    function tellHeld() {
        hands()
        app.ehAsk(qsTr('This coin is blocked'), qsTr('Schȅi does not use it to pay. You can unlock it in «Your gold coins».'),
                  function() { app.ehOpenCoins() }, null, qsTr('Go and unlock it'), qsTr('Close'))
    }

    // ---- dragging: the coin follows the finger, over everything ----
    property string dragged: ''
    function overPot(p) { var q = sky.mapToItem(scene, p.x, p.y); return q.x >= 0 && q.y >= 0 && q.x <= scene.width && q.y <= scene.height }
    function dragMove(o, p) { dragged = o; ghost.x = p.x - ghost.width / 2; ghost.y = p.y - ghost.height / 2; mint.dropHere = overPot(p) }
    function dragEnd(drop) {
        var o = dragged
        if (o !== '' && drop) set(o, overPot(Qt.point(ghost.x + ghost.width / 2, ghost.y + ghost.height / 2)))
        dragged = ''
        mint.dropHere = false
    }

    // ---- the preview of the payment ----
    readonly property var parts: [r.pay, r.fee, r.change]
    readonly property var newSize: [44, 28, 38]     // how big the new coins are drawn
    function preview() {
        if (!r.ok || phase === 'melt') return
        halt()
        mint.reset()
        sink = 0
        if (still) { shown = 3; phase = 'done'; return }
        shown = 0
        phase = 'melt'
        mint.hot = true
        mint.shaking = true
        sinkAnim.restart()
        later(1700, function() {
            mint.pour()
            root.later(2550, function() { root.strike(0) })
        })
    }
    function strike(i) {
        if (i > 2 || (i === 2 && r.change <= 0)) { shown = 3; later(700, finish); return }
        mint.strike()
        later(500, function() {
            if (i === 2 || (i === 1 && root.r.change <= 0)) mint.full = false
            var cell = outs.itemAt(i), a = mint.stage.mapToItem(sky, mint.bed.x, mint.bed.y), b = cell.mapToItem(sky, cell.width / 2 + 16 + root.newSize[i] * 0.4, 16)
            flyC.createObject(sky, { sats: root.parts[i], ax: a.x, ay: a.y, bx: b.x, by: b.y, hop: 0, ms: 1900, size: root.newSize[i], small: 0.8, tag: root.money(root.parts[i]) })
            root.later(1900, function() { root.shown = i + 1; root.later(450, function() { root.strike(i + 1) }) })
        })
    }
    function finish() {
        if (changed) { changed = false; backToCoins(); load(); return }   // the coins are not those any more
        halt(); sinkAnim.stop(); mint.reset(); sink = 1; shown = 3; phase = 'done' }
    function backToCoins() { halt(); mint.reset(); sink = 0; shown = 3; phase = 'pick' }
    function asAlone() { return chosen.length === auto_.length && chosen.every(function(o) { return auto_.indexOf(o) >= 0 }) }
    function useThem() {
        // the same coins Schȅi takes by itself: stay on "chosen by itself"
        finalizer.ehCoins = asAlone() ? [] : chosen
        doAccept()
    }
    // Back during the preview returns to the coins, it does not leave the page: Android gives Back
    // to the popup with the focus, so while the preview is on this empty one takes it
    readonly property bool previewing: phase === 'melt' || phase === 'done'
    onPreviewingChanged: if (previewing) backCatcher.open(); else backCatcher.close()
    function doClose() { if (previewing) backToCoins(); else doReject() }
    closePolicy: Popup.CloseOnEscape
    Popup {
        id: backCatcher
        width: 1; height: 1; padding: 0
        focus: true
        modal: false
        background: null
        enter: null; exit: null
        closePolicy: Popup.CloseOnEscape
        onClosed: if (root.previewing) root.backToCoins()
    }
    NumberAnimation { id: sinkAnim; target: root; property: 'sink'; from: 0; to: 1; duration: 1000; easing.type: Easing.InQuad }

    Component.onCompleted: {
        chosen = finalizer ? finalizer.ehCoins : []
        load()
    }
    onOpened: if (finalizer.ehCoins.length === 0) chooseAlone()
    onClosed: halt()
    // a coin unlocked, arrived or spent meanwhile; the price of the fee can change too
    Connections {
        target: Daemon.currentWallet
        function onBalanceChanged() {
            if (JSON.stringify(finalizer.ehCoinTray()) === JSON.stringify(root.coins)) return
            if (root.phase === 'melt') { root.changed = true; return }
            var alone = root.phase === 'auto'
            root.backToCoins()
            root.load()
            if (alone) root.chooseAlone()
        }
    }

    component Txt: Label {
        color: S.ink
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        textFormat: Text.PlainText
    }
    component Money: Label {
        color: S.wineDark
        font.family: SerifFont ? SerifFont : font.family
        font.weight: Font.ExtraBold
        font.pixelSize: app.ehFsStrong * 1.12
        textFormat: Text.PlainText
        fontSizeMode: Text.HorizontalFit
        minimumPixelSize: 10
        maximumLineCount: 1
    }
    component Tag: Rectangle {
        property alias text: tagT.text
        property alias big: tagT.big
        width: tagT.implicitWidth + 10
        height: tagT.implicitHeight + 2
        radius: 9
        color: S.paper
        border.width: 1.5
        border.color: S.edge
        Money { id: tagT; property bool big: false; anchors.centerIn: parent; font.pixelSize: big ? app.ehFsStrong * 1.1 : app.ehFsText * 0.93; fontSizeMode: Text.FixedSize }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottomMargin: 10 + app.navigationBarHeight
        spacing: 7

        EhPageTop { title: ''; bandHeight: root.tight ? 20 : 46; Layout.leftMargin: 6; Layout.rightMargin: 6 }
        EhBackLink {
            id: back
            title: qsTr('Which coins do you use?')
            onClicked: root.doClose()
        }
        EhTitle { visible: !back.titleInRow; Layout.topMargin: -6; text: back.title }

        // ---- to send ----
        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Txt { text: qsTr('You have to send'); font.bold: true; font.pixelSize: app.ehFsStrong }
                Money { Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; text: root.money(root.r.need); font.pixelSize: app.ehFsStrong * 1.6 }
            }
            Txt {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                wrapMode: Text.WordWrap
                color: S.muted
                text: qsTr('%1 to who you pay + %2 to the miner').arg(root.money(root.r.pay)).arg(root.money(root.r.fee)).replace(/€ /g, '€\u00a0')
            }
        }

        // ---- the coins ----
        EhSheet {
            id: tray
            padding: 0
            topPadding: 8
            bottomPadding: 6
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Txt {
                    Layout.fillWidth: true
                    text: qsTr('Your coins received (UTXO)').toUpperCase()
                    color: S.olive
                    font.bold: true
                    font.letterSpacing: 0.3
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 11
                    maximumLineCount: 1
                }
                Image {      // how the coins work (the crucible page)
                    source: Qt.resolvedUrl('../../icons/eh_info.svg')
                    sourceSize.width: 24; sourceSize.height: 24
                    TapHandler { margin: 12; onTapped: { root.hands(); app.ehOpenPage(Qt.resolvedUrl('EhCoinsHowPage.qml')) } }
                }
            }
            Txt {
                visible: !root.tight
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                color: S.muted
                wrapMode: Text.WordWrap
                text: qsTr('Tap them, or drag them into the crucible')
            }
            ListView {
                id: list
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Layout.preferredHeight: 60 + 18 * app.ehFs + (root.hasNotes ? 16 * app.ehFs : 0)
                orientation: ListView.Horizontal
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentWidth > width && root.phase !== 'melt' && root.phase !== 'done'
                onMovementStarted: root.hands()
                model: root.coins
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property string op: modelData.outpoint
                    readonly property bool inside: root.chosen.indexOf(op) >= 0
                    readonly property int size: root.coinSize(modelData.sats)
                    width: 80
                    height: list.height
                    Item {
                        width: parent.width
                        height: 58
                        y: root.lit === cell.op ? -2 : 5
                        Behavior on y { NumberAnimation { duration: 200 } }
                        // the empty place of a coin that is in the crucible
                        EhDashedBorder {
                            visible: cell.inside
                            anchors.centerIn: parent
                            width: cell.size
                            height: cell.size * 0.62
                            radius: height / 2
                            inset: 1
                            lineWidth: 1.3
                            color: S.switchOff
                        }
                        Rectangle {
                            visible: root.lit === cell.op
                            anchors.centerIn: parent
                            width: cell.size + 8; height: cell.size + 2; radius: height / 2
                            color: Qt.rgba(0.97, 0.58, 0.10, 0.35)
                        }
                        Image {
                            visible: !cell.inside
                            anchors.centerIn: parent
                            width: cell.size; height: cell.size
                            sourceSize.width: 136; sourceSize.height: 136
                            source: root.coinIcon(cell.modelData.sats)
                            opacity: cell.modelData.held ? 0.35 : (root.dragged === cell.op ? 0.25 : 1)
                        }
                        Image {
                            visible: cell.modelData.held
                            anchors.centerIn: parent
                            source: Qt.resolvedUrl('../../icons/eh_lock_gold.svg')
                            sourceSize.width: 26; sourceSize.height: 26
                        }
                    }
                    Txt {
                        y: 58
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: root.onCoin(cell.modelData.sats)
                        font.bold: true
                        color: cell.modelData.held ? S.muted : S.wineDark
                        opacity: cell.inside ? 0.5 : 1
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 9
                        maximumLineCount: 1
                    }
                    Txt {
                        visible: root.hasNotes
                        y: 58 + 17 * app.ehFs
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: cell.modelData.label
                        color: S.muted
                        font.italic: true
                        font.pixelSize: 12 * app.ehFs
                        elide: Text.ElideRight
                    }
                    TapHandler { onTapped: cell.modelData.held ? root.tellHeld() : root.tapped(cell.op) }
                    DragHandler {
                        // up and down takes the coin, left and right moves the list
                        id: cellDrag
                        target: null
                        xAxis.enabled: !list.interactive
                        enabled: !cell.modelData.held && !cell.inside && (root.phase === 'pick' || root.phase === 'auto')
                        onActiveChanged: { if (active) root.hands(); else root.dragEnd(true) }
                        onCanceled: root.dragEnd(false)
                        onCentroidChanged: if (active) root.dragMove(cell.op, cell.mapToItem(sky, centroid.position.x, centroid.position.y))
                    }
                }
            }
            // the bar, only when the coins do not fit: it can be dragged too
            Item {
                visible: list.contentWidth > list.width + 1
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.preferredHeight: 14
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 8; radius: 4; color: S.sand }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    height: 8; radius: 4; color: S.wine
                    width: Math.max(44, parent.width * list.width / Math.max(1, list.contentWidth))
                    x: (parent.width - width) * (list.contentX - list.originX) / Math.max(1, list.contentWidth - list.width)
                }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5
                    enabled: list.interactive
                    preventStealing: true
                    function go(mx) { list.contentX = list.originX + Math.max(0, Math.min(1, (mx - 27) / Math.max(1, width - 54))) * (list.contentWidth - list.width) }
                    onPressed: (m) => { root.hands(); go(m.x) }
                    onPositionChanged: (m) => go(m.x)
                }
            }
        }

        // ---- crucible and press ----
        Item {
            id: scene
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 90
            EhMint {
                id: mint
                anchors.fill: parent
                caption: root.phase === 'melt' ? qsTr('tap to skip')
                       : root.phase === 'done' || root.chosen.length === 0 ? qsTr('crucible')
                       : root.chosen.length > 3 ? qsTr('%1 coins, you see 3').arg(root.chosen.length)
                       : root.chosen.length === 1 ? qsTr('tap it to take it out') : qsTr('tap them to take them out')
                Txt {
                    visible: root.chosen.length === 0
                    x: 0; y: 20; width: 204
                    horizontalAlignment: Text.AlignHCenter
                    color: S.muted
                    text: qsTr('Put the coins here')
                }
                Repeater {
                    model: root.chosen.slice(-3)
                    delegate: Item {
                        id: inCoin
                        required property var modelData
                        required property int index
                        readonly property int of: Math.min(3, root.chosen.length)
                        readonly property real n: root.sats[modelData] || 0
                        width: 62; height: 74
                        x: mint.mouth.x + (index - (of - 1) / 2) * 63 - width / 2
                        y: 14 + 26 * root.sink
                        opacity: root.dragged === modelData ? 0.25 : 1 - root.sink
                        scale: 1 - 0.5 * root.sink
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 20
                            width: root.coinSize(inCoin.n) * 0.9; height: width
                            sourceSize.width: 136; sourceSize.height: 136
                            source: root.coinIcon(inCoin.n)
                        }
                        Tag { anchors.horizontalCenter: parent.horizontalCenter; y: 6; text: root.onCoin(inCoin.n); scale: Math.min(1, (inCoin.of === 1 ? 120 : 64) / width) }
                        TapHandler { onTapped: root.tapped(inCoin.modelData) }
                        DragHandler {
                            target: null
                            enabled: root.phase === 'pick' || root.phase === 'auto'
                            onActiveChanged: { if (active) root.hands(); else root.dragEnd(true) }
                            onCanceled: root.dragEnd(false)
                            onCentroidChanged: if (active) root.dragMove(inCoin.modelData, inCoin.mapToItem(sky, centroid.position.x, centroid.position.y))
                        }
                    }
                }
            }
            Binding { target: mint; property: 'hot'; value: root.r.ok && root.phase !== 'done'; when: root.phase !== 'melt'; restoreMode: Binding.RestoreNone }
        }

        // ---- in the crucible ----
        EhSheet {
            topPadding: 8
            bottomPadding: 8
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.horizontalStretchFactor: 10
                    spacing: -2
                    Txt { Layout.fillWidth: true; text: qsTr('In the crucible'); font.pixelSize: app.ehFsStrong }
                    Txt { Layout.fillWidth: true; text: qsTr('(Bitcoin transaction)'); color: S.muted }
                }
                Money { Layout.alignment: Qt.AlignRight; text: root.money(root.r.sum); fontSizeMode: Text.FixedSize }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 9
                radius: 5
                color: S.sand
                Rectangle {
                    height: parent.height
                    radius: 5
                    width: parent.width * Math.min(1, root.r.need > 0 ? root.r.sum / root.r.need : 0)
                    color: root.r.ok ? S.olive : S.wine
                    Behavior on width { enabled: !root.still; NumberAnimation { duration: 250 } }
                }
            }
            Txt {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                font.bold: true
                color: root.r.ok ? S.olive : S.wine
                text: root.message()
            }
        }

        // ---- where the gold goes ----
        EhSheet {
            padding: 2
            topPadding: 6
            bottomPadding: 6
            opacity: root.r.ok ? 1 : 0.45
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: outRow.implicitHeight
                Row {
                    id: outRow
                    width: parent.width
                    Repeater {
                        id: outs
                        model: [ { icon: 'eh_who_person.svg', name: qsTr('to who you pay') },
                                 { icon: 'eh_pick.svg', name: qsTr('to the miner') },
                                 { icon: 'eh_rx_olive.svg', name: qsTr('the change, to you') } ]
                        delegate: Rectangle {
                            id: out
                            required property var modelData
                            required property int index
                            readonly property bool here: root.phase !== 'melt' || root.shown > index
                            readonly property bool known: index === 0 || root.r.ok || (index === 1 && root.r.fee > 0)
                            width: outRow.width / 3
                            height: outCol.implicitHeight
                            color: root.phase === 'melt' && root.shown === index + 1 ? S.highlight : 'transparent'
                            radius: 10
                            Column {
                                id: outCol
                                width: parent.width
                                Item {
                                    width: parent.width; height: 28
                                    Image { anchors.horizontalCenter: parent.horizontalCenter; source: Qt.resolvedUrl('../../icons/' + out.modelData.icon); sourceSize.width: 28; sourceSize.height: 28 }
                                    // the new coin stays with who gets it (owner 27/12)
                                    Image {
                                        visible: (root.phase === 'done' || (root.phase === 'melt' && root.shown > out.index)) && root.parts[out.index] > 0
                                        x: parent.width / 2 + 16
                                        y: 16 - height / 2
                                        width: root.newSize[out.index] * 0.8; height: width
                                        source: root.coinIcon(500000)
                                        sourceSize.width: 136; sourceSize.height: 136
                                    }
                                }
                                Txt { x: 3; width: parent.width - 6; horizontalAlignment: Text.AlignHCenter; text: out.modelData.name; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10; maximumLineCount: 1 }
                                Money { x: 3; width: parent.width - 6; horizontalAlignment: Text.AlignHCenter; text: !out.here ? '…' : out.known ? root.money(root.parts[out.index]) : '–' }
                                Txt { visible: root.twoLines && !root.tight; x: 3; width: parent.width - 6; horizontalAlignment: Text.AlignHCenter; color: S.muted; font.pixelSize: 12 * app.ehFs; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9; maximumLineCount: 1; text: out.here && out.known ? root.btc(root.parts[out.index]) : ' ' }
                            }
                            Rectangle { visible: out.index > 0; width: 1.5; height: parent.height; color: S.edge }
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            spacing: 10
            EhStitchButton {
                Layout.fillWidth: false
                Layout.preferredWidth: Math.min(136, (root.width - 42) * 0.38)
                kind: 'paper'
                text: qsTr('Choose by itself')
                enabled: root.phase === 'pick' || root.phase === 'done'
                onClicked: root.chooseAlone()
            }
            EhStitchButton {
                kind: 'wine'
                text: qsTr('Payment preview')
                enabled: root.r.ok && (root.phase === 'pick' || root.phase === 'done')
                onClicked: root.preview()
            }
        }
    }

    function message() {
        if (phase === 'melt') return shown > 0 || mint.blow > 0 || mint.full ? qsTr('The press makes the new coins…')
                                   : mint.tilt > 0 ? qsTr('The melted gold goes into the press…') : qsTr('The coins melt…')
        if (phase === 'done') return qsTr('The sums are right') + ': ' + money(r.sum)
        if (!r.enoughMoney) return qsTr('Your coins are not enough')
        if (phase === 'auto' && chosen.length === 0) return qsTr('Schȅi is choosing the coins…')
        if (!r.ok) return finalizer.amount.isMax ? qsTr('You send everything: all the coins are needed')
                        : qsTr('Not enough yet: %1 missing').arg(money(r.missing))
        if (phase === 'auto') return qsTr('Enough: you can pay')
        if (r.small) return qsTr('The change is too small: it goes to the miner')
        if (r.extra > 0 && !asAlone()) return qsTr('Already enough: one more coin costs %1').arg(money(r.extra))
        return qsTr('Enough: you can pay')
    }

    // ---- over everything: flying coins, the dragged coin, the last sheet ----
    Item {
        id: sky
        anchors.fill: parent
        z: 10
        MouseArea {     // during the preview a tap anywhere skips it
            anchors.fill: parent
            visible: root.phase === 'melt'
            onClicked: root.finish()
        }
        Image {
            id: ghost
            visible: root.dragged !== ''
            width: root.coinSize(root.sats[root.dragged] || 0) * 1.25; height: width
            sourceSize.width: 170; sourceSize.height: 170
            source: root.coinIcon(root.sats[root.dragged] || 0)
        }
        MouseArea {     // beside the sheet: back to the coins
            anchors.fill: parent
            visible: root.phase === 'done'
            onClicked: root.backToCoins()
        }
        EhSheet {
            id: last
            visible: root.phase === 'done'
            x: 24
            width: parent.width - 48
            height: implicitHeight
            y: Math.max(app.statusBarHeight + 60, scene.mapToItem(sky, 0, 0).y + (scene.height - height) / 2)
            padding: 16
            topPadding: 16
            bottomPadding: 16
            spacing: 8
            MouseArea { parent: last; anchors.fill: parent; z: -1 }
            Money { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; color: S.wine; font.pixelSize: app.ehFsStrong * 1.4; text: qsTr('The payment will go like this') }
            Txt {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.pixelSize: app.ehFsStrong
                text: qsTr('It has not left yet: now you check and confirm.')
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 10
                EhStitchButton { Layout.fillWidth: false; Layout.preferredWidth: 116; kind: 'paper'; text: qsTr('See again'); onClicked: root.preview() }
                EhStitchButton { kind: 'wine'; text: qsTr('Continue'); onClicked: root.useThem() }
            }
        }
    }
    Component {
        id: flyC
        Item {
            id: fl
            readonly property bool flying: true
            property real sats: 0
            property real ax: 0
            property real ay: 0
            property real bx: 0
            property real by: 0
            property real hop: 0
            property int ms: 320
            property int size: 44
            property bool fades: false
            property string tag: ''
            property real small: 1          // its size when it arrives
            property real p: 0
            scale: 1 + (small - 1) * p
            x: ax + (bx - ax) * p
            y: ay + (by - ay) * p - Math.sin(Math.PI * p) * hop
            opacity: fades ? 1 - 0.6 * p : 1
            Image { x: -fl.size / 2; y: -fl.size / 2; width: fl.size; height: fl.size; sourceSize.width: 136; sourceSize.height: 136; source: root.coinIcon(fl.tag !== '' ? 500000 : fl.sats) }
            Tag { visible: fl.tag !== ''; x: -width / 2; y: -fl.size / 2 - height + 6; text: fl.tag; big: true }
            NumberAnimation on p { from: 0; to: 1; duration: fl.ms; easing.type: Easing.InOutQuad; onFinished: fl.destroy() }
        }
    }
}
