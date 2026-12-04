#!/usr/bin/env python3
"""Stronkie Station Tycoon V0.4 - the journey between the cities.

Made from Mark's pictures (art/travel_ref1.png): the train scene and the
evening panorama of Paris.  Everything is scaled to the 320x256 screen and
cut into horizontal sub-bands of 8-16 lines; every sub-band gets its own 16
colours (k-means, Floyd-Steinberg dither) and the sub-bands use colour bank
0-15 and 16-31 in turn, so the copper loads the next colours while the
sub-band before is still on screen: about 300 colours on the screen.

Layers (each scrolls at its own speed, the train stands still):
  title  lines   0- 23  still: the evening sky + "NEXT STOP: <CITY>"
  land   lines  24-149  the sky, mountains and fields of the train picture
                        (+ mirror image, it loops) running into the Paris
                        panorama: the journey ends at the Eiffel tower
  train  lines 150-198  still
  gravel lines 199-209  fast
  grass  lines 210-255  faster (two layers)

Writes src/travel_gen.s and build/travel_*.png / build/travel.gif.
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
B = os.path.join(ROOT, 'build')
REF = os.path.join(ROOT, 'art', 'travel_ref1.png')
FONT = '/usr/share/fonts/truetype/freefont/FreeSansBoldOblique.ttf'
DEST = ['PARIS', 'LONDON', 'BERLIN', 'ROME', 'TOKYO', 'RAVENMOOR']
LOOP = 640                     # the train picture + its mirror image
XFADE = 64                     # the train picture runs into the panorama
PANH = 126                     # the land layer: lines 24-149


def to12(c):
    c = np.clip(np.round(np.asarray(c, float) / 17), 0, 15).astype(int)
    return int(c[0]) << 8 | int(c[1]) << 4 | int(c[2])


def from12(v):
    return np.array([(v >> 8) * 17, ((v >> 4) & 15) * 17, (v & 15) * 17], float)


def look(rgb, dest):
    a = np.asarray(rgb, float) / 255.0
    lum = (a @ [0.3, 0.59, 0.11])[..., None]
    if dest == 'PARIS':
        out = a
    elif dest == 'LONDON':                   # a grey-blue day
        out = (lum + (a - lum) * 0.55) * [0.92, 0.98, 1.08] + 0.04
    elif dest == 'BERLIN':                   # purple dusk
        out = (lum + (a - lum) * 0.8) * [0.92, 0.75, 1.05]
    elif dest == 'ROME':                     # warm afternoon
        out = (lum + (a - lum) * 1.2) * [1.1, 1.02, 0.86] + 0.03
    elif dest == 'TOKYO':                    # night
        out = (lum + (a - lum) * 0.5) ** 1.5 * [0.45, 0.55, 1.0]
    else:                                    # Ravenmoor: misty moonlight
        out = (lum + (a - lum) * 0.25) ** 1.25 * [0.62, 0.7, 0.72] + 0.05
    return np.clip(out * 255, 0, 255)


# ------------------------------------------------------------------ quantise
def kmeans(px, k, seed=1, fixed=()):
    rnd = np.random.default_rng(seed)
    sample = px[rnd.choice(len(px), min(len(px), 15000), replace=False)].astype(float)
    lum = sample @ [0.3, 0.59, 0.11]
    order = np.argsort(lum)
    cent = sample[order[np.linspace(0, len(sample) - 1, k).astype(int)]].copy()
    nf = len(fixed)
    if nf:
        cent[:nf] = fixed
    for _ in range(30):
        d = ((sample[:, None, :] - cent[None]) ** 2).sum(2)
        lab = d.argmin(1)
        for j in range(nf, k):
            m = lab == j
            cent[j] = sample[m].mean(0) if m.any() else sample[rnd.integers(len(sample))]
    return [to12(c) for c in cent]


def fs_dither(img, pal12, strength=0.85):
    P = np.array([from12(v) for v in pal12])
    a = img.astype(float).copy()
    h, w, _ = a.shape
    out = np.zeros((h, w), np.uint8)
    for y in range(h):
        fwd = y % 2 == 0
        xs = range(w) if fwd else range(w - 1, -1, -1)
        dx = 1 if fwd else -1
        row, nxt = a[y], (a[y + 1] if y + 1 < h else None)
        for x in xs:
            old = np.clip(row[x], 0, 255)
            d = P - old
            i = int((d * d).sum(1).argmin())
            out[y, x] = i
            e = (old - P[i]) * strength
            if 0 <= x + dx < w:
                row[x + dx] += e * 0.4375
            if nxt is not None:
                if 0 <= x - dx < w:
                    nxt[x - dx] += e * 0.1875
                nxt[x] += e * 0.3125
                if 0 <= x + dx < w:
                    nxt[x + dx] += e * 0.0625
    return out


def planes(idx):
    out = bytearray()
    for p in range(5):
        out += np.packbits(((idx >> p) & 1).astype(np.uint8), axis=1).tobytes()
    return bytes(out)


def lzpack(data):
    import make_art
    return make_art.lzpack(data)


def dcb(label, data):
    lines = []
    for i in range(0, len(data), 32):
        lines.append('%s\tdc.b\t%s' % (label if i == 0 else '', ','.join('$%02x' % b for b in data[i:i + 32])))
    return lines


# ------------------------------------------------------------------ the pictures
def pictures():
    ref = Image.open(REF).convert('RGB')
    a = np.asarray(ref, float)
    scene = ref.crop((0, 0, 1149, 885)).resize((320, 256), Image.LANCZOS)
    scene = np.asarray(scene, float)
    # the Paris panorama: rows 735-1102; left of x 1148 only from row 900 on.
    # The missing evening sky there: the real sky right of it (without the
    # tower), mirrored, blended into the thin sky strip at rows 900-925.
    pan = a[735:1102].copy()
    sky = a[735:925, 1150:1440]
    from scipy.ndimage import gaussian_filter
    rowc = gaussian_filter(sky.mean(1), (6, 0))                 # the sky colour per row
    fill = np.repeat(rowc[:, None, :], 1148, 1)
    # a soft hint of clouds: the real sky, blurred a lot, mirrored
    cl = gaussian_filter(sky - rowc[:, None, :], (3, 12, 0))
    tile = np.concatenate([cl[:, ::-1], cl] * 4, 1)[:, -1148:]
    fill = fill + tile * 0.6
    pan[0:190, 0:1148] = fill
    for k in range(120):                                         # into the real sky
        t = k / 119
        x = 1148 + k
        pan[0:190, x] = fill[:, -1] * (1 - t) + a[735:925, x] * t
    for k in range(25):                                          # rows 900-925 real again
        t = k / 24
        y = 165 + k
        pan[y, 0:1148] = fill[y] * (1 - t) + a[900 + k, 0:1148] * t
    # scale: the land (rows 925-1102) to screen lines 92-149, the tower top fits
    sc = 58 / 177
    pw = round(1744 * sc)
    ph = round(367 * sc)
    panel = np.asarray(Image.fromarray(pan.astype(np.uint8)).resize((pw, ph), Image.LANCZOS), float)
    return scene, panel


def title_on(img, text):
    S = 4
    h = img.shape[0]
    big = Image.fromarray(img.astype(np.uint8)).resize((img.shape[1] * S, h * S), Image.BICUBIC)
    size = 20 * S
    while True:
        f = ImageFont.truetype(FONT, size)
        bb = f.getbbox(text)
        if bb[2] - bb[0] <= 296 * S and bb[3] - bb[1] <= (h - 5) * S:
            break
        size -= S
    m = Image.new('L', big.size, 0)
    ImageDraw.Draw(m).text(((320 * S - (bb[2] - bb[0])) // 2 - bb[0], (h * S - (bb[3] - bb[1])) // 2 - bb[1]),
                           text, font=f, fill=255)
    rim = m.filter(ImageFilter.MaxFilter(2 * S + 1)).filter(ImageFilter.GaussianBlur(S * 0.7))
    a = np.asarray(big, float)
    r = np.asarray(rim, float)[..., None] / 255
    t = np.asarray(m, float)[..., None] / 255
    a = a * (1 - r * 0.8) + np.array([15, 15, 40.]) * r * 0.8
    bbm = np.asarray(m).nonzero()[0]
    y0, y1 = bbm.min(), bbm.max()
    yy = np.clip((np.arange(h * S) - y0) / max(1, y1 - y0), 0, 1)[:, None, None]
    chrome = np.concatenate([250 - yy * 110, 250 - yy * 85, 255 - yy * 20], 2)   # white -> lavender blue
    shine = (yy > 0.42) & (yy < 0.52)
    chrome = np.where(shine, 255.0, chrome)
    a = a * (1 - t) + np.broadcast_to(chrome, a.shape) * t
    return np.asarray(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((img.shape[1], h), Image.LANCZOS), float)


# ------------------------------------------------------------------ main
def main():
    scene, panel = pictures()
    pw, ph = panel.shape[1], panel.shape[0]
    # the land layer: train picture lines 24-149 (+ mirror) running into the panel
    top = 24
    land_src = np.asarray(Image.fromarray(scene[top:top + PANH, 22:298].astype(np.uint8)).resize((320, PANH), Image.LANCZOS), float)
    loop = np.concatenate([land_src, land_src[:, ::-1]], 1)                 # 640
    start = LOOP - XFADE
    wpix = ((start + pw + 16) + 15) // 16 * 16
    land = np.zeros((PANH, wpix, 3))
    land[:, :LOOP] = loop
    land[:, LOOP:] = loop[:, :wpix - LOOP]          # (only shows when the panel is off)
    py = PANH - ph                                  # the panel stands on the bottom
    pl = land.copy()
    pl[py:, start:start + pw] = panel
    # above the panel: the panel's own sky goes up into the train picture's sky
    for k in range(min(py, 12)):
        pass
    for x in range(pw):
        t = 1.0 if x >= XFADE else (x / XFADE)
        t = t * t * (3 - 2 * t)
        land[py:, start + x] = land[py:, start + x] * (1 - t) + panel[:, x] * t
    # the sky over the panel (rows above py): blend the train sky into the panel's top colour
    if py > 0:
        from scipy.ndimage import gaussian_filter1d
        topc = gaussian_filter1d(panel[:6].mean(0), 20, axis=0)
        for y in range(py):
            v = (y + 1) / (py + 1)
            v = v ** 2
            for x in range(pw):
                t = 1.0 if x >= XFADE else x / XFADE
                land[y, start + x] = land[y, start + x] * (1 - t * v) + topc[x] * t * v
    final_x = start + pw - 321
    layers = []                    # (name, first line, lines, width px, image, speed num)
    layers.append(('title', 0, 24, 336, None, 0))
    layers.append(('land', 24, PANH, wpix, land, 1))
    tr = np.concatenate([scene[150:199], scene[150:199, :16]], 1)
    layers.append(('train', 150, 49, 336, tr, 0))
    wide = np.concatenate([scene, scene[:, ::-1], scene, scene[:, :16]], 1)     # 976: wraps at 640
    layers.append(('gravel', 199, 11, 976, wide[199:210], 3))
    layers.append(('grass1', 210, 20, 976, wide[210:230], 3.5))
    layers.append(('grass2', 230, 26, 976, wide[230:256], 4))
    # sub-bands
    SUB = {'title': [24], 'land': [9] * 14, 'train': [16, 17, 16], 'gravel': [11], 'grass1': [10, 10],
           'grass2': [13, 13]}
    o = ['; generated by tools/make_travel.py - do not edit', '\tsection\ttraveldata,data']
    subs = []                      # (layer index, first line, lines, bank)
    bank = 0
    for li, (name, y0, h, w, img, sp) in enumerate(layers):
        y = y0
        for n in SUB[name]:
            subs.append([li, y, n, bank])
            bank ^= 16
            y += n
        assert y == y0 + h, name
    # quantise every sub-band of every layer but the title
    data = {}
    pals = {}                      # sub index -> palette (Paris)
    for li, (name, y0, h, w, img, sp) in enumerate(layers):
        if img is None:
            continue
        idx = np.zeros((h, w), np.uint8)
        for si, (sl, sy, n, bk) in enumerate(subs):
            if sl != li:
                continue
            part = img[sy - y0:sy - y0 + n]
            pal = kmeans(part.reshape(-1, 3), 16, seed=si, fixed=[(0, 0, 0)] if bk == 0 else ())   # colour 0: the border
            idx[sy - y0:sy - y0 + n] = fs_dither(part, pal) + bk
            pals[si] = pal
        data[name] = idx
        print(name, 'done', flush=True)
    # titles (per destination, own palette)
    titles = {}
    for d in DEST:
        img = look(scene[0:24], d)
        img = np.concatenate([img, img[:, :16]], 1)
        img = title_on(img, 'NEXT STOP: ' + d if d != 'RAVENMOOR' else 'THE RAVENMOOR LINE')
        pal = kmeans(img.reshape(-1, 3), 16, seed=3, fixed=[(0, 0, 0)])
        titles[d] = (fs_dither(img, pal), pal)
    # output: the layers (packed together), the titles, tables
    blob = bytearray()
    offs = {}
    for name, y0, h, w, img, sp in layers:
        if img is None:
            continue
        offs[name] = len(blob)
        blob += planes(data[name])
    pk = lzpack(bytes(blob))
    with open(os.path.join(B, 'Station.trv'), 'wb') as f:      # on the disk: loaded for the journey
        f.write(pk)
    o.append('TRV_FILESIZE\tequ\t%d' % len(pk))
    sizes = ['photo %d of %d' % (len(pk), len(blob))]
    for d in DEST:
        tp = lzpack(planes(titles[d][0]))
        sizes.append('t_%s %d' % (d, len(tp)))
        o += dcb('Trv_t_' + d.lower(), tp)
        o.append('\teven')
    o.append('Trv_titles:\tdc.l\t' + ','.join('Trv_t_' + d.lower() for d in DEST))
    o.append('TRV_PHOTOSIZE\tequ\t%d' % len(blob))
    o.append('TRV_TITLESIZE\tequ\t%d' % (24 * 42 * 5))
    o.append('; the layers: first line, lines, bytes a row, offset in the photo block (-1: the title), speed x 16')
    o.append('TRV_NLAYERS\tequ\t%d' % len(layers))
    o.append('Trv_layers:')
    for name, y0, h, w, img, sp in layers:
        o.append('\tdc.w\t%d,%d,%d\n\tdc.l\t%d\n\tdc.w\t%d\t; %s' % (y0, h, w // 8, offs.get(name, -1), round(sp * 16), name))
    o.append('TRV_FINALX\tequ\t%d\t\t; the land layer at the end of the journey to Paris' % final_x)
    o.append('TRV_LOOPEND\tequ\t%d\t\t; the land layer without the panel (other cities)' % (LOOP - 321 + 320))
    o.append('; the sub-bands: first line, lines (the colour bank changes every sub-band)')
    o.append('TRV_NSUBS\tequ\t%d' % len(subs))
    o.append('Trv_subs:')
    for sl, sy, n, bk in subs:
        o.append('\tdc.w\t%d,%d' % (sy, n))
    o.append('; per destination: 16 colours per sub-band')
    o.append('TRV_LOOKSIZE\tequ\t%d' % (len(subs) * 32))
    o.append('Trv_looks:')
    for d in DEST:
        for si in range(len(subs)):
            pal = titles[d][1] if si == 0 else [to12(look(from12(v), d)) for v in pals[si]]
            if subs[si][3] == 0:
                pal = [0] + pal[1:]
            o.append('\tdc.w\t' + ','.join('$%03x' % c for c in pal))
    o.append('\tsection\tcode,code')
    open(os.path.join(ROOT, 'src', 'travel_gen.s'), 'w').write('\n'.join(o) + '\n')
    print('travel packed:', ', '.join(sizes))
    # previews
    def frame(d, xland, t):
        img = np.zeros((256, 320, 3), np.uint8)
        for si, (sl, sy, n, bk) in enumerate(subs):
            name, y0, h, w, im, sp = layers[sl]
            pal = titles[d][1] if si == 0 else [to12(look(from12(v), d)) for v in pals[si]]
            P = np.array([from12(v) for v in pal], np.uint8)
            if name == 'title':
                idx = titles[d][0][:, 0:320]
            else:
                if name == 'land':
                    x = int(xland)
                elif sp == 0:
                    x = 0
                else:
                    x = int(xland * sp) % 640
                idx = data[name][sy - y0:sy - y0 + n, x:x + 320] & 15
            img[sy:sy + n] = P[idx]
        return Image.fromarray(img)
    for d in DEST:
        frame(d, final_x if d == 'PARIS' else 200, 0).resize((640, 512), Image.NEAREST).save(
            os.path.join(B, 'travel_%s.png' % d.lower()))
    frames = []
    n = 160
    for f in range(n):
        u = f / (n - 1)
        x = final_x * (1 - (1 - u) ** 2) if u < 1 else final_x
        frames.append(frame('PARIS', x, f).resize((640, 512), Image.NEAREST))
    frames += [frames[-1]] * 25
    frames[0].save(os.path.join(B, 'travel.gif'), save_all=True, append_images=frames[1:], duration=50, loop=0)


if __name__ == '__main__':
    main()
