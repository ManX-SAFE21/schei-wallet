# Schȅi 1.0.7 (owner 26/12): title on the row of the back link, «Ricevi» on one screen, the wait of the
# inheritance with the Bitcoin After Life logo that turns and then opens its green leaves.
import glob
import os
import re
from unittest import TestCase

from electrum import eh_strings
from electrum.gui.qml import qeapp

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')
SHEETS = ['EhHeirUpdateSheet', 'EhHeirAskSheet', 'EhHeirReplaceSheet', 'EhHeirCancelSheet', 'EhHeirCheckPage']


def _src(name):
    return open(os.path.join(COMP, name + '.qml'), encoding='utf-8').read()


class TestCompactTop(TestCase):

    def test_title_written_once(self):
        # a page gives its title to the bar; its own EhTitle only shows it when the row is too narrow
        for path in glob.glob(os.path.join(COMP, 'Eh*.qml')):
            src = open(path, encoding='utf-8').read()
            for ident in ('bar', 'back'):
                if f'text: {ident}.title' in src:
                    self.assertIn(f'!{ident}.titleInRow', src, path)

    def test_receive_small_buttons_not_tied_to_each_other(self):
        # a row shown "if one of its buttons is visible" never shows: they are hidden with it
        src = _src('EhReceiveDialog')
        self.assertIn('visible: !dialog.arrived && (canAsk || canList)', src)
        self.assertNotRegex(src, r'\w+Btn\.visible')

    def test_receive_qr_never_too_small(self):
        self.assertIn('Math.max(200, Math.min(', _src('EhReceiveDialog'))


class TestWaitBox(TestCase):

    def test_every_wait_uses_the_box(self):
        for name in SHEETS:
            self.assertIn('EhWaitBox {', _src(name), name)

    def test_leaves_only_after_success(self):
        # sent = true (the green leaves) is written in onDone, never in onFailed
        for name in SHEETS:
            src = _src(name)
            for m in re.finditer(r'\b(?:root|page)\.sent = true', src):
                before = src[:m.start()]
                self.assertGreater(before.rfind('function onDone'), before.rfind('function onFailed'), name)
        # a cancellation has no green leaves
        self.assertNotIn('sent = true', _src('EhHeirCancelSheet'))

    def test_update_leaves_only_if_the_envelope_covers_everything(self):
        self.assertIn('if (app.ehHeirUpdatedNext) root.sent = true', _src('EhHeirUpdateSheet'))

    def test_texts(self):
        for lang in ('it_IT', 'vec_IT'):
            for key in ('Wait, do not close Schȅi.', 'Done!', 'One moment…', 'YOUR ADDRESS', 'enlarge', 'Amount',
                        'Have whoever pays you scan this code.'):
                self.assertTrue(eh_strings.STRINGS[lang].get(key), (lang, key))
        self.assertEqual('Invio ai custodi…', eh_strings.STRINGS['it_IT']['I send it to the keepers…'])
