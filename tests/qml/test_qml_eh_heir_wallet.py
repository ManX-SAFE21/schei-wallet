# Schȅi, owner 17/11 (controllo-mainnet M1): right after switching wallet the bridge still holds the
# inheritance state of the previous wallet. Every inheritance page must use the state ONLY when it
# belongs to the wallet open (state['wallet']), never the raw bal.state.
import glob
import os
import re
from unittest import TestCase

from electrum.gui.qml import qeapp

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')


def _read(*p):
    return open(os.path.join(COMP, *p), encoding='utf-8').read()


def _body(src, start, end):
    return src[src.index(start):src.index(end, src.index(start))]


class TestHeirStateOnlyOfTheWalletOpen(TestCase):

    def test_state_helper_checks_the_wallet(self):
        body = _body(_read('main.qml'), 'function ehHeirState(b)', '\n    }\n')
        self.assertIn('b.state.wallet === Daemon.currentWallet.name ? b.state : ({})', body)
        self.assertIn('!Daemon.currentWallet) return ({})', body)

    def test_no_heir_page_reads_the_raw_state(self):
        pages = sorted(glob.glob(os.path.join(COMP, 'EhHeir*.qml')))
        self.assertGreaterEqual(len(pages), 10)
        for p in pages:
            s = open(p, encoding='utf-8').read()
            self.assertIsNone(re.search(r'\bbal\.state\b', s), os.path.basename(p))
            if 'property var st:' in s:
                self.assertIn('readonly property var st: app.ehHeirState(bal)', s, os.path.basename(p))

    def test_main_reads_raw_state_only_where_the_wallet_is_checked(self):
        m = _read('main.qml')
        lines = [ln for ln in m.split('\n') if re.search(r'\bb\.state\b', ln)]
        allowed = ('function ehHeirState', 'if (!b || !b.state || !Daemon.currentWallet)',
                   'return b.state.wallet === Daemon.currentWallet.name', 'var s = b.state')
        for ln in lines:
            self.assertTrue(any(a in ln for a in allowed), ln)
        # ehHeirDecide is the one raw reader: it must compare s.wallet with the wallet open
        body = _body(m, 'function ehHeirDecide', '\n    }\n')
        self.assertIn('var s = b.state', body)
        self.assertRegex(body, r's\.wallet\s*!==?\s*Daemon\.currentWallet\.name|s\.wallet\s*===?\s*Daemon\.currentWallet\.name')

    def test_open_page_uses_the_checked_state(self):
        self.assertIn("var ph = ehHeirState(b).phase || 'none'", _read('main.qml'))

    def test_delete_heirs_later_only_on_the_same_wallet(self):
        m = _read('main.qml')
        self.assertIn("_ehHeirDropWallet = Daemon.currentWallet ? Daemon.currentWallet.name : ''", m)
        body = _body(m, 'function _ehHeirDropNext', '\n    }\n')
        self.assertIn('Daemon.currentWallet.name !== _ehHeirDropWallet) return', body)
        self.assertIn('var s = ehHeirState(b)', body)

    def test_settings_check_the_wallet(self):
        self.assertIn('bal.state.wallet === Daemon.currentWallet.name ? bal.state : ({})', _read('EhSettings.qml'))


class TestHeirsChangedOutside(TestCase):
    # M2: the update sheet never says "You made a payment" when the people were changed

    def test_update_sheet_has_its_own_changed_text(self):
        u = _read('EhHeirUpdateSheet.qml')
        i = u.index("root.reason === 'changed'")
        self.assertLess(i, u.index("qsTr('You made a payment')"))
        # owner 18/11: the text says what can have changed (the heirs or a keeper)
        self.assertIn("qsTr('The envelope no longer matches what you chose: heirs, shares or keepers.')", u)
        # 22/12: never «a person you removed» when maybe nobody was removed
        self.assertNotIn('a person you removed', u)

    def test_update_sheet_unfinished_says_finish(self):
        u = _read('EhHeirUpdateSheet.qml')
        self.assertIn("root.finishing ? qsTr('Finish with the PIN') : qsTr('Update with the PIN')", u)
        self.assertIn('(root.st.delivery || 0) - (root.finishing ? 0 : 86400)', u)

    def test_update_only_with_shares_at_100(self):
        # 22/12: never ask the PIN for an update that would fail with 'percent'
        for name, page in (('EhHeirUpdateSheet.qml', 'root'), ('EhHeirStatusPage.qml', 'page')):
            s = _read(name)
            self.assertIn('badTotal: !noHeirs', s, name)
            self.assertIn("qsTr('%1 is still to be given", s, name)
            self.assertIn("qsTr('There is %1 too much", s, name)

        self.assertIn('.busy) && !root.badTotal', _read('EhHeirUpdateSheet.qml'))
        # 22/12: on the page the only button of that case opens the heirs, never the PIN
        s = _read('EhHeirStatusPage.qml')
        self.assertIn("if (todo === 'percent') app.stack.push(Qt.resolvedUrl('EhHeirWhoPage.qml'))", s)
        self.assertNotIn('bal.update()', s)

    def test_page_badge_says_the_truth(self):
        # owner 22/12: the page said «✓ Attiva» also after a payment or without heirs
        s = _read('EhHeirStatusPage.qml')
        self.assertIn("badgeKind: spent || noHeirs || keepersBad ? 'red'", s)
        self.assertIn("(todo !== '' || kst === 'low' ? 'yellow' : 'green')", s)
        # what there is to do comes before the dates, the heirs and the keepers
        order = [s.index(x) for x in ("page.todoTitle()", "qsTr('When it reaches the heirs')",
                                      "qsTr('Who receives')", "qsTr('Who keeps the inheritance envelope')")]
        self.assertEqual(sorted(order), order)
        # no delivery date that would not be true
        self.assertIn('visible: !page.foreign && !page.spent && !page.noHeirs', s)

    def test_cancel_is_a_button_with_its_box(self):
        # owner 22/12: «il tasto è poco visibile»; removing the heirs does not cancel anything
        s = _read('EhHeirStatusPage.qml')
        box = s[s.index('Don\'t want the inheritance any more?'):]
        self.assertIn('Removing the heirs is not enough', box)
        self.assertIn('EhStitchButton', box)
        self.assertIn("app._ehHeirOpenSheet('EhHeirCancelSheet.qml')", box)
        self.assertIn('visible: page.canCancel && !page.noHeirs', s)

    def test_updated_sheet_only_when_really_covered(self):
        s = _read('EhHeirUpdateSheet.qml')
        self.assertIn("app.ehHeirUpdatedNext = root.st.phase === 'active' || root.st.phase === 'due'", s)
        self.assertIn("app._ehHeirOpenSheet('EhHeirUpdatedSheet.qml')", _read('main.qml'))

    def test_percent_error_is_a_clear_sentence(self):
        body = _body(_read('main.qml'), 'function ehHeirErrorText', '\n    }\n')
        self.assertIn("if (code === 'percent') return qsTr(", body)
