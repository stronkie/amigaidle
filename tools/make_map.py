#!/usr/bin/env python3
"""Stronkie Station Tycoon - the world map of ROUTES (V0.4).

A shaded relief map of Europe with a Japan inset, rendered smooth and then
dithered to the game's 32 colours (without the city colours 22-26), so the
buttons and text of the game look right on it.  Writes build/worldmap.png
and returns (planes, city positions) to make_art.py.
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)

W, H = 320, 256
MAPY0, MAPY1 = 18, 214            # the map area on the screen
# Europe: lon -12..40, lat 34..62 in x 0..250
EU = dict(lon0=-12.0, lon1=40.0, lat0=34.0, lat1=62.0, x0=0, x1=250, y0=MAPY0, y1=MAPY1)
# Japan inset: lon 126..146, lat 30..46 in a box
JP = dict(lon0=126.0, lon1=146.0, lat0=30.0, lat1=46.0, x0=254, x1=318, y0=34, y1=104)


def proj(box, lon, lat):
    x = box['x0'] + (lon - box['lon0']) / (box['lon1'] - box['lon0']) * (box['x1'] - box['x0'])
    y = box['y0'] + (box['lat1'] - lat) / (box['lat1'] - box['lat0']) * (box['y1'] - box['y0'])
    return x, y


GB = [(-5.7, 50.0), (-3.5, 50.3), (-1.0, 50.7), (1.4, 51.2), (1.7, 52.6), (0.3, 53.4), (-0.2, 54.3), (-1.6, 55.6),
      (-2.0, 57.0), (-1.8, 57.6), (-3.1, 58.6), (-5.0, 58.6), (-6.2, 57.5), (-5.6, 56.3), (-6.2, 55.4), (-4.9, 54.8),
      (-3.2, 54.2), (-3.0, 53.3), (-4.6, 53.3), (-4.2, 52.3), (-5.3, 51.8), (-3.0, 51.5), (-4.2, 51.2)]
IE = [(-6.0, 52.1), (-6.2, 53.5), (-5.6, 54.6), (-7.3, 55.3), (-8.5, 54.5), (-10.0, 54.1), (-9.8, 53.0),
      (-10.3, 51.9), (-8.5, 51.6)]
EUROPE = [(40, 70), (30, 70), (26, 71), (21, 70), (17, 69), (14, 68), (12, 66), (10, 64), (5, 62), (5, 60), (6, 58.2),
          (8, 58), (10.5, 59.2), (11, 58.8), (12, 56.2), (12.9, 55.4), (14.3, 55.6), (16.4, 56.6), (16.5, 57.9),
          (18.0, 59.4), (17.2, 60.7), (17.3, 62.5), (19.5, 63.6), (21.5, 65.3), (22.4, 65.8), (25.4, 65), (24.6, 64.2),
          (21.4, 62.8), (21.5, 61), (22.9, 59.8), (26, 60.3), (29.8, 60.0), (28, 59.4), (23.5, 59.2), (23.4, 58.3),
          (24.3, 57.2), (21.2, 56.9), (21.1, 55.7), (19.9, 54.4), (18.5, 54.7), (16.4, 54.5), (14.2, 53.9),
          (12.2, 54.2), (10.9, 54.0), (10.0, 54.8), (9.6, 55.4), (10.3, 56.6), (10.6, 57.7), (8.6, 57.1), (8.1, 55.6),
          (8.6, 54.9), (8.9, 54.0), (7.0, 53.4), (4.8, 52.9), (4.0, 51.5), (2.5, 51.1), (1.6, 50.9), (1.6, 50.2),
          (0.1, 49.6), (-1.3, 49.7), (-1.6, 48.6), (-4.7, 48.6), (-4.4, 47.8), (-2.3, 47.2), (-1.2, 46.2),
          (-1.2, 44.6), (-1.6, 43.4), (-3.8, 43.4), (-7.9, 43.7), (-9.3, 43.0), (-8.9, 41.8), (-8.7, 40.6),
          (-9.4, 39.3), (-8.9, 37.9), (-8.9, 37.0), (-7.4, 37.2), (-6.3, 36.8), (-5.6, 36.0), (-4.4, 36.7),
          (-2.1, 36.7), (-0.7, 37.6), (0.2, 38.7), (-0.3, 39.5), (0.9, 41.0), (3.2, 41.9), (3.1, 43.1), (4.5, 43.5),
          (6.6, 43.2), (7.7, 43.8), (8.8, 44.4), (10.2, 43.9), (10.5, 42.9), (12.3, 41.7), (13.8, 41.2), (15.6, 40.0),
          (15.8, 39.0), (15.7, 37.9), (16.6, 38.4), (17.1, 39.0), (16.5, 39.7), (17.2, 40.4), (18.5, 40.1),
          (18.0, 40.6), (16.0, 41.4), (15.0, 42.0), (14.0, 42.7), (13.6, 43.5), (12.4, 44.2), (12.3, 45.4),
          (13.7, 45.7), (13.6, 45.0), (14.3, 45.3), (15.2, 44.3), (16.0, 43.5), (17.7, 43.0), (18.6, 42.4),
          (19.5, 41.8), (19.4, 40.4), (20.2, 39.6), (21.1, 38.3), (21.6, 36.9), (22.4, 36.5), (23.0, 37.4),
          (23.5, 38.0), (24.0, 38.2), (22.9, 39.3), (23.3, 40.2), (24.4, 40.9), (26.0, 40.8), (26.6, 41.0),
          (28.1, 41.6), (28.0, 42.5), (27.7, 43.0), (28.6, 43.7), (29.6, 45.2), (30.6, 46.6), (31.7, 46.5),
          (33.5, 46.0), (35.0, 45.0), (36.5, 45.3), (38.0, 47.0), (39.5, 47.2), (40, 47)]
SOUTH = [(-12, 27), (-13, 27.5), (-9.8, 29.9), (-9.6, 32.5), (-6.8, 34.1), (-5.9, 35.8), (-5.3, 35.9), (-2, 35.1),
         (1, 36.5), (3, 36.8), (8.6, 36.9), (10.3, 37.3), (11.1, 36.8), (10.2, 35.0), (11.0, 33.2), (15.2, 32.3),
         (19.0, 30.3), (20.1, 32.0), (23.0, 32.6), (25.0, 31.6), (29.0, 30.9), (32, 31.3), (34.3, 31.3),
         (35.5, 33.9), (35.9, 35.4), (36.2, 36.6), (34.0, 36.2), (32.5, 36.1), (30.5, 36.6), (28.1, 36.7),
         (27.2, 37.8), (26.3, 38.3), (26.2, 39.5), (26.7, 40.4), (28.8, 40.9), (29.1, 41.2), (31.2, 41.1),
         (33.3, 42.0), (35.2, 42.0), (38.3, 40.9), (40, 41.0), (42, 41), (42, 27)]
SICILY = [(12.4, 38.1), (13.4, 38.2), (15.6, 38.3), (15.1, 37.3), (15.2, 36.7), (14.3, 37.0), (12.6, 37.6)]
SARDINIA = [(8.4, 40.9), (9.6, 41.1), (9.8, 40.1), (9.6, 39.2), (8.6, 38.9), (8.4, 39.9)]
CORSICA = [(8.6, 42.9), (9.4, 43.0), (9.5, 42.0), (9.2, 41.4), (8.6, 41.9)]
CRETE = [(23.6, 35.6), (26.3, 35.3), (25.0, 35.0), (23.6, 35.2)]
ICELANDISH = []
RAVENMOOR = [(-9.6, 58.4), (-8.4, 58.9), (-7.4, 58.5), (-7.6, 57.8), (-8.8, 57.6), (-9.8, 57.9)]   # Stronkie's home island
HONSHU = [(130.9, 34.0), (132.0, 34.3), (133.5, 34.4), (135.1, 34.6), (135.4, 33.6), (136.8, 34.3), (137.3, 34.7),
          (138.8, 34.6), (139.8, 35.0), (140.9, 35.7), (140.6, 36.8), (141.0, 38.3), (141.9, 39.2), (141.9, 40.6),
          (141.2, 41.4), (140.0, 41.0), (139.9, 40.0), (140.0, 39.0), (139.4, 38.2), (138.5, 37.4), (137.0, 37.2),
          (136.7, 37.4), (136.1, 36.0), (135.4, 35.6), (133.1, 35.6), (131.5, 34.7)]
HOKKAIDO = [(140.0, 41.4), (141.2, 41.8), (143.3, 42.0), (145.6, 43.3), (145.2, 44.2), (141.6, 45.4), (141.3, 43.3),
            (140.4, 43.2)]
KYUSHU = [(129.6, 33.3), (130.9, 33.9), (131.7, 33.3), (131.4, 31.4), (130.2, 31.2), (129.8, 32.7)]
SHIKOKU = [(132.5, 33.3), (134.1, 34.3), (134.7, 33.8), (133.3, 33.0)]
KOREA = [(120, 50), (130.5, 50), (131, 43), (129.6, 41.5), (128.4, 38.6), (129.4, 36.0), (129.2, 35.2),
         (127.5, 34.6), (126.1, 34.6), (126.5, 37.7), (125.0, 39.6), (121, 39), (120, 40)]
MOUNTAINS = [  # lon, lat, radius (deg), height: chains of small peaks
    (6.8, 45.0, 0.7, 1.0), (7.2, 45.9, 0.7, 1.1), (8.2, 46.4, 0.7, 1.1), (9.5, 46.5, 0.7, 1.0), (10.8, 46.8, 0.7, 1.0),
    (12.2, 47.0, 0.7, 0.9), (13.6, 47.1, 0.7, 0.7), (15.0, 47.3, 0.6, 0.5), (6.3, 44.3, 0.6, 0.7),
    (-1.5, 43.0, 0.6, 0.7), (0.0, 42.7, 0.7, 0.9), (1.6, 42.6, 0.6, 0.7), (-4.0, 40.4, 0.8, 0.5),
    (-3.2, 37.1, 0.6, 0.7), (-5.5, 43.0, 0.7, 0.5),
    (19.5, 49.3, 0.7, 0.6), (22.5, 48.8, 0.8, 0.6), (24.8, 47.6, 0.8, 0.6), (25.5, 46.0, 0.8, 0.6), (23.5, 45.5, 0.8, 0.5),
    (10.5, 44.2, 0.6, 0.5), (12.0, 43.4, 0.6, 0.6), (13.5, 42.4, 0.6, 0.7), (15.0, 41.2, 0.6, 0.5), (16.2, 39.6, 0.6, 0.5),
    (8.0, 61.0, 1.0, 0.7), (10.0, 62.0, 1.0, 0.7), (13.5, 63.0, 1.2, 0.6), (15.5, 65.0, 1.2, 0.6),
    (17.5, 44.0, 0.8, 0.5), (20.0, 42.3, 0.8, 0.6), (22.0, 41.2, 0.8, 0.5), (24.0, 41.7, 0.8, 0.5),
    (-4.5, 57.0, 0.7, 0.5), (-3.5, 52.5, 0.5, 0.3), (32, 37.5, 1.5, 0.6), (36, 38.5, 1.5, 0.6),
    (138.7, 35.4, 0.5, 1.2), (137.6, 36.3, 0.6, 0.8), (140.3, 38.8, 0.8, 0.5), (143, 43.5, 0.8, 0.5),
]
CITIES = [('PARIS', 2.35, 48.85, 'eu'), ('LONDON', -0.13, 51.5, 'eu'), ('BERLIN', 13.4, 52.5, 'eu'),
          ('ROME', 12.5, 41.9, 'eu'), ('TOKYO', 139.7, 35.7, 'jp')]
RAVEN = ('RAVENMOOR', -8.6, 58.2, 'eu')


def city_xy(c):
    return proj(EU if c[3] == 'eu' else JP, c[1], c[2])


def render(pal_rgb, allowed):
    S = 3                                   # render 3x bigger, then down: smooth edges
    big = (W * S, H * S)
    land = Image.new('L', big, 0)
    dr = ImageDraw.Draw(land)

    def poly(box, pts):
        dr.polygon([(x * S, y * S) for (x, y) in (proj(box, a, b) for a, b in pts)], fill=255)
    for pts in (EUROPE, SOUTH, GB, IE, SICILY, SARDINIA, CORSICA, CRETE, RAVENMOOR):
        poly(EU, pts)
    jl = Image.new('L', big, 0)
    dj = ImageDraw.Draw(jl)
    for pts in (HONSHU, HOKKAIDO, KYUSHU, SHIKOKU):
        dj.polygon([(x * S, y * S) for (x, y) in (proj(JP, a, b) for a, b in pts)], fill=255)
    land = Image.fromarray(np.maximum(np.asarray(land), np.asarray(jl)))
    # the land mask, a little rounded
    L = np.asarray(land.filter(ImageFilter.GaussianBlur(1.2)), float) / 255.0
    Hh, Ww = L.shape
    yy, xx = np.mgrid[0:Hh, 0:Ww] / S
    # a height map: noise + mountains, only on land
    rng = np.random.default_rng(7)
    hgt = np.zeros_like(L)
    for k, amp in ((16, 0.22), (8, 0.10), (4, 0.05)):
        n = rng.random((Hh // (k * S) + 3, Ww // (k * S) + 3))
        n = np.asarray(Image.fromarray((n * 255).astype(np.uint8)).resize((Ww + k * S * 2, Hh + k * S * 2),
                                                                           Image.BICUBIC), float)[:Hh, :Ww] / 255
        hgt += n * amp
    for lon, lat, r, hh in MOUNTAINS:
        box = JP if lon > 100 else EU
        cx, cy = proj(box, lon, lat)
        r = r * 1.7
        rx = r / (box['lon1'] - box['lon0']) * (box['x1'] - box['x0'])
        ry = r / (box['lat1'] - box['lat0']) * (box['y1'] - box['y0'])
        d2 = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2
        hgt += hh * 1.6 * np.exp(-d2 * 1.5)
    # distance from the coast (for beaches and lowlands)
    from scipy import ndimage
    dist = ndimage.distance_transform_edt(L > 0.5) / S
    hgt = hgt * L * np.clip(dist / 6, 0, 1) ** 0.5
    # hill shading (light from the north-west)
    gy, gx = np.gradient(ndimage.gaussian_filter(hgt, 3))
    shade = np.clip(0.55 - (gx + gy) * 45, 0.0, 1.0)            # 0 dark .. 1 light
    dsea = ndimage.distance_transform_edt(L < 0.5) / S
    # Ravenmoor: dark moorland
    rx, ry = proj(EU, RAVEN[1], RAVEN[2])
    moor = np.exp(-(((xx - rx) / 5) ** 2 + ((yy - ry) / 4) ** 2))

    def down(a):
        return np.asarray(Image.fromarray(a.astype(np.float32)).resize((W, H), Image.BILINEAR))
    Ls, hs, ss, ds, ms = down(L), down(hgt), down(shade), down(dsea), down(moor)
    # ramps of palette colours (dark -> light) and Bayer ordered dither
    WATER = [5, 6, 7, 8, 9]                      # navy, dblue, blue, lblue, pblue
    GREENS = [10, 11, 12, 13]                    # dgreen, green, lgreen, pgreen
    HILLS = [31, 28, 20, 27, 21]                 # brown, sleeper, wood, ballast, lwood
    SNOW = [4, 3, 2, 1]                          # mgrey, grey, lgrey, white
    MOOR = [14, 30, 4]                           # dgrey, purple, mgrey
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32

    def ramp(r, v, x, y):
        v = min(max(v, 0.0), 0.999) * (len(r) - 1)
        i = int(v)
        f = v - i
        if i + 1 < len(r) and f > bayer[y & 3, x & 3]:
            return r[i + 1]
        return r[i]
    out = np.zeros((H, W), np.uint8)
    for y in range(H):
        for x in range(W):
            if y < MAPY0 or y >= MAPY1:
                out[y, x] = 5
                continue
            if Ls[y, x] < 0.5:
                d = ds[y, x]
                v = 0.15 + 0.55 * max(0.0, 1 - d / 10) + (0.3 if d < 1.2 else 0)
                out[y, x] = ramp(WATER, v, x, y)
                continue
            h = hs[y, x]
            sh = ss[y, x]
            if ms[y, x] > 0.35:
                out[y, x] = ramp(MOOR, sh, x, y)
            elif h > 1.15:
                out[y, x] = ramp(SNOW, 0.3 + sh * 0.7, x, y)
            elif h > 0.55:
                out[y, x] = ramp(HILLS, sh * 0.8 + (h - 0.55) * 0.5, x, y)
            else:
                out[y, x] = ramp(GREENS, sh * 0.85 + 0.1, x, y)
    out[MAPY1 - 1, :] = 0
    xy = {c[0]: city_xy(c) for c in CITIES + [RAVEN]}
    # rail lines: dark with sleepers
    lines = [('PARIS', 'LONDON'), ('PARIS', 'BERLIN'), ('BERLIN', 'ROME'), ('PARIS', 'ROME'), ('LONDON', 'RAVENMOOR')]
    for a, b in lines:
        (x0, y0), (x1, y1) = xy[a], xy[b]
        n = int(math.hypot(x1 - x0, y1 - y0))
        for i in range(n + 1):
            xi = int(round(x0 + (x1 - x0) * i / max(n, 1)))
            yi = int(round(y0 + (y1 - y0) * i / max(n, 1)))
            out[yi, xi] = 0
            if i % 3 == 0:
                out[yi - 1, xi] = 0
                out[yi + 1, xi] = 0
    bx, by = xy['BERLIN']
    for x in range(int(bx) + 4, 252, 3):
        out[int(by) - 2 - (x - int(bx)) // 12, x] = 1
    # the frames: the edge of Europe and the Japan inset
    out[MAPY0:MAPY1, 251] = 1
    for (x0, x1, y0, y1) in ((JP['x0'] - 2, JP['x1'] + 1, JP['y0'] - 2, JP['y1'] + 1),):
        out[y0:y1 + 1, x0] = 1
        out[y0:y1 + 1, x1] = 1
        out[y0, x0:x1 + 1] = 1
        out[y1, x0:x1 + 1] = 1
    return out, xy
