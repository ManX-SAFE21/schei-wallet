"""Schȅi, owner 17/12/2026: own version number and the "new version" notice (qeehupdate)."""
import asyncio
import os
import time
import unittest
from unittest import mock

from aiohttp import web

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


def ask(status, location=None, body=''):
    """ask_latest() against a small local server that answers like this."""
    async def handler(request):
        return web.Response(status=status, text=body, headers={'Location': location} if location else {})

    async def go():
        app = web.Application()
        app.router.add_get('/latest', handler)
        runner = web.AppRunner(app)
        await runner.setup()
        try:
            site = web.TCPSite(runner, '127.0.0.1', 0)
            await site.start()
            port = site._server.sockets[0].getsockname()[1]
            return await U.ask_latest(url=f'http://127.0.0.1:{port}/latest')
        finally:
            await runner.cleanup()
    return asyncio.run(go())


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
        self.assertEqual(U.tag_from_location(U.EH_TAG_PREFIX + 'v1.0.4'), '1.0.4')

    def test_refused(self):
        for bad in (None, '', 'v1.0.4', U.EH_TAG_PREFIX, U.EH_TAG_PREFIX + 'v1.0.4-prova',
                    U.EH_TAG_PREFIX + 'testnet4', U.EH_TAG_PREFIX + 'v1.0.4/x',
                    'https://github.com/login', 'https://evil.example/releases/tag/v9.9.9',
                    'https://github.com/other/schei-wallet/releases/tag/v9.9.9'):
            self.assertIsNone(U.tag_from_location(bad), bad)

    def test_ask(self):
        self.assertEqual(ask(302, U.EH_TAG_PREFIX + 'v1.0.6'), '1.0.6')

    def test_ask_without_a_number_is_a_failure(self):
        for status, location in ((403, None), (429, None), (500, None), (200, None),
                                 (302, 'https://github.com/login'),
                                 (200, U.EH_TAG_PREFIX + 'v9.9.9')):
            with self.assertRaises(ValueError):
                ask(status, location, body='x' * 100_000)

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

    def _asks(self, **kv) -> bool:
        def start(coro, loop):
            coro.close()
        with mock.patch.object(U.Network, 'get_instance', return_value=mock.Mock()), \
                mock.patch.object(U, 'get_asyncio_loop'), \
                mock.patch.object(U.asyncio, 'run_coroutine_threadsafe', side_effect=start) as run:
            U.QEEhUpdate(FakeConfig(**kv)).check()
        return run.called

    def test_asks_at_most_once_a_day(self):
        now = int(time.time())
        self.assertFalse(self._asks(upd_latest='1.0.6', upd_checked=now - 3600))
        self.assertTrue(self._asks(upd_latest='1.0.6', upd_checked=now - U.CHECK_EVERY - 1))
        self.assertTrue(self._asks())

    def test_checked_without_a_number_does_not_count(self):
        # what 1.0.4-1.0.6 wrote after reading half an answer (26/12/2026)
        now = int(time.time())
        self.assertTrue(self._asks(upd_checked=now))
        self.assertFalse(U.QEEhUpdate(FakeConfig(upd_checked=now)).upToDate)

    def test_clock_that_was_ahead(self):
        self.assertTrue(self._asks(upd_latest='1.0.6', upd_checked=int(time.time()) + 10 ** 8))

    def test_old_answer_no_green_dot(self):
        up = U.QEEhUpdate(FakeConfig(upd_latest=SCHEI_VERSION, upd_checked=int(time.time()) - U.FRESH_FOR - 1))
        self.assertFalse(up.upToDate)

    def test_only_a_number_is_noted(self):
        for result, latest in ((ValueError('no number'), None), ('1.0.6', '1.0.6')):
            cfg = FakeConfig()
            up = U.QEEhUpdate(cfg)
            up._busy = True
            with mock.patch.object(U, 'ask_latest', side_effect=[result]), \
                    mock.patch.object(U.Network, 'get_instance', return_value=None):
                asyncio.run(up._ask())
            self.assertEqual(cfg.d.get('eh_upd_latest'), latest)
            self.assertEqual('eh_upd_checked' in cfg.d, latest is not None)
            self.assertFalse(up._busy)


if __name__ == '__main__':
    unittest.main()
