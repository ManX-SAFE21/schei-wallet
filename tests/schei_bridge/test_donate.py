"""Schȅi, owner 20/12/2026: the free offer («Ti piace Schȅi?») — rules in electrum/eh_donate.py."""
import datetime
import os
import re
import unittest
from unittest import mock

from electrum import constants, eh_donate as D
from electrum.segwit_addr import decode_segwit_address

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
COMP = os.path.join(ROOT, 'electrum', 'gui', 'qml', 'components')


def src(*parts):
    with open(os.path.join(ROOT, *parts), encoding='utf-8') as f:
        return f.read()


def on(net):
    return mock.patch.object(constants, 'net', net)


class TestAddresses(unittest.TestCase):

    def test_hundred_each_valid_and_distinct(self):
        for lst, hrp in ((D.ADDRESSES_MAINNET, 'bc'), (D.ADDRESSES_TESTNET4, 'tb')):
            self.assertEqual(100, len(lst))
            self.assertEqual(100, len(set(lst)))
            for a in lst:
                self.assertTrue(a.startswith(hrp + '1q'), a)
                witver, prog = decode_segwit_address(hrp, a)
                self.assertEqual((0, 20), (witver, len(prog or b'')), a)

    def test_the_net_chooses_the_list(self):
        with on(constants.BitcoinMainnet):
            self.assertEqual(D.ADDRESSES_MAINNET, D.addresses())
        with on(constants.BitcoinTestnet4):
            self.assertEqual(D.ADDRESSES_TESTNET4, D.addresses())
        for other in (constants.BitcoinTestnet, constants.BitcoinRegtest, constants.BitcoinSignet):
            with on(other):
                self.assertEqual((), D.addresses())
                self.assertIsNone(D.address_for(datetime.date(2027, 5, 1)))

    def test_lists_match_the_files_given_by_the_owner_when_present(self):
        base = os.path.join(ROOT, '..', '..', '..')
        # (the owner's text files live outside the repo: only checked where they exist)
        for name, lst in (('donazioni-indirizzi-mainnet.txt', D.ADDRESSES_MAINNET),
                          ('donazioni-indirizzi-testnet4.txt', D.ADDRESSES_TESTNET4)):
            p = os.path.join(base, name)
            if os.path.exists(p):
                got = [l.strip() for l in open(p, encoding='utf-8') if l.strip() and not l.startswith('#')]
                self.assertEqual(got, list(lst))


class TestQuarter(unittest.TestCase):

    def test_quarters_since_2027(self):
        d = datetime.date
        self.assertEqual(0, D.quarter_index(d(2027, 1, 1)))
        self.assertEqual(0, D.quarter_index(d(2027, 3, 31)))
        self.assertEqual(1, D.quarter_index(d(2027, 4, 1)))
        self.assertEqual(3, D.quarter_index(d(2027, 12, 31)))
        self.assertEqual(4, D.quarter_index(d(2028, 1, 1)))
        self.assertEqual(99, D.quarter_index(d(2051, 12, 31)))
        self.assertEqual(100, D.quarter_index(d(2052, 1, 1)))

    def test_before_2027_is_the_first(self):
        self.assertEqual(0, D.quarter_index(datetime.date(2026, 12, 20)))
        self.assertEqual(0, D.quarter_index(datetime.date(2020, 1, 1)))

    def test_address_for(self):
        with on(constants.BitcoinMainnet):
            self.assertEqual(D.ADDRESSES_MAINNET[0], D.address_for(datetime.date(2026, 12, 20)))
            self.assertEqual(D.ADDRESSES_MAINNET[0], D.address_for(datetime.date(2027, 1, 1)))
            self.assertEqual(D.ADDRESSES_MAINNET[1], D.address_for(datetime.date(2027, 4, 1)))
            self.assertEqual(D.ADDRESSES_MAINNET[99], D.address_for(datetime.date(2051, 12, 31)))
        with on(constants.BitcoinTestnet4):
            self.assertEqual(D.ADDRESSES_TESTNET4[1], D.address_for(datetime.date(2027, 4, 1)))

    def test_list_ended_means_no_address(self):
        for net in (constants.BitcoinMainnet, constants.BitcoinTestnet4):
            with on(net):
                self.assertIsNone(D.address_for(datetime.date(2052, 1, 1)))
                self.assertIsNone(D.address_for(datetime.date(2060, 6, 1)))

    def test_is_donation_address(self):
        with on(constants.BitcoinMainnet):
            self.assertTrue(D.is_donation_address(D.ADDRESSES_MAINNET[7]))
            self.assertFalse(D.is_donation_address(D.ADDRESSES_TESTNET4[0]))
            self.assertFalse(D.is_donation_address(''))
            self.assertFalse(D.is_donation_address('bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4'))


class TestRoundSats(unittest.TestCase):

    def test_steps(self):
        self.assertEqual(5500, D.round_sats(5380))
        self.assertEqual(500, D.round_sats(249))        # never 0, minimum 500
        self.assertEqual(500, D.round_sats(1))
        self.assertEqual(9500, D.round_sats(9740))
        self.assertEqual(10000, D.round_sats(9760))
        self.assertEqual(11000, D.round_sats(10600))    # from 10.000 up: thousands
        self.assertEqual(50000, D.round_sats(50000))
        self.assertEqual(50000, D.round_sats(50400))    # up to 50.000 included: nearest 1.000
        self.assertEqual(55000, D.round_sats(52600))    # above: nearest 5.000
        self.assertEqual(110000, D.round_sats(109000))


class TestProposals(unittest.TestCase):

    def test_six_targets(self):
        p = D.proposals(1080)       # about 1.080 sat per euro
        self.assertEqual([5, 10, 20, 30, 50, 100], [e for _, e in p])
        self.assertEqual([5500, 11000, 22000, 32000, 55000, 110000], [s for s, _ in p])
        self.assertEqual([False] * 5 + [True], [D.is_super(e) for _, e in p])

    def test_bitcoin_price_doubling_halves_the_sats(self):
        a = D.proposals(1000)       # satoshi for one euro
        b = D.proposals(500)        # the bitcoin price doubled: half the satoshi for one euro
        for (sa, _), (sb, _) in zip(a, b):
            self.assertLessEqual(abs(sa - 2 * sb), 2 * 5000)        # within one rounding step
        self.assertEqual(5000, a[0][0])
        self.assertEqual(2500, b[0][0])
        self.assertEqual(100000, a[5][0])
        self.assertEqual(50000, b[5][0])

    def test_no_rate_means_manual_entry(self):
        for bad in (None, 0, 0.0, -5, 'x', float('nan'), float('inf')):
            self.assertIsNone(D.proposals(bad), bad)

    def test_never_under_500(self):
        self.assertTrue(all(s >= 500 for s, _ in D.proposals(0.01)))

    def test_currency_scale(self):
        # a currency with small units (x100): the same targets in its own units
        p = D.proposals(10, mult=100)
        self.assertEqual([500, 1000, 2000, 3000, 5000, 10000], [e for _, e in p])
        self.assertTrue(D.is_super(10000, 100))

    def test_link(self):
        self.assertEqual('bitcoin:%s?amount=0.00011' % D.ADDRESSES_MAINNET[0], D.bip21(D.ADDRESSES_MAINNET[0], 11000))
        self.assertEqual('bitcoin:x?amount=0.00000546', D.bip21('x', 546))
        self.assertEqual('bitcoin:x?amount=1', D.bip21('x', 100000000))


class TestShouldAsk(unittest.TestCase):
    DAY = 24 * 3600
    NOW = 1_800_000_000
    A = 'bc1qn63u5qcch2l6rp5jgtegx5zdrwc9hxku8jak78'

    def ask(self, **kw):
        a = dict(now=self.NOW, first_seen=self.NOW - 40 * self.DAY, last_asked=0, never=False, online=True, address=self.A)
        a.update(kw)
        return D.should_ask(a['now'], a['first_seen'], a['last_asked'], a['never'], a['online'], a['address'])

    def test_yes_when_all_is_fine(self):
        self.assertTrue(self.ask())
        self.assertTrue(self.ask(last_asked=None))

    def test_never_flag(self):
        self.assertFalse(self.ask(never=True))

    def test_offline(self):
        self.assertFalse(self.ask(online=False))

    def test_first_30_days(self):
        self.assertFalse(self.ask(first_seen=self.NOW - 29 * self.DAY))
        self.assertFalse(self.ask(first_seen=self.NOW))
        self.assertFalse(self.ask(first_seen=None))
        self.assertTrue(self.ask(first_seen=self.NOW - 30 * self.DAY))

    def test_every_90_days(self):
        self.assertFalse(self.ask(last_asked=self.NOW - 89 * self.DAY))
        self.assertTrue(self.ask(last_asked=self.NOW - 90 * self.DAY))

    def test_no_address(self):
        self.assertFalse(self.ask(address=None))
        self.assertFalse(self.ask(address=''))


class TestQmlSources(unittest.TestCase):
    """The offer never sends, signs or broadcasts by itself: it only opens the normal payment."""

    def test_no_sending_in_the_new_files(self):
        for rel in (('electrum', 'eh_donate.py'), ('electrum', 'gui', 'qml', 'qeehdonate.py'),
                    ('electrum', 'gui', 'qml', 'components', 'EhDonateSheet.qml')):
            s = src(*rel)
            code = '\n'.join(l for l in s.split('\n') if not l.lstrip().startswith(('#', '//')))
            for bad in ('broadcast', 'sign', 'doSend', 'finalizer', 'pay_'):
                self.assertNotIn(bad, code, '%s has «%s»' % (rel[-1], bad))

    def test_continue_goes_through_the_normal_payment_path(self):
        sheet = src('electrum', 'gui', 'qml', 'components', 'EhDonateSheet.qml')
        self.assertIn('app.ehDonateGo(', sheet)
        main = src('electrum', 'gui', 'qml', 'components', 'main.qml')
        m = re.search(r'function ehDonateGo\(sats, isSuper\) \{(.*?)\n    \}', main, re.S)
        self.assertIsNotNone(m)
        # only builds the link and hands it to the same place a scanned QR / bitcoin: intent goes
        self.assertIn('app.pendingIntent = uri', m.group(1))
        for bad in ('sign', 'broadcast', 'send(', 'finalizer'):
            self.assertNotIn(bad, m.group(1))
        view = src('electrum', 'gui', 'qml', 'components', 'WalletMainView.qml')
        self.assertIn('piResolver.recipient = app.pendingIntent', view)

    def test_make_an_offer_in_about_and_always_opens(self):
        about = src('electrum', 'gui', 'qml', 'components', 'EhAboutPage.qml')
        self.assertIn("qsTr('Make an offer')", about)
        self.assertIn('app.ehDonateOpen()', about)
        self.assertIn("qsTr('Remind me every 3 months')", about)
        main = src('electrum', 'gui', 'qml', 'components', 'main.qml')
        m = re.search(r'function ehDonateOpen\(\) \{(.*?)\n    \}', main, re.S)
        self.assertNotIn('shouldAsk', m.group(1))      # whatever the rules say

    def test_the_payee_name_only_for_the_offer_addresses(self):
        d = src('electrum', 'gui', 'qml', 'components', 'EhInvoiceDialog.qml')
        self.assertIn('EhDonate.isOffer(invoice.address)', d)
        self.assertIn("visible: dialog.isOffer", d)

    def test_the_sheet_is_shown_only_by_the_rules(self):
        main = src('electrum', 'gui', 'qml', 'components', 'main.qml')
        m = re.search(r'function ehDonateTry\(\) \{(.*?)\n    \}', main, re.S).group(1)
        for needle in ('EhDonate.shouldAsk(true)', 'Network.isConnected', '_ehHeirHomeBusy()', 'EhDonate.markAsked()', 'isWatchOnly'):
            self.assertIn(needle, m)

    def test_strings_italian_and_veneto(self):
        from electrum.eh_strings import STRINGS
        sheet = src('electrum', 'gui', 'qml', 'components', 'EhDonateSheet.qml')
        about = src('electrum', 'gui', 'qml', 'components', 'EhAboutPage.qml')
        inv = src('electrum', 'gui', 'qml', 'components', 'EhInvoiceDialog.qml')
        want = set(re.findall(r"qsTr\('((?:[^'\\]|\\.)*)'\)", sheet))
        want |= {'SUPPORT SCHÈI', 'Make an offer', 'Remind me every 3 months', 'To: %1', 'Thank you!', 'Thank you, super donor!'}
        for k in sorted(want):
            k = k.replace("\\'", "'")
            self.assertIn(k, STRINGS['it_IT'], k)
            self.assertIn(k, STRINGS['vec_IT'], k)
        self.assertEqual('Ti piace Schȅi?', STRINGS['it_IT']['Do you like Schȅi?'])
        self.assertEqual('Grazie, superdonatore!', STRINGS['it_IT']['Thank you, super donor!'])
        self.assertIn('Thank you, super donor!', inv)
        self.assertIn("qsTr('Make an offer')", about)


if __name__ == '__main__':
    unittest.main()
