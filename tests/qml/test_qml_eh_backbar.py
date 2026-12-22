# Schȅi back link (owner 17/12): on every page that scrolls it is BIG and FIXED at the top (EhBackBar,
# outside the Flickable, one opaque strip with the hills). A back link inside a Flickable scrolls away.
# Pages whose top is already fixed (header outside any scrolling part) keep the plain EhBackLink.
import glob
import os
import re
from unittest import TestCase

from electrum.gui.qml import qeapp

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')
# header already fixed: the ColumnLayout of the page does not scroll, only a list below it does
FIXED_ALREADY = {'EhCashPage', 'EhCoinPickerDialog', 'EhCoinsPage', 'EhMovements', 'EhPocketsPage'}


def _src(name):
    return open(os.path.join(COMP, name + '.qml'), encoding='utf-8').read()


def _pages():
    return sorted(os.path.basename(p)[:-4] for p in glob.glob(os.path.join(COMP, 'Eh*.qml')))


class TestBackBarFixed(TestCase):

    def test_back_link_never_scrolls(self):
        # an EhBackLink may only be in a page whose top is fixed, or be a small link in the middle of
        # a page ("Prefer to write the numbers?"), never the back link of a scrolling page
        bad = []
        for name in _pages():
            src = _src(name)
            for m in re.finditer(r'EhBackLink \{(.*?)\n?\s*\}', src, re.S):
                small = 'Prefer to write the numbers' in m.group(1)
                if name not in FIXED_ALREADY and not small:
                    bad.append(name)
        self.assertEqual([], bad)

    def test_bar_outside_the_flickable(self):
        # the bar comes before the first Flickable of the page (so it is never inside it)
        found = 0
        for name in _pages():
            src = _src(name)
            if 'EhBackBar {' not in src:
                continue
            found += 1
            self.assertIn('Flickable {', src, name)
            self.assertLess(src.index('EhBackBar {'), src.index('Flickable {'), name)
            # and the column under it keeps the room of the header
            self.assertIn('bar.spacerHeight(parent.spacing)', src, name)
        self.assertGreaterEqual(found, 33)

    def test_tap_on_the_bar_stops_there(self):
        # 22/12: a tap on "Back" must not reach the row scrolled under the bar
        bar = open(os.path.join(COMP, 'controls', 'EhBackBar.qml'), encoding='utf-8').read()
        area = bar.index('MouseArea { anchors.fill: parent }')
        self.assertLess(area, bar.index('id: holder'))
        self.assertLess(area, bar.index('id: link'))
        self.assertIn('gesturePolicy: TapHandler.ReleaseWithinBounds', bar)

    def test_bar_look(self):
        bar = open(os.path.join(COMP, 'controls', 'EhBackBar.qml'), encoding='utf-8').read()
        self.assertIn('font.pixelSize: app.ehFsStrong * 1.15', bar)
        self.assertIn('z: 10', bar)
        self.assertIn('height: 3', bar)
        link = open(os.path.join(COMP, 'controls', 'EhBackLink.qml'), encoding='utf-8').read()
        self.assertIn('font.pixelSize: app.ehFsStrong * 1.15', link)
