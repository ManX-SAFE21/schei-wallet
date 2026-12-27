# Schȅi 1.0.8 (owner 27/12): € 50 paid stay € 50 in the movements, whatever the price does later.
import os
from decimal import Decimal
from types import SimpleNamespace

from electrum import keystore
from electrum.address_synchronizer import TX_HEIGHT_LOCAL, TX_HEIGHT_UNCONFIRMED
from electrum.bitcoin import COIN, address_to_script
from electrum.eh_strings import STRINGS
from electrum.gui.qml import qeapp
from electrum.gui.qml.qewallet import QEWallet
from electrum.simple_config import SimpleConfig
from electrum.transaction import PartialTransaction, PartialTxInput, PartialTxOutput, TxOutpoint, TxOutput

from .. import ElectrumTestCase
from ..test_wallet_vertical import WalletIntegrityHelper

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')
PAY_TO = 'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4'


def _read(*p):
    with open(os.path.join(COMP, *p), encoding='utf-8') as f:
        return f.read()


class TestKeptEuro(ElectrumTestCase):

    async def asyncSetUp(self):
        await super().asyncSetUp()
        config = SimpleConfig({'electrum_path': self.electrum_path})
        ks = keystore.from_seed('bitter grass shiver impose acquire brush forget axis eager alone wine silver', passphrase='')
        self.w = WalletIntegrityHelper.create_standard_wallet(ks, gap_limit=5, config=config)
        self.fx = SimpleNamespace(ccy='EUR', rate=Decimal(62400), exchange_rate=lambda: self.fx.rate,
                                  ccy_amount_str=lambda v, add_thousands_sep: f'{v:.2f}')
        self.told = 0
        self.q = SimpleNamespace(wallet=self.w, _eh_fiat_pending=set(), _eh_send_price={}, _eh_fx=lambda: self.fx,
                                 ehFiatKept=SimpleNamespace(emit=self._told))
        for name in ('ehSendPrice', '_eh_keep_fiat', 'ehKeptFiat'):
            setattr(self.q, name, getattr(QEWallet, name).__get__(self.q))

    def _told(self):
        self.told += 1

    def _event(self, tx, height):
        if height == TX_HEIGHT_LOCAL:
            self.w.adb.add_transaction(tx)
        else:
            self.w.adb.receive_tx_callback(tx, tx_height=height)
        self.q._eh_fiat_pending.add(tx.txid())
        self.q._eh_keep_fiat()
        return tx.txid()

    def _receive(self, sats, height=TX_HEIGHT_UNCONFIRMED):
        txin = PartialTxInput(prevout=TxOutpoint(txid=bytes([7]) * 32, out_idx=0))
        txin.witness_utxo = TxOutput(scriptpubkey=address_to_script(PAY_TO), value=sats + 500)
        self.addr = self.w.get_receiving_addresses()[0]
        tx = PartialTransaction.from_io([txin], [PartialTxOutput.from_address_and_value(self.addr, sats)])
        txin.script_sig = b''
        txin.witness = bytes.fromhex('010101')
        return self._event(tx, height)

    def _payment(self, sats, fee):
        coin = self.w.get_utxos([self.addr])[0]
        change = coin.value_sats() - sats - fee
        tx = PartialTransaction.from_io([coin], [PartialTxOutput.from_address_and_value(PAY_TO, sats),
                                                 PartialTxOutput.from_address_and_value(self.w.get_change_addresses()[0], change)])
        self.w.sign_transaction(tx, None)
        return tx

    async def test_received_keeps_the_price_of_the_moment(self):
        txid = self._receive(80128)
        self.fx.rate = Decimal(90000)
        self.q._eh_fiat_pending.add(txid)      # told twice: the first one stays
        self.q._eh_keep_fiat()
        self.assertEqual('50.00', self.q.ehKeptFiat(txid, '80128', '80128'))
        self.assertEqual(1, self.told)

    async def test_paid_50_euro_stay_50(self):
        self._receive(1000000)
        sats, fee = 80128, 240
        tx = self._payment(sats, fee)
        self.q.ehSendPrice(tx.txid(), '50', str(sats))
        self.fx.rate = Decimal(59280)          # 5% less, while it leaves
        txid = self._event(tx, TX_HEIGHT_UNCONFIRMED)
        total = str(-sats - fee)
        self.assertEqual('50.15', self.q.ehKeptFiat(txid, total, total))
        self.assertEqual('50.00', self.q.ehKeptFiat(txid, str(sats), total))
        self.assertEqual('0.15', self.q.ehKeptFiat(txid, str(fee), total))
        self.assertTrue(self.w.fiat_value['EUR'][txid].startswith('-50.1'))      # signed, as Electrum does

    async def test_already_in_a_block_uses_the_price_of_the_day(self):
        txid = self._receive(80128, height=100)
        self.assertEqual('', self.q.ehKeptFiat(txid, '80128', '80128'))
        self.assertEqual(set(), self.q._eh_fiat_pending)

    async def test_no_price_yet_waits_for_it(self):
        self.fx.rate = Decimal('NaN')
        txid = self._receive(80128)
        self.assertEqual({txid}, self.q._eh_fiat_pending)
        self.assertEqual('', self.q.ehKeptFiat(txid, '80128', '80128'))
        self.fx.rate = Decimal(62400)
        self.q._eh_keep_fiat()
        self.assertEqual('50.00', self.q.ehKeptFiat(txid, '80128', '80128'))

    async def test_only_saved_not_sent_waits(self):
        self._receive(1000000)
        tx = self._payment(80128, 240)
        txid = self._event(tx, TX_HEIGHT_LOCAL)
        self.assertIsNone(self.w.get_fiat_value(txid, 'EUR'))

    async def test_another_currency_and_no_currency(self):
        txid = self._receive(80128)
        self.fx.ccy = 'USD'
        self.assertEqual('', self.q.ehKeptFiat(txid, '80128', '80128'))
        self.q._eh_fx = lambda: None
        self.assertEqual('', self.q.ehKeptFiat(txid, '80128', '80128'))
        self.q._eh_fiat_pending.add(txid)
        self.q._eh_keep_fiat()

    async def test_wrong_numbers_do_nothing(self):
        for fiat, sats in (('', '100'), ('abc', '100'), ('50', '0'), ('0', '100'), ('NaN', '100')):
            self.q.ehSendPrice('ab' * 32, fiat, sats)
        self.assertEqual({}, self.q._eh_send_price)
        txid = self._receive(80128)
        self.assertEqual('', self.q.ehKeptFiat(txid, '1', '0'))

    async def test_kept_in_the_wallet_file(self):
        txid = self._receive(80128)
        self.assertIn('fiat_value', self.w.db.dump())
        self.assertIn(txid, self.w.db.dump().split('"fiat_value"')[1])


def test_the_pages_use_it():
    assert 'row.model.txid)' in _read('EhMovements.qml')
    assert 'row.model.txid)' in _read('controls', 'EhHistoryPanel.qml')
    d = _read('EhTxDetailsPage.qml')
    assert 'app.ehEuro(tx.fee)' not in d      # the cost at the price of the movement, not of today
    s = _read('EhInvoiceDialog.qml')
    assert s.index('ehSendPrice(') < s.index('finalizer.signAndSend()')


def test_texts():
    for lang in ('it_IT', 'vec_IT'):
        for t in ('To who you paid', 'Worth today'):
            assert STRINGS[lang].get(t)
