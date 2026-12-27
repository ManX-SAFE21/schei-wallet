# Schȅi, owner 17/11 (controllo-mainnet G3): the real-money app must update the published one and
# be signed only with the owner's own key, never with Electrum's public debug key.
import configparser
import importlib.util
import os
import re
from fnmatch import fnmatchcase
from unittest import TestCase

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
ANDROID = os.path.join(ROOT, 'contrib', 'android')
PUBLISHED_PRERELEASE_CODE = 45408033   # Schȅi v0.1.0-prova (Electrum 4.8.3, arm64)


def _versioncode_module():
    spec = importlib.util.spec_from_file_location('gav', os.path.join(ANDROID, 'get_apk_versioncode.py'))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


class TestScheiRelease(TestCase):

    def test_versioncode_above_the_published_prerelease(self):
        m = _versioncode_module()
        code = m.get_android_versioncode(arch_name='arm64-v8a')
        self.assertGreater(code, PUBLISHED_PRERELEASE_CODE)
        self.assertEqual(3, code % 10)                      # the arch stays the last digit
        self.assertGreaterEqual(code, 50_000_000)

    def test_schei_version_is_three_numbers(self):
        v = open(os.path.join(ANDROID, 'SCHEI_VERSION')).read().strip()
        parts = v.split('.')
        self.assertEqual(3, len(parts))
        self.assertTrue(all(p.isdigit() for p in parts))

    def test_signing_script_never_holds_a_password(self):
        s = open(os.path.join(ANDROID, 'schei_keys.sh'), encoding='utf-8').read()
        code = '\n'.join(ln for ln in s.split('\n') if not ln.strip().startswith('#'))
        for bad in ('--ks-pass', '-storepass', '-keypass', 'pass:', 'unsafepassword'):
            self.assertNotIn(bad, code)
        self.assertIn('if [ -f "$KEYDIR/$KS" ]', code)       # never overwrites the key

    def test_release_procedure_written(self):
        doc = open(os.path.join(ROOT, 'RELEASING-SCHEI.md'), encoding='utf-8').read()
        for k in ('release-unsigned', 'schei_keys.sh sign', 'SCHEI_VERSION', '206C20114CA96172'):
            self.assertIn(k, doc)


class TestLighterApk(TestCase):
    """27/12: files nothing uses stay out of the APK. Nothing in use may ever be left out."""

    @classmethod
    def setUpClass(cls):
        cp = configparser.ConfigParser(interpolation=None, strict=False)
        cp.read(os.path.join(ANDROID, 'buildozer_qml.spec'), encoding='utf-8')
        get = lambda k: [x.strip() for x in cp['app'][k].replace('\n', ',').split(',') if x.strip()]
        cls.dirs = [d.rstrip('/').lower() + '/' for d in get('source.exclude_dirs')]
        cls.patterns = get('source.exclude_patterns')

    def left_out(self, path):       # same rules as buildozer (_copy_application_sources)
        folder, name = os.path.split(path)
        folder = folder.lower() + '/'
        return (any(folder.startswith(d) for d in self.dirs)
                or any(fnmatchcase(x, p.lower()) for x in (folder, folder + name) for p in self.patterns))

    def test_icons_and_fonts_in_use_are_packed(self):
        gui = os.path.join(ROOT, 'electrum', 'gui')
        text = ''
        for base in (os.path.join(gui, 'qml'), os.path.join(ROOT, 'electrum', 'plugins')):
            for r, _d, files in os.walk(base):
                for f in files:
                    if f.endswith(('.qml', '.js', '.py')) and f != 'qt.py':
                        with open(os.path.join(r, f), encoding='utf-8') as h:
                            # comments do not use a file
                            text += re.sub(r'(?m)^\s*(#|//).*$', '', h.read())
        names = set(re.findall(r"[\w-]+\.(?:png|svg|gif)", text))
        icons = [f for f in os.listdir(os.path.join(gui, 'icons')) if f in names]
        self.assertGreater(len(icons), 100)
        for f in icons + [f for f in os.listdir(os.path.join(gui, 'icons')) if f.startswith('eh_')]:
            self.assertFalse(self.left_out('electrum/gui/icons/' + f), f)
        for f in os.listdir(os.path.join(gui, 'fonts')):
            self.assertFalse(self.left_out('electrum/gui/fonts/' + f), f)

    def test_the_listed_icons_are_really_left_out(self):
        for f in ('Electrum_512.png', 'Electrum_square_512.png', 'tab_coins.png'):
            self.assertTrue(self.left_out('electrum/gui/icons/' + f), f)

    def test_only_the_italian_file_of_electrum_is_packed(self):
        p = 'electrum/locale/locale/%s/LC_MESSAGES/electrum.mo'
        self.assertFalse(self.left_out(p % 'it_IT'))
        self.assertFalse(self.left_out('electrum/locale/locale/stats.json'))
        for code in ('es_ES', 'de_DE', 'id_ID', 'zh_CN'):
            self.assertTrue(self.left_out(p % code), code)

    def test_the_code_is_packed(self):
        for r, _d, files in os.walk(os.path.join(ROOT, 'electrum')):
            for f in files:
                rel = os.path.relpath(os.path.join(r, f), ROOT).replace(os.sep, '/')
                if f.endswith(('.py', '.qml')) and rel.startswith(('electrum/plugins/bal/', 'electrum/gui/qml/')):
                    self.assertFalse(self.left_out(rel), rel)
        for p in ('packages/certifi/cacert.pem', 'packages/packaging/tags.py', 'packages/pipx/a.py'):
            self.assertFalse(self.left_out(p), p)
        for p in ('packages/pip/__init__.py', 'packages/wheel/cli/pack.py', 'packages/pip-26.2.2.dist-info/METADATA'):
            self.assertTrue(self.left_out(p), p)
