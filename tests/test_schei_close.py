# Schȅi 27/12: "Close Schȅi Wallet?" -> Yes. On Android the process must end by itself, at once: Python's own
# ending takes Qt apart, at times it hung and the app opened again showed only the logo.
import os
import subprocess
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

CODE = """
import re, sys, os, threading, time
src = open('run_electrum', encoding='utf-8').read()
body = re.search(r'^def sys_exit\\(i\\):.*?(?=^def )', src, re.S | re.M).group(0)
ns = dict(os=os, sys=sys, loop=None, is_android=%s)
exec(body, ns)
class Stuck:                       # like the graphics: its end never comes back
    def __del__(self): time.sleep(60)
stuck = Stuck()
ns['sys_exit'](%d)
"""


class TestClose(unittest.TestCase):
    def _run(self, android, code, timeout):
        return subprocess.run([sys.executable, '-c', CODE % (android, code)], cwd=ROOT, timeout=timeout).returncode

    def test_android_ends_at_once(self):
        self.assertEqual(0, self._run(True, 0, 20))
        self.assertEqual(1, self._run(True, 1, 20))

    def test_the_trap_is_real(self):
        with self.assertRaises(subprocess.TimeoutExpired):
            self._run(False, 0, 4)

    def test_wallets_are_saved_before(self):
        # sys_exit comes only after run_gui, which waits for daemon.stop() (wallets, network, lock file)
        with open(os.path.join(ROOT, 'run_electrum'), encoding='utf-8') as f:
            s = f.read()
        self.assertLess(s.index('d.run_gui()'), s.index('sys_exit(0)', s.index('d.run_gui()')))
        with open(os.path.join(ROOT, 'electrum', 'daemon.py'), encoding='utf-8') as f:
            d = f.read()
        gui = d[d.index('def run_gui('):]
        self.assertIn('finally:', gui[:gui.index('self.stop()')])
        self.assertIn('self.stop(), self.asyncio_loop).result()', gui)


class TestCoinsFilter(unittest.TestCase):
    def test_the_coins_page_gives_the_filter_back(self):
        # one filter for the whole wallet: after the tab of the addresses the list to choose the coins was empty
        with open(os.path.join(ROOT, 'electrum', 'gui', 'qml', 'components', 'EhCoinsPage.qml'), encoding='utf-8') as f:
            self.assertIn('Component.onDestruction: if (filterModel) filterModel.showAddressesCoins = 2', f.read())
