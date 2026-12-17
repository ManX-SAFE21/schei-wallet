# Schȅi (owner 17/12): the payment countdown ring + number is big, centred by the digit's ink, and a tap on
# it cancels exactly like the Cancel button; the ring is drawn from its size, not from fixed numbers.
import os
import re
from unittest import TestCase

from electrum.gui.qml import qeapp

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')


class TestCountdownTap(TestCase):

    def _block(self):
        s = open(os.path.join(COMP, 'EhInvoiceDialog.qml'), encoding='utf-8').read()
        a = s.index('id: ringBlock')
        return s[a:s.index("qsTr('Until zero", a)]

    def test_tap_on_ring_cancels_guarded(self):
        b = self._block()
        self.assertRegex(b, r'MouseArea \{[^}]*anchors\.fill: parent[^}]*onClicked: if \(dialog\.countdown >= 0\) dialog\.cancelCountdown\(\)')
        self.assertIn("qsTr('Tap the number to cancel')", b)

    def test_ring_is_not_hard_coded(self):
        b = self._block()
        self.assertNotRegex(b, r'arc\(\s*\d')
        self.assertIn('width / 2', b)
        self.assertIn('height / 2', b)

    def test_number_is_big_and_centred_by_its_ink(self):
        b = self._block()
        self.assertIn('app.ehFsFigure * 2.6', b)
        self.assertIn('tightBoundingRect', b)
        self.assertNotIn('anchors.centerIn', b)
