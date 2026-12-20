# Easy Heirs (schȅi), owner 19-20/12/2026: the QML side of the free offer («Ti piace Schȅi?»).
# The rules and the addresses are in electrum/eh_donate.py (pure logic). This only keeps the
# small memory in the app config (first start with this version, last time asked, «never») and
# gives QML the proposals. It sends nothing and signs nothing: «Continua» builds a normal
# bitcoin: link that goes through the same path as a scanned QR (review, two bars, countdown).
import time

from PyQt6.QtCore import QObject, pyqtProperty, pyqtSignal, pyqtSlot

from electrum import eh_donate as D


class QEEhDonate(QObject):
    """Exposed to QML as EhDonate. Config keys: eh_don_first (UNIX seconds of the first start
    of this version), eh_don_last (when the sheet was last shown), eh_opt_don_never (the
    switch «Ricordamelo ogni 3 mesi» stores the opposite, as the update switch does)."""

    changed = pyqtSignal()

    def __init__(self, config, parent=None):
        super().__init__(parent)
        self.config = config
        self._super = False      # the payment started now is the 100 € one
        self._sats = 0           # ... and its amount (to know it is the one that left)
        if not self._first():
            self._set('don_first', int(time.time()))

    def _get(self, key, default=None):
        v = self.config.get('eh_' + key, None)
        return default if v is None else v

    def _set(self, key, value):
        self.config.set_key('eh_' + key, value)

    def _first(self) -> float:
        try:
            return float(self._get('don_first', 0) or 0)
        except (TypeError, ValueError):
            return 0.0

    def _last(self) -> float:
        try:
            return float(self._get('don_last', 0) or 0)
        except (TypeError, ValueError):
            return 0.0

    @pyqtProperty(str, constant=True)
    def payee(self) -> str:
        return D.PAYEE

    @pyqtProperty(str, constant=True)
    def address(self) -> str:
        return D.address_for() or ''

    @pyqtProperty(bool, constant=True)
    def available(self) -> bool:
        """False when the list of this version has ended: no button, no questions."""
        return D.address_for() is not None

    @pyqtProperty(bool, notify=changed)
    def never(self) -> bool:
        return self._get('opt_don_never') is True

    @pyqtSlot(bool, result=bool)
    def shouldAsk(self, online: bool) -> bool:
        return D.should_ask(time.time(), self._first(), self._last(), self.never, online, self.address)

    @pyqtSlot()
    def markAsked(self):
        self._set('don_last', int(time.time()))

    @pyqtSlot()
    def setNever(self):
        self._set('opt_don_never', True)
        self.changed.emit()

    @pyqtSlot()
    def refresh(self):
        """The About switch changed."""
        self.changed.emit()

    @pyqtSlot(float, int, result='QVariantList')
    def proposals(self, sats_per_unit: float, mult: int):
        """[{sats, amount, super}] for the six buttons; [] when the rate is not known."""
        p = D.proposals(sats_per_unit, mult or 1)
        if not p:
            return []
        return [{'sats': s, 'amount': a, 'super': D.is_super(a, mult or 1)} for s, a in p]

    @pyqtSlot(float, bool, result=str)
    def link(self, sats: float, is_super: bool) -> str:
        """The bitcoin: link of the offer ('' if there is no address or no amount). Remembers
        whether it is the Superdonatore one, for the thank-you line."""
        if sats <= 0 or not self.address:
            return ''
        self._super = bool(is_super)
        self._sats = int(sats)
        return D.bip21(self.address, sats)

    @pyqtSlot(str, result=bool)
    def isOffer(self, address: str) -> bool:
        """True for an address of the list: the review screen then shows the name of the payee."""
        return D.is_donation_address(address)

    @pyqtSlot(str, float, result=str)
    def thanksKind(self, address: str, sats: float) -> str:
        """For the «Sent!» screen: '' (not an offer), 'thanks', or 'super' (the 100 € button
        started this very payment: same address, same amount)."""
        if not D.is_donation_address(address):
            return ''
        return 'super' if (self._super and int(sats) == self._sats) else 'thanks'
