# Schei: the high-cost warning on «Controlla bene» is our own plain sentence,
# with a decimal comma and no stray backslash (owner 17/12, seen on the phone)
from types import SimpleNamespace

import pytest

from electrum import i18n
from electrum.gui.qml.qetxfinalizer import QETxFinalizer


class _Tx:
    def __init__(self, fee):
        self._fee = fee

    def get_fee(self):
        return self._fee


@pytest.fixture
def lang():
    old = i18n._language_code
    yield lambda code: setattr(i18n, '_language_code', code)
    i18n._language_code = old


def _warn(fee, amount, allow_send=True):
    return QETxFinalizer._eh_fee_warning(
        SimpleNamespace(), tx=_Tx(fee), invoice_amt=amount,
        allow_send=allow_send, long_warning='old text')


def test_ratio_italian(lang):
    lang('it_IT')
    msg = _warn(1206, 10000)
    assert msg == 'Attenzione: il costo dell’invio è molto alto, il 12,06% della somma.'
    assert '\\' not in msg


def test_ratio_veneto(lang):
    lang('vec_IT')
    msg = _warn(1206, 10000)
    assert msg == 'Atension: el costo de l’invio el xe massa alto, el 12,06% de la soma.'


def test_feerate_only(lang):
    lang('it_IT')
    assert _warn(100, 100000) == 'Attenzione: il costo dell’invio è molto alto.'


def test_cannot_send_keeps_electrum_text(lang):
    lang('it_IT')
    assert _warn(1, 100000, allow_send=False).endswith('old text')
