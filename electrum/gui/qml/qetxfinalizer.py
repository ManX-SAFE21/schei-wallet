import copy
from enum import IntEnum
import threading
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP
from typing import Optional, TYPE_CHECKING, Callable, Mapping, Sequence
from functools import partial

from PyQt6.QtCore import pyqtProperty, pyqtSignal, pyqtSlot, QObject, pyqtEnum, QVariant

from electrum.logging import get_logger
from electrum.i18n import _
from electrum import i18n as _eh_i18n
from electrum.bitcoin import DummyAddress
from electrum.transaction import PartialTxOutput, PartialTransaction, Transaction, TxOutpoint, PartialTxInput
from electrum.util import (
    NotEnoughFunds, profiler, quantize_feerate, UserFacingException, NoDynamicFeeEstimates, event_listener
)
from electrum.wallet import CannotBumpFee, CannotDoubleSpendTx, CannotCPFP, BumpFeeStrategy, sweep_preparations
from electrum import keystore
from electrum.plugin import run_hook
from electrum.fee_policy import FeePolicy, FeeMethod, FEE_RATIO_HIGH_WARNING
from electrum.network import NetworkException

from electrum.gui import messages
from electrum.gui.common_qt.util import QtEventListener, ignore_if_destroyed

from .qewallet import QEWallet
from .qetypes import QEAmount

if TYPE_CHECKING:
    from electrum.simple_config import SimpleConfig


# Easy Heirs (owner Q8, 16/11): when the servers give no fee estimate the wallet does not
# guess (no 150 sat/vB fallback): the user writes the fee by hand, in sat/vB, with one decimal.
EH_MANUAL_FEE_MIN = Decimal('0.1')     # sat/vB
EH_MANUAL_FEE_MAX = Decimal('1500')    # = FEERATE_MAX_DYNAMIC
EH_MANUAL_FEE_START = Decimal('2')
EH_MANUAL_FEE_SMALL_BELOW = Decimal('2')   # step 0.1 below 2 sat/vB, 1 from 2 up


def eh_parse_feerate(text) -> Optional[Decimal]:
    """«0,7» / '0.7' / 0.7 -> Decimal('0.7') sat/vB, one decimal; None if not a number or under 0.1."""
    try:
        rate = Decimal(str(text).strip().replace(',', '.'))
    except (InvalidOperation, ValueError):
        return None
    if not rate.is_finite():
        return None
    rate = rate.quantize(Decimal('0.1'), rounding=ROUND_HALF_UP)
    if rate < EH_MANUAL_FEE_MIN:
        return None
    return min(rate, EH_MANUAL_FEE_MAX)


def eh_fee_step(rate, up: bool) -> Decimal:
    """The - / + of the hand-written fee: 0.1 below 2 sat/vB, 1 from 2 up; never under 0.1."""
    r = eh_parse_feerate(rate) or EH_MANUAL_FEE_START
    small = EH_MANUAL_FEE_SMALL_BELOW
    if up:
        r = min(small, r + Decimal('0.1')) if r < small else r + 1
    else:
        r = r - Decimal('0.1') if r <= small else max(small, r - 1)
    return min(EH_MANUAL_FEE_MAX, max(EH_MANUAL_FEE_MIN, r))


def eh_feerate_policy(text) -> Optional[FeePolicy]:
    """A fixed feerate policy keeping the decimal: «0,7» -> feerate:700 (sat/kvB)."""
    rate = eh_parse_feerate(text)
    return FeePolicy(f'feerate:{int(rate * 1000)}') if rate is not None else None


def eh_mempool_url(net_name: str) -> str:
    """mempool.space for this network: only a link the user opens in the browser,
    the wallet itself never asks mempool.space anything."""
    path = {'testnet4': 'testnet4', 'testnet': 'testnet', 'signet': 'signet'}.get(net_name, '')
    return 'https://mempool.space' + ('/' + path if path else '')


def eh_feerate_text(rate: Decimal) -> str:
    """'0.7', '2', '2.5' (with the dot; QML shows the comma in IT/VEC)."""
    if rate == rate.to_integral_value():
        return str(int(rate))
    return str(rate.quantize(Decimal('0.1')))


class FeeSlider(QObject):

    @pyqtEnum
    class FSMethod(IntEnum):
        FEERATE = 0
        ETA = 1
        MEMPOOL = 2
        MANUAL = 3

        def to_fee_method(self) -> 'FeeMethod':
            return {
                self.FEERATE: FeeMethod.FEERATE,
                self.ETA: FeeMethod.ETA,
                self.MEMPOOL: FeeMethod.MEMPOOL,
                self.MANUAL: FeeMethod.FIXED
            }[self]

        @classmethod
        def from_fee_method(cls, fm: FeeMethod) -> 'FeeSlider.FSMethod':
            return {
                FeeMethod.FEERATE: cls.FEERATE,
                FeeMethod.ETA: cls.ETA,
                FeeMethod.MEMPOOL: cls.MEMPOOL,
                FeeMethod.FIXED: cls.MANUAL
            }[fm]

    def __init__(self, parent=None):
        super().__init__(parent)

        self._wallet = None  # type: Optional[QEWallet]
        self._sliderSteps = 0
        self._sliderPos = 0
        self._fee_method = None  # type: Optional[FeeSlider.FSMethod]
        self._fee_policy = None  # type: Optional[FeePolicy]
        self._target = ''
        self._config = None  # type: Optional[SimpleConfig]

    walletChanged = pyqtSignal()
    @pyqtProperty(QVariant, notify=walletChanged)
    def wallet(self) -> QEWallet:
        return self._wallet

    @wallet.setter
    def wallet(self, wallet: QEWallet):
        assert wallet is None or isinstance(wallet, QEWallet)
        if self._wallet != wallet:
            self._wallet = wallet
            if wallet is not None:  # None e.g. when the current wallet is closed
                self._config = wallet.wallet.config
                self.read_config()
            self.walletChanged.emit()

    sliderStepsChanged = pyqtSignal()
    @pyqtProperty(int, notify=sliderStepsChanged)
    def sliderSteps(self):
        return self._sliderSteps

    sliderPosChanged = pyqtSignal()
    @pyqtProperty(int, notify=sliderPosChanged)
    def sliderPos(self):
        return self._sliderPos

    @sliderPos.setter
    def sliderPos(self, sliderPos):
        if self._sliderPos != sliderPos:
            self._sliderPos = sliderPos
            self.save_config()
            self.sliderPosChanged.emit()

    methodChanged = pyqtSignal()
    @pyqtProperty(int, notify=methodChanged)
    def method(self) -> int:
        fsmethod = self.FSMethod.from_fee_method(self._fee_policy.method)
        return int(fsmethod)

    @method.setter
    def method(self, method: int):
        if self._fee_method != FeeSlider.FSMethod(method):
            self._fee_method = self.FSMethod(method)
            self._fee_policy.set_method(self._fee_method.to_fee_method())
            self.update_slider()
            self.methodChanged.emit()
            self.save_config()

    targetChanged = pyqtSignal()
    @pyqtProperty(str, notify=targetChanged)
    def target(self):
        return self._target

    @target.setter
    def target(self, target):
        if self._target != target:
            self._target = target
            self.targetChanged.emit()

    def update_slider(self):
        if self._fee_method == FeeSlider.FSMethod.MANUAL:
            return
        self._sliderSteps = self._fee_policy.get_slider_max()
        self._sliderPos = self._fee_policy.get_slider_pos()
        self.sliderStepsChanged.emit()
        self.sliderPosChanged.emit()

    def update_target(self):
        self.target = self._fee_policy.get_target_text()

    def read_config(self):
        self._fee_policy = FeePolicy(self._config.FEE_POLICY)
        self._fee_method = self.FSMethod.from_fee_method(self._fee_policy.method)
        self.update_slider()
        self.methodChanged.emit()
        self.update()

    def save_config(self):
        if self._fee_method != FeeSlider.FSMethod.MANUAL:
            value = int(self._sliderPos)
            self._fee_policy.set_value_from_slider_pos(value)
            self._config.FEE_POLICY = self._fee_policy.get_descriptor()
        self.update()

    def update(self):
        raise NotImplementedError()

    # Easy Heirs (owner 12/11): the tip written by hand, in sat/vB, and the way back to the slider
    @pyqtSlot(str)
    def ehSetManualFeerate(self, satvb: str):
        # «0,7» or '0.7': a fixed feerate with its decimal (feerate:700 = 0.7 sat/vB, not rounded up)
        policy = eh_feerate_policy(satvb)
        if policy is None:
            return
        self._userFeerate = eh_feerate_text(eh_parse_feerate(satvb))
        self._fee_policy = policy
        self.userFeerateChanged.emit()
        self.isUserFeerateLast = True
        self.update()

    @pyqtSlot(result=float)
    def ehMinFeerate(self) -> float:
        # the lowest tip the connected server passes on, in sat/vB (Electrum keeps it between 0.1 and 50)
        if not self._wallet:
            return 1.0
        return self._wallet.wallet.relayfee() / 1000

    # Easy Heirs (owner Q8): the sheet «Quanto pagare al miner?» when the servers give no estimate
    @pyqtSlot(str, result=str)
    def ehParseFeerate(self, text: str) -> str:
        rate = eh_parse_feerate(text)
        return eh_feerate_text(rate) if rate is not None else ''

    @pyqtSlot(str, bool, result=str)
    def ehFeeStep(self, rate: str, up: bool) -> str:
        return eh_feerate_text(eh_fee_step(rate, up))

    @pyqtSlot(result=float)
    def ehServerMinFeerate(self) -> float:
        # the relay fee the connected server told us, sat/vB; 0 if it has not told us
        # (ehMinFeerate then says 1, Electrum default, which would block a real 0.7)
        net = self._wallet.wallet.network if self._wallet else None
        if not net or net.relay_fee is None:
            return 0.0
        return self._wallet.wallet.relayfee() / 1000

    @pyqtSlot(result=str)
    def ehMempoolUrl(self) -> str:
        from electrum import constants
        return eh_mempool_url(constants.net.NET_NAME)

    @pyqtSlot(int)
    def ehBackToSlider(self, pos: int):
        self._userFeerate = ''
        self.userFeerateChanged.emit()
        self.isUserFeerateLast = False
        self._fee_method = self.FSMethod.ETA
        self._fee_policy = FeePolicy('eta:2')
        self._fee_policy.set_value_from_slider_pos(int(pos))
        self.update_slider()
        self.methodChanged.emit()
        self.update()


class TxFeeSlider(FeeSlider):
    def __init__(self, parent=None):
        super().__init__(parent)

        self._fee = QEAmount()
        self._feeRate = ''
        self._userFee = ''
        self._userFeerate = ''
        self._is_user_feerate_last = True
        self._rbf = False
        self._tx = None  # type: Optional[PartialTransaction]
        self._inputs = []
        self._outputs = []
        self._finalized_txid = ''
        self._valid = False
        self._warning = ''

    feeChanged = pyqtSignal()
    @pyqtProperty(QVariant, notify=feeChanged)
    def fee(self) -> QEAmount:
        return self._fee

    @fee.setter
    def fee(self, fee: QEAmount):
        assert fee is None or isinstance(fee, QEAmount)
        if self._fee != fee:
            self._fee.copyFrom(fee)
            self.feeChanged.emit()

    feeRateChanged = pyqtSignal()
    @pyqtProperty(str, notify=feeRateChanged)
    def feeRate(self):
        return self._feeRate

    @feeRate.setter
    def feeRate(self, feeRate):
        if self._feeRate != feeRate:
            self._feeRate = feeRate
            self.feeRateChanged.emit()

    userFeeChanged = pyqtSignal()
    @pyqtProperty(str, notify=userFeeChanged)
    def userFee(self):
        return self._userFee

    @userFee.setter
    def userFee(self, userFee):
        if self._userFee != userFee:
            self._logger.warn('userFee')
            self._userFee = userFee
            user_fee = int(userFee) if userFee else 0
            self._fee_policy = FeePolicy(f'fixed:{user_fee}')
            self.userFeeChanged.emit()
            self.isUserFeerateLast = False
            self.update()

    userFeerateChanged = pyqtSignal()
    @pyqtProperty(str, notify=userFeerateChanged)
    def userFeerate(self):
        return self._userFeerate

    @userFeerate.setter
    def userFeerate(self, userFeerate):
        if self._userFeerate != userFeerate:
            self._logger.warn('userFeerate')
            self._userFeerate = userFeerate
            try:
                as_decimal = Decimal(userFeerate) if userFeerate else 0
            except InvalidOperation:
                as_decimal = 0
            user_feerate = int(as_decimal * 1000)
            self._fee_policy = FeePolicy(f'feerate:{user_feerate}')
            self.userFeerateChanged.emit()
            self.isUserFeerateLast = True
            self.update()

    isUserFeerateLastChanged = pyqtSignal()
    @pyqtProperty(bool, notify=isUserFeerateLastChanged)
    def isUserFeerateLast(self):
        return self._is_user_feerate_last

    @isUserFeerateLast.setter
    def isUserFeerateLast(self, isUserFeerateLast):
        if self._is_user_feerate_last != isUserFeerateLast:
            self._is_user_feerate_last = isUserFeerateLast
            self.isUserFeerateLastChanged.emit()

    rbfChanged = pyqtSignal()
    @pyqtProperty(bool, notify=rbfChanged)
    def rbf(self):
        return self._rbf

    @rbf.setter
    def rbf(self, rbf):
        if self._rbf != rbf:
            self._rbf = rbf
            self.update()
            self.rbfChanged.emit()

    inputsChanged = pyqtSignal()
    @pyqtProperty('QVariantList', notify=inputsChanged)
    def inputs(self):
        return self._inputs

    @inputs.setter
    def inputs(self, inputs):
        if self._inputs != inputs:
            self._inputs = inputs
            self.inputsChanged.emit()

    outputsChanged = pyqtSignal()
    @pyqtProperty('QVariantList', notify=outputsChanged)
    def outputs(self):
        return self._outputs

    @outputs.setter
    def outputs(self, outputs):
        if self._outputs != outputs:
            self._outputs = outputs
            self.outputsChanged.emit()

    finalizedTxidChanged = pyqtSignal()
    @pyqtProperty(str, notify=finalizedTxidChanged)
    def finalizedTxid(self):
        return self._finalized_txid

    @finalizedTxid.setter
    def finalizedTxid(self, finalized_txid):
        if self._finalized_txid != finalized_txid:
            self._finalized_txid = finalized_txid
            self.finalizedTxidChanged.emit()

    warningChanged = pyqtSignal()
    @pyqtProperty(str, notify=warningChanged)
    def warning(self):
        return self._warning

    @warning.setter
    def warning(self, warning):
        if self._warning != warning:
            self._warning = warning
            self.warningChanged.emit()

    validChanged = pyqtSignal()
    @pyqtProperty(bool, notify=validChanged)
    def valid(self):
        return self._valid

    @pyqtSlot()
    def doUpdate(self):
        self.update()

    def update_from_tx(self, tx: PartialTransaction):
        tx_size = tx.estimated_size()
        fee = tx.get_fee()
        feerate = Decimal(fee) / tx_size  # sat/byte

        self.fee = QEAmount(amount_sat=int(fee))
        self.feeRate = f'{feerate:.1f}'
        self.finalizedTxid = tx.txid()

        self.update_inputs_from_tx(tx)
        self.update_outputs_from_tx(tx)
        self.update_target()
        self.update_manual_fields()

    def update_manual_fields(self):
        if self._fee_method == FeeSlider.FSMethod.MANUAL:
            if self._fee_policy.method == FeeMethod.FIXED:
                self._userFeerate = self.feeRate
                self.userFeerateChanged.emit()
            else:
                self._userFee = self.fee.satsStr
                self.userFeeChanged.emit()

    def update_inputs_from_tx(self, tx: Transaction):
        inputs = []
        for inp in tx.inputs():
            # addr = self.wallet.adb.get_txin_address(txin)
            addr = inp.address
            address_str = '<address unknown>' if addr is None else addr

            txin_value = inp.value_sats() if inp.value_sats() else 0

            inputs.append({
                'address': address_str,
                'short_id': str(inp.short_id),
                'value': QEAmount(amount_sat=txin_value),
                'is_coinbase': inp.is_coinbase_input(),
                'is_mine': self._wallet.wallet.is_mine(addr),
                'is_change': self._wallet.wallet.is_change(addr),
                'prevout_txid': inp.prevout.txid.hex(),
                'outpoint': inp.prevout.to_str(),   # Easy Heirs: privacy warning
                'is_swap': False
            })
        self.inputs = inputs

    def update_outputs_from_tx(self, tx: PartialTransaction):
        sm = self._wallet.wallet.lnworker.swap_manager if self._wallet.wallet.lnworker else None

        outputs = []
        for idx, o in enumerate(tx.outputs()):
            outputs.append({
                'address': o.get_ui_address_str(),
                'value': o.value,
                'short_id': str(TxOutpoint(bytes.fromhex(tx.txid()), idx).short_name()) if tx.txid() else '',
                'is_mine': self._wallet.wallet.is_mine(o.get_ui_address_str()),
                'is_change': self._wallet.wallet.is_change(o.get_ui_address_str()),
                'is_billing': self._wallet.wallet.is_billing_address(o.get_ui_address_str()),
                'is_swap': False if not sm else sm.is_lockup_address_for_a_swap(o.get_ui_address_str()) or o.get_ui_address_str() == DummyAddress.SWAP,
                'is_accounting': self._wallet.wallet.is_accounting_address(o.get_ui_address_str()),
                'is_reserve': o.is_utxo_reserve
            })
        self.outputs = outputs

    def update_fee_warning_from_tx(self, *, tx: PartialTransaction, invoice_amt: Optional[int]):
        if invoice_amt is None:
            invoice_amt = sum([txo.value for txo in tx.outputs() if not txo.is_mine])
            if invoice_amt == 0:
                invoice_amt = tx.output_value()
        fee_warning_tuple = self._wallet.wallet.get_tx_fee_warning(
            invoice_amt=invoice_amt, tx_size=tx.estimated_size(), fee=tx.get_fee(), txid=tx.txid())
        if fee_warning_tuple:
            allow_send, long_warning, short_warning = fee_warning_tuple
            self.warning = self._eh_fee_warning(
                tx=tx, invoice_amt=invoice_amt, allow_send=allow_send, long_warning=long_warning)
        else:
            self.warning = ''

    def _eh_fee_warning(self, *, tx, invoice_amt, allow_send, long_warning) -> str:
        # Schei: our own plain sentence for a high cost; Electrum's translated
        # one showed «12.06 \% dell'importo» (owner 17/12)
        if not allow_send:
            return _('Warning') + ': ' + long_warning
        fee = tx.get_fee() or 0
        if invoice_amt and Decimal(fee) / invoice_amt >= Decimal(str(FEE_RATIO_HIGH_WARNING)):
            pct = f'{Decimal(fee) * 100 / invoice_amt:.2f}'
            if not _eh_i18n._language_code.startswith('en'):
                pct = pct.replace('.', ',')
            return _('Warning: the sending cost is very high, {}% of the amount.').format(pct)
        return _('Warning: the sending cost is very high.')

    def save_config(self):
        if self._fee_method == FeeSlider.FSMethod.MANUAL:
            if self.fee:
                self.userFee = self.fee.satsStr
            if self.feeRate:
                self.userFeerate = self.feeRate
        super().save_config()


class QETxFinalizer(TxFeeSlider):
    _logger = get_logger(__name__)

    finished = pyqtSignal([bool, bool, bool], arguments=['signed', 'saved', 'complete'])
    signError = pyqtSignal([str], arguments=['message'])

    def __init__(
        self,
        parent=None,
        *,
        make_tx: Callable[[int, FeePolicy], PartialTransaction] = None,
        accept: Callable[[PartialTransaction], None] = None,
    ):
        super().__init__(parent)
        self.f_make_tx = make_tx
        self.f_accept = accept

        self._address = ''
        self._amount = QEAmount()
        self._effectiveAmount = QEAmount()
        self._extraFee = QEAmount()
        self._canRbf = False
        self._eh_coins = []      # Easy Heirs: outpoints chosen by hand, [] = automatic
        self._eh_must = []       # Easy Heirs: coins of a payment that maybe left: always inside this one
        self._eh_no_estimate = False
        self.inputsChanged.connect(self.ehInputCountChanged)

    addressChanged = pyqtSignal()
    @pyqtProperty(str, notify=addressChanged)
    def address(self):
        return self._address

    @address.setter
    def address(self, address):
        if self._address != address:
            self._address = address
            self.addressChanged.emit()

    amountChanged = pyqtSignal()
    @pyqtProperty(QVariant, notify=amountChanged)
    def amount(self) -> QEAmount:
        return self._amount

    @amount.setter
    def amount(self, amount: QEAmount):
        assert amount is None or isinstance(amount, QEAmount)
        if self._amount != amount:
            self._logger.debug(str(amount))
            self._amount.copyFrom(amount)
            self.amountChanged.emit()

    effectiveAmountChanged = pyqtSignal()
    @pyqtProperty(QEAmount, notify=effectiveAmountChanged)
    def effectiveAmount(self):
        return self._effectiveAmount

    extraFeeChanged = pyqtSignal()
    @pyqtProperty(QVariant, notify=extraFeeChanged)
    def extraFee(self) -> QEAmount:
        return self._extraFee

    @extraFee.setter
    def extraFee(self, extrafee: QEAmount):
        assert extrafee is None or isinstance(extrafee, QEAmount)
        if self._extraFee != extrafee:
            self._extraFee.copyFrom(extrafee)
            self.extraFeeChanged.emit()

    canRbfChanged = pyqtSignal()
    @pyqtProperty(bool, notify=canRbfChanged)
    def canRbf(self):
        return self._canRbf

    @canRbf.setter
    def canRbf(self, canRbf):
        if self._canRbf != canRbf:
            self._canRbf = canRbf
            self.canRbfChanged.emit()
        self.rbf = self._canRbf  # if we can RbF, we do RbF

    ehCoinsChanged = pyqtSignal()
    @pyqtProperty('QVariantList', notify=ehCoinsChanged)
    def ehCoins(self):
        return list(self._eh_coins)

    @ehCoins.setter
    def ehCoins(self, coins):
        coins = [str(c) for c in (coins or [])]
        if coins != self._eh_coins:
            self._eh_coins = coins
            self.ehCoinsChanged.emit()
            self.update()

    ehInputCountChanged = pyqtSignal()
    @pyqtProperty(int, notify=ehInputCountChanged)
    def ehInputCount(self):
        return len(self._inputs) if getattr(self, '_inputs', None) else 0

    # Easy Heirs (Opus review 18/11): the coins of a payment that maybe left ("txid:n").
    # They are always inside this payment (other coins are added if needed): if that payment
    # left, this one cannot, so it is never paid twice.
    ehMustCoinsChanged = pyqtSignal()
    @pyqtProperty('QVariantList', notify=ehMustCoinsChanged)
    def ehMustCoins(self):
        return list(self._eh_must)

    @ehMustCoins.setter
    def ehMustCoins(self, coins):
        coins = [str(c) for c in (coins or [])]
        if coins != self._eh_must:
            self._eh_must = coins
            self.ehMustCoinsChanged.emit()
            self.update()

    @pyqtSlot(result='QStringList')
    def ehTxCoins(self):
        """Easy Heirs (owner 17/11): the coins ("txid:n") of the payment made now."""
        if not self._tx:
            return []
        return [i.prevout.to_str() for i in self._tx.inputs()]

    # Easy Heirs (owner Q8): true when the fee policy in use has no estimate from the servers
    # (Electrum would raise NoDynamicFeeEstimates or fall back to 150 sat/vB): QML then shows
    # «Quanto pagare al miner?» and the user writes the fee by hand.
    ehNoEstimateChanged = pyqtSignal()
    @pyqtProperty(bool, notify=ehNoEstimateChanged)
    def ehNoEstimate(self):
        return self._eh_no_estimate

    @ehNoEstimate.setter
    def ehNoEstimate(self, value: bool):
        if self._eh_no_estimate != bool(value):
            self._eh_no_estimate = bool(value)
            self.ehNoEstimateChanged.emit()

    @pyqtSlot(str, result=int)
    def ehCostForRate(self, satvb: str) -> int:
        """Sats this payment would cost at `satvb` (the real tx size, change included);
        -1 if it cannot be made (e.g. not enough money). The policy in use is not changed."""
        policy = eh_feerate_policy(satvb)
        if policy is None or not self._wallet:
            return -1
        saved = self._fee_policy
        self._fee_policy = policy
        try:
            amount = '!' if self._amount.isMax else self._amount.satsInt
            return int(self.make_tx(amount=amount).get_fee())
        except Exception:
            return -1
        finally:
            self._fee_policy = saved

    # ---- Schȅi 1.0.8, page «Which coins do you use?»: every number comes from Electrum's own tx ----
    def _eh_make_with(self, coins, amount):
        """The payment made with these coins (outpoints, [] = Electrum chooses); None if it cannot
        be made. The choice in use is not changed."""
        saved = self._eh_coins
        self._eh_coins = list(coins)
        try:
            return self.make_tx(amount)
        except Exception as e:   # not enough money, no fee estimate
            self._logger.debug(f'no payment with these coins: {e!r}')
            return None
        finally:
            self._eh_coins = saved

    def _eh_spendable(self) -> dict:
        return {c.prevout.to_str(): int(c.value_sats()) for c in self._wallet.wallet.get_spendable_coins(None)}

    @pyqtSlot(result='QVariantList')
    def ehCoinTray(self):
        """The coins of the wallet, big ones first, then the blocked ones (never used to pay).
        Coins Electrum cannot spend now for other reasons are left out."""
        w = self._wallet.wallet
        good = self._eh_spendable()
        out = []
        for c in w.get_utxos():
            op = c.prevout.to_str()
            held = bool(w.is_frozen_coin(c) or w.is_frozen_address(c.address))
            if op in good or held:
                label = w.get_label_for_outpoint(op) or w.get_label_for_txid(c.prevout.txid.hex()) or ''
                out.append({'outpoint': op, 'sats': int(c.value_sats()), 'held': held, 'label': label})
        return sorted(out, key=lambda d: (d['held'], -d['sats'], d['outpoint']))

    @pyqtSlot(result='QStringList')
    def ehAutoCoins(self):
        """The coins Electrum takes when it chooses by itself, big ones first; [] if it cannot pay."""
        tx = self._eh_make_with([], '!' if self._amount.isMax else self._amount.satsInt)
        if tx is None:
            self._eh_alone = []
        else:
            self._eh_alone = [i.prevout.to_str() for i in sorted(tx.inputs(), key=lambda i: -i.value_sats())]
        return list(self._eh_alone)

    @pyqtSlot('QStringList', result='QVariantMap')
    def ehTry(self, coins):
        """What happens with these coins in the crucible (sats):
        ok, pay, fee, change, sum, need (pay + fee), missing, enoughMoney (with all the coins),
        small (the change is too small: it goes to the miner), extra (cost of a coin that is not
        needed, 0 = all needed)."""
        good = self._eh_spendable()
        coins = [str(c) for c in coins if str(c) in good]
        total = sum(good[c] for c in coins)
        res = {'ok': False, 'pay': 0, 'fee': 0, 'change': 0, 'sum': total, 'need': 0, 'missing': 0,
               'enoughMoney': True, 'small': False, 'extra': 0}

        def lone_fee(ops):   # the fee with no change: the least this payment can cost
            tx = self._eh_make_with(ops, '!') if ops else None
            return int(tx.get_fee()) if tx is not None else None

        if self._amount.isMax:   # everything leaves: all the coins are needed
            tx = self._eh_make_with([], '!')
            res['fee'] = int(tx.get_fee()) if tx is not None else 0
            res['need'] = sum(good.values())
            res['pay'] = res['need'] - res['fee']
            res['ok'] = tx is not None and bool(good) and set(coins) == set(good)
            res['missing'] = res['need'] - total
            res['enoughMoney'] = tx is not None
            return res

        pay = self._amount.satsInt
        res['pay'] = pay
        tx = None
        if coins and set(coins) == set(getattr(self, '_eh_alone', [])):
            # the coins Electrum takes by itself: show that very payment (it rounds the change a bit)
            tx = self._eh_make_with([], pay)
            if tx is not None and {i.prevout.to_str() for i in tx.inputs()} != set(coins):
                tx = None
        if tx is None and coins:
            tx = self._eh_make_with(coins, pay)
        if tx is not None:
            res['ok'] = True
            res['fee'] = int(tx.get_fee())
            res['need'] = pay + res['fee']
            res['change'] = total - res['need']
            least = lone_fee(coins)
            res['small'] = res['change'] == 0 and least is not None and res['fee'] > least
            if len(coins) > 1:
                rest = sorted(coins, key=lambda c: good[c])[1:]   # without the smallest one
                less = lone_fee(rest)
                if least is not None and less is not None and self._eh_make_with(rest, pay) is not None:
                    res['extra'] = max(0, least - less)
            return res
        # with all the coins of the wallet: slow when they are hundreds, so asked once for each case
        key = (tuple(sorted(good)), pay, str(self._fee_policy.get_descriptor()))
        if getattr(self, '_eh_all', (None,))[0] != key:
            every = self._eh_make_with([], pay)
            enough = every is not None or self._eh_make_with(list(good), pay) is not None
            self._eh_all = (key, enough, int(every.get_fee()) if every is not None else (lone_fee(list(good)) or 0))
        res['enoughMoney'] = self._eh_all[1]
        fee = lone_fee(coins)
        if fee is None:
            fee = self._eh_all[2]
        res['fee'] = fee
        res['need'] = pay + fee
        res['missing'] = max(1, res['need'] - total)
        return res

    @profiler
    def make_tx(self, amount):
        self._logger.debug(f'make_tx amount={amount}')

        if self.f_make_tx:
            tx = self.f_make_tx(amount, self._fee_policy)
        else:
            # default impl
            coins = self._wallet.wallet.get_spendable_coins(None)
            must = set(self._eh_must)
            if self._eh_coins:
                # Schȅi 1.0.8: the coins put in the crucible by hand are melted ALL, as the page shows
                # (Electrum's chooser would leave some out)
                chosen = set(self._eh_coins)
                inputs = [c for c in coins if c.prevout.to_str() in chosen | must]
                coins = [c for c in coins if c.prevout.to_str() in chosen]
            else:
                inputs = [c for c in coins if c.prevout.to_str() in must] if must else []
            for c in inputs:
                # Electrum prepares only `coins`, not the fixed `inputs`: without this the payment
                # could not be made faster later (no RBF) and its size could be guessed wrong
                self._wallet.wallet.add_input_info(c)
                c.nsequence = 0xffffffff - (2 if self._rbf else 1)
            outputs = [PartialTxOutput.from_address_and_value(self.address, amount)]
            tx = self._wallet.wallet.make_unsigned_transaction(
                coins=coins,
                inputs=inputs or None,
                outputs=outputs,
                fee_policy=self._fee_policy,
                rbf=self._rbf)

        self._logger.debug('fee: %d, inputs: %d, outputs: %d' % (tx.get_fee(), len(tx.inputs()), len(tx.outputs())))

        return tx

    def update(self):
        if not self._wallet:
            self._logger.debug('wallet not set, ignoring update()')
            return

        try:
            # make unsigned transaction
            amount = '!' if self._amount.isMax else self._amount.satsInt
            tx = self.make_tx(amount=amount)
        except NotEnoughFunds:
            self.warning = self._wallet.wallet.get_text_not_enough_funds_mentioning_frozen(for_amount=amount)
            self._valid = False
            self.validChanged.emit()
            self.ehNoEstimate = False
            return
        except NoDynamicFeeEstimates:
            self.warning = _('No dynamic fee estimates available')
            self._valid = False
            self.validChanged.emit()
            self.ehNoEstimate = True     # Easy Heirs Q8: the QML asks the fee by hand
            return
        except Exception as e:
            self._logger.error(str(e))
            self.warning = repr(e)
            self._valid = False
            self.validChanged.emit()
            self.ehNoEstimate = False
            return

        self._tx = tx
        self.ehNoEstimate = False

        amount = self._amount.satsInt if not self._amount.isMax else tx.output_value()

        self._effectiveAmount.satsInt = amount
        self.effectiveAmountChanged.emit()

        self.update_from_tx(tx)

        x_fee = run_hook('get_tx_extra_fee', self._wallet.wallet, tx)
        if x_fee:
            x_fee_address, x_fee_amount = x_fee
            self.extraFee = QEAmount(amount_sat=x_fee_amount)

        self.update_fee_warning_from_tx(tx=tx, invoice_amt=amount)

        if self._amount.isMax and not self.warning:
            if reserve_sats := self._wallet.wallet.tx_keeps_ln_utxo_reserve(
                tx,
                gui_spend_max=self._amount.isMax
            ):
                reserve_str = self._config.format_amount_and_units(reserve_sats)
                self.warning = ' '.join([
                    _('Warning') + ':',
                    _('Could not spend max: a security reserve of {} was kept for your Lightning channels.')
                    .format(reserve_str)
                ])

        self._valid = True
        self.validChanged.emit()

    @pyqtSlot()
    def saveOrShow(self):
        if not self._valid or not self._tx:
            self._logger.debug('no valid tx')
            return

        saved = False
        if self._tx.txid():
            if self._wallet.save_tx(self._tx):
                saved = True

        self.finished.emit(False, saved, self._tx.is_complete())

    @pyqtSlot()
    def signAndSend(self):
        if not self._valid or not self._tx:
            self._logger.debug('no valid tx')
            return

        if self.f_accept:
            self.f_accept(self._tx)
            return

        self._wallet.sign_and_broadcast(self._tx, on_success=partial(self.on_signed_tx, False), on_failure=self.on_sign_failed)

    @pyqtSlot()
    def sign(self):
        if not self._valid or not self._tx:
            self._logger.error('no valid tx')
            return

        self._wallet.sign(self._tx, on_success=partial(self.on_signed_tx, True), on_failure=self.on_sign_failed)

    def on_signed_tx(self, save: bool, tx: Transaction):
        self._logger.debug('on_signed_tx')
        saved = False
        if save and self._tx.txid():
            if self._wallet.save_tx(self._tx):
                saved = True
            else:
                self._logger.error('Could not save tx')
        self.finished.emit(True, saved, tx.is_complete())

    def on_sign_failed(self, msg: str | None = None):
        self._logger.debug('on_sign_failed')
        self.signError.emit(msg)

    @pyqtSlot(result='QVariantList')
    def getSerializedTx(self):
        txqr = self._tx.to_qr_data()
        label = ""
        if txid := self._tx.txid():
            label = self._wallet.wallet.get_label_for_txid(txid)
        return [str(self._tx), txqr[0], txqr[1], label]


class TxMonMixin(QtEventListener):
    """ mixin for watching an existing TX based on its txid for verified or removed event.
        requires self._wallet to contain a QEWallet instance.
        exposes txid qt property.
        calls get_tx() once txid is set.
        calls tx_verified() and emits txMined signal once tx is verified.
        emits txRemoved signal if tx is removed (e.g. replace-by-fee)
    """
    txMined = pyqtSignal()
    txRemoved = pyqtSignal()

    def __init__(self, parent=None):
        self._logger.debug('TxMonMixin.__init__')

        self._txid = ''

        self.register_callbacks()
        self.destroyed.connect(lambda: self.on_destroy())

    def on_destroy(self):
        self.unregister_callbacks()

    @event_listener
    def on_event_verified(self, wallet, txid, info):
        if self._wallet and wallet == self._wallet.wallet and txid == self._txid:
            self._logger.debug('verified event for our txid %s' % txid)
            self.tx_verified()
            self.txMined.emit()

    @event_listener
    def on_event_removed_transaction(self, wallet, tx):
        if self._wallet and wallet == self._wallet.wallet and tx.txid() == self._txid:
            self._logger.debug('remove tx for our txid %s' % self._txid)
            self.tx_removed()
            self.txRemoved.emit()

    txidChanged = pyqtSignal()
    @pyqtProperty(str, notify=txidChanged)
    def txid(self):
        return self._txid

    @txid.setter
    def txid(self, txid):
        if self._txid != txid:
            self._txid = txid
            self.get_tx()
            self.txidChanged.emit()

    # override
    def get_tx(self) -> None:
        pass

    # override
    def tx_verified(self) -> None:
        pass

    # override
    def tx_removed(self) -> None:
        pass


class QETxRbfFeeBumper(TxFeeSlider, TxMonMixin):
    _logger = get_logger(__name__)

    def __init__(self, parent=None):
        super().__init__(parent)

        self._oldfee = QEAmount()
        self._oldfee_rate = '0'
        self._orig_tx = None
        self._rbf = True
        self._bump_method = BumpFeeStrategy.PRESERVE_PAYMENT.name
        self._bump_methods_available = []

    oldfeeChanged = pyqtSignal()
    @pyqtProperty(QVariant, notify=oldfeeChanged)
    def oldfee(self) -> QEAmount:
        return self._oldfee

    @oldfee.setter
    def oldfee(self, oldfee: QEAmount):
        assert oldfee is None or isinstance(oldfee, QEAmount)
        if self._oldfee != oldfee:
            self._oldfee.copyFrom(oldfee)
            self.oldfeeChanged.emit()

    oldfeeRateChanged = pyqtSignal()
    @pyqtProperty(str, notify=oldfeeRateChanged)
    def oldfeeRate(self):
        return self._oldfee_rate

    @oldfeeRate.setter
    def oldfeeRate(self, oldfeerate):
        if self._oldfee_rate != oldfeerate:
            self._oldfee_rate = oldfeerate
            self.oldfeeRateChanged.emit()

    bumpMethodChanged = pyqtSignal()
    @pyqtProperty(str, notify=bumpMethodChanged)
    def bumpMethod(self):
        return self._bump_method

    @bumpMethod.setter
    def bumpMethod(self, bumpmethod: str) -> None:
        if self._bump_method != bumpmethod:
            self._bump_method = bumpmethod
            self.bumpMethodChanged.emit()
            self.update()

    bumpMethodsAvailableChanged = pyqtSignal()
    @pyqtProperty('QVariantList', notify=bumpMethodsAvailableChanged)
    def bumpMethodsAvailable(self):
        return self._bump_methods_available

    def get_tx(self):
        assert self._txid
        self._orig_tx = self._wallet.wallet.db.get_transaction(self._txid)
        assert self._orig_tx

        strategies, def_strat_idx = self._wallet.wallet.get_bumpfee_strategies_for_tx(tx=self._orig_tx)
        self._bump_methods_available = [{'value': strat.name, 'text': strat.text()} for strat in strategies]
        self.bumpMethodsAvailableChanged.emit()
        self.bumpMethod = strategies[def_strat_idx].name

        if not isinstance(self._orig_tx, PartialTransaction):
            self._orig_tx = PartialTransaction.from_tx(self._orig_tx)

        if not self._orig_tx.add_info_from_wallet_and_network(wallet=self._wallet.wallet, show_error=self._logger.error):
            return

        self.update_from_tx(self._orig_tx)

        self.oldfee = self.fee
        self.oldfeeRate = self.feeRate
        self.update()

    def tx_verified(self):
        self._valid = False
        self.validChanged.emit()
        self.warning = _('Base transaction has been mined')

    def tx_removed(self):
        self._valid = False
        self.validChanged.emit()
        self.warning = _('Base transaction disappeared')

    def update(self):
        if not self._txid or not self._orig_tx:
            # not initialized yet
            return

        if self._fee_policy.method == FeeMethod.FIXED:
            fee = self._fee_policy.value
            fee_per_kb = 1000 * fee / self._orig_tx.estimated_size()
        else:
            fee_per_kb = self._fee_policy.fee_per_kb(self._wallet.wallet.network)
            if fee_per_kb is None:
                # dynamic method and no network
                self._logger.debug('no fee_per_kb')
                self.warning = _('Cannot determine dynamic fees, not connected')
                return

        new_fee_rate = fee_per_kb / 1000
        if new_fee_rate <= float(self._oldfee_rate):
            self._valid = False
            self.validChanged.emit()
            self.warning = _("The new fee rate needs to be higher than the old fee rate.")
            return

        if not self._orig_tx.add_info_from_wallet_and_network(wallet=self._wallet.wallet, show_error=self._logger.error):
            self._valid = False
            self.validChanged.emit()
            self.warning = _("Transaction is missing info from network")
            return

        try:
            self._tx = self._wallet.wallet.bump_fee(
                tx=self._orig_tx,
                new_fee_rate=new_fee_rate,
                strategy=BumpFeeStrategy[self._bump_method],
            )
        except CannotBumpFee as e:
            self._valid = False
            self.validChanged.emit()
            self._logger.error(str(e))
            self.warning = str(e)
            return
        else:
            self.warning = ''

        self._tx.set_rbf(self.rbf)

        self.update_from_tx(self._tx)
        self.update_fee_warning_from_tx(tx=self._tx, invoice_amt=None)

        self._valid = True
        self.validChanged.emit()

    @pyqtSlot(result=str)
    def getNewTx(self):
        return str(self._tx)


class QETxCanceller(TxFeeSlider, TxMonMixin):
    _logger = get_logger(__name__)

    def __init__(self, parent=None):
        super().__init__(parent)

        self._oldfee = QEAmount()
        self._oldfee_rate = '0'
        self._orig_tx = None
        self._txid = ''
        self._rbf = True

    oldfeeChanged = pyqtSignal()
    @pyqtProperty(QVariant, notify=oldfeeChanged)
    def oldfee(self) -> QEAmount:
        return self._oldfee

    @oldfee.setter
    def oldfee(self, oldfee: QEAmount):
        assert oldfee is None or isinstance(oldfee, QEAmount)
        if self._oldfee != oldfee:
            self._oldfee.copyFrom(oldfee)
            self.oldfeeChanged.emit()

    oldfeeRateChanged = pyqtSignal()
    @pyqtProperty(str, notify=oldfeeRateChanged)
    def oldfeeRate(self):
        return self._oldfee_rate

    @oldfeeRate.setter
    def oldfeeRate(self, oldfeerate):
        if self._oldfee_rate != oldfeerate:
            self._oldfee_rate = oldfeerate
            self.oldfeeRateChanged.emit()

    def get_tx(self):
        assert self._txid
        self._orig_tx = self._wallet.wallet.db.get_transaction(self._txid)
        assert self._orig_tx

        if not isinstance(self._orig_tx, PartialTransaction):
            self._orig_tx = PartialTransaction.from_tx(self._orig_tx)

        if not self._orig_tx.add_info_from_wallet_and_network(wallet=self._wallet.wallet, show_error=self._logger.error):
            return

        self.update_from_tx(self._orig_tx)

        self.oldfee = self.fee
        self.oldfeeRate = self.feeRate
        self.update()

    def tx_verified(self):
        self._valid = False
        self.validChanged.emit()
        self.warning = _('Base transaction has been mined')

    def tx_removed(self):
        self._valid = False
        self.validChanged.emit()
        self.warning = _('Base transaction disappeared')

    def update(self):
        if not self._txid or not self._orig_tx:
            # not initialized yet
            return

        if self._fee_policy.method == FeeMethod.FIXED:
            fee = self._fee_policy.value
            fee_per_kb = 1000 * fee / self._orig_tx.estimated_size()
        else:
            fee_per_kb = self._fee_policy.fee_per_kb(self._wallet.wallet.network)
            if fee_per_kb is None:
                # dynamic method and no network
                self._logger.debug('no fee_per_kb')
                self.warning = _('Cannot determine dynamic fees, not connected')
                return

        new_fee_rate = fee_per_kb / 1000
        if new_fee_rate <= float(self._oldfee_rate):
            self._valid = False
            self.validChanged.emit()
            self.warning = _("The new fee rate needs to be higher than the old fee rate.")
            return

        if fee_per_kb < self._wallet.wallet.relayfee():
            self._valid = False
            self.validChanged.emit()
            self._logger.warning('feerate too low for relay')
            self.warning = messages.MSG_RELAYFEE
            return

        if not self._orig_tx.add_info_from_wallet_and_network(wallet=self._wallet.wallet, show_error=self._logger.error):
            self._valid = False
            self.validChanged.emit()
            self.warning = _("Transaction is missing info from network")
            return

        try:
            self._tx = self._wallet.wallet.dscancel(
                tx=self._orig_tx,
                new_fee_rate=new_fee_rate,
            )
        except CannotDoubleSpendTx as e:
            self._valid = False
            self.validChanged.emit()
            self._logger.error(str(e))
            self.warning = str(e)
            return
        else:
            self.warning = ''

        self._tx.set_rbf(self.rbf)

        self.update_from_tx(self._tx)
        self.update_fee_warning_from_tx(tx=self._tx, invoice_amt=None)

        self._valid = True
        self.validChanged.emit()

    @pyqtSlot(result=str)
    def getNewTx(self):
        return str(self._tx)


class QETxCpfpFeeBumper(TxFeeSlider, TxMonMixin):
    _logger = get_logger(__name__)

    def __init__(self, parent=None):
        super().__init__(parent)

        self._input_amount = QEAmount()
        self._output_amount = QEAmount()
        self._total_fee = QEAmount()
        self._total_fee_rate = 0
        self._total_size = 0

        self._parent_tx = None
        self._new_tx = None
        self._parent_tx_size = 0
        self._parent_fee = 0  # type: int | None
        self._max_fee = 0
        self._txid = ''
        self._rbf = True

    totalFeeChanged = pyqtSignal()
    @pyqtProperty(QVariant, notify=totalFeeChanged)
    def totalFee(self) -> QEAmount:
        return self._total_fee

    @totalFee.setter
    def totalFee(self, totalfee: QEAmount):
        assert totalfee is None or isinstance(totalfee, QEAmount)
        if self._total_fee != totalfee:
            self._total_fee.copyFrom(totalfee)
            self.totalFeeChanged.emit()

    totalFeeRateChanged = pyqtSignal()
    @pyqtProperty(str, notify=totalFeeRateChanged)
    def totalFeeRate(self):
        return self._total_fee_rate

    @totalFeeRate.setter
    def totalFeeRate(self, totalfeerate):
        if self._total_fee_rate != totalfeerate:
            self._total_fee_rate = totalfeerate
            self.totalFeeRateChanged.emit()

    inputAmountChanged = pyqtSignal()
    @pyqtProperty(QEAmount, notify=inputAmountChanged)
    def inputAmount(self):
        return self._input_amount

    outputAmountChanged = pyqtSignal()
    @pyqtProperty(QEAmount, notify=outputAmountChanged)
    def outputAmount(self):
        return self._output_amount

    totalSizeChanged = pyqtSignal()
    @pyqtProperty(int, notify=totalSizeChanged)
    def totalSize(self):
        return self._total_size

    def get_tx(self):
        assert self._txid
        self._parent_tx = self._wallet.wallet.db.get_transaction(self._txid)
        assert self._parent_tx

        if isinstance(self._parent_tx, PartialTransaction):
            self._logger.error('unexpected PartialTransaction')
            return

        self._parent_tx_size = self._parent_tx.estimated_size()
        self._parent_fee = self._wallet.wallet.get_tx_info(self._parent_tx).fee

        if self._parent_fee is None:
            self._logger.error(_("Can't CPFP: unknown fee for parent transaction."))
            self.warning = _("Can't CPFP: unknown fee for parent transaction.")
            return

        self._new_tx = self._wallet.wallet.cpfp(self._parent_tx, 0)
        self._total_size = self._parent_tx_size + self._new_tx.estimated_size()
        self.totalSizeChanged.emit()
        self._max_fee = self._new_tx.output_value()
        self._input_amount.satsInt = self._max_fee

        self.update()

    def get_child_fee_from_total_feerate(self, fee_per_kb: Optional[int]) -> Optional[int]:
        if fee_per_kb is None:
            return None
        package_fee = FeePolicy.estimate_fee_for_feerate(fee_per_kb=fee_per_kb, size=self._total_size)
        return self.get_child_fee_from_total_fee(package_fee)

    def get_child_fee_from_total_fee(self, fee: int) -> int:
        child_fee = fee - self._parent_fee
        child_fee = min(self._max_fee, child_fee)
        return child_fee

    def tx_verified(self):
        self._valid = False
        self.validChanged.emit()
        self.warning = _('Base transaction has been mined')

    def tx_removed(self):
        self._valid = False
        self.validChanged.emit()
        self.warning = _('Base transaction disappeared')

    def update(self):
        if not self._txid:  # not initialized yet
            return

        assert self._parent_tx

        self._valid = False
        self.validChanged.emit()
        self.warning = ''

        if self._parent_fee is None:
            self._logger.error(_("Can't CPFP: unknown fee for parent transaction."))
            self.warning = _("Can't CPFP: unknown fee for parent transaction.")
            return

        if self._fee_policy.method == FeeMethod.FIXED:
            fee = self.get_child_fee_from_total_fee(self._fee_policy.value)
        else:
            fee_per_kb = self._fee_policy.fee_per_kb(self._wallet.wallet.network)
            if fee_per_kb is None:
                # dynamic method and no network
                self._logger.debug('no fee_per_kb')
                self.warning = _('Cannot determine dynamic fees, not connected')
                return
            fee = self.get_child_fee_from_total_feerate(fee_per_kb=fee_per_kb)

        if fee is None:
            self._logger.warning('no fee')
            self.warning = _('No fee')
            return
        if fee > self._max_fee:
            self._logger.warning('max fee exceeded')
            self.warning = _('Max fee exceeded')
            return
        min_child_fee = FeePolicy.estimate_fee_for_feerate(fee_per_kb=self._wallet.wallet.relayfee(), size=self._total_size)
        if fee < min_child_fee:
            self._logger.warning('feerate too low for relay')
            self.warning = messages.MSG_RELAYFEE
            return

        comb_fee = fee + self._parent_fee
        comb_feerate = comb_fee / self._total_size

        if comb_feerate < (self._parent_fee / self._parent_tx_size):
            self._logger.debug('combined feerate below parent tx feerate')
            self.warning = _('Combined feerate should be greater than the parent tx feerate')
            return

        self._fee.satsInt = fee
        self._output_amount.satsInt = self._max_fee - fee
        self.outputAmountChanged.emit()

        self._total_fee.satsInt = fee + self._parent_fee
        self._total_fee_rate = str(quantize_feerate(comb_feerate))

        try:
            self._new_tx = self._wallet.wallet.cpfp(self._parent_tx, fee)
        except CannotCPFP as e:
            self._logger.error(str(e))
            self.warning = str(e)
            return

        child_feerate = fee / self._new_tx.estimated_size()
        self.feeRate = str(quantize_feerate(child_feerate))

        self.update_inputs_from_tx(self._new_tx)
        self.update_outputs_from_tx(self._new_tx)
        self.update_target()
        self.update_manual_fields()

        self._valid = True
        self.validChanged.emit()

    def update_manual_fields(self):
        if self._fee_method == FeeSlider.FSMethod.MANUAL:
            if self._fee_policy.method == FeeMethod.FIXED:
                self._userFeerate = self._total_fee_rate
                self.userFeerateChanged.emit()
            else:
                self._userFee = self._total_fee.satsStr
                self.userFeeChanged.emit()

    @pyqtSlot(result=str)
    def getNewTx(self):
        return str(self._new_tx)


class QETxSweepFinalizer(QETxFinalizer):
    _logger = get_logger(__name__)

    txinsRetrieved = pyqtSignal()

    def __init__(self, parent=None):
        super().__init__(parent)

        self._private_keys = ''
        self._txins_and_keys = None  # type: tuple[Sequence[PartialTxInput], Mapping[bytes, bytes]] | None
        self._amount = QEAmount(is_max=True)

        self.txinsRetrieved.connect(self.update)

    privateKeysChanged = pyqtSignal()
    @pyqtProperty(str, notify=privateKeysChanged)
    def privateKeys(self):
        return self._private_keys

    @privateKeys.setter
    def privateKeys(self, private_keys):
        if self._private_keys != private_keys:
            self._private_keys = private_keys
            self.update_privkeys()
            self.privateKeysChanged.emit()

    def make_sweep_tx(self):
        address = self._wallet.wallet.get_receiving_address()
        assert self._wallet.wallet.is_mine(address)
        assert self._txins_and_keys is not None

        coins, keypairs = copy.deepcopy(self._txins_and_keys)
        outputs = [PartialTxOutput.from_address_and_value(address, value='!')]

        tx = self._wallet.wallet.make_unsigned_transaction(
            coins=coins, outputs=outputs, fee_policy=self._fee_policy, rbf=self._rbf, is_sweep=True)
        self._logger.debug('fee: %d, inputs: %d, outputs: %d' % (tx.get_fee(), len(tx.inputs()), len(tx.outputs())))

        tx.sign(keypairs)
        return tx

    def update_privkeys(self):
        privkeys = keystore.get_private_keys(self._private_keys)

        @ignore_if_destroyed(self)
        def fetch_privkeys_info():
            try:
                coins, keypairs = self._wallet.wallet.network.run_from_another_thread(sweep_preparations(privkeys, self._wallet.wallet.network))
                self._txins_and_keys = coins, keypairs
                self._logger.debug(f'found {len(coins)} utxos we can sweep')
            except NetworkException as e:
                self.warning = _('Network error') + ': ' + str(e)
                return
            except UserFacingException as e:
                self.warning = str(e)
                return
            self.txinsRetrieved.emit()

        threading.Thread(target=fetch_privkeys_info, daemon=True).start()

    def update(self):
        if not self._wallet:
            self._logger.debug('wallet not set, ignoring update()')
            return
        if not self._private_keys:
            self._logger.debug('private keys not set, ignoring update()')
            return
        if self._txins_and_keys is None:
            self._logger.debug('txins not set, ignoring update()')
            return

        try:
            # make unsigned transaction
            tx = self.make_sweep_tx()
        except NoDynamicFeeEstimates:
            self.warning = _('No dynamic fee estimates available')
            self._valid = False
            self.validChanged.emit()
            return
        except NotEnoughFunds:
            self.warning = _('Not enough funds')
            self._valid = False
            self.validChanged.emit()
            return

        self._tx = tx

        amount = tx.output_value()

        self._effectiveAmount.satsInt = amount
        self.effectiveAmountChanged.emit()

        self.update_from_tx(tx)
        self.update_fee_warning_from_tx(tx=self._tx, invoice_amt=amount)

        self._valid = True
        self.validChanged.emit()

        self.on_signed_tx(False, tx)

    @pyqtSlot()
    def send(self):
        self._wallet.broadcast(self._tx)
        self._wallet.wallet.set_label(self._tx.txid(), _('Sweep transaction'))
