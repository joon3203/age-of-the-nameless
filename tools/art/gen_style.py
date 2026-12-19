"""v0.15 wardrobe: many more outfits (Norse, elven, academic, merchant, festival, colour variants), new hairstyles,
a separate hat layer, and two monster bodies (draugr, troll). Extends gen_people's tables on import;
main() writes only the new sheets.  Run:  python3 tools/art/gen_style.py
"""
from pix import *
import math
import gen_people as gp
from gen_people import (C, FW, FH, P, OUTFITS, BODIES, SUFFIX, GEOM, SKINS, HAIR, UNDEAD_EYES, skel, sheet, capsule, poly, ellipse,
                        selout, tint_hurt, lying, _skull, LIGHT, draw_outfit_frame, draw_body_frame, out)

def _ramp(base, n=6):
    """Muted 6-step ramp from one mid colour (dark -> light), in the same worn style as the base palette."""
    r, g, b, _ = hexc(base)
    out_ = []
    for k in range(n):
        f = .42 + k * .2
        out_.append((min(255, int(r * f)), min(255, int(g * f)), min(255, int(b * f)), 255))
    return out_

for k, h in {'forest': '#3e6a3a', 'sky': '#5a7ea6', 'rust': '#94502e', 'ochre': '#a08236', 'plum': '#6c3c6a', 'sea': '#2e6a72',
             'snow': '#b8b8b0', 'gold2': '#b8902e', 'rose': '#a85a62', 'crimson': '#8c2a2c', 'ice': '#7a9cb8', 'char': '#3a3440'}.items():
    P[k] = _ramp(h)

NEW_OUTFITS = {
 # Norse
 'viking':        dict(top='hide', pants='umber', boot='fur', belt='leather', fur='fur', tail=4, bracers='leather', straps='leather'),
 'fur_coat':      dict(top='fur', pants='hide', boot='fur', coat='fur', coat_len=10, fur='fur', belt='brass'),
 'shieldmaiden':  dict(top='mail', mail=True, pants='hide', boot='leather', surcoat='sea', fur='fur', bracers='leather', scabbard='leather', tail=5),
 'jarl':          dict(top='crimson', pants='umber', boot='fur', belt='brass', trim='brass', cloak='fur', cloak_len=.9, fur='fur', tail=5),
 'skald':         dict(top='ochre', pants='slate', boot='leather', belt='leather', pouch=True, cloak='forest', cloak_len=.7, tail=4),
 'seer_robe':     dict(top='plum', robe=True, boot='hide', sash='bone', runes=True, mantle='fur', wide_sleeves=True),
 'sailor':        dict(top='linen', pants='navy', boot='leather', sleeve='rolled', belt='rope'),
 'captain_coat':  dict(top='navy', pants='umber', boot='soot', coat='navy', coat_len=10, trim='brass', belt='leather'),
 # elven
 'elf_ranger':    dict(top='forest', pants='hide', boot='leather', belt='leather', cloak='moss', cloak_len=.75, bracers='leather', hoodcollar='forest', straps='leather'),
 'elf_robe':      dict(top='snow', robe=True, boot='leather', sash='forest', trim='gold2', wide_sleeves=True, mantle='forest'),
 'elf_gown':      dict(top='sea', dress=True, boot='leather', laces='gold2', belt='gold2', shawl='snow'),
 # town and gown
 'gown_scholar':  dict(top='soot', robe=True, boot='leather', sash='wine', trim='brass', wide_sleeves=True, hoodcollar='wine'),
 'doublet':       dict(top='wine', pants='soot', boot='soot', belt='brass', puffs=True, trim='brass', tail=3),
 'merchant_coat': dict(top='ochre', pants='umber', boot='leather', coat='rust', coat_len=9, belt='brass', pouch=True),
 'noble_gown':    dict(top='plum', dress=True, boot='soot', laces='brass', belt='brass', shawl='fur', trim='brass', fur='fur'),
 'monk':          dict(top='umber', robe=True, boot='rope', rope_belt=True, hoodcollar='umber'),
 'gambeson':      dict(top='linen', pants='hide', boot='leather', belt='leather', studs=True, tail=4),
 'bard':          dict(top='rose', pants='forest', boot='leather', belt='leather', cloak='ochre', cloak_len=.6, puffs=True, tail=3),
 'summer_dress':  dict(top='sky', dress=True, boot='leather', laces='snow', belt='rope'),
 'ranger_coat':   dict(top='forest', pants='leather', boot='soot', coat='moss', coat_len=9, straps='leather', bracers='leather', studs=True),
 'festival':      dict(top='gold2', pants='wine', boot='leather', belt='leather', trim='wine', puffs=True, tail=4),
 'black_coat':    dict(top='soot', pants='soot', boot='soot', coat='char', coat_len=11, trim='steel', belt='steel'),
 # colour variants
 'tunic_ochre':   dict(top='ochre', pants='hide', boot='leather', belt='leather', pouch=True, tail=4, hoodcollar='ochre'),
 'tunic_sky':     dict(top='sky', pants='ash', boot='leather', belt='leather', pouch=True, tail=4, hoodcollar='sky'),
 'tunic_plum':    dict(top='plum', pants='umber', boot='leather', belt='leather', pouch=True, tail=4, hoodcollar='plum'),
 'tunic_rust':    dict(top='rust', pants='umber', boot='leather', belt='rope', tail=4, hoodcollar='rust'),
 'dress_plum':    dict(top='plum', dress=True, boot='leather', laces='linen', belt='leather', shawl='ash'),
 'dress_gold':    dict(top='gold2', dress=True, boot='leather', laces='wine', belt='leather'),
 'dress_snow':    dict(top='snow', dress=True, boot='leather', laces='sky', belt='rope', shawl='sky'),
 'robe_mage_red': dict(top='crimson', robe=True, boot='soot', sash='brass', trim='brass', wide_sleeves=True, cloak='soot', cloak_len=.9),
 'robe_mage_white': dict(top='snow', robe=True, boot='leather', sash='ice', trim='silver' if 'silver' in P else 'steel', wide_sleeves=True, cloak='ice', cloak_len=.9),
}
P.setdefault('silver', _ramp('#9aa0a8'))
OUTFITS.update(NEW_OUTFITS)

# monster bodies
SKINS['troll'] = ramp('#141a14', '#26302a', '#3e4a40', '#59665a', '#788474', '#98a290')
SKINS['draugr'] = ramp('#0c1018', '#1a2230', '#2c3a4c', '#465a6e', '#66808e', '#90a6ae')
UNDEAD_EYES['draugr'] = hexc('#a0e8ff'); UNDEAD_EYES['troll'] = hexc('#f0a020')
GEOM['troll'] = dict(hcy=12.0, hrx=4.4, hry=4.0, shw=7.2, hhw=4.8, th=8.0, sh=7.0, ua=7.0, fa=6.5, tl=11.5, neck=0.2)
BODIES['troll'] = ('troll', 'troll'); BODIES['draugr'] = ('human', 'draugr')
SUFFIX['troll'] = '_troll'; SUFFIX['draugr'] = '_draugr'

HAIR_COLORS = ['brown', 'black', 'blond', 'red', 'gray', 'white', 'silver', 'purple']
NEW_HAIR = ['braid', 'ponytail', 'curly', 'topknot', 'long_beard', 'viking', 'mohawk']

def draw_hair2(style, rmp, geo, d, col):
    if style not in NEW_HAIR: return gp.draw_hair_frame(style, rmp, geo, d, col)
    f = C(FW, FH); s = skel(geo, d, col); p = s['p']; g = s['g']; r = rmp
    if p['kind'] == 'dead': return lying(None, None, r)
    cx, cy = s['hc']
    if style == 'braid':          # long single braid over the shoulder / down the back
        _skull(f, s, r, .6, .6, depth=-1.0)
        if d == 0: pts = [(cx + g['hrx'] - .5, cy + 1 + k * 2.2) for k in range(6)]
        elif d == 1: pts = [(cx + (k % 2) * .6, cy + 1 + k * 2.4) for k in range(6)]
        else: pts = [(cx - g['hrx'] + .2 - k * .2, cy + k * 2.3) for k in range(6)]
        for i, (x, y) in enumerate(pts): ellipse(f, x, y, 1.3, 1.3, r, 3 if i % 2 else 2)
    elif style == 'ponytail':
        _skull(f, s, r, .55, .55, depth=-1.0)
        if d == 2: capsule(f, (cx - g['hrx'] - .3, cy - 2), (cx - g['hrx'] - 2.5, cy + 4), 1.3, r, 3)
        elif d == 1: capsule(f, (cx, cy - 1), (cx, cy + 6), 1.4, r, 3)
        else: capsule(f, (cx + g['hrx'] + .3, cy - 2), (cx + g['hrx'] + 1.2, cy + 3), .9, r, 2)
    elif style == 'curly':
        for k in range(10):
            a = k / 10 * 6.283
            x = cx + math.cos(a) * (g['hrx'] + .2); y = cy - 1.2 + math.sin(a) * (g['hry'] + .3) * .9
            if d != 1 and math.sin(a) > .25 and abs(math.cos(a)) < .75: continue
            ellipse(f, x, y, 1.6, 1.5, r, 3 if k % 2 else 2)
        _skull(f, s, r, .2, .3, depth=-1.5)
    elif style == 'topknot':
        _skull(f, s, r, .35, .35, depth=-1.5)
        ellipse(f, cx - (1 if d == 2 else 0), cy - g['hry'] - 1.3, 1.6, 1.6, r, 3)
    elif style == 'long_beard':
        _skull(f, s, r, .5, .5, depth=-1.0)
        if d == 0:
            poly(f, [(cx - g['hrx'] + .2, cy + 2.6), (cx + g['hrx'] - .2, cy + 2.6), (cx + 1.6, cy + g['hry'] + 6), (cx - 1.6, cy + g['hry'] + 6)], r, 3)
            f.hline(int(cx - 1), int(cy + 3.6), 2, r[1])
        elif d == 2:
            poly(f, [(cx - .8, cy + 2.4), (cx + g['hrx'] + .3, cy + 2.8), (cx + g['hrx'] - .4, cy + g['hry'] + 5), (cx - .2, cy + g['hry'] + 3)], r, 3)
    elif style == 'viking':        # shaved sides, a crest braided down the back, a short beard
        for j in range(int(cy - g['hry'] - 1), int(cy - g['hry'] + (2.5 if d == 0 else 4))):
            for i in range(int(cx - 1.6), int(cx + 1.7)): f.set(i, j, r[3 if i < cx else 2])
        if d == 1 or d == 2:
            for k in range(4): ellipse(f, cx - (k * .6 if d == 2 else 0), cy + k * 2, 1.2, 1.2, r, 3 if k % 2 else 2)
        if d == 0: poly(f, [(cx - g['hrx'] + .6, cy + 2.6), (cx + g['hrx'] - .6, cy + 2.6), (cx + 1, cy + g['hry'] + 2), (cx - 1, cy + g['hry'] + 2)], r, 3)
        elif d == 2: poly(f, [(cx - .6, cy + 2.4), (cx + g['hrx'], cy + 2.8), (cx + g['hrx'] - 1, cy + g['hry'] + 1.5), (cx - .4, cy + g['hry'])], r, 3)
    elif style == 'mohawk':
        for k in range(-3, 4):
            x = cx + (k * .9 if d != 2 else -k * .3) if d != 0 else cx
            y = cy - g['hry'] - 1 + abs(k) * .4
            if d == 0: x = cx; y = cy - g['hry'] - 1.5 + k * .3
            capsule(f, (cx + (k * .8 if d == 2 else 0), cy - g['hry'] + .5), (cx + (k * .8 if d == 2 else 0), cy - g['hry'] - 2.5), .8, r, 3)
    selout(f)
    if p['kind'] == 'hurt': tint_hurt(f)
    return f

# ---------------------------------------------------------------- hats (their own layer, drawn over hair)
HATS = ['fur_hat', 'feather_cap', 'silver_circlet', 'gold_crown', 'horned_helm', 'straw_hat', 'scholar_cap', 'beret', 'flower_crown', 'bandana',
        'headband', 'wide_hat', 'hood_fur']

def draw_hat(style, geo, d, col):
    f = C(FW, FH); s = skel(geo, d, col); p = s['p']; g = s['g']
    if p['kind'] == 'dead': return f
    cx, cy = s['hc']; rx, ry = g['hrx'], g['hry']; top = cy - ry
    def dome(rm, pad=.6, depth=-1.2, base=3):
        for j in range(int(top - 2), int(cy + depth + 1)):
            for i in range(int(cx - rx - 2), int(cx + rx + 3)):
                u = (i + .5 - cx) / (rx + pad); v = (j + .5 - cy) / (ry + pad)
                if u * u + v * v > 1: continue
                l = u * LIGHT[0] + v * LIGHT[1]
                f.set(i, j, rm[max(0, min(len(rm) - 1, base + (1 if l > .35 else 0) - (1 if l < -.3 else 0)))])
    if style == 'fur_hat':
        dome(P['fur'], .9, -1.0)
        capsule(f, (cx - rx - .6, cy - 1.2), (cx + rx + .6, cy - 1.2), 1.3, P['fur'], 4)
    elif style == 'feather_cap':
        dome(P['forest'], .5, -1.6)
        capsule(f, (cx - rx - .5, cy - 1.8), (cx + rx + .5, cy - 1.8), .7, P['forest'], 2)
        sx = cx + (rx - .5 if d != 1 else -rx + .5)
        capsule(f, (sx, cy - 2.5), (sx + (3 if d != 3 else -3), top - 4), .8, P['crimson'], 4)
    elif style in ('silver_circlet', 'gold_crown', 'headband'):
        rm = {'silver_circlet': P['silver'], 'gold_crown': P['gold2'], 'headband': P['crimson']}[style]
        y = cy - 1.6 if style != 'gold_crown' else cy - 2.2
        f.hline(int(cx - rx - .3), int(y), int(2 * rx + 1.6), rm[4]); f.hline(int(cx - rx - .3), int(y + 1), int(2 * rx + 1.6), rm[2])
        if style == 'gold_crown':
            for k in (-2.4, 0, 2.4):
                if d == 2 and k > 1: continue
                f.vline(int(cx + k), int(y - 2), 2, rm[4]); f.set(int(cx + k), int(y - 3), rm[5] if len(rm) > 5 else rm[4])
        if style == 'silver_circlet' and d == 0: f.set(int(cx), int(y), P['ice'][5])
    elif style == 'horned_helm':
        dome(P['steel'], .5, -.8)
        f.hline(int(cx - rx), int(cy - 1), int(2 * rx + 1), P['steel'][2])
        for sd in (-1, 1):
            if d == 2 and sd < 0: continue
            hx = cx + sd * (rx + .2)
            capsule(f, (hx, cy - 2.2), (hx + sd * 2.0, cy - 3.6), .8, P['bone'], 4)
            capsule(f, (hx + sd * 2.0, cy - 3.6), (hx + sd * 1.8, top - .8), .55, P['bone'], 5)
        if d == 0: f.vline(int(cx - .5), int(cy - 1), 3, P['steel'][3])
    elif style == 'straw_hat':
        capsule(f, (cx - rx - 3.4, cy - 1.8), (cx + rx + 3.4, cy - 1.8), 1.0, P['ochre'], 4)
        dome(P['ochre'], .2, -2.2, 4)
        f.hline(int(cx - rx), int(cy - 2.6), int(2 * rx + 1), P['crimson'][3])
    elif style == 'scholar_cap':
        dome(P['soot'], .3, -1.8, 3)
        poly(f, [(cx - rx - 2.2, top - 1), (cx + rx + 2.2, top - 1), (cx + rx + 1.2, top + .8), (cx - rx - 1.2, top + .8)], P['soot'], 3)
        f.set(int(cx + rx + 1), int(top + 1), P['gold2'][4]); f.vline(int(cx + rx + 1), int(top + 1), 3, P['gold2'][3])
    elif style == 'beret':
        dome(P['wine'], .7, -1.6)
        ellipse(f, cx + (1 if d != 3 else -1), top + .2, rx + 1.2, 1.6, P['wine'], 3)
    elif style == 'flower_crown':
        for k in range(7):
            a = k / 6 * 3.14
            x = cx - math.cos(a) * (rx + .3); y = cy - 1.5 - math.sin(a) * 1.4
            if d == 1 and k in (2, 3, 4): y += .5
            col_ = [P['rose'], P['snow'], P['gold2']][k % 3]
            f.set(int(x), int(y), col_[4]); f.set(int(x) + 1, int(y), col_[3])
            f.set(int(x), int(y) + 1, P['forest'][3])
    elif style == 'bandana':
        dome(P['crimson'], .45, -1.4)
        if d in (1, 2): capsule(f, (cx - rx, cy - 1), (cx - rx - 2, cy + 2), .7, P['crimson'], 3)
    elif style == 'wide_hat':
        capsule(f, (cx - rx - 3, cy - 2.4), (cx + rx + 3, cy - 2.4), .9, P['char'], 3)
        dome(P['char'], .1, -2.8, 3)
        f.hline(int(cx - rx), int(cy - 3.2), int(2 * rx + 1), P['brass'][3])
    elif style == 'hood_fur':
        hr = P['fur']; rx2, ry2 = rx + 1.5, ry + 1.4
        for j in range(int(cy - ry2 - 1.5), int(cy + ry2 + 1)):
            for i in range(int(cx - rx2 - 1), int(cx + rx2 + 2)):
                u = (i + .5 - cx) / rx2; v = (j + .5 - cy + .4) / ry2
                if u * u + v * v > 1: continue
                if d == 0 and j + .5 > cy - 2.2 and abs(i + .5 - cx) < rx - .2: continue
                if d == 2 and j + .5 > cy - 2.2 and i + .5 > cx + .3: continue
                l = u * LIGHT[0] + v * LIGHT[1]
                f.set(i, j, hr[4] if l > .45 else (hr[3] if l > -.25 else hr[2]))
        sy = s['sh_y']
        poly(f, [(cx - rx2, cy + 1), (cx + rx2, cy + 1), (cx + g['shw'] + .8, sy + 2), (cx - g['shw'] - .8, sy + 2)], hr, 3)
    selout(f)
    if p['kind'] == 'hurt': tint_hurt(f)
    return f

GEOS = {'human': '', 'elf': '_elf', 'dwarf': '_dwarf', 'goblin': '_goblin'}

def main():
    # monster bodies + what they wear
    for name in ('troll', 'draugr'):
        geo, skin = BODIES[name]
        sheet(lambda d, c: draw_body_frame(geo, SKINS[skin], d, c, UNDEAD_EYES.get(skin))).save(out('chars/body_%s.png' % name))
    for o in ('rags', 'chain', 'viking'):
        geo, skin = BODIES['draugr']
        sheet(lambda d, c: draw_outfit_frame(o, geo, SKINS[skin], d, c)).save(out('chars/outfit_%s_draugr.png' % o))
    geo, skin = BODIES['troll']
    sheet(lambda d, c: draw_outfit_frame('rags', geo, SKINS[skin], d, c)).save(out('chars/outfit_rags_troll.png'))
    # outfits for every living body, with winter variants
    for o in NEW_OUTFITS:
        for name in ('human', 'human2', 'elf', 'dwarf'):
            geo, skin = BODIES[name]
            sheet(lambda d, c: draw_outfit_frame(o, geo, SKINS[skin], d, c)).save(out('chars/outfit_%s%s.png' % (o, SUFFIX[name])))
            sheet(lambda d, c: draw_outfit_frame(o, geo, SKINS[skin], d, c, True)).save(out('chars/outfit_%s_w%s.png' % (o, SUFFIX[name])))
    for st in NEW_HAIR:
        for nm in HAIR_COLORS:
            for geo, sfx in GEOS.items():
                if geo == 'goblin' and st not in ('mohawk', 'topknot'): continue
                sheet(lambda d, c: draw_hair2(st, HAIR[nm], geo, d, c)).save(out('chars/hair_%s_%s%s.png' % (st, nm, sfx)))
    for h in HATS:
        for geo, sfx in GEOS.items():
            sheet(lambda d, c: draw_hat(h, geo, d, c)).save(out('chars/hat_%s%s.png' % (h, sfx)))

if __name__ == '__main__':
    main()
