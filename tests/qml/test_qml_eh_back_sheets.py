# Schȅi, 27/12: with the sheet "How much to pay the miner?" open, the first Android Back closed the page
# UNDER the sheet and the second one closed the whole app. Back goes to the popup with the focus.
import os
from unittest import TestCase

from electrum.gui.qml import qeapp

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')


def _read(*p):
    with open(os.path.join(COMP, *p), encoding='utf-8') as f:
        return f.read()


class TestBackOnSheets(TestCase):

    def test_sheets_and_boxes_take_the_focus(self):
        for p in (('controls', 'EhBottomSheet.qml'), ('EhAskDialog.qml',), ('EhHeirDotTip.qml',)):
            s = _read(*p)
            i = s.index('closePolicy:')
            self.assertIn('focus: true', s[max(0, i - 250):i], p)

    def test_the_steps_box_leaves_the_keyboard_alone(self):
        # with the focus, the keyboard of the heir's name closed and came back by itself
        s = _read('controls', 'EhStepsBar.qml')
        s = s[s.index('id: bubble'):]
        self.assertIn('focus: false', s)
        self.assertNotIn('focus: true', s)
        self.assertIn('function answer(yes) { close() }', s)
        self.assertIn('app._ehAsks.push(bubble)', s)
        self.assertIn('onAboutToHide: _forget()', s)

    def test_an_error_never_closes_the_app(self):
        s = _read('main.qml')
        i = s.index('onClosing: (close) => {')
        body = s[i:i + 1400]
        self.assertIn("typeof _ehAsks[_ehAsks.length - 1].answer !== 'function'", body)
        self.assertLess(body.index('close.accepted = false'), body.index('.answer(false)'))

    def test_the_amount_is_not_split_on_the_pin_page(self):
        s = _read('EhInvoiceDialog.qml')
        i = s.index("qsTr('Type the PIN to send %1')")
        self.assertIn("ehMoney(dialog.reviewAmount).replace(/ /g, '\\u00a0')", s[i:i + 140])
