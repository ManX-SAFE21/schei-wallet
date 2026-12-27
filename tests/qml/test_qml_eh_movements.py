# Schȅi, 27/12: the filter "Received" of the movements left the titles of the periods without rows.
import os

import pytest
from PyQt6.QtCore import QAbstractListModel, QCoreApplication, QModelIndex

from electrum.gui.qml import qeapp
from electrum.gui.qml.qetypes import QEAmount
from electrum.gui.qml.qeehmovements import QEEhMovementsModel
from electrum.gui.qml.qetransactionlistmodel import QETransactionListModel as TL

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')
VALUE, SECTION = TL._ROLE_RMAP['value'], TL._ROLE_RMAP['section']


class Source(QAbstractListModel):
    def __init__(self, rows):
        super().__init__()
        self.rows = [{VALUE: QEAmount(amount_sat=v), SECTION: s} for s, v in rows]

    def rowCount(self, index=QModelIndex()):
        return len(self.rows)

    def data(self, index, role):
        return self.rows[index.row()].get(role)


@pytest.fixture(scope='module', autouse=True)
def qapp():
    yield QCoreApplication.instance() or QCoreApplication([])


def shown(m):
    return [(m.data(m.index(i, 0), SECTION), m.data(m.index(i, 0), VALUE).satsInt) for i in range(m.rowCount())]


ROWS = [('mempool', -282), ('today', -220), ('today', 500), ('older', 900), ('older', -1)]


def test_only_the_rows_of_the_filter_in_the_same_order():
    src = Source(ROWS)
    m = QEEhMovementsModel()
    m.setSourceModel(src)
    assert shown(m) == ROWS
    m.show = 'in'
    assert shown(m) == [('today', 500), ('older', 900)]
    m.show = 'out'
    assert shown(m) == [('mempool', -282), ('today', -220), ('older', -1)]
    m.show = 'all'
    assert shown(m) == ROWS


def test_new_and_changed_rows():
    src = Source(ROWS)
    m = QEEhMovementsModel()
    m.setSourceModel(src)
    m.show = 'in'
    src.beginInsertRows(QModelIndex(), 0, 0)
    src.rows.insert(0, {VALUE: QEAmount(amount_sat=70), SECTION: 'mempool'})
    src.endInsertRows()
    assert shown(m)[0] == ('mempool', 70)
    src.rows[0][SECTION] = 'today'
    src.dataChanged.emit(src.index(0, 0), src.index(0, 0), [SECTION])
    assert shown(m)[0] == ('today', 70)
    src.beginResetModel()
    src.rows = []
    src.endResetModel()
    assert shown(m) == []


def test_the_page_uses_it():
    with open(os.path.join(COMP, 'EhMovements.qml'), encoding='utf-8') as f:
        s = f.read()
    assert 'model: page.movements' in s and "property: 'show'; value: page.filter" in s
    assert 'EhMovementsModel {' not in s     # made in the page it crashed the app when the page closed
    assert 'visible: shown' not in s        # no hidden rows: their titles would stay


def test_back_closes_the_address_page_only():
    with open(os.path.join(COMP, 'EhAddressZoom.qml'), encoding='utf-8') as f:
        assert 'focus: true' in f.read()
    # the page under it does not take the focus back (seen on the phone, the fee sheet too)
    with open(os.path.join(COMP, 'controls', 'ElDialog.qml'), encoding='utf-8') as f:
        s = f.read()
    s = s[s.index('onTapped: {'):]
    assert s.index('if (!abstractdialog.activeFocus)') < s.index('forceActiveFocus')
