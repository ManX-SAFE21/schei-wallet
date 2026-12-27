# Schȅi (owner 27/12): the movements shown by EhMovements.qml, all / received / sent.
# Before, the page hid the rows but the titles of the periods (TODAY, YESTERDAY...) stayed, empty.
from PyQt6.QtCore import pyqtProperty, pyqtSignal, QSortFilterProxyModel

from .qetransactionlistmodel import QETransactionListModel


class QEEhMovementsModel(QSortFilterProxyModel):
    """sourceModel: a QETransactionListModel (its order is kept); show: 'all', 'in' or 'out'.

    Kept by QEWallet, never made in QML: destroyed with the page it crashed the app."""

    _VALUE = QETransactionListModel._ROLE_RMAP['value']

    showChanged = pyqtSignal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._show = 'all'

    @pyqtProperty(str, notify=showChanged)
    def show(self):
        return self._show

    @show.setter
    def show(self, show):
        if self._show != show:
            self._show = show
            self.invalidateFilter()
            self.showChanged.emit()

    def filterAcceptsRow(self, s_row, s_parent):
        if self._show == 'all':
            return True
        m = self.sourceModel()
        incoming = m.data(m.index(s_row, 0, s_parent), self._VALUE).satsInt >= 0     # as the arrow of the row
        return incoming == (self._show == 'in')
