# Schȅi (owner 16/11, Galaxy A15 = Android 14, not edge-to-edge): the Qt window was 2260 px tall
# in a visible area of 2125 px, its bottom 48 dp under the Android keys, while
# getNavigationBarHeight() said 0, so every page and sheet ended under the keys.
# QEAppController now measures that part and tells QML (navigationBarHeight).
import types
from unittest import TestCase, mock

from electrum.gui.qml import qeapp


class _View:
    def __init__(self, top=0, height=0, children=()):
        self._top, self._h, self._c = top, height, list(children)

    def getTop(self): return self._top
    def getHeight(self): return self._h
    def getChildCount(self): return len(self._c)
    def getChildAt(self, i): return self._c[i]


def _android(content, density=2.8125):
    decor = types.SimpleNamespace(findViewById=lambda _id: content)
    metrics = types.SimpleNamespace(density=density)
    activity = types.SimpleNamespace(getResources=lambda: types.SimpleNamespace(getDisplayMetrics=lambda: metrics))
    return mock.patch.multiple(qeapp, create=True, jview=decor, jpythonActivity=activity, cast=lambda _cls, o: o)


def _me():
    return types.SimpleNamespace(logger=mock.Mock())


class TestNavBarUnderKeys(TestCase):

    def test_galaxy_a15(self):
        # A15: QtRootLayout 2125 px, QtWindow 2260 px, density 450 dpi -> 48 dp under the keys
        content = _View(height=2125, children=[_View(height=2125, children=[_View(0, 2260)])])
        with _android(content):
            self.assertEqual(48, qeapp.QEAppController._qtWindowUnderKeysDp(_me()))

    def test_window_fits(self):
        content = _View(height=2125, children=[_View(height=2125, children=[_View(0, 2125)])])
        with _android(content):
            self.assertEqual(0, qeapp.QEAppController._qtWindowUnderKeysDp(_me()))

    def test_not_laid_out_yet(self):
        with _android(_View()):
            self.assertEqual(0, qeapp.QEAppController._qtWindowUnderKeysDp(_me()))
        with _android(_View(children=[_View(height=0, children=[_View(0, 2260)])])):
            self.assertEqual(0, qeapp.QEAppController._qtWindowUnderKeysDp(_me()))
        with _android(None):
            self.assertEqual(0, qeapp.QEAppController._qtWindowUnderKeysDp(_me()))

    def test_java_error_gives_zero(self):
        decor = types.SimpleNamespace(findViewById=mock.Mock(side_effect=RuntimeError("jni")))
        with mock.patch.multiple(qeapp, create=True, jview=decor, cast=lambda _c, o: o):
            self.assertEqual(0, qeapp.QEAppController._qtWindowUnderKeysDp(_me()))

    def test_recheck_tells_qml_only_on_change(self):
        me = _me()
        me._navBarDp = 0
        me.systemBarsChanged = mock.Mock()
        me._getSystemBarHeight = mock.Mock(return_value=48)
        qeapp.QEAppController.recheckSystemBars(me)
        self.assertEqual(48, me._navBarDp)
        me.systemBarsChanged.emit.assert_called_once()
        qeapp.QEAppController.recheckSystemBars(me)
        me.systemBarsChanged.emit.assert_called_once()

    def test_timer_stops_after_15_s(self):
        me = _me()
        me._barsChecks = 0
        me._barsTimer = mock.Mock()
        me.recheckSystemBars = mock.Mock()
        for _ in range(29):
            qeapp.QEAppController._onBarsTimer(me)
        me._barsTimer.stop.assert_not_called()
        qeapp.QEAppController._onBarsTimer(me)
        me._barsTimer.stop.assert_called_once()
        self.assertEqual(30, me.recheckSystemBars.call_count)

    def test_back_in_the_app_window_fits_again(self):
        # owner 16/11: at the start 48 dp, back in the app the window fits (0): the strip must go
        me = _me()
        me._navBarDp = 48
        me._barsChecks = 30
        me._barsTimer = mock.Mock()
        me.systemBarsChanged = mock.Mock()
        me.isAndroid = lambda: True
        me.enforcesEdgeToEdge = lambda: False
        me._getSystemBarHeight = mock.Mock(return_value=0)
        me.recheckSystemBars = lambda: qeapp.QEAppController.recheckSystemBars(me)
        qeapp.QEAppController.watchSystemBars(me)
        self.assertEqual(0, me._navBarDp)
        me.systemBarsChanged.emit.assert_called_once()
        self.assertEqual(0, me._barsChecks)  # looks again for 15 s
        me._barsTimer.start.assert_called_once()

    def test_watch_does_nothing_on_desktop(self):
        me = _me()
        me._barsTimer = mock.Mock()
        me.recheckSystemBars = mock.Mock()
        me.isAndroid = lambda: False
        qeapp.QEAppController.watchSystemBars(me)
        me.recheckSystemBars.assert_not_called()
        me._barsTimer.start.assert_not_called()

    def test_edge_to_edge_measures_again_too(self):
        # owner 17/12 (Pixel 7, Android 15/16): the first read of the insets came too early and
        # the value was kept for ever: the wallet ended under the keys. No `not enforcesEdgeToEdge()`
        # may stop the timer or the watch any more.
        me = _me()
        me._navBarDp = 0
        me._barsChecks = 30
        me._barsTimer = mock.Mock()
        me.systemBarsChanged = mock.Mock()
        me.isAndroid = lambda: True
        me.enforcesEdgeToEdge = lambda: True
        me._getSystemBarHeight = mock.Mock(return_value=48)
        me.recheckSystemBars = lambda: qeapp.QEAppController.recheckSystemBars(me)
        qeapp.QEAppController.watchSystemBars(me)
        self.assertEqual(48, me._navBarDp)
        me.systemBarsChanged.emit.assert_called_once()
        me._barsTimer.start.assert_called_once()
        import inspect
        src = inspect.getsource(qeapp.QEAppController.__init__) + inspect.getsource(qeapp.QEAppController.watchSystemBars)
        self.assertNotIn('not self.enforcesEdgeToEdge()', src)
        self.assertNotIn('or self.enforcesEdgeToEdge()', src)

    def test_edge_to_edge_insets_not_there_yet_are_not_cached(self):
        me = _me()
        me._navBarDp = None
        me.systemBarsChanged = mock.Mock()
        me.enforcesEdgeToEdge = lambda: True
        me.isAndroid = lambda: True
        with mock.patch.multiple(qeapp, create=True, systemSdkVersion=36,
                                 jview=types.SimpleNamespace(getRootWindowInsets=lambda: None)):
            self.assertIsNone(qeapp.QEAppController._getSystemBarHeight(me, 'navigation'))
            me._getSystemBarHeight = lambda kind: qeapp.QEAppController._getSystemBarHeight(me, kind)
            qeapp.QEAppController.recheckSystemBars(me)
            self.assertIsNone(me._navBarDp)  # nothing kept: the timer looks again
            me.systemBarsChanged.emit.assert_not_called()
            self.assertEqual(0, qeapp.QEAppController.navigationBarHeight.fget(me))
            self.assertIsNone(me._navBarDp)

    def test_edge_to_edge_reads_insets_ignoring_visibility(self):
        me = _me()
        me.enforcesEdgeToEdge = lambda: True
        me.isAndroid = lambda: True
        ins = types.SimpleNamespace(bottom=135, right=0, left=0, top=0)
        root = types.SimpleNamespace(getInsetsIgnoringVisibility=lambda m: ins,
                                     getInsets=lambda m: types.SimpleNamespace(bottom=0, right=0, left=0, top=0))
        typ = types.SimpleNamespace(statusBars=lambda: 1, navigationBars=lambda: 2)
        metrics = types.SimpleNamespace(density=2.8125)
        activity = types.SimpleNamespace(getResources=lambda: types.SimpleNamespace(getDisplayMetrics=lambda: metrics))
        with mock.patch.multiple(qeapp, create=True, systemSdkVersion=36, jpythonActivity=activity,
                                 jview=types.SimpleNamespace(getRootWindowInsets=lambda: root),
                                 autoclass=lambda _n: typ):
            self.assertEqual(48, qeapp.QEAppController._getSystemBarHeight(me, 'navigation'))
            # older Android without getInsetsIgnoringVisibility: plain getInsets
            root2 = types.SimpleNamespace(getInsets=lambda m: ins)
            with mock.patch.object(qeapp, 'jview', types.SimpleNamespace(getRootWindowInsets=lambda: root2)):
                self.assertEqual(48, qeapp.QEAppController._getSystemBarHeight(me, 'navigation'))

    def test_qml_asks_again_on_resize_and_resume(self):
        import os
        qml = open(os.path.join(os.path.dirname(qeapp.__file__), 'components', 'main.qml'), encoding='utf-8').read()
        self.assertIn('onHeightChanged: if (AppController) AppController.watchSystemBars()', qml)
        self.assertIn('if (AppController) AppController.watchSystemBars()  // the window may be another size now', qml)

    def test_not_edge_to_edge_android_measures_the_keys(self):
        me = _me()
        me.enforcesEdgeToEdge = lambda: False
        me.isAndroid = lambda: True
        me._qtWindowUnderKeysDp = lambda: 48
        self.assertEqual(48, qeapp.QEAppController._getSystemBarHeight(me, 'navigation'))
        self.assertEqual(0, qeapp.QEAppController._getSystemBarHeight(me, 'status'))
        me.isAndroid = lambda: False  # desktop: no keys
        self.assertEqual(0, qeapp.QEAppController._getSystemBarHeight(me, 'navigation'))


class TestKeysCountedOnce(TestCase):
    # owner 16/11 (Samsung A15): empty space under the leather wallet. The keys were counted twice:
    # main.qml leaves room for them under the page stack, and every page added them again.
    # Pages (root Item) must not add them; windows (ElDialog / Popup, over the whole screen) add them once.

    def _comp(self):
        import os
        return os.path.join(os.path.dirname(qeapp.__file__), 'components')

    def test_pages_do_not_add_the_keys(self):
        import glob
        import os
        import re
        bad = []
        for p in glob.glob(os.path.join(self._comp(), '*.qml')):
            if os.path.basename(p) == 'main.qml':
                continue
            s = open(p, encoding='utf-8').read()
            root = next(ln for ln in s.split('\n') if ln.strip() and not re.match(r'\s*(import|//|\.pragma)', ln))
            if root.strip().startswith('Item') and 'navigationBarHeight' in s:
                bad.append(os.path.basename(p))
        self.assertEqual([], bad)

    def test_room_for_the_keys_left_once_by_the_containers(self):
        import os
        main = open(os.path.join(self._comp(), 'main.qml'), encoding='utf-8').read()
        self.assertIn('Layout.preferredHeight: app.navigationBarHeight', main)
        pd = open(os.path.join(self._comp(), 'EhPageDialog.qml'), encoding='utf-8').read()
        self.assertIn('needsSystemBarPadding: true', pd)


class TestHomeNeverTallerThanSamsung(TestCase):
    # owner 17/12 (Pixel 7 412x915): the movements were too tall, the wallet too low. The graphics stay
    # as on the Samsung (393x873): the movements have a maximum height, the rest is empty space
    # under the wallet.
    def _home(self):
        import os
        p = os.path.join(os.path.dirname(qeapp.__file__), 'components', 'WalletMainView.qml')
        return open(p, encoding='utf-8').read()

    def test_movements_row_has_a_maximum_height(self):
        import re
        qml = self._home()
        self.assertRegex(qml, r'id: ehHomeRow[\s\S]{0,1200}?Layout\.maximumHeight: mainView\.ehHomeRowMax')
        m = re.search(r'readonly property real ehHomeRowMax: (\d+)', qml)
        self.assertIsNotNone(m)
        self.assertEqual(486, int(m.group(1)))  # Samsung A15 393x873, 48 dp keys

    def test_extra_height_goes_under_the_wallet(self):
        qml = self._home()
        self.assertIn('anchors.bottomMargin: 14 + ehHomeSpare', qml)
        self.assertIn('mainView.ehHomeRowMax', qml.split('ehHomeSpare: ')[1][:200])


class TestContentAboveTheKeys(TestCase):
    def test_height_without_the_top_padding(self):
        # owner 22/12 (Pixel 7, Android 15+): Qt moves the content below the status bar by itself; the
        # height must lose the same amount, or the wallet ends under the Android keys
        import os
        d = os.path.join(os.path.dirname(qeapp.__file__), 'components')
        with open(os.path.join(d, 'main.qml'), encoding='utf-8') as f:
            self.assertIn('height: _keyboardFreeZone.height - app.topPadding - (header.visible', f.read())

    def test_status_bar_counted_once(self):
        # owner 22/12 (Pixel 7): an empty strip above the hills of the inner pages
        import os
        d = os.path.join(os.path.dirname(qeapp.__file__), 'components')
        for name in ('EhPageTop.qml', 'EhHills.qml'):
            with open(os.path.join(d, 'controls', name), encoding='utf-8') as f:
                s = f.read()
            self.assertIn('app.ehBarOver(root)', s)
            self.assertNotIn('app.statusBarHeight', s)

    def test_banknote_follows_the_wallet_colour(self):
        import os
        d = os.path.join(os.path.dirname(qeapp.__file__), 'components', 'controls')
        with open(os.path.join(d, 'EhBalanceCard.qml'), encoding='utf-8') as f:
            s = f.read()
        self.assertIn('leather: root.baseColor', s)
        self.assertNotIn('eh_note_stamp', s)
