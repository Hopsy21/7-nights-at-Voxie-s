#!/usr/bin/env python3
"""Loga her 1, 2 a 4: nápis + naše postavy. Výstup do loga/NaV1, NaV2, NaV4 (logo, ikona, části pro Android)."""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
D = os.path.dirname(os.path.abspath(__file__))
W, H = 1800, 1300
F = lambda s: ImageFont.truetype(os.path.join(D, 'pismo/Anton-Regular.ttf'), s)
new = lambda w=W, h=H: Image.new('RGBA', (w, h), (0, 0, 0, 0))
def rgb(c): return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))
def solid(mask, c, a=1.0):
    im = Image.new('RGBA', mask.size, rgb(c) + (0,)); im.putalpha(mask.point(lambda v: int(v * a))); return im
def grow(m, r):
    # zvětšení masky kruhem o poloměru r
    a = m.filter(ImageFilter.GaussianBlur(r * .5)); return a.point(lambda v: min(255, max(0, int((v - 14) * 9))))
def grad(mask, stops):
    y0, y1 = mask.getbbox()[1::2]; ys = np.clip((np.arange(mask.size[1]) - y0) / (y1 - y0), 0, 1)
    p = [s[0] for s in stops]; c = np.array([rgb(s[1]) for s in stops])
    a = np.stack([np.interp(ys, p, c[:, i]) for i in range(3)], 1)[:, None, :].repeat(mask.size[0], 1)
    im = Image.fromarray(a.astype('uint8')).convert('RGBA'); im.putalpha(mask); return im
def noise(seed, w, h, oct=(8, 16, 32, 64)):
    r = np.random.default_rng(seed); o = np.zeros((h, w))
    for i, n in enumerate(oct):
        o += np.asarray(Image.fromarray((r.random((max(2, n * h // w), n)) * 255).astype('uint8')).resize((w, h), Image.BICUBIC)) / 255 / 2 ** i
    return (o - o.min()) / (o.max() - o.min())
def word(text, size, cx, base, arc=0.0, jit=None, gap=6, sc=None):
    """maska slova; arc = prohnutí, jit = [(dx, dy, úhel)] pro jednotlivá písmena"""
    f = F(size); m = Image.new('L', (W, H), 0); ws = [f.getlength(c) + gap for c in text]; x = cx - sum(ws) / 2
    for i, c in enumerate(text):
        k = (x + ws[i] / 2 - cx) / (sum(ws) / 2); s = 1 + (sc or 0) * abs(k)
        g = Image.new('L', (int(size * 1.6), int(size * 2.4)), 0); fi = F(int(size * s))
        ImageDraw.Draw(g).text((g.width / 2, g.height * .72), c, font=fi, fill=255, anchor='ms')
        dx, dy, a = jit[i] if jit else (0, 0, 0)
        g = g.rotate(a - arc * k * 9, Image.BICUBIC, center=(g.width / 2, g.height * .5))
        px, py = int(x + ws[i] / 2 - g.width / 2 + dx), int(base + arc * k * k * 60 + dy - g.height * .72)
        m.paste(255, (px, py), g); x += ws[i]
    return m
def extrude(m, n, dx, dy):
    o = m.copy()
    for i in range(1, n): o = ImageChops.lighter(o, ImageChops.offset(m, int(i * dx), int(i * dy)))
    return o
def put(im, name, cx, bottom, h, flip=False, rot=0, bright=1.0, crop=None, glow=None):
    p = Image.open(os.path.join(D, 'zdroj', name + '.png'))
    if crop: p = p.crop((0, 0, p.width, int(p.height * crop)))
    if flip: p = p.transpose(Image.FLIP_LEFT_RIGHT)
    p = p.resize((int(p.width * h / p.height), int(h)), Image.LANCZOS)
    if rot: p = p.rotate(rot, Image.BICUBIC, expand=True)
    if bright != 1: a = p.getchannel('A'); p = p.convert('RGB').point(lambda v: min(255, int(v * bright))).convert('RGBA'); p.putalpha(a)
    l = new(); l.paste(p, (int(cx - p.width / 2), int(bottom - p.height)))
    if glow: im.alpha_composite(solid(grow(l.getchannel('A'), 12), glow, .9))
    im.alpha_composite(l)
def bevel(im, m, a=.55):
    # světlá horní a tmavá spodní hrana písmen
    up = ImageChops.subtract(m, ImageChops.offset(m, 0, 7)); dn = ImageChops.subtract(m, ImageChops.offset(m, 0, -9))
    im.alpha_composite(solid(up, '#ffffff', a)); im.alpha_composite(solid(dn, '#000000', a * .6))
def fade_bottom(im, y0, y1):
    a = np.asarray(im).copy(); k = np.clip((y1 - np.arange(H)) / (y1 - y0), 0, 1)[:, None]; a[..., 3] = a[..., 3] * k; return Image.fromarray(a)
def small(im, text, size, cx, base, col, edge, glow=None, gap=14):
    m = word(text, size, cx, base, gap=gap); e = grow(m, 16)
    if glow: im.alpha_composite(solid(grow(m, 16).filter(ImageFilter.GaussianBlur(22)), glow, .9))
    im.alpha_composite(solid(extrude(e, 12, .3, 1), '#0a0210')); im.alpha_composite(solid(e, edge)); im.alpha_composite(solid(m, col)); return m

def logo1(ic=False):
    im = new(); ch = new()
    put(ch, '1_squirm', 1395, 1010, 800, flip=False, glow='#1c0a30'); put(ch, '1_voxie', 950, 1010, 980, glow='#1c0a30', bright=1.08); put(ch, '1_cocoa', 400, 1010, 800, glow='#1c0a30')
    bk, im = im, new(); ch = fade_bottom(ch, 900, 1010)
    m = word("VOXIE'S", 430, 850, 1090, arc=.55, sc=.10); e = grow(m, 26); ex = extrude(e, 40, .15, 1)
    im.alpha_composite(solid(e.filter(ImageFilter.GaussianBlur(38)), '#ff2fb0', .95))
    im.alpha_composite(solid(ex, '#2a0838')); im.alpha_composite(solid(extrude(e, 22, .15, 1), '#7a1470')); im.alpha_composite(solid(e, '#ff4fc8'))
    im.alpha_composite(solid(grow(m, 8), '#3a0a30')); im.alpha_composite(grad(m, [(0, '#fff6b0'), (.45, '#ffd23c'), (.55, '#ff9d1c'), (1, '#ff6a1a')])); bevel(im, m)
    # žárovky jako na cedule herny
    d = ImageDraw.Draw(im); inner = ImageChops.subtract(grow(m, 22), grow(m, 14)); a = np.asarray(inner) > 120; random.seed(4); pts = []
    ys, xs = np.nonzero(a); idx = list(range(len(xs))); random.shuffle(idx)
    for i in idx:
        p = (int(xs[i]), int(ys[i]))
        if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > 40 ** 2 for q in pts): pts.append(p)
    gl = new(); g = ImageDraw.Draw(gl)
    for x, y in pts: g.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(255, 240, 170, 220))
    im.alpha_composite(gl.filter(ImageFilter.GaussianBlur(7)))
    for x, y in pts: d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=(255, 252, 225, 255))
    small(im, '7 NIGHTS AT', 120, 640, 690, '#ffffff', '#c01a92', '#ff2fb0')
    badge(im, '1', *((850, 1168) if ic else (1560, 1010)), '#ff4fc8', '#2a0838', [(0, '#fff6b0'), (.5, '#ffd23c'), (1, '#ff7a1a')], '#ff2fb0', r=118 if ic else 150); return bk, ch, im

def badge(im, n, cx, cy, ring, dark, st, glow, r=150):
    d0 = Image.new('L', (W, H), 0); ImageDraw.Draw(d0).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    im.alpha_composite(solid(grow(d0, 8).filter(ImageFilter.GaussianBlur(30)), glow, .9)); im.alpha_composite(solid(extrude(d0, 26, .1, 1), '#0a0210')); im.alpha_composite(solid(d0, ring))
    d1 = Image.new('L', (W, H), 0); ImageDraw.Draw(d1).ellipse((cx - r + 18, cy - r + 18, cx + r - 18, cy + r - 18), fill=255); im.alpha_composite(solid(d1, dark))
    f = F(int(r * 1.53)); m = Image.new('L', (W, H), 0); b = f.getbbox(n); ImageDraw.Draw(m).text((cx - (b[0] + b[2]) / 2, cy - (b[1] + b[3]) / 2), n, font=f, fill=255)
    im.alpha_composite(solid(extrude(grow(m, 8), 10, .2, 1), '#000000', .8)); im.alpha_composite(grad(m, st)); bevel(im, m, .5); return m

def flames(seed, base, h, w0=120, w1=1680):
    """plameny za písmeny"""
    n = noise(seed, W, H, (10, 22, 44, 88)); y, x = np.mgrid[0:H, 0:W]; r = np.random.default_rng(seed); prof = np.zeros(W)
    for _ in range(34): c = r.uniform(w0, w1); prof = np.maximum(prof, r.uniform(.45, 1) * np.exp(-((np.arange(W) - c) / r.uniform(24, 62)) ** 2))
    v = (base - y) / (h * (prof[None] * .85 + .15) + 1) + (n - .5) * 1.0; edge = np.clip((x - w0) / 120, 0, 1) * np.clip((w1 - x) / 120, 0, 1)
    k = np.clip(1.05 - v, 0, 1) * (y < base) * edge; k = np.clip(k * 1.9, 0, 1) * np.clip((base - y) / 170, 0, 1); c = np.array([[90, 6, 0], [215, 38, 6], [255, 128, 20], [255, 224, 120]]); p = [0, .4, .75, 1]
    return Image.fromarray(np.dstack([np.interp(k, p, c[:, i]) for i in range(3)] + [np.clip(k * 2.2, 0, 1) * 255]).astype('uint8'))
def logo2(ic=False):
    im = new(); im.alpha_composite(flames(5, 960, 700)); ch = new()
    put(ch, '2_squirm', 1370, 1010, 880, glow='#1a0400', bright=1.5); put(ch, '2_cocoa', 440, 1010, 820, glow='#ff5a18'); put(ch, '2_voxie', 900, 1080, 1060, glow='#1a0400', bright=1.7)
    bk, im = im, new(); ch = fade_bottom(ch, 900, 1010)
    jit = [(0, 6, 3), (0, -6, -2), (0, 8, 2), (0, 0, -3), (0, 14, 5), (0, -10, -8), (14, 26, -9)]
    m0 = word("VOXIE'S", 440, 850, 1100, jit=jit, gap=10)
    # ohořelé okraje a praskliny
    n = noise(9, W, H, (30, 60, 120, 240)); a = np.asarray(m0.filter(ImageFilter.GaussianBlur(7))) / 255.; m = Image.fromarray(((a > .30 + n * .42) * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(1))
    cr = Image.new('L', (W, H), 0); d = ImageDraw.Draw(cr); random.seed(12)
    for _ in range(26):
        x, y = random.randint(230, 1500), random.choice([random.randint(700, 780), random.randint(1010, 1110)]); an = random.uniform(-.9, .9) + (math.pi / 2 if y < 900 else -math.pi / 2)
        w = 9
        for _ in range(random.randint(5, 10)):
            x2, y2 = x + math.cos(an) * 24, y + math.sin(an) * 24; d.line((x, y, x2, y2), fill=255, width=int(w)); x, y, an, w = x2, y2, an + random.uniform(-.8, .8), max(2, w - .9)
    cr = ImageChops.multiply(cr, m); body = ImageChops.subtract(m, cr); e = grow(m0, 24)
    im.alpha_composite(solid(e.filter(ImageFilter.GaussianBlur(40)), '#ff3a08', .9)); im.alpha_composite(solid(extrude(e, 40, .15, 1), '#120201')); im.alpha_composite(solid(extrude(e, 18, .15, 1), '#5a0a04')); im.alpha_composite(solid(e, '#e8261a'))
    im.alpha_composite(solid(grow(m0, 9), '#1a0302')); im.alpha_composite(solid(m, '#ffb030')); g = grad(m, [(0, '#1c0f0c'), (.34, '#4a1408'), (.62, '#d23a10'), (1, '#ffb43a')]); g.putalpha(body); im.alpha_composite(g)
    im.alpha_composite(solid(ImageChops.multiply(ImageChops.subtract(m0, m), grow(m, 3)), '#ff7a20', .9)); bevel(im, body, .35); im.alpha_composite(solid(cr.filter(ImageFilter.GaussianBlur(6)), '#ff8a20', .8))
    small(im, '7 NIGHTS AT', 120, 620, 690, '#ffe9d8', '#a01208', '#ff3a08')
    badge(im, '2', *((850, 1168) if ic else (1590, 1000)), '#e8261a', '#180302', [(0, '#ffe08a'), (.5, '#ff7a20'), (1, '#c81e0c')], '#ff3a08', r=118 if ic else 150)
    d = ImageDraw.Draw(im); random.seed(7)
    for _ in range(150):
        x, y, r = random.randint(90, 1710), int(1000 - 950 * random.random() ** 1.3), random.uniform(1.5, 5); d.ellipse((x - r, y - r, x + r, y + r), fill=(255, random.randint(110, 220), 60, random.randint(140, 255)))
    return bk, ch, im

def logo4(ic=False):
    im = new(); mo = Image.new('L', (W, H), 0); ImageDraw.Draw(mo).ellipse((470, 60, 1330, 920), fill=255)
    im.alpha_composite(solid(mo.filter(ImageFilter.GaussianBlur(60)), '#7a35ff', .8)); g = grad(mo, [(0, '#fff3b0'), (.5, '#ffd84a'), (1, '#8a3cff')]); im.alpha_composite(g)
    cr = Image.fromarray((np.clip(noise(3, W, H, (6, 12, 24, 48)) - .55, 0, 1) * 330).astype('uint8')); im.alpha_composite(solid(ImageChops.multiply(cr, mo), '#7a4a10', .8))
    ch = new(); put(ch, '4_dark', 900, 800, 760, glow='#14042a', bright=1.35); put(ch, '4_voxie', 470, 1080, 960, flip=True, glow='#14042a', bright=1.45); put(ch, '4_bunny', 1330, 1080, 1000, glow='#14042a', bright=1.3)
    bk, im = im, new(); ch = fade_bottom(ch, 900, 1010)
    m = word("VOXIE'S", 440, 850, 1090, arc=-.25, gap=8); cl = Image.new('L', (W, H), 0); d = ImageDraw.Draw(cl)
    # tři škrábance od drápů přes nápis
    for i in range(4):
        x = 610 + i * 105; p = [(x + 215 - 26 * j / 4 * 8.5 + math.sin(j * 1.3) * 5, 700 + j * 52) for j in range(9)]; q = [(px + 23 * math.sin(math.pi * j / 8) ** .7, py) for j, (px, py) in enumerate(p)]; d.polygon(p + q[::-1], fill=255)
    e = grow(m, 26); hol = lambda a: ImageChops.subtract(a, cl); im.alpha_composite(solid(e.filter(ImageFilter.GaussianBlur(40)), '#8a2cff', .95)); im.alpha_composite(solid(extrude(e, 40, .15, 1), '#0c0218')); im.alpha_composite(solid(extrude(e, 20, .15, 1), '#3c0c78')); im.alpha_composite(solid(e, '#a048ff'))
    im.alpha_composite(solid(grow(m, 9), '#1a0530')); b = hol(m); g = grad(m, [(0, '#fff8c0'), (.5, '#ffe14a'), (.8, '#ffb52e'), (1, '#c060ff')]); g.putalpha(b); im.alpha_composite(g); bevel(im, b, .5)
    c2 = ImageChops.multiply(cl, e); im.alpha_composite(solid(c2, '#0c0218')); im.alpha_composite(solid(ImageChops.subtract(c2, ImageChops.offset(c2, 6, 0)), '#ff2848', .95))
    small(im, '7 NIGHTS AT', 120, 860, 700, '#ffffff', '#6a1fd0', '#8a2cff'); badge(im, '4', *((850, 1168) if ic else (1590, 1000)), '#a048ff', '#14042a', [(0, '#fff8c0'), (.5, '#ffe14a'), (1, '#ffae2a')], '#8a2cff', r=118 if ic else 150); return bk, ch, im

def back(k, s=1024):
    """pozadí ikony"""
    y, x = np.mgrid[0:s, 0:s] / s; r = np.hypot(x - .5, y - .42); a, b = {1: ('#7a1fa0', '#12041f'), 2: ('#c23408', '#140302'), 4: ('#4a1ca0', '#070212')}[k]; t = np.clip(r / .72, 0, 1)[..., None]; c = np.array(rgb(a)) * (1 - t) + np.array(rgb(b)) * t
    if k == 1: an = np.arctan2(y - .42, x - .5); c *= (1 + .22 * (np.sin(an * 14) > 0))[..., None]
    if k == 2: c *= (.55 + .9 * noise(21, s, s))[..., None]
    if k == 4: c *= (.75 + .5 * noise(8, s, s, (4, 8, 16)))[..., None]
    im = Image.fromarray(np.clip(c, 0, 255).astype('uint8')).convert('RGBA'); d = ImageDraw.Draw(im, 'RGBA'); random.seed(k)
    if k == 1:
        for i in range(7):
            y0, y1 = .80 + .2 * (i / 7) ** 1.5, .80 + .2 * ((i + 1) / 7) ** 1.5
            for j in range(-14, 14):
                if (i + j) % 2: q = lambda v, yy: (.5 + (v / 14) * (.35 + (yy - .8) * 5)) * s; d.polygon([(q(j, y0), y0 * s), (q(j + 1, y0), y0 * s), (q(j + 1, y1), y1 * s), (q(j, y1), y1 * s)], fill=(255, 90, 210, 70))
    if k == 4:
        for _ in range(170): x0, y0 = random.random() * s, random.random() * s; d.line((x0, y0, x0 - 12, y0 + random.randint(26, 60)), fill=(190, 160, 255, 70), width=2)
    return im
def _at(q, x, y):
    o = Image.new('RGBA', (W, 1800), (0, 0, 0, 0)); o.paste(q, (x, y)); return o
def icon_art(im):
    # logo ořízne a posadí doprostřed čtverce
    c = im.crop(im.getchannel('A').point(lambda v: 255 if v > 10 else 0).getbbox()); return c
if __name__ == '__main__':
    for k, f in {1: logo1, 2: logo2, 4: logo4}.items():
        if len(sys.argv) > 1 and str(k) not in sys.argv[1:]: continue
        o = os.path.join(D, 'NaV%d' % k); os.makedirs(o, exist_ok=True); bk, ch, fr = f(); L = new(); [L.alpha_composite(q) for q in (bk, ch, fr)]; L = icon_art(L); L.save(o + '/logo.png', optimize=True)
        # čtvercová verze: postavy větší, ať jsou vidět i na malé ikoně
        bk, ch, fr = f(True); z = 1.32; A = Image.new('RGBA', (W, 1800), (0, 0, 0, 0))
        for q in (bk, ch): q = q.resize((int(W * z), int(H * z)), Image.LANCZOS); A.alpha_composite(_at(q, int(-W * (z - 1) / 2), int(1400 - 1010 * z)))
        A.alpha_composite(fr, (50, 390))
        def sq(size, frac, bg):
            b = back(k).resize((size, size), Image.LANCZOS) if bg else new(size, size); q = A.resize((int(size * frac), int(size * frac)), Image.LANCZOS); b.alpha_composite(q, ((size - q.width) // 2, (size - q.height) // 2)); return b
        big = sq(1024, 1.0, True); big.convert('RGB').save(o + '/ikona_1024.png')
        big.resize((512, 512), Image.LANCZOS).save(o + '/icon.png'); big.resize((192, 192), Image.LANCZOS).save(o + '/icon_192.png'); sq(432, .72, False).save(o + '/icon_fg.png'); back(k).resize((432, 432), Image.LANCZOS).save(o + '/icon_bg.png')
        print(k, L.size)
