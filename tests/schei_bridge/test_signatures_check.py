"""Electrum 4.9.0 removed Transaction.verify_sig_for_txin: the signature check of the
inheritance (bal.engine.signatures._is_valid) must still tell a good signature from a bad one."""
import electrum_ecc as ecc

from electrum import constants
from electrum.bitcoin import pubkey_to_address
from electrum.descriptor import get_singlesig_descriptor_from_legacy_leaf
from electrum.transaction import PartialTransaction, PartialTxInput, PartialTxOutput, TxOutpoint
from electrum.plugins.bal.engine import signatures


def _signed():
    constants.BitcoinTestnet.set_as_network()
    priv = ecc.ECPrivkey(bytes.fromhex('11' * 32))
    pub = priv.get_public_key_bytes(compressed=True)
    addr = pubkey_to_address('p2wpkh', pub.hex())
    txin = PartialTxInput(prevout=TxOutpoint(txid=bytes.fromhex('aa' * 32), out_idx=0))
    txin.script_descriptor = get_singlesig_descriptor_from_legacy_leaf(pubkey=pub.hex(), script_type='p2wpkh')
    txin._trusted_value_sats = 100_000
    txin.witness_utxo = PartialTxOutput.from_address_and_value(addr, 100_000)
    tx = PartialTransaction.from_io([txin], [PartialTxOutput.from_address_and_value(addr, 90_000)], locktime=0)
    tx.sign({pub: priv.get_secret_bytes()})
    return tx, pub, tx.inputs()[0].sigs_ecdsa[pub]


def test_good_signature_is_valid():
    tx, pub, sig = _signed()
    assert signatures._is_valid(tx, 0, pub, sig)


def test_signature_of_another_key_is_not_valid():
    tx, _pub, sig = _signed()
    other = ecc.ECPrivkey(bytes.fromhex('22' * 32)).get_public_key_bytes(compressed=True)
    assert not signatures._is_valid(tx, 0, other, sig)


def test_signature_on_changed_outputs_is_not_valid():
    tx, pub, sig = _signed()
    tx.outputs()[0].value = 80_000
    tx.invalidate_ser_cache()
    assert not signatures._is_valid(tx, 0, pub, sig)
