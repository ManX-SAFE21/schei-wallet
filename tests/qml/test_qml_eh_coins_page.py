# Schȅi 1.0.8, page «Quali monete usi?» (owner 27/12): the numbers of the crucible are the ones of
# the payment that Electrum really makes, the coins put in by hand are melted ALL, a blocked coin
# never goes in, and nothing leaves from this page.
import os
import re
from types import SimpleNamespace

from electrum import keystore
from electrum.address_synchronizer import TX_HEIGHT_UNCONFIRMED
from electrum.bitcoin import address_to_script
from electrum.eh_strings import STRINGS
from electrum.fee_policy import FeePolicy
from electrum.gui.qml import qeapp
from electrum.gui.qml.qetxfinalizer import QETxFinalizer
from electrum.simple_config import SimpleConfig
from electrum.transaction import (PartialTransaction, PartialTxInput, PartialTxOutput, TxOutpoint,
                                  TxOutput)

from .. import ElectrumTestCase
from ..test_wallet_vertical import WalletIntegrityHelper

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')
PAY_TO = 'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4'


def _read(*p):
    with open(os.path.join(COMP, *p), encoding='utf-8') as f:
        return f.read()


class TestCoinsNumbers(ElectrumTestCase):

    async def asyncSetUp(self):
        await super().asyncSetUp()
        self.config = SimpleConfig({'electrum_path': self.electrum_path})
        ks = keystore.from_seed('bitter grass shiver impose acquire brush forget axis eager alone wine silver', passphrase='')
        self.w = WalletIntegrityHelper.create_standard_wallet(ks, gap_limit=5, config=self.config)

    def _coin(self, i, sats):
        """A payment of `sats` received on the address number i; gives its "txid:n"."""
        txin = PartialTxInput(prevout=TxOutpoint(txid=bytes([i + 1]) * 32, out_idx=0))
        txin.witness_utxo = TxOutput(scriptpubkey=address_to_script(PAY_TO), value=sats + 500)
        addr = self.w.get_receiving_addresses()[i]
        tx = PartialTransaction.from_io([txin], [PartialTxOutput.from_address_and_value(addr, sats)])
        txin.script_sig = b''
        txin.witness = bytes.fromhex('010101')
        self.w.adb.receive_tx_callback(tx, tx_height=TX_HEIGHT_UNCONFIRMED)
        ops = [c.prevout.to_str() for c in self.w.get_utxos([addr])]
        self.assertEqual(1, len(ops))
        return ops[0]

    def _fin(self, amount, rate=5000):
        log = SimpleNamespace(debug=lambda *a: None)
        f = SimpleNamespace(f_make_tx=None, _wallet=SimpleNamespace(wallet=self.w), _eh_must=[], _eh_coins=[],
                            address=PAY_TO, _fee_policy=FeePolicy(f'feerate:{rate}'), _rbf=True, _logger=log,
                            _amount=SimpleNamespace(isMax=amount == '!', satsInt=0 if amount == '!' else amount))
        for name in ('make_tx', '_eh_make_with', '_eh_spendable', 'ehCoinTray', 'ehAutoCoins', 'ehTry'):
            setattr(f, name, getattr(QETxFinalizer, name).__get__(f))
        return f

    async def test_the_page_says_what_the_payment_is(self):
        a, b, c = self._coin(0, 120_000), self._coin(1, 50_000), self._coin(2, 18_000)
        f = self._fin(150_000)
        for coins in ([a, b], [a, b, c]):
            r = f.ehTry(coins)
            self.assertTrue(r['ok'])
            f._eh_coins = list(coins)
            tx = f.make_tx(150_000)
            # every coin put in is melted, none is added
            self.assertEqual(sorted(coins), sorted(i.prevout.to_str() for i in tx.inputs()))
            self.assertEqual(r['fee'], tx.get_fee())
            self.assertEqual(r['pay'] + r['fee'] + r['change'], r['sum'])
            self.assertEqual(r['sum'], tx.input_value())
            self.assertEqual(r['change'], tx.output_value() - 150_000)

    async def test_can_be_made_faster_later(self):
        # review 27/12: coins chosen by hand (fixed inputs) had lost RBF
        a, b = self._coin(0, 120_000), self._coin(1, 50_000)
        for amount in (100_000, '!'):
            for chosen, must in (([], []), ([a, b], []), ([], [b]), ([a], [b])):
                f = self._fin(amount)
                f._eh_coins, f._eh_must = chosen, must
                tx = f.make_tx(amount)
                self.assertEqual({0xfffffffd}, {i.nsequence for i in tx.inputs()}, (amount, chosen, must))
                self.assertTrue(tx.is_rbf_enabled())

    async def test_the_fee_paid_is_the_one_asked(self):
        a, b = self._coin(0, 120_000), self._coin(1, 50_000)
        fees = []
        for amount in ('!', 150_000):
            f = self._fin(amount)
            alone = f.make_tx(amount)
            f._eh_coins = [a, b]
            tx = f.make_tx(amount)
            self.assertEqual(alone.estimated_size(), tx.estimated_size())
            self.assertGreaterEqual(tx.get_fee(), 5 * tx.estimated_size())
            fees.append(tx.get_fee() - alone.get_fee())
        self.assertEqual(0, fees[0])
        self.assertLess(abs(fees[1]), 100)      # Electrum rounds the change
        # the coins of the automatic choice: the page shows that very payment
        f = self._fin(150_000)
        alone = f.make_tx(150_000)
        self.assertEqual(alone.get_fee(), f.ehTry(f.ehAutoCoins())['fee'])

    async def test_many_coins_are_quick(self):
        for i in range(5):
            self._coin(i, 10_000 + i)
        f = self._fin(500_000)
        n = []
        real = f.make_tx
        f.make_tx = lambda amount: (n.append(1), real(amount))[1]
        ops = [c['outpoint'] for c in f.ehCoinTray()]
        f.ehTry(ops[:1]); first = len(n)
        f.ehTry(ops[:2])
        self.assertLess(len(n) - first, first)      # the whole wallet is not asked again

    async def test_one_coin_more_than_needed_is_said(self):
        a, b = self._coin(0, 120_000), self._coin(1, 50_000)
        f = self._fin(100_000)
        self.assertEqual(0, f.ehTry([a])['extra'])
        r = f.ehTry([a, b])
        self.assertTrue(r['ok'])
        self.assertAlmostEqual(68 * 5, r['extra'], delta=10)
        f._eh_coins = [a, b]
        self.assertEqual(2, len(f.make_tx(100_000).inputs()))

    async def test_not_enough_yet(self):
        a, b = self._coin(0, 120_000), self._coin(1, 50_000)
        f = self._fin(150_000)
        r = f.ehTry([a])
        self.assertFalse(r['ok'])
        self.assertTrue(r['enoughMoney'])
        self.assertEqual(r['need'] - 120_000, r['missing'])
        self.assertGreater(r['need'], 150_000)
        self.assertFalse(f.ehTry([])['ok'])
        self.assertTrue(f.ehTry([a, b])['ok'])

    async def test_not_enough_money_at_all(self):
        a = self._coin(0, 120_000)
        f = self._fin(150_000)
        r = f.ehTry([a])
        self.assertFalse(r['ok'] or r['enoughMoney'])
        self.assertEqual([], f.ehAutoCoins())

    async def test_change_too_small_goes_to_the_miner(self):
        a = self._coin(0, 100_900)
        r = self._fin(100_000).ehTry([a])
        self.assertTrue(r['ok'] and r['small'])
        self.assertEqual((0, 900), (r['change'], r['fee']))

    async def test_blocked_coin_never_goes_in(self):
        a, b = self._coin(0, 120_000), self._coin(1, 500_000)
        self.w.set_frozen_state_of_coins([b], True)
        f = self._fin(100_000)
        tray = f.ehCoinTray()
        self.assertEqual([(a, False), (b, True)], [(c['outpoint'], c['held']) for c in tray])
        self.assertEqual([a], f.ehAutoCoins())
        self.assertFalse(f.ehTry([b])['ok'])
        self.assertEqual(120_000, f.ehTry([a, b])['sum'])
        # a whole address blocked is the same
        self.w.set_frozen_state_of_coins([b], False)
        self.w.set_frozen_state_of_addresses([self.w.get_receiving_addresses()[1]], True)
        self.assertEqual([False, True], [c['held'] for c in f.ehCoinTray()])

    async def test_asking_changes_nothing(self):
        a, b = self._coin(0, 120_000), self._coin(1, 50_000)
        f = self._fin(100_000)
        f._eh_coins = [b]
        f.ehTry([a, b]), f.ehAutoCoins(), f.ehCoinTray(), f.ehTry([])
        self.assertEqual([b], f._eh_coins)

    async def test_everything_needs_all_the_coins(self):
        a, b = self._coin(0, 120_000), self._coin(1, 50_000)
        f = self._fin('!')
        self.assertFalse(f.ehTry([a])['ok'])
        r = f.ehTry([b, a])
        self.assertTrue(r['ok'])
        self.assertEqual((170_000, 0), (r['pay'] + r['fee'], r['change']))

    async def test_the_coin_of_an_unsure_payment_stays_inside(self):
        a, b = self._coin(0, 120_000), self._coin(1, 50_000)
        f = self._fin(100_000)
        f._eh_must, f._eh_coins = [b], [a]
        self.assertEqual({a, b}, {i.prevout.to_str() for i in f.make_tx(100_000).inputs()})


class TestCoinsPage(ElectrumTestCase):

    def test_nothing_leaves_from_the_page(self):
        src = _read('EhCoinPickerDialog.qml')
        for word in ('signAndSend', '.sign(', 'broadcast', 'saveOrShow'):
            self.assertNotIn(word, src)
        # the choice is written in one place only: "Continue" of the preview
        self.assertEqual(1, src.count('finalizer.ehCoins = '))
        self.assertEqual(1, src.count('root.useThem()'))

    def test_texts_in_every_language(self):
        for name in (('EhCoinPickerDialog.qml',), ('controls', 'EhMint.qml')):
            for t in re.findall(r"qsTr\('((?:[^'\\]|\\.)*)'\)", _read(*name)):
                for lang in ('it_IT', 'vec_IT'):
                    self.assertIn(t, STRINGS[lang], f'{name} {lang}')

    def test_no_change_no_third_blow(self):
        self.assertIn('i === 2 && r.change <= 0', _read('EhCoinPickerDialog.qml'))

    def test_another_amount_forgets_the_choice_after_taking_the_amount(self):
        # the amount given by Config lives until the next one is asked: a new count before it is
        # copied made it 0 (27/12, seen on the PC)
        src = _read('EhInvoiceDialog.qml')
        body = src[src.index('function goReview(amount)'):]
        body = body[:body.index('phase = ')]
        self.assertLess(body.index('finalizer.amount = amount'), body.index('finalizer.ehCoins = []'))
        self.assertIn('var drop = !coinsLocked', body)

    def test_back_works(self):
        # Samsung 27/12: with Popup.NoAutoClose the Android Back did nothing, the page never closed
        src = _read('EhCoinPickerDialog.qml')
        self.assertNotIn('NoAutoClose', src)
        catcher = src[src.index('id: backCatcher'):]
        self.assertIn('focus: true', catcher[:300])
        self.assertIn('if (root.previewing) root.backToCoins()', catcher[:500])
