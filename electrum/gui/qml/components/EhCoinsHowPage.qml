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
                        says: qsTr('worth the gold inside it')
                        Image { anchors.centerIn: parent; source: Qt.resolvedUrl('../../icons/eh_goldcoin.svg'); sourceSize.width: 46; sourceSize.height: 46 }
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
                Txt { Layout.fillWidth: true; text: qsTr('In your wallet you have two coins: one of <b>€ 120</b> and one of <b>€ 50</b>.').replace(/€ /g, '€&nbsp;') }   // no break inside an amount
                EhSegmented {
                    look: 'level'
                    Layout.preferredHeight: 50
                    model: [ '1 · ' + qsTr('They go in'), '2 · ' + qsTr('They melt'), '3 · ' + qsTr('They come out') ]
                    currentIndex: scene.step
                    onActivated: (i) => scene.go(i)
                }

                // ---------------- the crucible scene ----------------
                Item {
                    id: scene
                    Layout.fillWidth: true
                    Layout.preferredHeight: 232
                    readonly property real sx: width / 335
                    // where the coins go in and come out
                    readonly property real mx: 167.5
                    readonly property real my: 94
                    readonly property bool still: !!app.ehOption('no_anim')
                    property int step: 0
                    property real run: 0            // 0..1 inside the step
                    // no animations: one still picture for each step, changed only with a tap
                    readonly property real u: still ? [0.1, 0.6, 0.95][step] : run
                    readonly property real heat: step === 1 ? page.clamp(u / 0.2) : step === 2 ? 1 - page.clamp(u / 0.4) : 0
                    function go(i) { step = i; run = 0 }
                    Timer {
                        interval: 40; repeat: true; running: page.visible && !scene.still
                        onTriggered: {
                            var n = scene.run + interval / 6500
                            if (n < 1) scene.run = n
                            else scene.go((scene.step + 1) % 3)
                        }
                    }

                    component Who: Column {
                        property alias pic: whoPic.source
                        property alias name: whoName.text
                        property real size: 36
                        width: 84
                        spacing: 1
                        Image { id: whoPic; anchors.horizontalCenter: parent.horizontalCenter; sourceSize.width: parent.size; sourceSize.height: parent.size }
                        Txt { id: whoName; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.bold: true; color: S.wineDark }
                    }
                    Who { x: 0; y: 164; name: qsTr('you'); pic: Qt.resolvedUrl('../../icons/eh_rx_olive.svg') }
                    Who { x: scene.width - width; y: 0; width: 108; name: qsTr('who receives'); size: 44; pic: Qt.resolvedUrl('../../icons/eh_who_person.svg') }
                    Who { x: scene.width - width; y: 164; name: qsTr('miner'); size: 38; pic: Qt.resolvedUrl('../../icons/eh_pick.svg') }

                    // crucible: flames behind, pot, glow in front
                    Item {
                        width: 135; height: 124
                        x: (scene.width - width) / 2
                        y: 72
                        Image {
                            anchors.fill: parent
                            source: Qt.resolvedUrl('../../icons/eh_crucible_fire.svg')
                            sourceSize.width: 270; sourceSize.height: 248
                            opacity: scene.heat
                            transformOrigin: Item.Bottom
                            scale: 1 + 0.05 * Math.sin(scene.u * 100)      // flicker while hot
                        }
                        Image { anchors.fill: parent; source: Qt.resolvedUrl('../../icons/eh_crucible.svg'); sourceSize.width: 270; sourceSize.height: 248 }
                        Image { anchors.fill: parent; source: Qt.resolvedUrl('../../icons/eh_crucible_glow.svg'); sourceSize.width: 270; sourceSize.height: 248; opacity: scene.heat }
                    }
                    Txt {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 203
                        font.bold: true
                        color: S.muted
                        text: qsTr('crucible')
                    }

                    // a gold coin with its value under it. (ax, ay) -> (bx, by): its centre, in mockup px
                    component Moving: Item {
                        id: mv
                        property real size: 40
                        property string value
                        property int at: 0           // the step it belongs to
                        property real ax; property real ay
                        property real bx; property real by
                        property real from           // when it leaves, inside the step
                        property real hop: 26        // how high it flies
                        property bool beside: false  // the value on its left, not under it
                        readonly property real p: page.ease((scene.u - from) / 0.3)
                        width: size; height: size
                        visible: scene.step === at && opacity > 0
                        x: (ax + (bx - ax) * p) * scene.sx - size / 2
                        y: ay + (by - ay) * p - Math.sin(Math.PI * p) * hop - size / 2
                        Image { anchors.fill: parent; source: Qt.resolvedUrl('../../icons/eh_goldcoin.svg'); sourceSize.width: 120; sourceSize.height: 120 }
                        Txt {
                            // the drawing of the coin ends with an empty shadow: the value goes over it
                            x: mv.beside ? -width - 1 : (mv.size - width) / 2
                            y: mv.beside ? mv.size * 0.33 - height / 2 : mv.size * 0.7
                            wrapMode: Text.NoWrap
                            font.bold: true
                            color: S.wineDark
                            text: mv.value
                            opacity: mv.at === 2 ? page.clamp((mv.p - 0.8) / 0.2) : 1    // coming out: said on arrival
                        }
                    }
                    // going in: they fade into the melted gold
                    component GoesIn: Moving { at: 0; bx: scene.mx; by: scene.my; opacity: 1 - page.clamp((p - 0.85) / 0.15) }
                    // coming out: they grow out of it
                    component ComesOut: Moving { at: 2; ax: scene.mx; ay: scene.my; opacity: page.clamp(p * 6); scale: 0.5 + 0.5 * p }
                    GoesIn { size: 48; value: '€ 120'; ax: 30; ay: 86; from: 0.62 }
                    GoesIn { size: 38; value: '€ 50'; ax: 86; ay: 89; from: 0.3 }   // the nearest goes first: they never cross
                    // each one stops right by who gets it
                    ComesOut { size: 52; value: '€ 150'; bx: 281; by: 88; from: 0 }
                    ComesOut { size: 32; value: qsTr('€ 19.90'); bx: 42; by: 135; from: 0.12 }
                    ComesOut { size: 24; value: qsTr('€ 0.10'); bx: 271; by: 186; from: 0.3; hop: 8; beside: true }   // touching the pickaxe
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
                    Cap { id: c2; at: 1; text: qsTr('The crucible melts them together. The <b>miner</b> writes everything in the register.') }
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
                Txt { Layout.fillWidth: true; text: qsTr('The crucible, in Bitcoin, is called <b>blockchain transaction</b>. Each gold coin is called <b>UTXO</b>.') }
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
