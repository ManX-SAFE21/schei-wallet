// Easy Heirs (schȅi): "Come funziona, con calma" (inheritance, from the Intro page): one text on the
// parchment, like a book (owner 17/12, preview testi-leggibili.html): short sentences, one idea
// each, gold diamond between the topics (the sealed envelope and its keepers, the period and the
// renewal, the money that stays yours, what happens on the date), yellow warning at the end.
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

    Rectangle { anchors.fill: parent; color: S.parch }

    // a paragraph of the text (book-like: roomy lines)
    component Para: Label {
        Layout.fillWidth: true
        textFormat: Text.StyledText
        wrapMode: Text.WordWrap
        color: S.ink
        font.family: BodyFont ? BodyFont : font.family
        font.pixelSize: app.ehFsStrong
        lineHeight: 1.45
    }

    EhBackBar {
        id: bar
        title: qsTr('How it works, calmly')
        titleIcon: 'eh_will.svg'
        onClicked: app.stack.pop()
    }

    Flickable {
        id: ehScroll
        EhScrollHint { flickable: ehScroll }
        anchors.fill: parent
        contentHeight: col.implicitHeight + 24
        clip: true
        ColumnLayout {
            id: col
            width: parent.width - 2 * S.margin
            x: S.margin
            spacing: S.gap

            Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }
            EhTitle { visible: !bar.titleInRow; text: bar.title; icon: bar.titleIcon }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                spacing: 14

                // the sealed envelope and its keepers
                Para { text: qsTr('Schȅi prepares the <b>inheritance envelope</b>.') }
                Para { text: qsTr('It is a sealed envelope with your bitcoin, for the people you chose.') }
                Para { text: qsTr('A copy of the envelope is kept by several <b>keepers</b> (Will Executor). They are computers that are always on.') }
                Para { text: qsTr('The keepers send the envelope only on the delivery date.') }
                Para { text: qsTr('Before that date nobody can send it. Even if someone tried, the Bitcoin nodes would refuse it.') }

                EhDiamondRule { Layout.topMargin: 0; Layout.bottomMargin: 0 }

                // the period and the renewal
                Para { text: qsTr('You choose how long from now to deliver the inheritance. You can choose:') }
                EhBullets {
                    Layout.topMargin: -6
                    items: [qsTr('1 year'), qsTr('2 years (we suggest this one)'), qsTr('3 years'), qsTr('5 years')]
                }
                Para { text: qsTr('When the delivery gets close, Schȅi asks you a question. It asks you every time you open it: <b>"Are you still here?"</b>') }
                Para { text: qsTr('An example. If you chose 2 years, the question starts when 1 year is left.') }
                Para { text: qsTr('If you say yes, the time starts again from the beginning. You have 2 more whole years, from that day.') }
                Para { text: qsTr('If you choose "Later", Schȅi asks you again the next time you open it.') }
                Para { text: qsTr('No alerts arrive on the phone. So <b>open it</b> now and then.') }
                Para { text: qsTr('The renewal costs a small network fee. It joins all the coins into one.') }
                Para { text: qsTr('In Settings › "When to remind you" you can make the question start later. That is, when this is left:') }
                EhBullets {
                    Layout.topMargin: -6
                    items: [qsTr('a third of the period'), qsTr('a quarter of the period')]
                }

                EhDiamondRule { Layout.topMargin: 0; Layout.bottomMargin: 0 }

                // the money that stays yours
                Para { text: qsTr('<b>Your money stays yours.</b> You receive and pay as always.') }
                Para { text: qsTr('If new money arrives, or you make a payment, Schȅi asks you to update the envelope.') }
                Para { text: qsTr('The PIN is enough. You pay nothing.') }

                EhDiamondRule { Layout.topMargin: 0; Layout.bottomMargin: 0 }

                // what happens on the date
                Para { text: qsTr('If you no longer answer, on the <b>delivery date</b> the keepers send the envelope.') }
                Para { text: qsTr('The heirs receive the bitcoin.') }
                Para { text: qsTr('Only then is one keeper paid, with a small part of the envelope.') }
            }

            // owner 17/11: the inheritance lives in the wallet of THIS device, not in the words: two
            // inheritances on the same words would not see each other
            EhInfoBox {
                kind: 'warn'
                Layout.topMargin: 6
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Para { text: qsTr('Use your words (SEED) on <b>one</b> phone or computer only.'); lineHeight: 1.4 }
                    Para { text: qsTr('Do not <b>ever</b> put them on more devices.'); lineHeight: 1.4 }
                    Para { text: qsTr('And make the inheritance in one place only.'); lineHeight: 1.4 }
                }
            }
        }
    }
}
