// Easy Heirs (schȅi): "How do bitcoin coins work?" (owner 22/12: thought again, clearer).
// Four boxes, one subject each: euro coins vs gold coins; an example in three steps (the coins go into
// the crucible, melt, new ones come out), which go on by themselves and can be tapped; the sums; the
// real names. Approved mockup: anteprima/crogiuolo-nuovo.html (scene 335 px wide).
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Controls.Material

import "controls"
import "controls/EhStyle.js" as S

Item {
    id: page
    property bool ehHideHeader: true
    Material.theme: Material.Light
    Material.foreground: S.ink

    Rectangle { anchors.fill: parent; color: S.parch }

    function clamp(x) { return Math.max(0, Math.min(1, x)) }
    function ease(x) { x = clamp(x); return x * x * (3 - 2 * x) }

    component Txt: Label {
        wrapMode: Text.WordWrap
        textFormat: Text.StyledText
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsText
        color: S.ink
    }
    // the title of a box, inside it
    component Head: Txt {
        Layout.fillWidth: true
        color: S.olive
        font.bold: true
        font.letterSpacing: 0.5
        font.capitalization: Font.AllUppercase
    }
    component Kind: ColumnLayout {
        id: kind
        property string name
        property string says
        default property alias pic: holder.data
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        spacing: 2
        Item { id: holder; Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 46; Layout.preferredHeight: 46 }
        Txt { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.bold: true; text: kind.name }
        Txt { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: kind.says }
    }
    component Sum: RowLayout {
        id: sum
        property string key
        property string value
        property bool total: false
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(33, implicitHeight)
        spacing: 10
        Txt { Layout.fillWidth: true; text: sum.key; font.bold: sum.total; color: sum.total ? S.olive : S.ink }
        Label {
            text: sum.value
            color: sum.total ? S.olive : S.wineDark
            font.family: SerifFont ? SerifFont : font.family
            font.weight: Font.ExtraBold
            font.pixelSize: app.ehFsStrong * 1.12
        }
    }

    EhBackBar {
        id: bar
        title: qsTr('How do bitcoin coins work?')
        onClicked: app.ehPop()
    }

    Flickable {
        id: ehScroll
        EhScrollHint { flickable: ehScroll }
        anchors.fill: parent
        contentHeight: col.implicitHeight + 24
        clip: true
        ColumnLayout {
            id: col
            x: 16
            width: parent.width - 32
            spacing: 12

            Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }
            EhTitle { visible: !bar.titleInRow; Layout.topMargin: -6; text: bar.title }

            EhSheet {
                topPadding: 12
                bottomPadding: 12
                spacing: 8
                Head { text: qsTr('Two kinds of coins') }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Kind {
                        name: qsTr('Euro')
                        says: qsTr('worth the figure written on it')
                        EhCoin { anchors.centerIn: parent; c: 200; width: 38; height: 38 }
                    }
                    Kind {
                        name: qsTr('Digital gold (bitcoin)')
                        says: qsTr('of many sizes, so of many values')
                        Row {      // owner 27/12: gold coins of different sizes
                            anchors.centerIn: parent
                            spacing: 6
                            Repeater {
                                model: [26, 38, 50]
                                delegate: Image {
                                    required property int modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    source: Qt.resolvedUrl('../../icons/eh_goldcoin.svg')
                                    width: modelData; height: modelData
                                    sourceSize.width: 100; sourceSize.height: 100
                                }
                            }
                        }
                    }
                }
                EhDotLine {}
                Txt {
                    Layout.fillWidth: true
                    color: S.muted
                    text: qsTr('Gold coins can be <b>melted</b>: to make smaller ones, or a bigger one.')
                }
            }

            EhSheet {
                topPadding: 12
                bottomPadding: 12
                spacing: 8
                Head { text: qsTr('An example: you send € 150') }
                // owner 22/12: first of all, what you have
                RowLayout {
                    id: purse
                    Layout.fillWidth: true
                    spacing: 6
                    Txt { Layout.fillWidth: true; text: qsTr('In your wallet you have two coins: one of <b>€ 120</b> and one of <b>€ 50</b>.').replace(/€ /g, '€&nbsp;') }   // no break inside an amount
                    // owner 27/12: the two coins are seen from the start; from here they fly in the crucible
                    Item {
                        id: slots
                        Layout.preferredWidth: 124
                        Layout.preferredHeight: 54
                        Repeater {
                            model: [52, 42]
                            delegate: EhDashedBorder {
                                required property int modelData
                                required property int index
                                visible: scene.step > 0 || scene.u > [0.5, 0.24][index]
                                x: 31 + 62 * index - width / 2
                                y: 36 - height / 2
                                width: modelData; height: modelData * 0.62
                                radius: height / 2
                                inset: 1
                                lineWidth: 1.3
                                color: S.switchOff
                            }
                        }
                    }
                }
                // ---------------- the crucible and the press (the same as in the payment) ----------------
                Item {
                    id: scene
                    Layout.fillWidth: true
                    Layout.topMargin: -16        // the drawing has empty room at its top
                    Layout.preferredHeight: mint.height + 4 + who.height
                    readonly property bool still: !!app.ehOption('no_anim')
                    property int step: 0
                    property real run: 0            // 0..1 inside the step
                    // no animations: one still picture for each step, changed only with a tap
                    readonly property real u: still ? [0.1, 0.68, 0.97][step] : run
                    function seg(a, b) { return page.clamp((u - a) / (b - a)) }
                    function go(i) { step = i; run = 0 }
                    // at every frame of the screen (it was 25 times a second: seen as jerks, owner 27/12)
                    FrameAnimation {
                        running: page.visible && !scene.still
                        onTriggered: {
                            var n = scene.run + Math.min(0.1, frameTime) / [6, 5.5, 8.5][scene.step]
                            if (n < 1) scene.run = n
                            else scene.go((scene.step + 1) % 3)
                        }
                    }
                    EhMint {
                        id: mint
                        // owner 27/12: a bit smaller, so that the words under it are seen without scrolling
                        x: (parent.width - width) / 2
                        width: parent.width * 0.76
                        caption: scene.still ? qsTr('tap to go on') : qsTr('crucible')
                        height: width * 200 / 361
                        hot: scene.step === 1 && scene.u < 0.9
                        shaking: scene.step === 1 && scene.u < 0.35
                        tilt: scene.step === 1 ? page.ease(scene.seg(0.36, 0.5)) - page.ease(scene.seg(0.88, 0.99)) : 0
                        flow: scene.step === 1 ? scene.seg(0.5, 0.66) + scene.seg(0.78, 0.88) : 0
                        full: (scene.step === 1 && scene.u > 0.66) || (scene.step === 2 && scene.u < 0.68)
                        blow: scene.step === 2 ? scene.hit(0.02) + scene.hit(0.34) + scene.hit(0.64) : 0
                    }
                    // a tap goes on: the only way when the animations are off
                    TapHandler { onTapped: scene.go((scene.step + 1) % 3) }
                    function hit(t) { return scene.seg(t, t + 0.04) - scene.seg(t + 0.06, t + 0.1) }
                    component Value: Rectangle {
                        property alias text: valueT.text
                        width: valueT.implicitWidth + 12; height: valueT.implicitHeight + 2
                        radius: 9; color: S.paper; border.width: 1.5; border.color: S.edge
                        Label { id: valueT; anchors.centerIn: parent; color: S.wineDark; font.family: SerifFont ? SerifFont : font.family; font.weight: Font.ExtraBold; font.pixelSize: app.ehFsText }
                    }
                    // going in: from the purse over the pot, then they sink in the melted gold
                    component GoesIn: Item {
                        id: gi
                        property string value
                        property int at
                        property real from
                        property real size
                        readonly property real k: mint.width / 361
                        readonly property real x0: purse.x + slots.x + 31 + 62 * at
                        readonly property real y0: purse.y + slots.y + 34 - scene.y
                        readonly property real p: page.ease(scene.seg(from, from + 0.26))
                        readonly property real down: page.ease(scene.seg(0.84, 1))
                        visible: scene.step === 0
                        x: x0 + (mint.x + (98 + (at - 0.5) * 66) * k - x0) * p
                        y: y0 + (56 * k - y0) * p + 24 * down
                        opacity: 1 - down
                        scale: (1 - 0.15 * p) * (1 - 0.5 * down)
                        Image { x: -gi.size / 2; y: -gi.size / 2; width: gi.size; height: gi.size; source: Qt.resolvedUrl('../../icons/eh_goldcoin.svg'); sourceSize.width: 120; sourceSize.height: 120 }
                        Value { x: -width / 2; y: -gi.size / 2 - height + 10; text: gi.value }
                    }
                    GoesIn { value: '€ 120'; at: 0; from: 0.5; size: 52 }
                    GoesIn { value: '€ 50'; at: 1; from: 0.24; size: 42 }
                    // who gets the new coins
                    Row {
                        id: who
                        y: mint.height + 4
                        width: parent.width
                        Repeater {
                            model: [ { icon: 'eh_who_person.svg', name: qsTr('to who you pay'), value: '€ 150', from: 0.02, size: 44 },
                                     { icon: 'eh_pick.svg', name: qsTr('to the miner'), value: qsTr('€ 0.10'), from: 0.34, size: 28 },
                                     { icon: 'eh_rx_olive.svg', name: qsTr('the change, to you'), value: qsTr('€ 19.90'), from: 0.64, size: 38 } ]
                            delegate: Rectangle {
                                id: cell
                                required property var modelData
                                required property int index
                                readonly property bool got: scene.step === 2 && scene.u >= modelData.from + 0.27
                                width: who.width / 3
                                height: cellCol.implicitHeight + 4
                                radius: 10
                                color: got && scene.u < modelData.from + 0.33 ? S.highlight : 'transparent'
                                Column {
                                    id: cellCol
                                    width: parent.width
                                    Item {
                                        width: parent.width; height: 30
                                        Image { anchors.horizontalCenter: parent.horizontalCenter; source: Qt.resolvedUrl('../../icons/' + cell.modelData.icon); sourceSize.width: 30; sourceSize.height: 30 }
                                        // the new coin stays with who gets it (owner 27/12)
                                        Image {
                                            visible: cell.got
                                            x: parent.width / 2 + 16
                                            y: 16 - height / 2
                                            width: cell.modelData.size * 0.8; height: width
                                            source: Qt.resolvedUrl('../../icons/eh_goldcoin.svg')
                                            sourceSize.width: 120; sourceSize.height: 120
                                        }
                                    }
                                    Txt { x: 3; width: parent.width - 6; horizontalAlignment: Text.AlignHCenter; text: cell.modelData.name; wrapMode: Text.NoWrap; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
                                    Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.bold: true; color: S.wineDark; text: cell.got ? cell.modelData.value : ' ' }
                                }
                                Rectangle { visible: cell.index > 0; width: 1.5; height: parent.height; color: S.edge }
                            }
                        }
                    }
                    // coming out: one blow of the press for each new coin
                    component ComesOut: Item {
                        id: co
                        property string value
                        property int at
                        property real from
                        property real size
                        readonly property real k: mint.width / 361
                        readonly property real p: page.ease(scene.seg(from + 0.09, from + 0.27))
                        visible: scene.step === 2 && scene.u >= from + 0.06 && scene.u < from + 0.27
                        readonly property real x0: mint.x + 279 * k
                        x: x0 + ((at + 0.5) * scene.width / 3 + 16 + size * 0.4 - x0) * p
                        y: 128 * k + (mint.height + 20 - 128 * k) * p
                        scale: 1 - 0.2 * p
                        Image { x: -co.size / 2; y: -co.size / 2; width: co.size; height: co.size; source: Qt.resolvedUrl('../../icons/eh_goldcoin.svg'); sourceSize.width: 120; sourceSize.height: 120 }
                        Value { x: -width / 2; y: -co.size / 2 - height + 8; text: co.value }
                    }
                    ComesOut { value: '€ 150'; at: 0; from: 0.02; size: 44 }
                    ComesOut { value: qsTr('€ 0.10'); at: 1; from: 0.34; size: 28 }
                    ComesOut { value: qsTr('€ 19.90'); at: 2; from: 0.64; size: 38 }
                }

                EhDotLine {}
                // the three texts one over the other: the box never changes height
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.max(c1.implicitHeight, c2.implicitHeight, c3.implicitHeight) + 4
                    component Cap: Txt {
                        property int at
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: app.ehFsStrong
                        opacity: scene.step === at ? 1 : 0
                    }
                    Cap { id: c1; at: 0; text: qsTr('Neither is enough on its own: I take them both.') }
                    Cap { id: c2; at: 1; text: qsTr('The crucible melts them together and the gold goes into the press. The <b>miner</b> writes everything in the register.') }
                    Cap { id: c3; at: 2; text: qsTr('New coins come out: <b>€ 150</b> to who receives, the <b>change</b> to you and the <b>tip</b> to the miner.').replace(/€ /g, '€&nbsp;') }
                }
            }

            EhSheet {
                topPadding: 12
                bottomPadding: 8
                Head { text: qsTr('The sums are right') }
                Sum { total: true; key: qsTr('They go in') + ' (120 + 50)'; value: qsTr('€ 170.00') }
                EhDotLine {}
                Sum { key: qsTr('To who receives'); value: qsTr('€ 150.00') }
                Sum { key: qsTr('Change, back to you'); value: qsTr('€ 19.90') }
                Sum { key: qsTr('Tip to the miner'); value: qsTr('€ 0.10') }
                EhDotLine {}
                Sum { total: true; key: qsTr('They come out'); value: qsTr('€ 170.00') }
            }

            EhSheet {
                topPadding: 12
                bottomPadding: 12
                spacing: 8
                Head { text: qsTr('Good to know') }
                Txt { Layout.fillWidth: true; text: qsTr('Crucible and press together are a <b>Bitcoin transaction</b>: the old coins melt and new ones are born.<br>Each gold coin is called <b>UTXO</b>.<br>The register where the miner writes everything is called <b>blockchain</b>.') }
                EhDotLine {}
                // owner 22/12: BASE has no page of the addresses
                Txt {
                    Layout.fillWidth: true
                    text: app.ehLevelNum() > 0
                          ? qsTr('The change arrives on one of your <b>change addresses</b>: you find it in Receive, «Your addresses», in the group «Change».')
                          : qsTr('The change comes back to your wallet by itself: you have nothing to do.')
                }
            }
        }
    }
}
