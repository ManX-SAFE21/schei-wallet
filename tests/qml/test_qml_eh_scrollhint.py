# Schȅi (owner 22/12): when a page goes on below the screen, a small leather seal with two gold arrows says so;
# a tap scrolls down; nothing when the content fits or at the end.
import glob
import os
import subprocess
import sys
from unittest import TestCase

from electrum.gui.qml import qeapp

COMP = os.path.join(os.path.dirname(qeapp.__file__), "components")

# run apart: the other QML tests of this process already own a QCoreApplication (no windows)
PROBE = r"""
import sys
from PyQt6.QtCore import QUrl, QEventLoop, QTimer, QPoint, Qt
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickView, QQuickItem
from PyQt6.QtTest import QTest

app = QGuiApplication([])
view = QQuickView()
view.setSource(QUrl.fromLocalFile(sys.argv[1]))
assert not view.errors(), [e.toString() for e in view.errors()]
view.show()

def wait(ms):
    loop = QEventLoop()
    QTimer.singleShot(ms, loop.quit)
    loop.exec()

root = view.rootObject()
flick = root.findChild(QQuickItem, "probeFlick")
hint = root.findChild(QQuickItem, "ehScrollHint")
y = lambda: flick.property("contentY")
tap = lambda: QTest.mouseClick(view, Qt.MouseButton.LeftButton, pos=QPoint(196, 600 - 28))
wait(300)
assert hint.property("more") and hint.isVisible(), "overflow: the hint shows"
tap()
wait(800)
assert abs(y() - (600 - 92 - 150)) < 2, "one tap: the first hidden line comes just under the page top: %s" % y()
tap()
wait(800)
tap()
wait(900)
assert abs(y() - 900) < 2, "it stops at the end: %s" % y()
assert not hint.property("more") and not hint.isVisible(), "hidden at the end"
flick.setProperty("contentY", 500.0)
wait(800)
assert hint.isVisible(), "back when you scroll up"
flick.setProperty("contentY", 0.0)
flick.setProperty("contentHeight", 620.0)
wait(800)
assert not hint.property("more") and not hint.isVisible(), "only the empty margin is left: no hint"
print("OK")
"""

PAGE = """
import QtQuick
import "%s"
Item {
    width: 393; height: 600
    Item {   // the fixed top of a page, like EhBackBar
        z: 10; width: parent.width; height: 150
        function spacerHeight(sp) { return 128 + sp }
    }
    Flickable {
        id: flick
        objectName: "probeFlick"
        anchors.fill: parent
        contentHeight: 1500
        EhScrollHint { flickable: flick }
    }
}
"""


class TestScrollHint(TestCase):

    def test_shows_scrolls_and_hides(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            page, probe = os.path.join(d, "page.qml"), os.path.join(d, "probe.py")
            with open(page, "w", encoding="utf-8") as f:
                f.write(PAGE % QUrlPath(os.path.join(COMP, "controls")))
            with open(probe, "w", encoding="utf-8") as f:
                f.write(PROBE)
            env = dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software")
            r = subprocess.run([sys.executable, probe, page], capture_output=True, text=True,
                               timeout=60, env=env)
            self.assertEqual(0, r.returncode, r.stdout + r.stderr)
            self.assertIn("OK", r.stdout)

    def test_on_every_long_page_and_sheet(self):
        # every Schȅi page with a vertical list; not the keypads (the chevrons would cover keys), nor
        # the coins of a payment: that list goes sideways and has its own bar (1.0.8)
        no_hint = {"EhPinDialog", "EhChangePinDialog", "WCEasyPin", "WCEasyHaveSeed", "EhCoinPickerDialog"}
        files = (glob.glob(os.path.join(COMP, "Eh*.qml")) + glob.glob(os.path.join(COMP, "wizard", "WCEasy*.qml"))
                 + [os.path.join(COMP, "controls", "EhBottomSheet.qml")])
        missing = []
        for p in files:
            name = os.path.basename(p)[:-4]
            src = open(p, encoding="utf-8").read()
            if ("Flickable {" in src or "ListView {" in src) and "EhScrollHint {" not in src and name not in no_hint:
                missing.append(name)
        self.assertEqual([], missing)


def QUrlPath(path):
    from PyQt6.QtCore import QUrl
    return QUrl.fromLocalFile(path).toString()
