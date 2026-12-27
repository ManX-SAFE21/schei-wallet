// Easy Heirs (schȅi): "Hai dimenticato il PIN?" (third review). The 12 words of THIS wallet
// prove who you are: if they match, a new PIN is chosen (EhChangePinDialog without the old PIN).
// Same words area and keyboard as the restore page (WCEasyHaveSeed.qml).
// "Bottega" (WP6): parchment page, back link, Fraunces title, the same tiles and keys as there;
// the page scrolls when the phone is short.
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
    Material.foreground: '#2a2220'
    Material.accent: '#5e1a33'
    width: parent.width
    height: parent.height
    padding: 0
    topPadding: 0
    header: null
    needsSystemBarPadding: false
    background: Rectangle { color: S.parch }
    Binding { target: AppController; property: 'secureWindow'; value: true; when: root.visible }

    property string seedText: ''
    property string hint: ''
    readonly property var tokens: seedText === '' ? [] : seedText.replace(/ +$/, '').split(' ')
    readonly property bool typing: seedText !== '' && seedText.slice(-1) !== ' '
    readonly property string fragment: typing ? (tokens[tokens.length - 1] || '') : ''
    readonly property int doneWords: typing ? tokens.length - 1 : tokens.length
    readonly property var suggestions: fragment.length >= 1 ? bitcoin.mnemonicsFor(fragment).slice(0, 3) : []
    readonly property bool ready: !typing && [12, 15, 18, 21, 24].indexOf(doneWords) >= 0

    function setText(t) { seedText = t; hint = '' }
    function key(ch) { if (doneWords >= 24 && !typing) return; setText(seedText + ch) }
    function backspace() { if (seedText.length > 0) setText(seedText.slice(0, -1)) }
    function pick(word) { var t = tokens.slice(0, doneWords); t.push(word); setText(t.join(' ') + ' ') }
    function isWord(w) { return bitcoin.mnemonicsFor(w).indexOf(w) >= 0 }
    function check() {
        if (Daemon.currentWallet.ehSeedMatches(seedText.trim())) {
            Config.ehSet('pin_fails', 0)
            Config.ehSet('pin_lock_mono', 0)
            app.ehChangePinDialog.createObject(app, { phase: 'new' }).open()
            root.doAccept()
        } else {
            hint = qsTr('These words are not the ones of this wallet. Check them one by one.')
            AppController.haptic()
        }
    }
    Bitcoin { id: bitcoin }

    EhBackBar {
        id: bar
        title: qsTr('Forgot the PIN?')
        onClicked: root.doReject()
    }

    Flickable {
        id: ehFlick
        EhScrollHint { flickable: ehFlick }
        anchors.fill: parent
        anchors.bottomMargin: app.navigationBarHeight   // nothing under the Android keys
        contentHeight: ehCol.height
        boundsBehavior: Flickable.StopAtBounds
        clip: true
    ColumnLayout {
        id: ehCol
        x: 16
        width: ehFlick.width - 32
        height: Math.max(implicitHeight, ehFlick.height)
        spacing: 8

        Item { Layout.preferredHeight: bar.spacerHeight(parent.spacing) }
        EhTitle { visible: !bar.titleInRow; text: bar.title }
        Label {
            Layout.fillWidth: true
            text: qsTr('Write the <b>words</b> (SEED) of this wallet, the ones on the paper. If they are right, you choose a new PIN.')
            textFormat: Text.StyledText
            wrapMode: Text.WordWrap
            color: S.ink
            font.family: BodyFont ? BodyFont : font.family
            font.pixelSize: app.ehFsText
            lineHeight: 1.15
        }

        // ---- the words, one by one with their number ----
        EhWordTiles {
            tokens: root.tokens
            typing: root.typing
            error: root.hint !== ''
            isWord: root.isWord
        }

        EhInfoBox {
            visible: root.hint !== ''
            kind: 'danger'
            text: '<b>' + root.hint + '</b>'
        }

        // ---- big suggestions ----
        // paper keys, 48 high; the first (best) one has a wine border
        EhWordSuggestions { suggestions: root.suggestions; onPicked: (word) => root.pick(word) }

        // ---- the keyboard: QWERTY like the phone (owner 17/11), shared control ----
        EhLetterKeyboard {
            Layout.fillWidth: true
            Layout.preferredHeight: implicitHeight
            onLetter: (ch) => root.key(ch)
            onDeleteOne: root.backspace()
            onDeleteAll: root.setText('')
        }

        EhStitchButton {
            Layout.bottomMargin: 14
            enabled: root.ready
            kind: 'wine'
            // 12 or 24 words: count to 12, then to 24
            readonly property int target: root.doneWords <= 12 ? 12 : 24   // 15, 18, 21 are accepted too (ready), but rare
            text: enabled ? qsTr('Next') : qsTr('Next (%1 of %2)').arg(Math.min(root.doneWords, target)).arg(target)
            endIcon: 'next'
            onClicked: root.check()
        }
    }
    }
}
