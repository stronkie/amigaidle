#!/usr/bin/env python3
"""make_art.py - Stronkie Station Tycoon: generated data and pictures.

Writes
  src/gen.s         the palette, the 0.95^n table, the packed title picture
  build/Station.pic the loading picture for the loader (5 planes + palette)
  build/title.png   preview, build/loading.png preview
All pictures use the game's own 32 colour palette (flat pastel style).
"""
import os, re
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
TK = os.environ.get('AMIGA_TK', '/home/claude/amiga-toolkit')
os.makedirs(os.path.join(ROOT, 'build'), exist_ok=True)

PAL = [0x112, 0xfff, 0xdde, 0xabb, 0x788, 0x356, 0x9ce, 0x5ad,
       0xcef, 0x3a6, 0x5c7, 0xae9, 0xe55, 0xb33, 0xe90, 0xfe2,
       0xeed, 0xdcc, 0xbcd, 0x3cf, 0x18b, 0xc8f, 0x975, 0xca8,
       0x666, 0x865, 0xbba, 0x9bb, 0x46c, 0xfac, 0x8c8, 0xfc8]
CITYCOL = [(0xeed, 0xdcc, 0xbcd), (0xdde, 0xcce, 0xb99), (0xede, 0xcdc, 0xaba),
           (0xfed, 0xedb, 0xdba), (0xeef, 0xdde, 0xbbd)]


def rgb(c):
    return ((c >> 8) & 15) * 17, ((c >> 4) & 15) * 17, (c & 15) * 17


def font():
    s = open(os.path.join(ROOT, 'src', 'font.s')).read()
    s = s[s.index('Font:'):s.index('even')]
    return [int(x, 16) for x in re.findall(r'\$([0-9a-f]{2})', s)]


FONT = font()


def text(img, s, x, y, col, sc=1, shadow=None):
    if shadow is not None:
        text(img, s, x + sc, y + sc, shadow, sc)
    for ch in s:
        c = (ord(ch.upper()) - 32) & 0x7f
        if c >= 96:
            c -= 32
        for r in range(8):
            b = FONT[c * 8 + r]
            for bx in range(8):
                if b & (0x80 >> bx):
                    img[y + r * sc:y + r * sc + sc, x + bx * sc:x + bx * sc + sc] = col
        x += 8 * sc


def ctext(img, s, y, col, sc=1, shadow=None):
    text(img, s, 160 - len(s) * 4 * sc, y, col, sc, shadow)


def rect(img, x, y, w, h, c):
    img[y:y + h, x:x + w] = c


def disc(img, cx, cy, r, c):
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            if x * x + y * y <= r * r + r:
                img[cy + y, cx + x] = c


def logo(img, x0, y0):
    lg = Image.open(os.path.join(TK, 'art', 'stronkiesoft_logo.png')).convert('RGBA')
    a = np.asarray(lg)
    P = np.array([rgb(c) for c in PAL], float)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            if a[y, x, 3] > 128:
                k = int(np.argmin(((P - a[y, x, :3]) ** 2).sum(1)))
                img[y0 + y * 2:y0 + y * 2 + 2, x0 + x * 2:x0 + x * 2 + 2] = k


def scene(loading):
    img = np.full((256, 320), 6, np.uint8)
    for i, c in enumerate((8, 8, 6, 6)):              # sky bands
        rect(img, 0, i * 30, 320, 30, c)
    rect(img, 0, 0, 320, 100, 8)
    logo(img, 2, 4)
    ctext(img, 'STRONKIE', 95, 1, 2, 5)
    ctext(img, 'STATION TYCOON', 113, 15, 2, 0)
    # the station: roof, hall, platform, a train with green seats
    rect(img, 0, 132, 320, 124, 16)
    rect(img, 0, 130, 320, 4, 18)
    for x in range(0, 320, 40):
        rect(img, x + 6, 131, 28, 2, 19)
    rect(img, 0, 196, 320, 4, 4)                      # platform edge
    rect(img, 0, 200, 320, 22, 26)                    # track
    for x in range(0, 320, 10):
        rect(img, x, 202, 6, 18, 25)
    rect(img, 0, 205, 320, 2, 24)
    rect(img, 0, 215, 320, 2, 24)
    rect(img, 0, 222, 320, 34, 16)
    # the train (seen from the side): white cars, green windows
    for car in range(3):
        x0 = 20 + car * 100
        rect(img, x0, 172, 96, 32, 1)
        rect(img, x0, 200, 96, 4, 27)
        for wdw in range(5):
            rect(img, x0 + 6 + wdw * 18, 178, 12, 10, 10 if (wdw + car) % 3 else 11)
        rect(img, x0 + 40, 190, 14, 10, 2)
    rect(img, 316, 172, 4, 32, 1)
    rect(img, 4, 176, 16, 24, 1)                      # the nose
    rect(img, 6, 178, 10, 8, 20)
    # passengers on the platform: coloured dots
    import random
    rnd = random.Random(7)
    for i in range(26):
        disc(img, rnd.randrange(8, 312), rnd.randrange(150, 166), 3, rnd.choice((10, 10, 10, 29, 31, 19)))
    if loading:
        rect(img, 0, 226, 320, 30, 5)
        ctext(img, 'CREATED BY MARK STRONKS, STRONKIE SOFT', 230, 15)
        ctext(img, 'LOADING ... THEN CLICK OR PRESS FIRE', 243, 1)
    return img


def planes(img):
    out = bytearray()
    for p in range(5):
        bits = ((img >> p) & 1).astype(np.uint8)
        out += np.packbits(bits, axis=1).tobytes()
    return bytes(out)


def lzpack(data):
    """LzUnpack format: dc.l size; c<128: c+1 literals; c>=128: copy (c&127)+3
    bytes from 16 bit distance."""
    out = bytearray(len(data).to_bytes(4, 'big'))
    lit = bytearray()
    i, n = 0, len(data)
    table = {}

    def flush():
        while lit:
            k = min(128, len(lit))
            out.append(k - 1)
            out.extend(lit[:k])
            del lit[:k]
    while i < n:
        best, bd = 0, 0
        key = data[i:i + 3]
        for j in reversed(table.get(key, [])[-48:]):
            if i - j > 65535:
                break
            m = 0
            while m < 130 and i + m < n and data[j + m] == data[i + m]:
                m += 1
            if m > best:
                best, bd = m, i - j
                if m == 130:
                    break
        if best >= 3:
            flush()
            out.append(0x80 | (best - 3))
            out += bd.to_bytes(2, 'big')
            for k in range(best):
                table.setdefault(data[i + k:i + k + 3], []).append(i + k)
            i += best
        else:
            table.setdefault(key, []).append(i)
            lit.append(data[i])
            i += 1
    flush()
    return bytes(out)


def dcb(label, data):
    lines = []
    for i in range(0, len(data), 32):
        lines.append('%s\tdc.b\t%s' % (label if i == 0 else '', ','.join('$%02x' % b for b in data[i:i + 32])))
    return lines


def preview(img, name):
    P = np.array([rgb(c) for c in PAL], np.uint8)
    Image.fromarray(P[img]).resize((640, 512), Image.NEAREST).save(os.path.join(ROOT, 'build', name))


def main():
    title = scene(False)
    load = scene(True)
    preview(title, 'title.png')
    preview(load, 'loading.png')
    with open(os.path.join(ROOT, 'build', 'Station.pic'), 'wb') as f:
        f.write(planes(load))
        for c in PAL:
            f.write(bytes([c >> 8, c & 255]))
    packed = lzpack(planes(title))
    o = ['; generated by tools/make_art.py - do not edit', '\tsection\tgendata,data']
    o.append('Palette:\tdc.w\t' + ','.join('$%03x' % c for c in PAL))
    o.append('CityCols:\tdc.w\t' + ','.join('$%03x' % c for t in CITYCOL for c in t))
    # 0.95^n * 65536, n = 0..255
    o.append('Pow95:\tdc.w\t' + ','.join(str(min(65535, round(65536 * 0.95 ** n))) for n in range(256)))
    o += dcb('TitlePic', packed)
    o.append('\teven')
    o.append('\tsection\tcode,code')
    open(os.path.join(ROOT, 'src', 'gen.s'), 'w').write('\n'.join(o) + '\n')
    print('title picture packed: %d bytes' % len(packed))


main()
