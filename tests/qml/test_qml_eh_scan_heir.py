# Schȅi (owner 18/12): the camera of «Leggi QR» on the heir page looks like the camera of INVIA (EhScanDialog +
# the shared EhCameraBox), and keeps every safety line of Electrum's generic ScanDialog.
import os
import re
from unittest import TestCase

from electrum import eh_strings
from electrum.gui.qml import qeapp

COMP = os.path.join(os.path.dirname(qeapp.__file__), 'components')


def _read(*p):
    return open(os.path.join(COMP, *p), encoding='utf-8').read()


class TestHeirScanLooksLikeInvia(TestCase):

    def test_heir_page_uses_the_schei_dialog(self):
        s = _read('EhHeirPersonPage.qml')
        self.assertIn('app.ehScanDialog.createObject', s)
        self.assertNotIn('app.scanDialog', s)
        self.assertIn('EhScanDialog {}', _read('main.qml'))

    def test_one_camera_box_for_both(self):
        self.assertIn('EhCameraBox {', _read('EhSendDialog.qml'))
        self.assertIn('EhCameraBox {', _read('EhScanDialog.qml'))
        box = _read('controls', 'EhCameraBox.qml')
        self.assertIn('QRScan {', box)
        # the viewfinder lives only in the box, not copied in the pages
        for n in ('EhSendDialog.qml', 'EhScanDialog.qml'):
            self.assertNotIn('QRScan', _read(n), n)
            self.assertNotIn('scanLine', _read(n), n)

    def test_keeps_the_safety_of_scandialog(self):
        s = _read('EhScanDialog.qml')
        generic = _read('ScanDialog.qml')
        # screen black in screenshots while the camera is visible
        b = re.search(r"Binding\s*\{([^}]*)\}", s).group(1)
        self.assertIn("target: AppController", b)
        self.assertIn("property: 'secureWindow'", b)
        self.assertIn('when: scanDialog.visible', b)
        self.assertRegex(b, r'value:\s*true')
        self.assertIn("property: 'secureWindow'", generic)
        # camera stopped when the page hides or closes
        self.assertIn('onAboutToHide: cam.stop()', s)
        self.assertRegex(s, r'function doClose\(\) \{\s*cam\.stop\(\)\s*Qt\.callLater\(doReject\)')
        self.assertIn('onClosed: destroy()', s)
        # same API
        self.assertIn('signal foundText(data: string)', s)
        self.assertIn('Qt.callLater(doReject)', generic)

    def test_cancel_and_back_both_close_it(self):
        s = _read('EhScanDialog.qml')
        self.assertEqual(2, s.count('scanDialog.doClose()'))

    def test_texts_in_italian_and_veneto(self):
        for key in ('Read the heir’s address', 'Point the camera at the QR code of the address the heir gave you.',
                    'Scan a QR code.'):
            for lang in ('it_IT', 'vec_IT'):
                self.assertTrue(eh_strings.STRINGS[lang].get(key), (lang, key))
        self.assertEqual('Leggi l’indirizzo dell’erede', eh_strings.STRINGS['it_IT']['Read the heir’s address'])
