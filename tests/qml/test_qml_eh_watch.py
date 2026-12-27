# Schȅi, 27/12: «Solo da guardare» takes only a public master key. Electrum's page took the private one too.
import os
import re

from electrum import constants
from electrum.bip32 import BIP32Node
from electrum.gui.qml import qeapp, qewizard
from electrum.gui.qml.qebitcoin import QEBitcoin

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')


def _page():
    with open(os.path.join(COMP, 'wizard', 'WCEasyWatch.qml'), encoding='utf-8') as f:
        return f.read()


def _res():
    s = _page()
    private, public = re.search(r"/(\^\[a-zA-Z\]prv)/", s).group(1), re.search(r"/(\^\[xyztuv\]pub[^/]+)/", s).group(1)
    assert s.index(private) < s.index(public)      # the private one is refused first
    return re.compile(private), re.compile(public)


def test_public_yes_private_no():
    private, public = _res()
    for net in (constants.BitcoinMainnet, constants.BitcoinTestnet):
        for xtype in ('standard', 'p2wpkh', 'p2wpkh-p2sh', 'p2wsh', 'p2wsh-p2sh'):
            n = BIP32Node.from_rootseed(b'schei' * 8, xtype=xtype)
            xpub, xprv = n.to_xpub(net=net), n.to_xprv(net=net)
            assert private.match(xprv) and not public.match(xprv), xtype
            single = xtype in ('standard', 'p2wpkh', 'p2wpkh-p2sh')      # the others: several signers
            assert bool(public.match(xpub)) == single and not private.match(xpub), xtype
            if net is constants.net and single:
                assert QEBitcoin(None).verifyMasterKey(xpub, 'standard')


def test_the_key_is_kept_only_when_right():
    s = _page()
    f = s[s.index('function useKey(text) {'):s.index('function goOn()')]
    assert f.count('key = t') == 1 and f.index("key = ''") < f.index('key = t')
    assert "bitcoin.verifyMasterKey(t, 'standard'))\n            key = t" in f
    assert "wizard_data['master_key'] = key" in s and 'securePage: true' in s


def test_the_wizard_uses_it():
    with open(qewizard.__file__, encoding='utf-8') as f:
        assert "'have_master_key': {'gui': 'WCEasyWatch'}" in f.read()
