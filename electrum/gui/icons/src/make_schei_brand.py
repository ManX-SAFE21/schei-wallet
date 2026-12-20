#!/usr/bin/env python3
"""Regenerate the Schei brand images (launcher icons, presplash, notification icon,
in-app logo) from src/schei-logo-source.svg.

Run from anywhere with the PyQt6 venv:

    QT_QPA_PLATFORM=offscreen python make_schei_brand.py

It writes the SVG sources next to this file (src/out/*.svg) and the PNG files
into electrum/gui/icons/ (and fastlane/.../icon.png), keeping the file names
and pixel sizes the build (contrib/android/buildozer_qml.spec, make_apk.sh) expects.

Colours: wine gradient #6f213e -> #4a1327 (icon), wine #5e1a33 (presplash),
gold #d9b25a (leaves), #FAFAFA (logo letters on dark).
Renderer: Qt QSvgRenderer. The "TEST" word on the testnet4 icon uses a system
sans-serif bold font (Arial / Liberation Sans / DejaVu Sans, whichever exists).
"""
import os
import re
import sys

os.environ.setdefault('QT_QPA_PLATFORM', 'offscreen')
from PyQt6.QtCore import QByteArray, QRectF, Qt
from PyQt6.QtGui import QGuiApplication, QImage, QPainter
from PyQt6.QtSvg import QSvgRenderer

HERE = os.path.dirname(os.path.abspath(__file__))
ICONS = os.path.dirname(HERE)                                  # electrum/gui/icons
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(ICONS)))  # repo root
OUT_SVG = os.path.join(HERE, 'out')
FASTLANE = os.path.join(ROOT, 'fastlane', 'metadata', 'android', 'en-US', 'images', 'icon.png')

GOLD = '#d9b25a'
WINE = '#5e1a33'
LIGHT = '#FAFAFA'
SPLASH_BG = '#5e1a33'
GRAD = ('<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#6f213e"/><stop offset="1" stop-color="#4a1327"/>'
        '</linearGradient></defs>')

# ---- the logo paths ---------------------------------------------------------
src = open(os.path.join(HERE, 'schei-logo-source.svg'), encoding='utf-8').read()
paths = re.findall(r'<path[^>]* d="([^"]+)"', src)
LEAF_START = ('M 2567.5 1137.08', 'M 2932.5 1002.19')
leaves = [d for d in paths if d.startswith(LEAF_START)]
others = [d for d in paths if not d.startswith(LEAF_START)]


def ymid(d):
    nums = [float(v) for v in re.findall(r"-?\d+\.?\d*", d)]
    ys = nums[1::2]
    return (min(ys) + max(ys)) / 2


letters = [d for d in others if ymid(d) < 2350]    # s c h e i + the dot of the i
wallet = [d for d in others if ymid(d) >= 2350]    # the word "Wallet"
assert len(leaves) == 2 and letters and wallet, (len(leaves), len(letters), len(wallet))

# bounding boxes in logo units (measured on the rendered paths)
LEAVES_BBOX = (2512.9, 1002.1, 3164.6, 1548.0)      # x0 y0 x1 y1
LEAVES_C = (2837.2, 1275.08)


def P(ds, fill):
    return ''.join('<path fill="%s" d="%s"/>' % (fill, d) for d in ds)


def svg(w, h, vb, body, bg=''):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="%s">%s%s</svg>'
            % (w, h, vb, GRAD if 'url(#g)' in bg + body else '', bg + body))


def leaves_at(cx, cy, scale, fill=GOLD):
    return ('<g transform="translate(%s %s) scale(%s) translate(%s %s)">%s</g>'
            % (cx, cy, scale, -LEAVES_C[0], -LEAVES_C[1], P(leaves, fill)))


A2 = (52.8, 52.2, 0.07856)       # mainnet leaves (preview "A2")
A2T = (51.2, 51.2, 0.07856)      # testnet4 leaves (shifted up/left, as in the preview)
TEST_BAND = ('<polygon points="40,108 108,40 108,66 66,108" fill="#2a7ab0"/>'
             '<text transform="translate(77 83) rotate(-45)" text-anchor="middle" '
             'font-family="Arial, Liberation Sans, DejaVu Sans, sans-serif" font-weight="700" '
             'font-size="8.5" fill="#fff" letter-spacing=".5">TEST</text>')
BG = '<rect width="108" height="108" fill="url(#g)"/>'
# mainnet launcher (adaptive) icon only: the circle/squircle mask crops the tile, so the leaves
# are drawn at 55% of the legacy-tile size (owner 20/12: full size looked too big on phones)
ADAPTIVE_LEAVES = 0.55


def leaves_small(cx, cy, scale):
    return leaves_at(cx, cy, round(scale * ADAPTIVE_LEAVES, 5))


def legacy(size, test, radius=0.22):
    body = leaves_at(*(A2T if test else A2))
    if test:
        body += TEST_BAND
    r = 108 * radius
    # rounded tile like the old legacy icon (the testnet4 band lies inside the rounded corners)
    tile = ("<rect width=\"108\" height=\"108\" rx=\"%s\" ry=\"%s\" fill=\"url(#g)\"/>" % (r, r))
    return svg(size, size, "0 0 108 108", tile + body)


def adaptive_fg(test):
    if test:
        # the adaptive mask shows only the middle 72 of the 108 units: draw the whole
        # testnet4 composition smaller so the band stays inside the visible circle
        inner = leaves_at(*A2T) + TEST_BAND
        body = '<g transform="translate(54 54) scale(0.74) translate(-54 -54)">%s</g>' % inner
    else:
        body = leaves_small(*A2)
    return svg(432, 432, '0 0 108 108', body)


def adaptive_bg():
    return svg(432, 432, '0 0 108 108', BG)


def notify():
    # white leaves on transparent, ~88 px wide in 96 px
    w = LEAVES_BBOX[2] - LEAVES_BBOX[0]
    s = 88.0 / w
    return svg(96, 96, '0 0 96 96', leaves_at(48, 48, s, '#fff'))


def logo_all_bbox():
    xs, ys = [], []
    for d in leaves + letters + wallet:
        nums = [float(v) for v in re.findall(r'-?\d+\.?\d*', d)]
        pts = list(zip(nums[0::2], nums[1::2]))
        xs += [p[0] for p in pts]
        ys += [p[1] for p in pts]
    return min(xs), min(ys), max(xs), max(ys)


def presplash(w, h):
    x0, y0, x1, y1 = logo_all_bbox()
    bw, bh = x1 - x0, y1 - y0
    s = 0.55 * w / bw                               # logo = 55% of the screen width
    tx = w / 2 - s * (x0 + bw / 2)
    ty = h / 2 - s * (y0 + bh / 2)
    body = ('<rect width="%d" height="%d" fill="%s"/>'
            '<g transform="translate(%s %s) scale(%s)">%s%s%s</g>'
            % (w, h, SPLASH_BG, tx, ty, s, P(letters + wallet, LIGHT), P(leaves, GOLD), ''))
    return svg(w, h, '0 0 %d %d' % (w, h), body)


def inapp_logo(letter_fill):
    """schei (letters + leaves) in the 756x345 box of the old eh_logo_*.png, centred."""
    xs, ys = [], []
    for d in leaves + letters:
        nums = [float(v) for v in re.findall(r'-?\d+\.?\d*', d)]
        pts = list(zip(nums[0::2], nums[1::2]))
        xs += [p[0] for p in pts]
        ys += [p[1] for p in pts]
    x0, y0, x1, y1 = min(xs), min(ys), max(xs), max(ys)
    bw, bh = x1 - x0, y1 - y0
    W, H, pad = 756.0, 345.0, 6.0
    s = min((W - 2 * pad) / bw, (H - 2 * pad) / bh)
    tx = W / 2 - s * (x0 + bw / 2)
    ty = H / 2 - s * (y0 + bh / 2)
    body = ('<g transform="translate(%s %s) scale(%s)">%s%s</g>'
            % (tx, ty, s, P(letters, letter_fill), P(leaves, GOLD)))
    return svg(756, 345, '0 0 756 345', body)


# ---- rendering --------------------------------------------------------------
def render(svg_text, name_svg, out_png, w, h, opaque=False):
    os.makedirs(OUT_SVG, exist_ok=True)
    with open(os.path.join(OUT_SVG, name_svg), 'w', encoding='utf-8', newline='\n') as f:
        f.write(svg_text)
    r = QSvgRenderer(QByteArray(svg_text.encode('utf-8')))
    assert r.isValid(), name_svg
    img = QImage(w, h, QImage.Format.Format_ARGB32_Premultiplied)
    img.fill(Qt.GlobalColor.transparent)
    p = QPainter(img)
    p.setRenderHint(QPainter.RenderHint.Antialiasing)
    p.setRenderHint(QPainter.RenderHint.SmoothPixmapTransform)
    r.render(p, QRectF(0, 0, w, h))
    p.end()
    if opaque:
        img = img.convertToFormat(QImage.Format.Format_RGB888)
    else:
        img = img.convertToFormat(QImage.Format.Format_ARGB32)
    assert img.save(out_png), out_png
    print('wrote', os.path.relpath(out_png, ROOT), w, 'x', h)


def main():
    app = QGuiApplication(sys.argv)  # noqa: F841 (keep a reference)
    I = lambda n: os.path.join(ICONS, n)
    render(legacy(192, False), 'icon_legacy.svg', I('eh_icon_legacy.png'), 192, 192)
    render(adaptive_fg(False), 'icon_foreground.svg', I('eh_icon_foreground.png'), 432, 432)
    render(adaptive_bg(), 'icon_background.svg', I('eh_icon_background.png'), 432, 432)
    render(legacy(192, True), 'icon_test_legacy.svg', I('eh_icon_test_legacy.png'), 192, 192)
    render(adaptive_fg(True), 'icon_test_foreground.svg', I('eh_icon_test_foreground.png'), 432, 432)
    render(adaptive_bg(), 'icon_test_background.svg', I('eh_icon_test_background.png'), 432, 432)
    render(notify(), 'notify_icon.svg', I('eh_notify_icon.png'), 96, 96)
    render(presplash(480, 1067), 'presplash.svg', I('eh_presplash.png'), 480, 1067, opaque=True)
    render(presplash(1920, 4268), 'presplash_xxxhdpi.svg', I('eh_presplash_xxxhdpi.png'), 1920, 4268, opaque=True)
    render(inapp_logo(WINE), 'logo_wine.svg', I('eh_logo_wine.png'), 756, 345)
    render(inapp_logo(LIGHT), 'logo_white.svg', I('eh_logo_white.png'), 756, 345)
    render(legacy(240, False), 'fastlane_icon.svg', FASTLANE, 240, 240)


if __name__ == '__main__':
    main()
