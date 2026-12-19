"""v0.23 item icons: food, drink, gifts, curios, critters, forage, tools — and furniture icons shrunk from the very prop
sprites the furniture places, so what you buy looks like what you get. Also fills in icons that older items only had
by fallback (dresses, outfits, ores...). Called from gen_world.icons(add).
"""
from pix import *
import math, os, struct, zlib

def _load_png(path):
    d = open(path, 'rb').read(); i = 8; idat = b''; W = H = 0
    while i < len(d):
        n = struct.unpack('>I', d[i:i + 4])[0]; t = d[i + 4:i + 8]; b = d[i + 8:i + 8 + n]; i += 12 + n
        if t == b'IHDR': W, H = struct.unpack('>II', b[:8])
        if t == b'IDAT': idat += b
    raw = zlib.decompress(idat); rows = []; st = W * 4 + 1; prev = bytearray(W * 4)
    for y in range(H):
        f = raw[y * st]; ln = bytearray(raw[y * st + 1:(y + 1) * st])
        for x in range(len(ln)):
            a = ln[x - 4] if x >= 4 else 0; b_ = prev[x]; c = prev[x - 4] if x >= 4 else 0
            if f == 1: ln[x] = (ln[x] + a) & 255
            elif f == 2: ln[x] = (ln[x] + b_) & 255
            elif f == 3: ln[x] = (ln[x] + (a + b_) // 2) & 255
            elif f == 4:
                p = a + b_ - c; pa = abs(p - a); pb = abs(p - b_); pc = abs(p - c)
                ln[x] = (ln[x] + (a if pa <= pb and pa <= pc else (b_ if pb <= pc else c))) & 255
        prev = ln; rows.append(ln)
    return W, H, rows

def shrink(prop):
    """Fit a prop sprite into 14x14, keeping its proportions, sampling the most opaque pixel of each cell."""
    path = out('env/%s.png' % prop)
    def f(c):
        if not os.path.exists(path): c.rect(4, 4, 8, 8, R['wood'][3]); return
        W, H, rows = _load_png(path)
        # crop to the opaque box
        xs = [x for y in range(H) for x in range(W) if rows[y][x * 4 + 3] > 40]; ys = [y for y in range(H) for x in range(W) if rows[y][x * 4 + 3] > 40]
        if not xs: return
        x0, x1, y0, y1 = min(xs), max(xs) + 1, min(ys), max(ys) + 1
        s = max(x1 - x0, y1 - y0) / 14.0
        tw, th = max(1, int((x1 - x0) / s)), max(1, int((y1 - y0) / s))
        ox, oy = 1 + (14 - tw) // 2, 1 + (14 - th)
        for j in range(th):
            for i in range(tw):
                best = None
                for yy in range(int(y0 + j * s), min(y1, int(y0 + (j + 1) * s) + 1)):
                    for xx in range(int(x0 + i * s), min(x1, int(x0 + (i + 1) * s) + 1)):
                        px = rows[yy][xx * 4:xx * 4 + 4]
                        if px[3] > 100 and (best is None or (px[0] + px[1] + px[2]) > 40 and best[3] < 200): best = px
                if best is not None: c.set(ox + i, oy + j, (best[0], best[1], best[2], 255))
    return f

def icons(add):
    # ------------------------------------------------ fruit and garden things
    def fruit(rm, r=4.5, stem=True, leaf=True, ry=None, x=8, y=9):
        def f(c):
            c.shaded_disc(x, y, r, R[rm], ry=ry or r, lo=1)
            if stem: c.line(x, y - r - 2, x + 1, y - r + 1, R['wood'][2])
            if leaf: c.set(x + 2, y - r - 1, R['leaf_a'][4]); c.set(x + 3, y - r - 1, R['leaf_a'][3])
        return f
    add('pear', fruit('gold', 4, ry=5)); add('plum', fruit('purple', 4)); add('peach', fruit('orange', 4.5)); add('figs', fruit('purple', 4, ry=4.5, leaf=False))
    def bunch(rm):
        def f(c):
            for (x, y) in ((6, 6), (10, 6), (8, 8), (5, 9), (11, 9), (8, 11), (6, 12), (10, 12), (8, 14)): c.shaded_disc(x, y, 2.2, R[rm], lo=1)
            c.line(8, 1, 8, 5, R['wood'][2]); c.set(9, 2, R['leaf_a'][4]); c.set(10, 2, R['leaf_a'][3])
        return f
    add('grapes', bunch('purple'))
    def cherries(c):
        for (x, y) in ((5, 11), (11, 11)): c.shaded_disc(x, y, 3, R['red'], lo=1)
        c.line(5, 8, 9, 2, R['leaf_a'][2]); c.line(11, 8, 9, 2, R['leaf_a'][2]); c.set(10, 2, R['leaf_a'][4])
    add('cherry', cherries)
    def jar(rm, lid='wood', label=None):
        def f(c):
            c.rect(4, 5, 8, 9, R['white'][2]); c.rect(5, 6, 6, 7, R[rm][3]); c.vline(5, 6, 7, R[rm][4]); c.rect(4, 3, 8, 2, R[lid][3]); c.hline(4, 3, 8, R[lid][4])
            if label: c.rect(5, 9, 6, 3, R[label][4])
        return f
    add('honey', jar('gold', 'red', 'white')); add('olives', jar('green', 'wood'))
    def carrot(c):
        for i in range(9): c.hline(7 - (8 - i) // 3, 4 + i, 2 + (8 - i) // 2, R['orange'][3 if i % 3 else 2])
        c.line(8, 4, 6, 0, R['leaf_a'][4]); c.line(8, 4, 10, 1, R['leaf_a'][3]); c.line(8, 4, 8, 0, R['leaf_a'][3])
    add('carrot', carrot)
    def onion(c): c.shaded_disc(8, 10, 5, R['thatch'], lo=1); c.line(8, 5, 8, 1, R['leaf_a'][3]); c.line(6, 10, 8, 14, R['thatch'][1]); c.line(10, 10, 8, 14, R['thatch'][1])
    add('onion', onion)
    def egg(c): c.shaded_disc(8, 9, 4, R['white'], ry=5, lo=2)
    add('egg', egg)
    def cheese(c):
        for j in range(8):
            c.hline(2 + j, 5 + j, 12 - j, R['gold'][4 if j == 0 else 3])
        for (x, y) in ((6, 8), (9, 10), (11, 7)): c.set(x, y, R['gold'][1])
        c.hline(2, 13, 12, R['gold'][2])
    add('cheese', cheese)
    def sausage(c):
        for i in range(10): c.disc(3 + i, 7 + int(math.sin(i / 3.0) * 2), 2.4, R['red'][2 if i % 2 else 3])
        c.set(2, 6, R['white'][3]); c.set(14, 8, R['white'][3])
    add('sausage', sausage)
    def ham(c): c.shaded_disc(9, 8, 5.5, R['pink'], ry=4.5, lo=1); c.disc(9, 8, 2.4, R['white'][4], ry=2); c.line(4, 11, 1, 14, R['white'][4]); c.rect(0, 13, 3, 2, R['white'][3])
    add('ham', ham)
    add('salted_pork', lambda c: (c.rect(3, 5, 10, 7, R['pink'][3]), c.hline(3, 5, 10, R['white'][4]), c.hline(3, 8, 10, R['white'][3]), [c.set(4 + i * 2, 6, R['white'][4]) for i in range(5)]))
    def cake(top, body='thatch', berry=None):
        def f(c):
            c.rect(3, 8, 10, 5, R[body][3]); c.hline(3, 12, 10, R[body][1]); c.disc(8, 8, 5, R[top][4], ry=2); c.hline(3, 9, 10, R[top][3])
            if berry: c.set(6, 6, R[berry][3]); c.set(10, 7, R[berry][3]); c.set(8, 5, R[berry][4])
        return f
    add('honey_cake', cake('gold')); add('apple_pie', cake('wood', 'wood', 'red')); add('berry_tart', cake('red', 'thatch', 'pink')); add('cream_pastry', cake('white', 'thatch'))
    def bowl(rm):
        def f(c): c.disc(8, 10, 6, R['wood'][2], ry=3); c.rect(3, 10, 10, 3, R['wood'][2]); c.disc(8, 9.5, 5, R[rm][3], ry=1.8); c.set(5, 5, R['white'][3]); c.set(9, 4, R['white'][3])
        return f
    add('porridge', bowl('thatch'))
    def chestnuts(c):
        for (x, y) in ((5, 10), (10, 10), (8, 6)): c.shaded_disc(x, y, 3, R['brown'], lo=1); c.set(x - 1, y - 1, R['white'][3])
    add('chestnut', chestnuts)
    def skewer(rm):
        def f(c):
            c.line(2, 14, 14, 2, R['wood'][3])
            for k in range(3): c.shaded_disc(5 + k * 3, 11 - k * 3, 2.4, R[rm], lo=1)
        return f
    add('mushroom_skewer', skewer('brown'))
    # ------------------------------------------------ drink
    def bottle(rm, neck='wood', wide=False):
        def f(c):
            c.rect(7, 1, 2, 4, R[neck][3]); c.rect(5, 5, 6, 9, R[rm][2]); c.rect(4 if wide else 5, 7, 8 if wide else 6, 7, R[rm][2])
            c.vline(5, 6, 7, R[rm][4]); c.rect(6, 9, 4, 3, R['white'][3])
        return f
    add('wine_red', bottle('red', 'dwood')); add('cider', bottle('gold', 'wood', True)); add('spiced_wine', bottle('orange', 'red'))
    def cup(rm):
        def f(c): c.rect(4, 6, 7, 8, R['white'][3]); c.rect(5, 6, 5, 2, R[rm][3]); c.vline(4, 6, 8, R['white'][4]); c.disc(12, 10, 2, R['white'][3]); c.disc(12, 10, 1, (0, 0, 0, 0)); c.set(6, 3, R['white'][2]); c.set(8, 2, R['white'][2])
        return f
    add('tea_herb', cup('green')); add('milk', cup('white'))
    add('grape_juice', lambda c: (c.rect(4, 4, 8, 10, R['white'][2]), c.rect(5, 6, 6, 7, R['purple'][3]), c.vline(5, 6, 7, R['purple'][4])))
    # ------------------------------------------------ gifts
    def bouquet(c):
        c.line(8, 14, 6, 7, R['leaf_a'][2]); c.line(8, 14, 10, 7, R['leaf_a'][2]); c.line(8, 14, 8, 6, R['leaf_a'][3])
        for (x, y, col) in ((5, 5, 'pink'), (8, 4, 'white'), (11, 5, 'gold'), (7, 7, 'red'), (10, 7, 'magic')): c.disc(x, y, 1.8, R[col][4]); c.set(x, y, R[col][2])
        c.rect(6, 10, 4, 2, R['red'][3])
    add('bouquet', bouquet)
    def perfume(c):
        c.rect(7, 2, 2, 3, R['gold'][4]); c.shaded_disc(8, 10, 4.5, R['pink'], lo=1); c.set(6, 8, R['white'][4]); c.disc(11, 3, 1.4, R['pink'][4])
    add('perfume', perfume)
    def music_box(c):
        c.rect(2, 7, 12, 7, R['dwood'][3]); c.hline(2, 7, 12, R['wood'][4]); c.rect(3, 3, 10, 4, R['dwood'][2]); c.hline(3, 3, 10, R['gold'][4])
        c.rect(6, 9, 4, 3, R['gold'][3]); c.line(13, 10, 15, 8, R['gold'][4]); c.set(4, 1, R['white'][4]); c.set(7, 0, R['white'][3])
    add('music_box', music_box)
    def ribbon(c):
        c.disc(5, 6, 3, R['red'][3], ry=2.4); c.disc(11, 6, 3, R['red'][3], ry=2.4); c.disc(8, 6, 1.6, R['red'][4]); c.line(7, 7, 4, 14, R['red'][2]); c.line(9, 7, 12, 14, R['red'][2])
    add('ribbon_silk', ribbon)
    def figurine(c):
        c.rect(4, 7, 8, 4, R['wood'][3]); c.vline(5, 11, 3, R['wood'][2]); c.vline(10, 11, 3, R['wood'][2]); c.rect(10, 4, 3, 4, R['wood'][3])
        c.line(11, 3, 9, 0, R['wood'][4]); c.line(12, 3, 14, 0, R['wood'][4]); c.hline(4, 7, 8, R['wood'][4])
    add('figurine', figurine)
    def candle(c):
        c.rect(5, 6, 6, 8, R['thatch'][4]); c.vline(5, 6, 8, R['white'][4]); c.vline(8, 3, 3, R['black'][0]); c.disc(8, 2, 1.6, R['fire'][4]); c.set(8, 1, R['gold'][4]); c.hline(4, 13, 8, R['gold'][2])
    add('candle_scented', candle)
    def hand_mirror(c): c.shaded_disc(7, 6, 5, R['silver'], lo=1); c.disc(7, 6, 3.4, R['frost'][3]); c.set(6, 4, R['white'][4]); c.line(10, 10, 14, 14, R['silver'][2]); c.line(11, 10, 14, 13, R['silver'][3])
    add('hand_mirror', hand_mirror)
    def comb(c):
        c.rect(2, 5, 12, 3, R['silver'][4]); c.hline(2, 5, 12, R['white'][4])
        for i in range(2, 14, 2): c.vline(i, 8, 5, R['silver'][3])
    add('comb_silver', comb)
    def locket(c):
        c.line(3, 1, 8, 7, R['gold'][3]); c.line(13, 1, 8, 7, R['gold'][3]); c.shaded_disc(8, 10, 4, R['gold'], lo=1); c.disc(8, 10, 2, R['red'][3])
    add('locket', locket)
    def poem(c): c.rect(3, 3, 10, 11, R['purple'][2]); c.vline(3, 3, 11, R['purple'][4]); c.rect(5, 5, 6, 3, R['white'][4]); c.set(10, 11, R['gold'][4]); c.hline(4, 13, 9, R['white'][3])
    add('poem_book', poem)
    # ------------------------------------------------ curios
    def coin(rm, mark='black'):
        def f(c): c.shaded_disc(8, 8, 5, R[rm], lo=1); c.disc(8, 8, 3, R[rm][2]); c.set(7, 7, R[mark][1]); c.set(9, 9, R[mark][1]); c.set(5, 5, R['white'][4])
        return f
    add('old_coin', coin('gold')); add('imperial_seal', lambda c: (c.shaded_disc(8, 8, 5.5, R['gray'], lo=1), c.disc(8, 8, 2.4, R['gold'][4]), [c.set(8 + int(round(math.cos(a * .785) * 4)), 8 + int(round(math.sin(a * .785) * 4)), R['gold'][3]) for a in range(8)], [c.clear_px(x, y) for x in range(10, 16) for y in range(0, 16) if x + y > 18]))
    def shard(rm, glow):
        def f(c):
            for j in range(12):
                hw = int(3 * (1 - abs(j - 5) / 7.0)) + 1
                c.hline(8 - hw + (j // 4), 2 + j, hw * 2, R[rm][3 if j < 6 else 2])
            for (x, y) in ((8, 5), (8, 6), (9, 8), (8, 10)): c.set(x, y, R[glow][4])
        return f
    add('rune_shard', shard('gray', 'frost')); add('arrowhead', shard('black', 'gray'))
    def fossil(c, fern=False):
        c.shaded_disc(8, 9, 6, R['stone'], ry=5, lo=1)
        if fern:
            c.line(8, 13, 8, 5, R['stone'][0])
            for k in range(4): c.line(8, 12 - k * 2, 5, 10 - k * 2, R['stone'][0]); c.line(8, 12 - k * 2, 11, 10 - k * 2, R['stone'][0])
        else:
            for k in range(5): c.line(8, 12, 4 + k * 2, 6, R['stone'][0])
    add('fossil_shell', lambda c: fossil(c)); add('fossil_fern', lambda c: fossil(c, True))
    add('broken_amulet', lambda c: (c.line(3, 1, 8, 6, R['wood'][2]), c.shaded_disc(8, 10, 4.5, R['teal'], lo=1), c.line(8, 6, 11, 14, (0, 0, 0, 0)), [c.clear_px(x, y) for x in range(9, 16) for y in range(6, 16) if x - 8 > (y - 6) * .4]))
    def idol(c):
        c.rect(5, 6, 6, 8, R['orange'][2]); c.disc(8, 5, 3, R['orange'][3]); c.vline(5, 6, 8, R['orange'][3])
        for x in (7, 8, 9): c.set(x, 5, R['black'][0])
        c.set(8, 4, R['black'][0])
    add('clay_idol', idol)
    def dice(c):
        for (x, y) in ((2, 6), (8, 4)):
            c.rect(x, y, 6, 6, R['white'][3]); c.hline(x, y, 6, R['white'][4]); c.set(x + 2, y + 2, R['black'][0]); c.set(x + 4, y + 4, R['black'][0])
    add('bone_dice', dice)
    add('sea_glass', lambda c: (c.shaded_disc(7, 9, 4, R['teal'], ry=3, lo=1), c.shaded_disc(11, 7, 2.5, R['frost'], lo=1), c.set(6, 8, R['white'][4])))
    add('glass_bead', lambda c: [c.shaded_disc(x, y, 2.4, R[col], lo=1) for (x, y, col) in ((5, 9, 'magic'), (9, 7, 'teal'), (11, 11, 'red'))])
    def key(c): c.disc(5, 5, 3.4, R['iron'][3]); c.disc(5, 5, 1.4, (0, 0, 0, 0)); c.line(7, 7, 14, 14, R['iron'][3]); c.line(11, 11, 13, 9, R['iron'][3]); c.line(13, 13, 15, 11, R['iron'][3])
    add('ancient_key', key)
    # ------------------------------------------------ critters
    def beetle(rm, horns=False, shine=None):
        def f(c):
            c.shaded_disc(8, 9, 4, R[rm], ry=5, lo=1); c.vline(8, 5, 9, R[rm][0]); c.disc(8, 4, 2, R[rm][1])
            for (y, d) in ((7, 1), (9, 1), (11, 1)): c.line(4, y, 2, y + d, R['black'][0]); c.line(12, y, 14, y + d, R['black'][0])
            if horns: c.line(7, 3, 4, 0, R[rm][2]); c.line(9, 3, 12, 0, R[rm][2]); c.set(5, 1, R[rm][2]); c.set(11, 1, R[rm][2])
            if shine: c.set(6, 7, R[shine][4]); c.set(10, 10, R[shine][3])
        return f
    add('beetle_stag', beetle('brown', True)); add('beetle_jewel', beetle('teal', False, 'gold')); add('ladybug', beetle('red', False, 'white'))
    def moth(c):
        for s in (-1, 1):
            c.shaded_disc(8 + s * 4, 7, 3.6, R['frost'], lo=1); c.shaded_disc(8 + s * 3, 11, 2.6, R['frost'], lo=1); c.disc(8 + s * 4, 7, 1.2, R['gold'][4])
        c.vline(8, 4, 9, R['brown'][1]); c.line(8, 4, 6, 1, R['brown'][2]); c.line(8, 4, 10, 1, R['brown'][2])
    add('moth_moon', moth)
    add('cicada_shell', lambda c: (c.shaded_disc(8, 8, 4, R['thatch'], ry=5.5, lo=1), c.hline(5, 6, 6, R['thatch'][1]), c.hline(5, 9, 6, R['thatch'][1]), c.set(6, 4, R['black'][0]), c.set(10, 4, R['black'][0])))
    def fjar(c):
        c.rect(4, 4, 8, 10, R['white'][2]); c.rect(4, 2, 8, 2, R['wood'][3])
        for (x, y) in ((6, 7), (9, 9), (7, 11), (10, 6)): c.set(x, y, R['wind'][4]); c.set(x + 1, y, R['wind'][2])
    add('firefly_jar', fjar)
    add('snail', lambda c: (c.rect(2, 11, 12, 2, R['thatch'][2]), c.shaded_disc(9, 8, 4, R['brown'], lo=1), c.disc(9, 8, 1.6, R['brown'][1]), c.line(3, 11, 2, 7, R['thatch'][3]), c.set(2, 6, R['black'][0])))
    def nest(c):
        c.shaded_disc(8, 9, 5.5, R['thatch'], ry=6, lo=1)
        for j in range(4, 15, 3): c.hline(4, j, 8, R['thatch'][1])
        c.disc(8, 12, 1.4, R['black'][0]); c.set(12, 4, R['gold'][4]); c.set(13, 4, R['black'][0]); c.set(3, 5, R['gold'][4])
    add('wasp_nest', nest)
    # ------------------------------------------------ forage and tools
    add('branch', lambda c: (c.line(2, 13, 13, 3, R['wood'][2]), c.line(3, 13, 14, 3, R['wood'][3]), c.line(8, 8, 11, 10, R['wood'][2]), c.set(12, 3, R['leaf_a'][4]), c.set(11, 10, R['leaf_a'][3])))
    add('acorn', lambda c: (c.shaded_disc(8, 10, 4, R['wood'], ry=4.5, lo=1), c.rect(4, 5, 8, 3, R['brown'][2]), c.hline(4, 5, 8, R['brown'][3]), c.vline(8, 2, 3, R['brown'][1])))
    def pinecone(c):
        for j in range(10):
            hw = int(4 * math.sin((j + 1) / 11.0 * math.pi)) + 1
            for i in range(-hw, hw + 1): c.set(8 + i, 3 + j, R['brown'][3 if (i + j) % 2 else 2])
    add('pinecone', pinecone)
    add('wildflower', lambda c: (c.line(8, 14, 8, 6, R['leaf_a'][3]), c.set(7, 10, R['leaf_a'][4]), [c.set(8 + dx, 5 + dy, R['magic'][4]) for (dx, dy) in ((-1, 0), (1, 0), (0, -1), (0, 1))], c.set(8, 5, R['gold'][4])))
    add('feather', lambda c: (c.line(4, 14, 12, 2, R['white'][2]), [c.line(5 + i, 13 - i * 1.5, 9 + i, 12 - i * 1.5, R['white'][4 if i % 2 else 3]) for i in range(7)]))
    add('shell_pink', lambda c: (c.shaded_disc(8, 9, 5, R['pink'], ry=4.5, lo=1), [c.line(8, 13, 4 + i * 2, 6, R['pink'][1]) for i in range(5)]))
    def shovel(c): c.line(4, 12, 12, 2, R['wood'][3]); c.line(5, 12, 13, 2, R['wood'][2]); c.hline(11, 2, 4, R['wood'][4]); c.shaded_disc(4, 12, 3.4, R['iron'], ry=3, lo=1); c.set(2, 14, R['iron'][3])
    add('shovel', shovel)
    def whet(c): c.rect(2, 8, 12, 5, R['stone'][2]); c.hline(2, 8, 12, R['stone'][4]); c.rect(9, 2, 4, 6, R['wood'][3]); c.rect(10, 1, 2, 1, R['gold'][3]); c.set(3, 9, R['white'][4])
    add('whetstone', whet)
    def akit(c): c.rect(3, 5, 10, 9, R['brown'][2]); c.hline(3, 5, 10, R['brown'][4]); c.line(4, 2, 12, 13, R['iron'][4]); c.disc(6, 10, 1.2, R['iron'][3]); c.disc(10, 10, 1.2, R['iron'][3])
    add('armor_kit', akit)
    add('camp_kit', lambda c: (c.rect(2, 7, 12, 6, R['green'][2]), c.hline(2, 7, 12, R['green'][4]), c.disc(3, 10, 3, R['brown'][2], ry=3), c.disc(13, 10, 3, R['brown'][2], ry=3), c.line(8, 2, 8, 7, R['wood'][3]), c.set(8, 1, R['fire'][4])))
    add('hay_bale', lambda c: (c.rect(2, 5, 12, 9, R['thatch'][3]), c.hline(2, 5, 12, R['thatch'][4]), c.vline(5, 5, 9, R['brown'][1]), c.vline(10, 5, 9, R['brown'][1]), [c.set(2 + i, 4, R['thatch'][4]) for i in range(0, 12, 2)]))
    def lantern(c):
        c.rect(5, 5, 6, 8, R['iron'][1]); c.rect(6, 6, 4, 6, R['fire'][3]); c.rect(7, 7, 2, 4, R['fire'][4]); c.hline(4, 4, 8, R['iron'][3]); c.hline(4, 13, 8, R['iron'][3]); c.disc(8, 2, 1.6, R['iron'][2])
    add('lantern_hand', lantern)
    # ------------------------------------------------ old items that only had a fallback
    def gown(rm):
        def f(c):
            c.rect(6, 2, 4, 4, R[rm][3]); [c.hline(8 - (2 + j // 2), 6 + j, 2 * (2 + j // 2), R[rm][3 if j < 4 else 2]) for j in range(9)]; c.hline(6, 2, 4, R['white'][3])
        return f
    for nm, rm in (('dress_red', 'red'), ('dress_green', 'green'), ('dress_blue', 'blue'), ('dress_plum', 'purple'), ('dress_gold', 'gold'), ('dress_snow', 'white')): add(nm, gown(rm))
    def tunic(rm):
        def f(c): c.rect(4, 3, 8, 11, R[rm][2]); c.rect(1, 3, 3, 6, R[rm][1]); c.rect(12, 3, 3, 6, R[rm][1]); c.vline(4, 3, 11, R[rm][3]); c.hline(6, 3, 4, R['white'][3]); c.hline(4, 9, 8, R['brown'][1])
        return f
    for nm, rm in (('cloth_green', 'green'), ('cloth_blue', 'blue'), ('cloth_red', 'red'), ('cloth_traveler', 'brown'), ('cloth_noble', 'purple'), ('cloth_apron', 'white'), ('armor_tunic', 'brown'),
                   ('cloth_tunic_ochre', 'thatch'), ('cloth_tunic_sky', 'frost'), ('cloth_tunic_plum', 'purple'), ('cloth_tunic_rust', 'orange'), ('cloth_black_coat', 'black'), ('cloth_sailor', 'blue'),
                   ('cloth_merchant', 'wood'), ('cloth_doublet', 'red'), ('cloth_bard', 'gold'), ('cloth_monk', 'brown'), ('cloth_scholar', 'black'), ('cloth_captain', 'blue'), ('armor_gambeson', 'thatch'),
                   ('armor_hunter', 'green'), ('armor_guard', 'red'), ('armor_outlaw', 'black'), ('armor_shieldmaiden', 'iron')):
        add(nm, tunic(rm))
    add('bandage', lambda c: (c.rect(3, 5, 10, 6, R['white'][3]), c.hline(3, 5, 10, R['white'][4]), c.rect(7, 4, 2, 8, R['red'][3])))
    add('elf_tonic', lambda c: (c.rect(7, 1, 2, 3, R['wood'][3]), c.shaded_disc(8, 10, 4.5, R['wind'], lo=1), c.set(6, 8, R['white'][4])))
    add('elf_blade', lambda c: ([c.set(12 - i, 2 + i, R['frost'][4 if i % 3 else 3]) for i in range(10)], [c.set(13 - i, 2 + i, R['frost'][2]) for i in range(10)], c.line(2, 10, 6, 14, R['green'][3]), c.line(1, 14, 3, 12, R['wood'][3])))
    for prop in ('bench', 'barrel', 'crate', 'lamp', 'brazier', 'globe', 'telescope', 'tapestry', 'wall_banner', 'cauldron', 'potion_shelf', 'wardrobe', 'fireplace', 'bed_blue', 'rug_blue',
                 'rug_purple', 'flowerbox', 'amphora', 'ves_statue', 'syl_fern', 'syl_shrooms', 'syl_lantern', 'long_table', 'lectern', 'hay', 'bed_plain', 'table', 'chair', 'bookshelf', 'rug_red',
                 'plant_pot', 'chest', 'desk', 'mirror'):
        add('fur_' + prop, shrink(prop))

def bag_ui():
    """The satchel window's own look: tooled dark leather with a stitched seam and rivets, pressed pockets for slots,
    and wax seals for the category tabs."""
    import random
    rnd = random.Random(23)
    def leather(c, x0, y0, w, h, base, var=14):
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                n = rnd.randint(-var, var) + (6 if (x * 7 + y * 3) % 11 == 0 else 0) - (5 if (x + y * 5) % 13 == 0 else 0)
                c.set(x, y, (max(0, base[0] + n), max(0, base[1] + n * 3 // 4), max(0, base[2] + n // 2), 255))
    # the satchel panel (9-slice, margin 10)
    S = 40; c = C(S, S)
    leather(c, 0, 0, S, S, (46, 32, 26))
    for i in range(S):
        for (x, y) in ((i, 0), (i, S - 1), (0, i), (S - 1, i)): c.set(x, y, (12, 8, 8, 255))
        for (x, y) in ((i, 1), (1, i)): c.set(x, y, (78, 58, 44, 255))
        for (x, y) in ((i, S - 2), (S - 2, i)): c.set(x, y, (24, 16, 14, 255))
    for i in range(5, S - 5):
        if i % 4 < 2:
            for (x, y) in ((i, 4), (i, S - 5), (4, i), (S - 5, i)): c.set(x, y, (168, 140, 92, 255))
    for (x, y) in ((4, 4), (S - 5, 4), (4, S - 5), (S - 5, S - 5)):
        c.disc(x, y, 2.2, (120, 104, 80, 255)); c.set(x - 1, y - 1, (220, 200, 160, 255)); c.set(x + 1, y + 1, (40, 30, 24, 255))
    c.save(out('ui/bag.png'))
    # pockets (9-slice, margin 4)
    def pocket(name, ring=None):
        c = C(20, 20)
        leather(c, 0, 0, 20, 20, (26, 18, 16), 8)
        for i in range(20):
            for (x, y) in ((i, 0), (0, i)): c.set(x, y, (10, 6, 6, 255))
            for (x, y) in ((i, 1), (1, i)): c.set(x, y, (16, 11, 10, 255))
            for (x, y) in ((i, 19), (19, i)): c.set(x, y, (84, 62, 48, 255))
        if ring:
            for i in range(1, 19):
                for (x, y) in ((i, 1), (i, 18), (1, i), (18, i)): c.set(x, y, ring)
            for (x, y) in ((2, 2), (17, 2), (2, 17), (17, 17)): c.set(x, y, (255, 232, 170, 255))
        c.save(out('ui/%s.png' % name))
    pocket('pocket'); pocket('pocket_hi', (196, 150, 82, 255)); pocket('pocket_eq', (150, 60, 50, 255))
    # wax seals for category tabs
    def seal(name, wax, rim):
        c = C(18, 18)
        for y in range(18):
            for x in range(18):
                d = math.hypot(x - 8.5, y - 8.5) + (0.8 if (x * 5 + y * 3) % 7 == 0 else 0)
                if d < 8.4:
                    l = 0.25 - (x - 8.5) * 0.04 - (y - 8.5) * 0.05
                    col = tuple(max(0, min(255, int(v * (1 + l)))) for v in wax)
                    if 6.2 < d < 7.4: col = rim
                    c.set(x, y, col + (255,))
        c.save(out('ui/%s.png' % name))
    seal('seal', (96, 26, 24), (70, 18, 18)); seal('seal_on', (150, 40, 34), (210, 170, 96))

def life_art():
    """Little things for everyday life: a crack in the ground worth digging, and the town animals (four frames each:
    walk, walk, sitting, curled up asleep), facing right."""
    c = C(16, 10)
    for (a, b) in (((3, 2), (12, 7)), ((12, 2), (3, 7)), ((7, 1), (8, 8))):
        c.line(a[0], a[1], b[0], b[1], (40, 30, 22, 255)); c.line(a[0] + 1, a[1], b[0] + 1, b[1], (70, 54, 40, 255))
    for (x, y) in ((2, 4), (13, 5), (6, 8), (10, 1)): c.set(x, y, (120, 100, 76, 255))
    c.save(out('env/dig_spot.png'))
    def quad(name, body, belly, ear='cat', tail='up', snout=False, mark=None):
        S = C(64, 14)
        for f in range(4):
            ox = f * 16
            if f < 2:   # walking
                for j in range(4):
                    for i in range(9): S.set(ox + 3 + i, 6 + j, body[2] if j < 2 else body[1])
                S.hline(ox + 4, 9, 7, belly)
                for (lx, ph) in ((4, 0), (6, 1), (9, 0), (11, 1)):
                    up = (ph == f % 2)
                    S.vline(ox + lx, 10, 3 if up else 4, body[1]); S.set(ox + lx, 13 if not up else 12, (30, 22, 20, 255))
                hx, hy = ox + 12, 4
            elif f == 2:   # sitting
                for j in range(7):
                    for i in range(6 - (1 if j < 2 else 0)): S.set(ox + 5 + i, 6 + j, body[2] if i < 3 else body[1])
                S.vline(ox + 8, 9, 4, belly); S.set(ox + 9, 13, (30, 22, 20, 255)); S.set(ox + 6, 13, (30, 22, 20, 255))
                hx, hy = ox + 9, 2
            else:   # asleep, curled
                S.disc(ox + 8, 10, 5, body[2], ry=3); S.disc(ox + 8, 11, 4, body[1], ry=2); S.hline(ox + 4, 12, 9, belly)
                hx, hy = ox + 11, 8
            # head
            S.disc(hx, hy + 2, 2.6, body[2]); S.set(hx + 1, hy + 2, (20, 16, 16, 255)) if f != 3 else S.hline(hx, hy + 2, 2, (20, 16, 16, 255))
            if snout: S.set(hx + 3, hy + 3, body[2]); S.set(hx + 4, hy + 3, (20, 16, 16, 255))
            if ear == 'cat': S.set(hx - 1, hy - 1, body[2]); S.set(hx + 1, hy - 1, body[2])
            elif ear == 'fox': S.set(hx - 1, hy - 1, body[2]); S.set(hx + 1, hy - 1, body[2]); S.set(hx - 1, hy - 2, body[2]); S.set(hx + 1, hy - 2, body[2])
            else: S.set(hx - 2, hy + 1, body[1]); S.set(hx - 2, hy + 2, body[1])
            if mark: S.set(hx, hy + 3, mark); S.set(hx + 1, hy + 4, mark)
            # tail
            if f < 2:
                if tail == 'up': S.line(ox + 3, 6, ox + 1, 2 + f, body[2])
                elif tail == 'bush': S.disc(ox + 2, 6, 2.2, body[2]); S.set(ox + 1, 5, belly)
                else: S.line(ox + 3, 7, ox + 1, 6 + f, body[2])
            elif f == 2: S.line(ox + 5, 12, ox + 2, 12 - (1 if tail == 'up' else 0), body[2])
        S.outline(); S.save(out('env/pet_%s.png' % name))
    def rm(*h): return [hexc(x) for x in h]
    quad('cat_ginger', rm('#5a2e12', '#b0602a', '#e08c48'), hexc('#f4d8b0'), 'cat', 'up', mark=hexc('#f4e8d8'))
    quad('cat_black', rm('#141218', '#24222a', '#3a3640'), hexc('#4a4650'), 'cat', 'up')
    quad('cat_white', rm('#8a8a90', '#c8c8cc', '#f2f2f0'), hexc('#ffffff'), 'cat', 'up', mark=hexc('#e0a0a8'))
    quad('dog_brown', rm('#3a2414', '#6e4424', '#9a6a3c'), hexc('#d8b890'), 'dog', 'wag', snout=True)
    quad('fox_white', rm('#9aa4a8', '#d8dee0', '#f4f8f8'), hexc('#ffffff'), 'fox', 'bush', snout=True)
    c = C(9, 8)
    for (x, y) in ((2, 1), (6, 1)): c.disc(x, y + 1, 1.8, (230, 90, 110, 255))
    for j in range(4): c.hline(1 + j, 3 + j, 7 - 2 * j, (230, 90, 110, 255))
    c.set(2, 1, (255, 200, 210, 255)); c.save(out('fx/heart.png'))
