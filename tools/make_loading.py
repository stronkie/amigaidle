#!/usr/bin/env python3
"""make_loading.py - the loading picture: 320x256, 32 colours of the
Amiga's 4096, Floyd-Steinberg dithered.  Writes the raw planar data
(5 planes of 40 x 256 bytes) and the palette for the loader.
V2.2: an optional logo (pixel art, transparent PNG) is put on top at x, y
and kept pixel for pixel:  make_loading.py src bin png [logo x y [scale]]"""
import sys
import numpy as np
from PIL import Image, ImageFilter
from scipy.cluster.vq import kmeans2

src, out_bin, out_png = sys.argv[1:4]
im = Image.open(src).convert('RGB')
im = im.resize((320, 256), Image.LANCZOS)
im = im.filter(ImageFilter.UnsharpMask(radius=1.0, percent=60, threshold=2))
a = np.asarray(im).astype(float)
logo = np.zeros((256, 320), bool)
lcols = np.zeros((0, 3), int)
if len(sys.argv) > 4:
    lg = Image.open(sys.argv[4]).convert('RGBA')
    sc = int(sys.argv[7]) if len(sys.argv) > 7 else 2
    lg = lg.resize((lg.width // sc, lg.height // sc), Image.NEAREST)
    lx, ly = int(sys.argv[5]), int(sys.argv[6])
    la = np.asarray(lg)
    for y in range(lg.height):
        for x in range(lg.width):
            if la[y, x, 3] > 128:
                c = np.round(la[y, x, :3] / 17) * 17
                a[ly + y, lx + x] = c
                logo[ly + y, lx + x] = True
    lcols = np.unique((a[logo] / 17).round().astype(int), axis=0)
px = a[~logo].reshape(-1, 3)
np.random.seed(7)
# k-means in RGB, weight the darker image a little like the eye does
cent, _ = kmeans2(px, 32 - len(lcols), minit='++', iter=40, seed=7)
pal = np.clip(np.round(cent / 17), 0, 15).astype(int)
pal = np.unique(np.vstack([pal, lcols]), axis=0)
while len(pal) < 32:
    pal = np.vstack([pal, [[0, 0, 0]]])
# darkest first (colour 0 = border)
pal = pal[np.argsort(pal.sum(1))]
P = pal * 17.0
h, w = 256, 320
img = a.copy()
idx = np.zeros((h, w), int)
for y in range(h):
    for x in range(w):
        old = img[y, x]
        if logo[y, x]:                  # the logo: exactly, no dither
            idx[y, x] = int(np.argmin(((P - a[y, x]) ** 2).sum(1)))
            continue
        d = ((P - old) ** 2 * (0.3, 0.59, 0.11)).sum(1)
        k = int(np.argmin(d))
        idx[y, x] = k
        err = (old - P[k]) * 0.85
        if x + 1 < w: img[y, x + 1] += err * 7 / 16
        if y + 1 < h:
            if x > 0: img[y + 1, x - 1] += err * 3 / 16
            img[y + 1, x] += err * 5 / 16
            if x + 1 < w: img[y + 1, x + 1] += err * 1 / 16
planes = bytearray()
for p in range(5):
    for y in range(h):
        for xb in range(40):
            v = 0
            for b in range(8):
                if (idx[y, xb * 8 + b] >> p) & 1:
                    v |= 0x80 >> b
            planes.append(v)
with open(out_bin, 'wb') as f:
    f.write(bytes(planes))
    for c in pal:
        f.write(bytes([(c[0]), (c[1] << 4) | c[2]]))
prev = Image.fromarray(P[idx].astype(np.uint8))
prev.resize((640, 512), Image.NEAREST).save(out_png)
print('palette', ' '.join('%x%x%x' % tuple(c) for c in pal))
