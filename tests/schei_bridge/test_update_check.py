"""Schȅi, owner 17/12/2026: own version number and the "new version" notice (qeehupdate)."""
import json
import os
import time
import unittest

from electrum.gui.qml import qeehupdate as U
from electrum.gui.qml.eh_version import SCHEI_VERSION

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


class FakeConfig:
    def __init__(self, **kv):
        self.d = {'eh_' + k: v for k, v in kv.items()}

    def get(self, key, default=None):
        return self.d.get(key, default)

    def set_key(self, key, value):
        self.d[key] = value


def answer(tag, **extra):
    return json.dumps(dict({'tag_name': tag, 'draft': False, 'prerelease': False}, **extra)).encode()


class TestVersion(unittest.TestCase):

    def test_same_as_build_file(self):
        with open(os.path.join(ROOT, 'contrib', 'android', 'SCHEI_VERSION')) as f:
            self.assertEqual(SCHEI_VERSION, f.read().strip())

    def test_parse(self):
        self.assertEqual(U.parse_version('v1.0.4'), (1, 0, 4))
        self.assertEqual(U.parse_version('1.10.0'), (1, 10, 0))
        for bad in ('', 'v1.0', '1.0.4-rc1', 'latest', None, 104, 'v1.0.4\nx'):
            self.assertIsNone(U.parse_version(bad), bad)

    def test_newer_compares_numbers_not_text(self):
        self.assertTrue(U.is_newer('1.0.10', '1.0.9'))
        self.assertTrue(U.is_newer('v2.0.0', '1.9.9'))
        self.assertFalse(U.is_newer('1.0.3', '1.0.3'))
        self.assertFalse(U.is_newer('1.0.2', '1.0.3'))
        self.assertFalse(U.is_newer('rubbish', '1.0.3'))


class TestAnswer(unittest.TestCase):

    def test_plain_release(self):
        self.assertEqual(U.tag_from_answer(answer('v1.0.4')), '1.0.4')

    def test_refused(self):
        self.assertIsNone(U.tag_from_answer(answer('v1.0.4', draft=True)))
        self.assertIsNone(U.tag_from_answer(answer('v1.0.4', prerelease=True)))
        self.assertIsNone(U.tag_from_answer(answer('v1.0.4-prova')))
        self.assertIsNone(U.tag_from_answer(b'not json'))
        self.assertIsNone(U.tag_from_answer(b'[1, 2]'))
        self.assertIsNone(U.tag_from_answer(b''))
        self.assertIsNone(U.tag_from_answer(answer('v1.0.4', body='x' * U.MAX_ANSWER)))

    def test_link_never_from_the_answer(self):
        # a fake answer can only bring a number: the page opened is the one written in the app
        self.assertEqual(U.EH_SCHEI_PAGE, 'https://safe21.io/schei')
        up = U.QEEhUpdate(FakeConfig(upd_latest='9.9.9', upd_checked=1))
        self.assertEqual(up.page, 'https://safe21.io/schei')


class TestState(unittest.TestCase):

    def test_nothing_known_yet(self):
        up = U.QEEhUpdate(FakeConfig())
        self.assertEqual(up.current, SCHEI_VERSION)
        self.assertEqual(up.latest, '')
        self.assertFalse(up.newer)
        self.assertFalse(up.upToDate)     # no green dot before an answer
        self.assertFalse(up.showNotice)

    def test_up_to_date(self):
        up = U.QEEhUpdate(FakeConfig(upd_latest=SCHEI_VERSION, upd_checked=int(time.time())))
        self.assertTrue(up.upToDate)
        self.assertFalse(up.newer)

    def test_newer_out_and_later(self):
        cfg = FakeConfig(upd_latest='99.0.0', upd_checked=int(time.time()))
        up = U.QEEhUpdate(cfg)
        self.assertEqual(up.latest, '99.0.0')
        self.assertTrue(up.newer)
        self.assertFalse(up.upToDate)
        self.assertTrue(up.showNotice)
        up.later()
        self.assertFalse(up.showNotice)   # hidden on the home for a day
        self.assertTrue(up.newer)         # still said in Information and help
        cfg.d['eh_upd_later'] = int(time.time()) - 1
        self.assertTrue(up.showNotice)

    def test_switch_off_hides_everything_and_never_asks(self):
        cfg = FakeConfig(upd_latest='99.0.0', upd_checked=1, opt_no_upd=True)
        up = U.QEEhUpdate(cfg)
        self.assertFalse(up.newer)
        self.assertFalse(up.upToDate)
        self.assertFalse(up.showNotice)
        up.check()
        self.assertFalse(up._busy)

    def test_asks_at_most_once_a_day(self):
        up = U.QEEhUpdate(FakeConfig(upd_checked=int(time.time())))
        up.check()
        self.assertFalse(up._busy)


if __name__ == '__main__':
    unittest.main()
