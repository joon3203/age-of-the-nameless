"""The application icon (Windows .exe, macOS .app, window title bar): a hooded Nameless under the purple comet,
32x32 pixel art blown up to 256x256 (and 512 for macOS).

Run:  python3 tools/art/gen_icon.py      -> assets/icon.png, assets/icon_512.png
"""
from pix import *
import os

def draw():
    c = C(32, 32)
    bg = ramp('#0e0b16', '#161224', '#201a34', '#2c2444')
    for y in range(32):
        for x in range(32):
            d = ((x - 16) ** 2 + (y - 15) ** 2) ** .5
            c.set(x, y, bg[3] if d < 9 else bg[2] if d < 13 else bg[1] if d < 17 else bg[0])
    # a rounded frame, tarnished gold
    gold = ramp('#5a4420', '#8a6a30', '#c8a050', '#e8c878')
    for i in range(2, 30): c.set(i, 1, gold[1]); c.set(i, 30, gold[0]); c.set(1, i, gold[1]); c.set(30, i, gold[0])
    for (x, y) in ((2, 2), (29, 2), (2, 29), (29, 29)): c.set(x, y, gold[2])
    # the comet: a purple head and its tail across the sky
    pur = ramp('#3a1e5a', '#6a3a9a', '#a070d8', '#e0c8ff')
    for k in range(12):
        c.set(6 + k, 6 + k // 3, pur[0 if k < 4 else 1]); c.set(6 + k, 5 + k // 3, pur[0] if k < 7 else pur[1])
    c.disc(19, 9, 1.6, pur[2]); c.set(19, 9, pur[3]); c.set(20, 8, pur[3])
    # the hooded figure
    cloak = ramp('#141018', '#241e2c', '#3a3242', '#544a5e')
    c.disc(16, 18, 5, cloak[2], ry=5.5)
    for y in range(20, 29):
        hw = 4 + (y - 20) // 2
        c.hline(16 - hw, y, hw * 2 + 1, cloak[2] if y < 26 else cloak[1]); c.set(16 - hw, y, cloak[3]); c.set(16 + hw, y, cloak[1])
    c.disc(16, 18.5, 3, cloak[0], ry=3.2)                       # the dark of the hood
    c.set(15, 18, (232, 210, 160, 255)); c.set(17, 18, (232, 210, 160, 255))   # eyes catching the light
    c.vline(16, 22, 6, cloak[1])
    c.set(16, 16, pur[2])                                       # a faded rune where a name should be
    c.outline()
    return c

def scale(c, k):
    o = C(c.w * k, c.h * k)
    for y in range(c.h):
        for x in range(c.w):
            p = c.get(x, y)
            if p: o.rect(x * k, y * k, k, k, p)
    return o

if __name__ == '__main__':
    root = os.path.join(os.path.dirname(__file__), '..', '..', 'assets')
    c = draw()
    scale(c, 8).save(os.path.join(root, 'icon.png'))
    scale(c, 16).save(os.path.join(root, 'icon_512.png'))
    print('icon: assets/icon.png (256), assets/icon_512.png (512)')
