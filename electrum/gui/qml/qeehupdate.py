# Easy Heirs (schȅi), owner 17/12/2026: the app says which Schȅi version it is and tells when a
# newer one is out. At most once a day it asks GitHub ONLY the number of the latest release; it
# never downloads or installs anything. The link to the download page is written here in the app
# (EH_SCHEI_PAGE), never taken from the answer: a fake answer can only show a wrong number, it
# cannot send the person to a fake site.
#
# 26/12/2026: it asks the ordinary page ".../releases/latest", which answers with one line, the
# address of the latest release (drafts and prereleases are never "latest"). Before, it read the
# JSON of api.github.com: that came in pieces and often only the first was read (no number, but
# noted as checked for a day), and GitHub refuses it after 60 questions an hour per connection.
import asyncio
import re
import time
from typing import Optional, Tuple

from PyQt6.QtCore import QObject, pyqtProperty, pyqtSignal, pyqtSlot

from electrum.logging import get_logger
from electrum.network import Network
from electrum.util import get_asyncio_loop, make_aiohttp_session

from .eh_version import SCHEI_VERSION

EH_LATEST_PAGE = 'https://github.com/ManX-SAFE21/schei-wallet/releases/latest'
EH_TAG_PREFIX = 'https://github.com/ManX-SAFE21/schei-wallet/releases/tag/'
EH_SCHEI_PAGE = 'https://safe21.io/schei'
CHECK_EVERY = 24 * 3600      # seconds between two questions to GitHub
LATER_FOR = 24 * 3600        # "Later" hides the home notice for one day
FRESH_FOR = 3 * 24 * 3600    # after so long without an answer "it is the latest" is no longer said
TIMEOUT = 20                 # seconds

_logger = get_logger(__name__)


def parse_version(text) -> Optional[Tuple[int, int, int]]:
    """'v1.0.4' or '1.0.4' -> (1, 0, 4); anything else -> None."""
    if not isinstance(text, str):
        return None
    m = re.fullmatch(r'v?(\d{1,3})\.(\d{1,3})\.(\d{1,3})', text.strip())
    return tuple(int(x) for x in m.groups()) if m else None


def is_newer(latest, current) -> bool:
    a, b = parse_version(latest), parse_version(current)
    return a is not None and b is not None and a > b


def tag_from_location(location) -> Optional[str]:
    """The release number in the address GitHub points to ('1.0.4'), or None if it is not ours."""
    if not isinstance(location, str) or not location.startswith(EH_TAG_PREFIX):
        return None
    v = parse_version(location[len(EH_TAG_PREFIX):])
    return '%d.%d.%d' % v if v else None


async def ask_latest(proxy=None, url: str = EH_LATEST_PAGE) -> str:
    """Asks the number of the latest release. Raises if there is no clear answer."""
    async with make_aiohttp_session(proxy, timeout=TIMEOUT) as session:
        async with session.get(url, allow_redirects=False) as resp:
            tag = tag_from_location(resp.headers.get('Location')) if resp.status in (301, 302, 303, 307, 308) else None
            if tag is None:
                raise ValueError(f'no release number in the answer (status {resp.status})')
            return tag


class QEEhUpdate(QObject):
    """Exposed to QML as EhUpdate. Stores in the config: eh_upd_checked (time of the last
    answer), eh_upd_latest (the number found), eh_upd_later (until when the home notice hides)."""

    changed = pyqtSignal()

    def __init__(self, config, parent=None):
        super().__init__(parent)
        self.config = config
        self._busy = False

    def _get(self, key, default=None):
        v = self.config.get('eh_' + key, None)
        return default if v is None else v

    def _set(self, key, value):
        self.config.set_key('eh_' + key, value)

    def _enabled(self) -> bool:
        # the Settings switch stores the opposite (opt_no_upd), off = checking is on
        return self._get('opt_no_upd') is not True

    def _answered_within(self, seconds) -> bool:
        """A number is known and was asked less than `seconds` ago (a time in the future = no)."""
        if parse_version(self._get('upd_latest', '')) is None:
            return False
        return 0 <= time.time() - float(self._get('upd_checked', 0) or 0) < seconds

    @pyqtProperty(str, constant=True)
    def current(self) -> str:
        return SCHEI_VERSION

    @pyqtProperty(str, constant=True)
    def page(self) -> str:
        return EH_SCHEI_PAGE

    @pyqtProperty(str, notify=changed)
    def latest(self) -> str:
        v = self._get('upd_latest', '')
        return v if self._enabled() and is_newer(v, SCHEI_VERSION) else ''

    @pyqtProperty(bool, notify=changed)
    def newer(self) -> bool:
        return self.latest != ''

    @pyqtProperty(bool, notify=changed)
    def upToDate(self) -> bool:
        """True only when an answer came not long ago and no newer version is out (green dot)."""
        return self._enabled() and self._answered_within(FRESH_FOR) and not self.newer

    @pyqtProperty(bool, notify=changed)
    def showNotice(self) -> bool:
        return self.newer and time.time() >= float(self._get('upd_later', 0) or 0)

    @pyqtSlot()
    def later(self):
        self._set('upd_later', int(time.time() + LATER_FOR))
        self.changed.emit()

    @pyqtSlot()
    def refresh(self):
        """The Settings switch changed: show or hide what is already known, ask if needed."""
        self.changed.emit()
        self.check()

    @pyqtSlot()
    def check(self):
        """Ask GitHub, at most once every CHECK_EVERY, only if the option is on."""
        if not self._enabled() or self._busy:
            return
        if self._answered_within(CHECK_EVERY):
            return
        if Network.get_instance() is None:
            return
        self._busy = True
        asyncio.run_coroutine_threadsafe(self._ask(), get_asyncio_loop())

    async def _ask(self):
        try:
            network = Network.get_instance()
            tag = await ask_latest(network.proxy if network else None)
            self._set('upd_latest', tag)
            self._set('upd_checked', int(time.time()))
            _logger.info(f'latest Schȅi release: {tag}, this one: {SCHEI_VERSION}')
        except Exception as e:
            # no internet, GitHub down, no number: nothing is noted, the home asks again in 10 minutes
            _logger.info(f'update check failed: {e!r}')
        finally:
            self._busy = False
            self.changed.emit()
