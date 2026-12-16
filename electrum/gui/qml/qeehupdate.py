# Easy Heirs (schȅi), owner 17/12/2026: the app says which Schȅi version it is and tells when a
# newer one is out. At most once a day it asks GitHub ONLY the number of the latest release; it
# never downloads or installs anything. The link to the download page is written here in the app
# (EH_SCHEI_PAGE), never taken from the answer: a fake answer can only show a wrong number, it
# cannot send the person to a fake site.
import asyncio
import json
import re
import time
from typing import Optional, Tuple

from PyQt6.QtCore import QObject, pyqtProperty, pyqtSignal, pyqtSlot

from electrum.logging import get_logger
from electrum.network import Network
from electrum.util import get_asyncio_loop

from .eh_version import SCHEI_VERSION

EH_RELEASES_API = 'https://api.github.com/repos/ManX-SAFE21/schei-wallet/releases/latest'
EH_SCHEI_PAGE = 'https://safe21.io/schei'
CHECK_EVERY = 24 * 3600      # seconds between two questions to GitHub
LATER_FOR = 24 * 3600        # "Later" hides the home notice for one day
MAX_ANSWER = 64 * 1024       # the answer is a small JSON; anything bigger is refused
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


def tag_from_answer(body: bytes) -> Optional[str]:
    """The release number in GitHub's answer ('1.0.4'), or None if it is not a plain release."""
    if not body or len(body) > MAX_ANSWER:
        return None
    try:
        data = json.loads(body)
    except ValueError:
        return None
    if not isinstance(data, dict) or data.get('draft') or data.get('prerelease'):
        return None
    v = parse_version(data.get('tag_name'))
    return '%d.%d.%d' % v if v else None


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
        """True only when an answer came and no newer version is out (for the green dot)."""
        return self._enabled() and bool(self._get('upd_checked', 0)) and not self.newer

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
        if time.time() - float(self._get('upd_checked', 0) or 0) < CHECK_EVERY:
            return
        if Network.get_instance() is None:
            return
        self._busy = True
        asyncio.run_coroutine_threadsafe(self._ask(), get_asyncio_loop())

    async def _ask(self):
        try:
            async def on_finish(resp):
                resp.raise_for_status()
                return await resp.content.read(MAX_ANSWER + 1)
            body = await Network.async_send_http_on_proxy(
                'get', EH_RELEASES_API, headers={'Accept': 'application/vnd.github+json'},
                on_finish=on_finish, timeout=TIMEOUT)
            tag = tag_from_answer(body)
            if tag:
                self._set('upd_latest', tag)
            self._set('upd_checked', int(time.time()))
            _logger.info(f'latest Schȅi release: {tag}, this one: {SCHEI_VERSION}')
        except Exception as e:
            # no internet, GitHub down: try again at the next opening
            _logger.info(f'update check failed: {e!r}')
        finally:
            self._busy = False
            self.changed.emit()
