#!/usr/bin/env python3
"""make_art.py - Stronkie Station Tycoon V0.2: all generated art and data.

Writes
  src/gen.s          palette, city colours, 0.95^n table, the packed pictures
                     (title, station, sprite sheet)
  src/font.s         the proportional font (Font + FontW) and the mouse pointer
  src/sprites.s      the passengers and the coin bag, pre-shifted (16 shifts)
  build/Station.pic  the loading picture for the loader
  build/*.png        previews (2x)
Pixel art is drawn here with the game's own 32 colours, so the game only
unpacks pictures and copies pieces - fast on a 7 MHz 68000.
"""
import os, sys, random
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import font5
TK = os.environ.get('AMIGA_TK', '/home/claude/amiga-toolkit')
B = os.path.join(ROOT, 'build')
os.makedirs(B, exist_ok=True)

# ---------------------------------------------------------------- palette
(INK, WHITE, LGREY, GREY, MGREY, NAVY, DBLUE, BLUE, LBLUE, PBLUE,
 DGREEN, GREEN, LGREEN, PGREEN, DGREY, YELLOW, ORANGE, RED, PINK, SKIN,
 WOOD, LWOOD, FLOOR, TILE, GROUT, WALL, WALLD, BALLAST, SLEEPER, CYAN,
 PURPLE, BROWN) = range(32)
PAL = [0x123, 0xfff, 0xeef, 0xcce, 0x99b, 0x235, 0x36a, 0x58c,
       0x9ce, 0xdef, 0x283, 0x4b5, 0x7d7, 0xbec, 0x667, 0xfd4,
       0xf94, 0xd54, 0xf9b, 0xfcb, 0xa65, 0xdb8, 0xeed, 0xddc,
       0xbba, 0x8ab, 0x578, 0xaa9, 0x864, 0x7df, 0xa7d, 0x642]
# per city: floor, tile, grout, wall, wall dark (indices 22-26)
CITYCOL = [(0xeed, 0xddc, 0xbba, 0x8ab, 0x578),     # Paris
           (0xdde, 0xccd, 0xaab, 0xa76, 0x754),     # London
           (0xede, 0xcdc, 0xaba, 0x8a9, 0x576),     # Berlin
           (0xfec, 0xedb, 0xcb9, 0xd97, 0xa64),     # Rome
           (0xeef, 0xdde, 0xbbd, 0xc77, 0x944)]     # Tokyo

# layout (must match src/equates.s)
TRK0X, TRK1X, ISLX = 224, 288, 256
DESKX = [8, 40, 72, 104]
GATEX = 182


def rgb(c):
    return ((c >> 8) & 15) * 17, ((c >> 4) & 15) * 17, (c & 15) * 17


class Pic:
    def __init__(self, fill=0):
        self.a = np.full((256, 320), fill, np.uint8)

    def rect(self, x, y, w, h, c):
        if w > 0 and h > 0:
            self.a[max(0, y):y + h, max(0, x):x + w] = c

    def px(self, x, y, c):
        if 0 <= x < 320 and 0 <= y < 256:
            self.a[y, x] = c

    def hline(self, x, y, w, c):
        self.rect(x, y, w, 1, c)

    def vline(self, x, y, h, c):
        self.rect(x, y, 1, h, c)

    def rrect(self, x, y, w, h, c, r=2):
        """rounded rectangle, corner radius 1..3"""
        self.rect(x + r, y, w - 2 * r, h, c)
        self.rect(x, y + r, w, h - 2 * r, c)
        if r >= 2:
            self.rect(x + 1, y + 1, w - 2, h - 2, c)
        if r >= 3:
            self.rect(x + 1, y + 2, w - 2, h - 4, c)
            self.rect(x + 2, y + 1, w - 4, h - 2, c)

    def frame(self, x, y, w, h, c, r=2):
        """outline of a rounded rectangle"""
        self.hline(x + r, y, w - 2 * r, c)
        self.hline(x + r, y + h - 1, w - 2 * r, c)
        self.vline(x, y + r, h - 2 * r, c)
        self.vline(x + w - 1, y + r, h - 2 * r, c)
        if r >= 2:
            for (cx, cy) in ((x + 1, y + 1), (x + w - 2, y + 1), (x + 1, y + h - 2), (x + w - 2, y + h - 2)):
                self.px(cx, cy, c)

    def card(self, x, y, w, h, body, edge, shadow, r=3):
        self.rrect(x + 1, y + 2, w, h, shadow, r)
        self.rrect(x, y, w, h, edge, r)
        self.rrect(x + 1, y + 1, w - 2, h - 2, body, max(1, r - 1))

    def dither(self, x, y, w, h, c1, c2):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, c1 if (xx + yy) & 1 else c2)

    def disc(self, cx, cy, r, c):
        for y in range(-r, r + 1):
            for x in range(-r, r + 1):
                if x * x + y * y <= r * r + r * 0.8:
                    self.px(cx + x, cy + y, c)

    def art(self, x, y, rows, cmap):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in cmap:
                    self.px(x + i, y + j, cmap[ch])

    def text(self, s, x, y, c, shadow=None, sc=1):
        if shadow is not None:
            self.text(s, x + sc, y + sc, shadow, None, sc)
        for ch in s:
            rows = font5.G.get(ch, font5.G['?'])
            w = max(len(r) for r in rows)
            for j, row in enumerate(rows):
                for i, b in enumerate(row):
                    if b == '#':
                        self.rect(x + i * sc, y + j * sc, sc, sc, c)
            x += (w + 1) * sc

    def ctext(self, s, cx, y, c, shadow=None, sc=1):
        self.text(s, cx - font5.width(s) * sc // 2, y, c, shadow, sc)

    def png(self, name, pal=PAL):
        P = np.array([rgb(c) for c in pal], np.uint8)
        Image.fromarray(P[self.a]).resize((640, 512), Image.NEAREST).save(os.path.join(B, name))

    def planes(self):
        out = bytearray()
        for p in range(5):
            out += np.packbits(((self.a >> p) & 1).astype(np.uint8), axis=1).tobytes()
        return bytes(out)


# ---------------------------------------------------------------- people
PERSON = ['..hhh..',
          '.hhhhh.',
          '.hsssh.',
          '..sss..',
          '.ccccc.',
          'cCccccC',
          'sCcccCs',
          '.dd.dd.',
          '.ooooo.']
SHIRTS = [(GREEN, DGREEN), (PINK, RED), (ORANGE, WOOD), (CYAN, BLUE), (PURPLE, NAVY),
          (YELLOW, ORANGE), (LGREEN, GREEN), (BLUE, DBLUE)]
HAIRS = [BROWN, INK, YELLOW, BROWN, ORANGE, INK, BROWN, WOOD]
BAG = ['..www..',
       '...w...',
       '.yyyyy.',
       'yyYYyyy',
       'yYyyyyo',
       'yyyyyyo',
       'yyyyyoo',
       '.yoooo.',
       '..ooo..']


# Stronkie, the Stronkie Soft mascot (a round blue fellow with an antenna)
STRONKIE = ['...y...',
            '..bbb..',
            '.bBBBb.',
            'bByByBb',
            'bBBBBBb',
            'bBwwwBb',
            '.bBBBb.',
            '..b.b..',
            '.ooooo.']
GHOST = ['..ggg..',
         '.gwwwg.',
         'gwkwkwg',
         'gwkwkwg',
         'gwwwwwg',
         'gwwkwwg',
         'gwwwwwg',
         'gwgwgwg',
         'g.g.g.g']

# V0.4b events: a pickpocket (dark coat, cap, a bag of loot) and a lost suitcase
THIEF = ['..kkk..',
         '.kkkkk.',
         '.kwswk.',
         '..sss..',
         '.ggggg.',
         'gGgggGy',
         'sGgggyy',
         '.dd.dd.',
         '.d...d.']
CASE = ['.......',
        '..ooo..',
        '..o.o..',
        'bbbbbbb',
        'bBbbbBb',
        'bBbrbBb',
        'bBbbbBb',
        'bbbbbbb',
        '.k...k.']


def person_map(i):
    sh, sd = SHIRTS[i]
    return {'h': HAIRS[i], 's': SKIN, 'c': sh, 'C': sd, 'd': NAVY, 'o': GROUT}


def sprite_data(rows, cmap):
    """-> for 16 shifts: rows of (inverted mask, plane0..4) longs"""
    h = len(rows)
    out = []
    for sh in range(16):
        for row in rows:
            m = 0
            pl = [0] * 5
            for i, ch in enumerate(row):
                if ch in cmap:
                    bit = 1 << (31 - (i + sh))
                    m |= bit
                    for p in range(5):
                        if (cmap[ch] >> p) & 1:
                            pl[p] |= bit
            out.append([(~m) & 0xffffffff] + pl)
    return out


def sprites_s():
    o = ['; generated by tools/make_art.py - do not edit',
         '; passengers (8 looks) and the coin bag: 9 rows x 16 shifts, a row =',
         '; the inverted mask, then planes 0-4 (longs)',
         '\tsection\tsprdata2,data',
         'Sprites:']
    for i in range(8):
        for r in sprite_data(PERSON, person_map(i)):
            o.append('\tdc.l\t' + ','.join('$%08x' % v for v in r))
    for r in sprite_data(BAG, {'w': WOOD, 'y': YELLOW, 'Y': WHITE, 'o': ORANGE}):
        o.append('\tdc.l\t' + ','.join('$%08x' % v for v in r))
    for r in sprite_data(STRONKIE, {'y': YELLOW, 'b': NAVY, 'B': LBLUE, 'w': WHITE, 'o': GROUT}):
        o.append('\tdc.l\t' + ','.join('$%08x' % v for v in r))
    for r in sprite_data(GHOST, {'w': WHITE, 'k': NAVY, 'g': MGREY}):
        o.append('\tdc.l\t' + ','.join('$%08x' % v for v in r))
    for r in sprite_data(THIEF, {'k': INK, 'w': WHITE, 's': SKIN, 'g': DGREY, 'G': INK, 'y': YELLOW, 'd': NAVY}):
        o.append('\tdc.l\t' + ','.join('$%08x' % v for v in r))
    for r in sprite_data(CASE, {'o': DGREY, 'b': WOOD, 'B': BROWN, 'r': RED, 'k': INK}):
        o.append('\tdc.l\t' + ','.join('$%08x' % v for v in r))
    o.append('\tsection\tcode,code')
    open(os.path.join(ROOT, 'src', 'sprites.s'), 'w').write('\n'.join(o) + '\n')


# ---------------------------------------------------------------- the station
def person(p, x, y, i):
    p.art(x - 3, y - 7, PERSON, person_map(i))


def booth(p, x, open_=True):
    """a ticket booth 28 x 14 at (x, 42)"""
    y = 42
    p.rect(x + 1, y + 13, 28, 2, GROUT)                     # shadow
    if open_:
        person(p, x + 14, y + 6, 3)                          # the clerk behind
        p.rect(x + 10, y - 1, 9, 1, DBLUE)                   # a cap
        p.rrect(x, y + 5, 28, 9, WOOD, 1)
        p.rect(x, y + 5, 28, 3, LWOOD)
        p.hline(x, y + 5, 28, WHITE)
        p.rect(x + 2, y + 9, 24, 4, WOOD)
        p.vline(x + 9, y + 9, 4, LWOOD)
        p.vline(x + 18, y + 9, 4, LWOOD)
        p.rect(x + 3, y + 6, 6, 2, DBLUE)                    # the ticket screen
        p.px(x + 4, y + 6, CYAN)
        p.rect(x + 20, y + 6, 5, 1, WHITE)                   # tickets
    else:
        p.rrect(x, y + 5, 28, 9, MGREY, 1)
        p.rect(x, y + 5, 28, 3, GREY)
        p.hline(x, y + 5, 28, LGREY)
        p.rect(x + 2, y + 9, 24, 4, MGREY)
        p.rrect(x + 6, y + 8, 16, 5, RED, 1)                 # CLOSED
        p.hline(x + 9, y + 10, 10, WHITE)


def coffee(p, on=True):
    x, y = 136, 44
    p.rect(x + 1, y + 15, 36, 2, GROUT)
    if on:
        p.rect(x, y + 4, 36, 7, LWOOD)                       # the back shelf
        p.hline(x, y + 6, 36, WOOD)
        for i in range(9):                                   # awning
            p.rect(x + i * 4, y, 4, 4, RED if i % 2 == 0 else WHITE)
        p.hline(x, y + 4, 36, WALLD)
        p.rect(x + 2, y + 5, 10, 9, DGREY)                   # the machine
        p.rect(x + 3, y + 6, 8, 2, MGREY)
        p.px(x + 4, y + 9, RED)
        p.px(x + 9, y + 9, LGREEN)
        p.rrect(x, y + 10, 36, 6, LWOOD, 1)                  # counter
        p.hline(x, y + 10, 36, WHITE)
        p.rect(x, y + 13, 36, 3, WOOD)
        for cx in (16, 21, 26, 31):                          # cups
            p.rect(x + cx, y + 8, 3, 3, WHITE)
            p.px(x + cx + 1, y + 8, WOOD)
        p.px(x + 17, y + 6, LGREY)
        p.px(x + 18, y + 5, LGREY)
    else:
        p.rrect(x, y + 6, 36, 10, MGREY, 1)
        p.rect(x, y + 6, 36, 2, GREY)
        p.rrect(x + 8, y + 8, 20, 6, NAVY, 1)
        p.ctext('SOON', x + 18, y + 7, YELLOW)


def landmark(p, k, x=144, y=25):
    """a framed poster of the city on the wall (24 x 16)"""
    p.rect(x, y, 24, 16, WOOD)
    p.rect(x + 1, y + 1, 22, 14, PBLUE)
    p.rect(x + 1, y + 11, 22, 4, LGREEN)
    c = NAVY
    if k == 0:      # Paris: the tower
        p.rect(x + 11, y + 2, 2, 3, c); p.rect(x + 10, y + 5, 4, 3, c)
        p.rect(x + 9, y + 8, 6, 2, c); p.rect(x + 8, y + 10, 8, 1, c)
        p.rect(x + 8, y + 11, 2, 4, c); p.rect(x + 14, y + 11, 2, 4, c)
    elif k == 1:    # London: the clock tower
        p.rect(x + 10, y + 4, 5, 11, LWOOD); p.rect(x + 11, y + 2, 3, 2, c)
        p.rect(x + 11, y + 5, 3, 3, WHITE); p.px(x + 12, y + 6, c)
        p.rect(x + 4, y + 10, 4, 5, LWOOD); p.rect(x + 16, y + 9, 5, 6, LWOOD)
    elif k == 2:    # Berlin: the gate
        p.rect(x + 4, y + 5, 16, 2, LWOOD)
        for cx in (5, 9, 13, 17):
            p.rect(x + cx, y + 7, 2, 8, LWOOD)
        p.rect(x + 10, y + 2, 4, 3, DGREEN)
    elif k == 3:    # Rome: the colosseum
        p.rect(x + 3, y + 5, 18, 10, LWOOD)
        for cx in (5, 9, 13, 17):
            p.rect(x + cx, y + 7, 2, 2, WOOD); p.rect(x + cx, y + 11, 2, 4, WOOD)
    else:           # Tokyo: the tower and a mountain
        p.rect(x + 2, y + 9, 10, 2, WHITE); p.rect(x + 1, y + 11, 12, 1, MGREY)
        p.rect(x + 16, y + 2, 2, 3, RED); p.rect(x + 15, y + 5, 4, 3, RED)
        p.rect(x + 14, y + 8, 6, 1, WHITE); p.rect(x + 14, y + 9, 6, 2, RED)
        p.rect(x + 13, y + 11, 2, 4, RED); p.rect(x + 19, y + 11, 2, 4, RED)


def poster(p, x, y, k):
    """a 14 x 12 poster of a Stronkie Soft game"""
    p.rect(x, y, 14, 12, WOOD)
    bgc = [PURPLE, NAVY, DBLUE, DGREEN, NAVY, GREEN, DBLUE, NAVY, PURPLE, DBLUE][k]
    p.rect(x + 1, y + 1, 12, 10, bgc)
    X, Y = x + 1, y + 1
    if k == 0:      # Ghost Zappers: a ghost
        p.art(X + 3, Y + 1, ['.www.', 'wkwkw', 'wwwww', 'wwwww', 'w.w.w'], {'w': WHITE, 'k': NAVY})
        p.rect(X + 1, Y + 8, 10, 1, YELLOW)
    elif k == 1:    # Space Trader: a ship and stars
        for (a, b) in ((1, 1), (9, 2), (4, 7), (10, 8), (2, 5)):
            p.px(X + a, Y + b, WHITE)
        p.art(X + 3, Y + 3, ['..c..', '.ccc.', 'ccLcc', 'o...o'], {'c': LGREY, 'L': CYAN, 'o': ORANGE})
    elif k == 2:    # Pinball: a ball and two flippers
        p.disc(X + 6, Y + 3, 1, WHITE)
        p.rect(X + 1, Y + 7, 4, 1, RED); p.rect(X + 7, Y + 7, 4, 1, RED)
        p.px(X + 2, Y + 1, YELLOW); p.px(X + 9, Y + 2, PINK)
    elif k == 3:    # Clover Snake
        p.art(X + 1, Y + 2, ['gggg.....', '...g..ggg', '...gggg.g', '........r'], {'g': LGREEN, 'r': RED})
        p.px(X + 9, Y + 7, LGREEN)
    elif k == 4:    # Stronkie's Robot
        p.art(X + 3, Y + 1, ['..y..', 'ccccc', 'cRcRc', 'ccccc', '.c.c.'], {'y': YELLOW, 'c': LGREY, 'R': RED})
        p.rect(X, Y + 8, 12, 2, ORANGE)
    elif k == 5:    # Baseball
        p.disc(X + 6, Y + 4, 3, WHITE)
        p.px(X + 4, Y + 3, RED); p.px(X + 4, Y + 5, RED); p.px(X + 8, Y + 3, RED); p.px(X + 8, Y + 5, RED)
    elif k == 6:    # Darts
        for r, c in ((4, WHITE), (3, RED), (2, WHITE), (1, LGREEN)):
            p.disc(X + 6, Y + 5, r, c)
        p.px(X + 6, Y + 5, RED)
    elif k == 7:    # The World of Stronkie: a rocket to the stars
        p.art(X + 4, Y, ['.w.', 'www', 'wLw', 'www', 'r.r', '.o.'], {'w': WHITE, 'L': CYAN, 'r': RED, 'o': ORANGE})
        p.px(X + 1, Y + 2, YELLOW); p.px(X + 10, Y + 6, YELLOW)
    elif k == 8:    # Stronkie himself
        p.art(X + 3, Y + 1, ['..y..', '.bbb.', 'bByBb', 'bBBBb', 'bBwBb', '.bbb.'], {'y': YELLOW, 'b': NAVY, 'B': LBLUE, 'w': WHITE})
    else:           # Pipe Panic
        p.rect(X + 1, Y + 3, 10, 2, LGREY); p.rect(X + 8, Y + 3, 2, 6, LGREY)
        p.rect(X + 1, Y + 3, 2, 2, CYAN)


def track_bg(p, X, y0=38, y1=160):
    p.rect(X, y0, 32, y1 - y0, BALLAST)
    for y in range(y0 + 1, y1, 6):
        p.rect(X + 4, y, 24, 3, SLEEPER)
        p.hline(X + 4, y, 24, WOOD)
    p.rect(X + 7, y0, 2, y1 - y0, DGREY)
    p.rect(X + 23, y0, 2, y1 - y0, DGREY)
    p.vline(X + 7, y0, y1 - y0, MGREY)
    p.vline(X + 23, y0, y1 - y0, MGREY)


# per city: the posters on the wall, the floor and what stands in the hall
CITYPOSTERS = [(0, 1), (4, 2), (3, 7), (5, 6), (9, 8)]


def floor_paris(p):
    for ty in range(44, 156, 14):
        for tx in range(0, 192, 16):
            if ((tx // 16) + (ty // 14)) & 1:
                p.rect(tx, ty, 16, 14, TILE)
    for ty in range(44, 156, 14):
        p.hline(0, ty, 192, GROUT)
    for tx in range(0, 192, 16):
        p.vline(tx, 44, 112, GROUT)


def floor_london(p):        # wooden boards
    for ty in range(44, 156, 6):
        off = (ty // 6) * 13 % 40
        p.hline(0, ty, 192, GROUT)
        for tx in range(-off, 192, 40):
            p.vline(max(0, tx), ty, 6, GROUT)
            if ((tx + ty) // 8) & 1:
                p.rect(max(0, tx + 1), ty + 1, 39 if tx >= 0 else 39 + tx, 5, TILE)


def floor_berlin(p):        # big concrete slabs
    for ty in range(44, 156, 22):
        for tx in range(0, 192, 32):
            p.rect(tx + 1, ty + 1, 30, 20, TILE if ((tx // 32 + ty // 22) % 3) else FLOOR)
        p.hline(0, ty, 192, GROUT)
    for tx in range(0, 192, 32):
        p.vline(tx, 44, 112, GROUT)


def floor_rome(p):          # terracotta diamonds
    for ty in range(44, 156):
        for tx in range(0, 192):
            a = (tx + ty) % 16
            b = (tx - ty) % 16
            if a == 0 or b == 0:
                p.px(tx, ty, GROUT)
            elif ((tx + ty) // 16 + (tx - ty) // 16) & 1:
                p.px(tx, ty, TILE)


def floor_tokyo(p):         # mats with dark borders
    for ty in range(44, 156, 16):
        for tx in range(0, 192, 32):
            o = 16 if (ty // 16) & 1 else 0
            x = tx - o
            p.rect(max(0, x + 1), ty + 1, 30 if x >= 0 else 30 + x, 14, TILE)
            p.vline(max(0, x), ty, 16, GROUT)
        p.hline(0, ty, 192, GROUT)


def bench(p, bx, by):
    p.rect(bx + 1, by + 5, 40, 2, GROUT)
    p.rrect(bx, by, 40, 6, LWOOD, 1)
    p.hline(bx, by, 40, WHITE)
    p.hline(bx, by + 3, 40, WOOD)


def plant(p, px_, py_, leaf=GREEN, hi=LGREEN):
    p.rect(px_ - 3, py_ + 1, 8, 2, GROUT)
    p.rrect(px_ - 3, py_ - 3, 7, 5, ORANGE, 1)
    p.hline(px_ - 3, py_ - 3, 7, LWOOD)
    for (lx, ly) in ((0, -7), (-3, -5), (3, -5), (-2, -9), (2, -9)):
        p.disc(px_ + lx, py_ + ly, 2, leaf)
    p.px(px_ - 1, py_ - 9, hi); p.px(px_ + 2, py_ - 6, hi)


def emblem(p, cx, cy):
    """the Stronkie Soft star in the floor"""
    for r, c in ((15, GROUT), (14, TILE), (11, FLOOR), (10, GROUT), (9, TILE)):
        p.disc(cx, cy, r, c)
    p.art(cx - 7, cy - 7, ['.......#.......', '......###......', '......###......', '.....#####.....',
                           '###############', '.#############.', '...#########...', '....#######....',
                           '....###.###....', '...###...###...', '...##.....##...', '..#.........#..'], {'#': WALLD})


def decor(p, k):
    if k == 0:      # Paris: the star mosaic, a bench, plants, a lamp post
        emblem(p, 70, 133)
        bench(p, 130, 147)
        plant(p, 178, 146); plant(p, 126, 96)
    elif k == 1:    # London: a red phone box, benches
        x, y = 140, 118
        p.rect(x + 1, y + 26, 14, 2, GROUT)
        p.rect(x, y, 14, 26, RED); p.rect(x, y, 14, 2, ORANGE)
        for wy in (4, 11, 18):
            p.rect(x + 2, y + wy, 10, 5, PBLUE)
            p.vline(x + 7, y + wy, 5, RED)
        bench(p, 40, 147); bench(p, 92, 147)
        plant(p, 178, 146)
    elif k == 2:    # Berlin: a newspaper kiosk and a bear
        x, y = 132, 120
        p.rect(x + 1, y + 22, 34, 2, GROUT)
        p.rect(x, y + 4, 34, 18, LWOOD); p.rect(x, y, 34, 5, DGREEN)
        p.rect(x + 3, y + 7, 28, 6, WHITE)
        for xx in range(x + 4, x + 30, 5):
            p.rect(xx, y + 8, 3, 4, [RED, BLUE, YELLOW, LGREEN, PINK, CYAN][(xx // 5) % 6])
        p.art(60, 128, ['.b...b.', 'bbbbbbb', '.bwbwb.', '.bbbbb.', 'bbbbbbb', '.bbbbb.', '.b...b.'], {'b': BROWN, 'w': WHITE})
        plant(p, 178, 146)
    elif k == 3:    # Rome: a fountain
        for r, c in ((14, GROUT), (13, LGREY), (11, BLUE), (10, LBLUE)):
            p.disc(70, 132, r, c)
        p.disc(70, 132, 3, WHITE); p.px(70, 128, WHITE); p.px(66, 131, PBLUE); p.px(74, 133, PBLUE)
        bench(p, 130, 147)
        plant(p, 178, 146, DGREEN, GREEN); plant(p, 126, 96, DGREEN, GREEN)
    else:           # Tokyo: vending machines and a cherry tree
        for i, c in enumerate((RED, BLUE)):
            x = 136 + i * 14
            p.rect(x + 1, 145, 12, 2, GROUT)
            p.rect(x, 124, 12, 21, c); p.rect(x + 2, 126, 8, 9, WHITE)
            for yy in (127, 130, 133):
                for xx in (x + 3, x + 6):
                    p.rect(xx, yy, 2, 2, [ORANGE, LGREEN, CYAN][(yy + xx) % 3])
            p.rect(x + 2, 138, 8, 3, NAVY)
        plant(p, 70, 140, PINK, WHITE)
        plant(p, 178, 146, PINK, WHITE)


def station(things=True, k=0):
    p = Pic(FLOOR)
    # ---- top bar
    p.rect(0, 0, 320, 24, DBLUE)
    p.hline(0, 0, 320, BLUE)
    p.hline(0, 23, 320, NAVY)
    p.rrect(2, 2, 92, 10, NAVY)                              # coins
    p.disc(7, 6, 3, ORANGE); p.disc(7, 6, 2, YELLOW); p.px(6, 5, WHITE)
    p.rrect(96, 2, 50, 10, NAVY)                             # gems
    p.art(98, 3, ['.ppp.', 'pPPpp', '.ppp.', '..p..'], {'p': PURPLE, 'P': PINK})
    p.rrect(212, 2, 106, 10, NAVY)                           # income
    p.art(214, 3, ['.yyy.', 'y.y.y', 'y.yyy', 'y...y', '.yyy.'], {'y': LGREEN})
    # ---- the hall: wall
    p.rect(0, 24, 192, 20, WALL)
    p.hline(0, 24, 192, WALLD)
    p.rect(0, 42, 192, 2, WALLD)
    p.hline(0, 41, 192, LGREY)
    if k == 1:                                               # London: bricks
        for yy in range(25, 41, 3):
            p.hline(0, yy, 192, WALLD)
            for xx in range((yy // 3) % 2 * 4, 192, 8):
                p.px(xx, yy + 1, WALLD)
    for wx in (120,):                                        # a window
        p.rect(wx, 27, 14, 12, WALLD)
        p.rect(wx + 1, 28, 12, 10, PBLUE)
        p.rect(wx + 1, 28, 12, 3, WHITE)
        p.vline(wx + 7, 28, 10, WALLD)
    poster(p, 4, 27, CITYPOSTERS[k][0])                      # Stronkie Soft games
    poster(p, 172, 27, CITYPOSTERS[k][1])
    p.rrect(22, 27, 54, 12, NAVY)                            # TICKETS sign
    p.ctext('TICKETS', 49, 29, YELLOW)
    p.rrect(80, 26, 38, 15, NAVY)                            # departures board
    p.rect(82, 34, 34, 1, DBLUE)
    for yy in (36, 38):
        for xx in range(83, 115, 3):
            p.rect(xx, yy, 2, 1, ORANGE)
    landmark(p, k)
    # ---- the floor of this city
    [floor_paris, floor_london, floor_berlin, floor_rome, floor_tokyo][k](p)
    p.rect(0, 44, 3, 112, WALLD)
    # the bottom wall with the entrance
    p.rect(0, 156, 192, 4, WALL)
    p.hline(0, 156, 192, WALLD)
    p.rect(14, 156, 30, 4, LWOOD)
    for xx in range(14, 44, 3):
        p.vline(xx, 156, 4, WOOD)
    p.rect(12, 154, 2, 6, MGREY); p.rect(44, 154, 2, 6, MGREY)
    # ---- desks, coffee, benches, plants
    for x in DESKX:
        booth(p, x, things)
    coffee(p, things)
    decor(p, k)
    # ---- the gate line with two turnstiles
    p.rect(186, 50, 4, 106, PBLUE)
    p.vline(186, 50, 106, LBLUE)
    p.vline(189, 50, 106, MGREY)
    for gy in (80, 124):
        p.rect(186, gy - 5, 4, 11, FLOOR)
        for yy in (gy - 9, gy + 5):
            p.rrect(183, yy, 10, 5, DGREY, 1)
            p.hline(183, yy, 10, MGREY)
            p.rect(185, yy + 2, 3, 1, LGREEN)
        p.hline(176, gy + 4, 6, YELLOW)
    # ---- the concourse, the stairs and the bridge
    p.rect(192, 24, 32, 20, WALLD)
    p.rect(198, 36, 20, 18, MGREY)
    for yy in range(37, 54, 3):
        p.hline(198, yy, 20, GREY)
        p.hline(198, yy + 1, 20, LGREY)
    p.vline(198, 36, 18, DGREY); p.vline(217, 36, 18, DGREY)
    # roof over the tracks
    p.rect(224, 24, 96, 14, LBLUE)
    for xx in range(224, 320, 8):
        p.vline(xx, 24, 14, PBLUE)
    p.hline(224, 37, 96, BLUE)
    # tracks and the island
    track_bg(p, TRK0X)
    track_bg(p, TRK1X)
    p.rect(ISLX, 38, 32, 122, LGREY)
    for yy in range(44, 160, 12):
        p.hline(ISLX, yy, 32, GREY)
    p.vline(ISLX, 38, 122, WHITE); p.vline(ISLX + 31, 38, 122, WHITE)
    for yy in range(38, 160, 4):
        p.rect(ISLX + 2, yy, 1, 2, YELLOW)
        p.rect(ISLX + 29, yy, 1, 2, YELLOW)
    p.rrect(ISLX + 4, 150, 8, 9, NAVY, 1); p.ctext('1', ISLX + 8, 151, WHITE)
    p.rrect(ISLX + 20, 150, 8, 9, NAVY, 1); p.ctext('2', ISLX + 24, 151, WHITE)
    # the bridge over track 1 onto the island
    p.rect(196, 40, 84, 2, BALLAST)
    p.rect(196, 28, 84, 10, GREY)
    p.rect(196, 30, 84, 6, LGREY)
    p.hline(196, 28, 84, WHITE); p.hline(196, 37, 84, DGREY)
    for xx in range(198, 280, 6):
        p.px(xx, 28, MGREY); p.px(xx, 37, MGREY)
    p.ctext('STRONKIE RAIL', 238, 30, DBLUE)
    # ---- the panel
    p.rect(0, 160, 320, 78, LBLUE)
    p.hline(0, 160, 320, NAVY)
    p.hline(0, 161, 320, PBLUE)
    for i in range(3):
        cx = 4 + i * 106
        p.card(cx, 178, 100, 56, WHITE, MGREY, BLUE, 3)
        p.rrect(cx + 1, 179, 98, 11, PBLUE, 2)
        p.rect(cx + 1, 186, 98, 4, PBLUE)
    p.rect(0, 236, 320, 20, NAVY)
    p.hline(0, 236, 320, DBLUE)
    return p


# ---------------------------------------------------------------- V0.4 shop items
def it_barrier(p):          # platform 2 closed: a barrier over track 2
    x, y = 288, 38
    p.rect(x + 1, y + 2, 30, 3, RED)
    for xx in range(x + 1, x + 31, 6):
        p.rect(xx, y + 2, 3, 3, WHITE)
    p.rect(x + 2, y, 2, 10, DGREY); p.rect(x + 28, y, 2, 10, DGREY)
    p.rrect(x + 6, y + 6, 20, 7, NAVY, 1)
    p.ctext('SOON', x + 16, y + 7, YELLOW)


def kiosk(p, x, y, awn):
    p.rect(x + 1, y + 15, 24, 2, GROUT)
    for i in range(6):
        p.rect(x + i * 4, y, 4, 4, awn if i % 2 == 0 else WHITE)
    p.rect(x, y + 4, 24, 11, LWOOD); p.hline(x, y + 4, 24, WOOD)
    p.rect(x + 2, y + 6, 20, 5, WHITE)
    for i, c in enumerate((RED, BLUE, YELLOW, LGREEN, PINK)):
        p.rect(x + 3 + i * 4, y + 7, 3, 3, c)
    p.rect(x, y + 12, 24, 3, WOOD)


def it_kiosk1(p): kiosk(p, 140, 90, RED)
def it_kiosk2(p): kiosk(p, 92, 104, BLUE)
def it_kiosk3(p): kiosk(p, 30, 122, GREEN)


def it_decor1(p):           # a flower box
    x, y = 104, 66
    p.rect(x, y + 5, 14, 4, WOOD); p.hline(x, y + 5, 14, LWOOD)
    for i, c in enumerate((PINK, YELLOW, RED, PURPLE, PINK)):
        p.px(x + 1 + i * 3, y + 3, GREEN); p.px(x + 1 + i * 3, y + 4, GREEN)
        p.rect(x + i * 3, y + 1, 2, 2, c)


def it_decor2(p):           # a big plant
    plant(p, 164, 112)


def it_decor3(p):           # a lamp post
    x, y = 38, 84
    p.rect(x, y, 2, 16, DGREY); p.rect(x - 2, y + 15, 6, 2, GROUT)
    p.rrect(x - 2, y - 4, 6, 5, YELLOW, 1); p.hline(x - 2, y - 4, 6, DGREY)


def it_decor4(p):           # a flower bed
    x, y = 170, 140
    p.rrect(x, y, 14, 8, BROWN, 2)
    for (a, b, c) in ((2, 2, RED), (6, 1, YELLOW), (10, 3, PINK), (4, 5, PURPLE), (9, 5, RED)):
        p.rect(x + a, y + b, 2, 2, c)


def it_decor5(p):           # a statue of Stronkie
    x, y = 98, 126
    p.rect(x, y + 16, 16, 4, LGREY); p.hline(x, y + 16, 16, WHITE); p.rect(x + 1, y + 20, 16, 1, GROUT)
    p.art(x + 2, y, ['....yy....', '.....y....', '...gggg...', '..gWggWg..', '.gggggggg.',
                     '.ggg..ggg.', '.gggggggg.', '..gg..gg..', '...gggg...', '..gg..gg..',
                     '..gg..gg..', '.ggg..ggg.'], {'y': YELLOW, 'g': MGREY, 'W': WHITE})


def it_sign1(p):            # a big station clock (over the window)
    x, y = 120, 27
    p.rect(x, y, 14, 12, WALLD)
    p.disc(x + 7, y + 6, 5, NAVY); p.disc(x + 7, y + 6, 4, WHITE)
    p.vline(x + 7, y + 3, 4, NAVY); p.hline(x + 7, y + 6, 3, RED)


def it_sign2(p):            # an LED departures board on the concourse
    x, y = 194, 25
    p.rrect(x, y, 28, 10, INK + 0 if False else NAVY, 1)
    for yy in (y + 2, y + 5):
        for xx in range(x + 2, x + 26, 2):
            p.px(xx, yy, ORANGE)
    p.rect(x + 2, y + 8, 8, 1, LGREEN)


def it_sign3(p):            # a Stronkie Soft ad board on the roof
    x, y = 282, 25
    p.rrect(x, y, 36, 11, PURPLE, 1)
    p.ctext('STRONKIE', x + 18, y + 2, YELLOW)


def it_sign4(p):            # an information pillar on the platform
    x, y = 264, 136
    p.rect(x + 3, y + 3, 14, 10, NAVY); p.rect(x + 4, y + 4, 12, 4, CYAN)
    p.ctext('i', x + 10, y + 3, WHITE); p.rect(x + 9, y + 13, 2, 3, DGREY)


# ---- V0.4b: the station grows - STATION HALL (stage 1), GRAND TERMINAL (stage 2)
def it_canopy(p):           # stage 1: iron pillars + lamps along the island platform, edge lines
    x0, y0 = 256, 54
    for x in (256, 286):                                     # yellow safety lines
        p.vline(x + (1 if x == 256 else 0), y0, 96, YELLOW)
    for y in range(y0 + 4, y0 + 94, 22):
        for x in (259, 282):
            p.rect(x, y, 3, 3, DGREEN); p.px(x, y, LGREEN)  # a green iron pillar (seen from above)
        p.hline(262, y + 1, 20, DGREEN)                      # the beam over the platform
        p.disc(271, y + 1, 2, YELLOW); p.px(271, y + 1, WHITE)   # the lamp


def chandelier(p, x, y):
    p.disc(x + 6, y + 4, 4, ORANGE)
    for (a, b) in ((0, 4), (12, 4), (6, 0), (6, 8), (2, 1), (10, 1), (2, 7), (10, 7)):
        p.px(x + a, y + b, YELLOW)
    p.disc(x + 6, y + 4, 2, YELLOW); p.px(x + 6, y + 4, WHITE)


def it_lamps(p):            # stage 1: hanging lamps over the hall
    for x in (52, 88, 124):
        p.rect(x + 2, 77, 5, 5, NAVY)
        p.disc(x + 4, 79, 2, YELLOW); p.px(x + 4, 79, WHITE)
        p.px(x + 1, 79, DGREY); p.px(x + 7, 79, DGREY)


def it_carpet(p):           # stage 2: the red carpet from the entrance to the desks
    x, y, w, h = 18, 70, 23, 86
    p.rect(x, y, w, h, RED)
    p.vline(x, y, h, YELLOW); p.vline(x + w - 1, y, h, YELLOW)
    p.vline(x + 1, y, h, BROWN); p.vline(x + w - 2, y, h, BROWN)
    for yy in range(y + 4, y + h - 2, 10):                   # a pattern woven in
        p.px(x + w // 2, yy, YELLOW); p.px(x + w // 2 - 2, yy + 2, ORANGE); p.px(x + w // 2 + 2, yy + 2, ORANGE)


def it_chand1(p): chandelier(p, 55, 92)
def it_chand2(p): chandelier(p, 144, 124)


def it_ring(p):             # stage 2: a gold ring around the star in the floor
    cx, cy = 70, 131
    for a in range(0, 360, 2):
        import math
        for r in (17, 18):
            p.px(int(round(cx + r * math.cos(math.radians(a)))), int(round(cy + r * math.sin(math.radians(a)))),
                 YELLOW if r == 17 else ORANGE)


SHOPITEMS = [   # sheet x, sheet y, w, h, function (copied to the same x)
    (288, 0, 32, 16, it_barrier),
    (140, 192, 24, 17, it_kiosk1), (92, 192, 24, 17, it_kiosk2), (30, 192, 24, 17, it_kiosk3),
    (104, 212, 14, 9, it_decor1), (157, 212, 15, 16, it_decor2), (35, 212, 8, 22, it_decor3),
    (170, 212, 14, 8, it_decor4), (98, 234, 18, 21, it_decor5),
    (120, 0, 14, 12, it_sign1), (194, 0, 28, 10, it_sign2), (282, 20, 36, 11, it_sign3),
    (264, 20, 20, 16, it_sign4),
    # V0.4b stages: 13 canopy, 14 lamps (hall); 15 carpet, 16-17 chandeliers, 18 gold ring (terminal)
    (254, 92, 34, 98, it_canopy), (52, 92, 82, 8, it_lamps),
    (18, 92, 23, 86, it_carpet), (55, 180, 13, 10, it_chand1), (144, 236, 13, 10, it_chand2),
    (52, 104, 37, 37, it_ring),
]
SHOPDEST = {'it_barrier': 38, 'it_kiosk1': 90, 'it_kiosk2': 104, 'it_kiosk3': 122,
            'it_decor1': 66, 'it_decor2': 100, 'it_decor3': 80, 'it_decor4': 140, 'it_decor5': 126,
            'it_sign1': 27, 'it_sign2': 25, 'it_sign3': 25, 'it_sign4': 136,
            'it_canopy': 54, 'it_lamps': 76, 'it_carpet': 70, 'it_chand1': 92, 'it_chand2': 124, 'it_ring': 113}


def sheet():
    """pieces copied at run time: train parts (x 224, word aligned),
    closed desks and the coffee bar off (at their own x), city posters"""
    s = Pic(BALLAST)
    X = TRK0X

    def body(y, h):
        s.rect(X + 3, y, 26, h, WHITE)
        s.vline(X + 3, y, h, GREY)
        s.vline(X + 28, y, h, GREY)
        s.vline(X + 4, y, h, LGREY)

    # nose: 10 rows (y 0..9)
    s.rect(X + 6, 0, 20, 1, GREY)
    s.rect(X + 4, 1, 24, 1, WHITE)
    body(2, 8)
    s.rect(X + 7, 2, 18, 4, DBLUE)
    s.rect(X + 8, 2, 6, 1, CYAN)
    s.px(X + 5, 1, YELLOW); s.px(X + 26, 1, YELLOW)
    s.rect(X + 5, 8, 22, 1, GREEN)
    s.hline(X + 4, 9, 24, LGREY)
    # seat rows: 7 rows each, 0..3 seats taken (y 10 + k*7)
    for k in range(4):
        y = 10 + k * 7
        body(y, 7)
        for c in range(3):
            sx = X + 6 + c * 7
            if c < k:
                s.rrect(sx, y + 1, 6, 5, GREEN, 1)
                s.hline(sx + 1, y + 1, 4, LGREEN)
                s.rect(sx + 2, y + 2, 2, 2, BROWN if c != 1 else INK)
                s.px(sx + 2, y + 4, SKIN)
            else:
                s.rrect(sx, y + 1, 6, 5, GREY, 1)
                s.hline(sx + 1, y + 1, 4, LGREY)
                s.rect(sx + 1, y + 4, 4, 1, MGREY)
    # tail: 4 rows (y 38..41)
    body(38, 2)
    s.rect(X + 5, 38, 22, 1, GREEN)
    s.rect(X + 4, 40, 24, 1, LGREY)
    s.rect(X + 6, 41, 20, 1, GREY)
    # open desks (rows 40-57 -> sheet 50-67) and the coffee bar (43-62 ->
    # 70-89), same x; colour 0 is see-through (draw.s: CopyMasked)
    for x in DESKX:
        q = Pic(INK)
        booth(q, x, True)
        s.a[50:68, x - 1:x + 30] = q.a[40:58, x - 1:x + 30]
    q = Pic(INK)
    coffee(q, True)
    s.a[70:90, 135:174] = q.a[43:63, 135:174]
    for k in range(5):
        q = Pic(WALL)
        landmark(q, k)
        s.a[100 + k * 18:100 + k * 18 + 16, 144:168] = q.a[25:41, 144:168]
    # V0.4: things to buy (colour 0 = see-through; same x as on the station)
    for (sx, sy, w, h, fn) in SHOPITEMS:
        q = Pic(INK)
        fn(q)
        dy = SHOPDEST[fn.__name__]
        s.a[sy:sy + h, sx:sx + w] = q.a[dy:dy + h, sx:sx + w]
    return s


# ---------------------------------------------------------------- title
def logo(p, x0, y0, sc=2):
    lg = Image.open(os.path.join(TK, 'art', 'stronkiesoft_logo.png')).convert('RGBA')
    a = np.asarray(lg)
    P = np.array([rgb(c) for c in PAL], float)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            if a[y, x, 3] > 128:
                k = int(np.argmin(((P - a[y, x, :3]) ** 2).sum(1)))
                p.rect(x0 + x * sc, y0 + y * sc, sc, sc, k)


def title(loading):
    p = Pic(PBLUE)
    for i, c in enumerate((PBLUE, PBLUE, LBLUE)):
        p.rect(0, 92 + i * 6, 320, 6, c)
    p.rect(0, 0, 320, 92, PBLUE)
    logo(p, 2, 2)
    p.ctext('STRONKIE', 160, 92, WHITE, NAVY, 2)
    p.ctext('STATION TYCOON', 160, 110, YELLOW, NAVY, 2)
    # a platform scene: canopy, train, people
    p.rect(0, 128, 320, 6, NAVY)
    for xx in range(0, 320, 20):
        p.rect(xx + 2, 129, 16, 4, LBLUE)
    p.rect(0, 134, 320, 34, FLOOR)
    for xx in range(0, 320, 16):
        p.vline(xx, 134, 34, GROUT)
    p.hline(0, 150, 320, GROUT)
    p.rect(0, 166, 320, 3, YELLOW)
    p.rect(0, 169, 320, 3, WHITE)
    p.rect(0, 172, 320, 30, BALLAST)
    for xx in range(0, 320, 8):
        p.rect(xx, 174, 4, 26, SLEEPER)
    p.rect(0, 178, 320, 2, DGREY); p.rect(0, 194, 320, 2, DGREY)
    # the train, side view
    for car in range(3):
        x0 = 12 + car * 104
        p.rrect(x0, 170, 100, 26, INK, 3)
        p.rrect(x0 + 1, 171, 98, 24, WHITE, 3)
        p.rect(x0 + 1, 189, 98, 3, GREEN)
        p.rect(x0 + 1, 192, 98, 3, LGREY)
        for w in range(6):
            p.rrect(x0 + 6 + w * 15, 175, 11, 9, DBLUE, 1)
            p.rect(x0 + 7 + w * 15, 176, 9, 2, CYAN)
            if (w + car) % 2:
                p.disc(x0 + 11 + w * 15, 181, 2, SKIN)
                p.rect(x0 + 9 + w * 15, 179, 5, 1, BROWN)
    p.rect(0, 202, 320, 54, LBLUE)
    p.hline(0, 202, 320, NAVY)
    rnd = random.Random(5)
    for i in range(20):
        person(p, rnd.randrange(8, 312), rnd.randrange(146, 164), rnd.randrange(8))
    if loading:
        p.rect(0, 212, 320, 44, NAVY)
        p.ctext('CREATED BY MARK STRONKS, STRONKIE SOFT', 160, 222, YELLOW)
        p.ctext('Loading ... then click or press fire', 160, 238, WHITE)
    return p


# ---------------------------------------------------------------- packing
def lzpack(data):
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


def font_s():
    data, widths = font5.bitmap()
    old = open(os.path.join(ROOT, 'src', 'font.s')).read()
    spr = old[old.index('\tsection\tsprdata,data_c'):]
    o = ['; generated by tools/make_art.py (tools/font5.py) - do not edit',
         '\tsection\tartdata,data', 'Font:']
    for c in range(96):
        o.append('\tdc.b\t' + ','.join('$%02x' % b for b in data[c * 8:c * 8 + 8]))
    o.append('FontW:\tdc.b\t' + ','.join(str(w) for w in widths))
    o.append('\teven')
    open(os.path.join(ROOT, 'src', 'font.s'), 'w').write('\n'.join(o) + '\n' + spr)


# card icons, 8 x 8: written as rectangles (x, y, w, h, colour)
ICONS = [
    (['..gg....', '.g..g...', '.g..g...', 'kkkkkkkk', '.k....k.', '.k....k.', '.k....k.', 'kkk..kkk'],
     {'g': GREEN, 'k': DGREY}),                                   # gate
    (['........', 'yyyyyyyy', 'y.y....y', 'yy.yyy.y', 'y.y....y', 'yyyyyyyy', '........', '........'],
     {'y': ORANGE}),                                              # ticket
    (['..hh....', '..ss..b.', '.cccc.bb', '.cccc.bb', '..dd..b.', '..dd....', '..dd....', '........'],
     {'h': BROWN, 's': SKIN, 'c': PINK, 'd': NAVY, 'b': GREEN}),  # spawn
    (['g.......', 'gg......', 'ggg.....', 'gggggg..', 'gggggg..', 'g....g..', 'g....g..', '....rrr.'],
     {'g': BLUE, 'r': RED}),                                      # seating
    (['gg...w..', 'gg..www.', 'gg...w..', 'gggg....', 'gggg....', 'g..g....', 'g..g....', '........'],
     {'g': GREEN, 'w': DGREEN}),                                  # seats
    (['..oooo..', '.oyyyyo.', 'oyywyyyo', 'oyyyyyyo', 'oyyyyyyo', 'oyyyyyyo', '.oyyyyo.', '..oooo..'],
     {'o': ORANGE, 'y': YELLOW, 'w': WHITE}),                     # revenue
    (['.l.l....', '..l.l...', 'wwwwww..', 'wbbbbwww', 'wbbbbw.w', 'wbbbbwww', '.wwww...', 'gggggg..'],
     {'l': LGREY, 'w': WHITE, 'b': BROWN, 'g': MGREY}),           # coffee
    (['..hh....', '..ss....', 'wwwwwwww', 'wllllllw', 'w..ll..w', 'w..ll..w', 'w......w', '........'],
     {'h': BROWN, 's': SKIN, 'w': WOOD, 'l': LWOOD}),             # desks
    (['g......g', 'gwwwwwwg', 'g......g', 'gwwwwwwg', 'g......g', 'gwwwwwwg', 'g......g', 'gwwwwwwg'],
     {'g': DGREY, 'w': WOOD}),                                    # line 2 (rails)
    (['rwrwrwrw', 'rwrwrwrw', 'llllllll', 'lyy..ppl', 'lyy..ppl', 'llllllll', 'l......l', 'l......l'],
     {'r': RED, 'w': WHITE, 'l': LWOOD, 'y': YELLOW, 'p': PINK}),  # kiosk
    (['.p..y...', 'ppp.yyy.', '.p.g.y..', '...g..g.', '.g.g.g..', '..ggg...', '.oooooo.', '..oooo..'],
     {'p': PINK, 'y': YELLOW, 'g': GREEN, 'o': ORANGE}),          # decor (flowers)
    (['..kkkk..', '.kwwwwk.', 'kwwkwwwk', 'kwwkwwwk', 'kwwwkkwk', 'kwwwwwwk', '.kwwwwk.', '..kkkk..'],
     {'k': NAVY, 'w': WHITE}),                                    # signs (clock)
    (['..rrr...', '.rrwrr..', '.rwwwr..', '.rrwrr..', '..rrr...', '...r....', '...r....', '..ggg...'],
     {'r': RED, 'w': WHITE, 'g': DGREY}),                         # next city
]


# V0.4b: 16 x 16 icons for the menus
ICONS16 = [
    (['......kkkk......', '....kkwwwwkk....', '...kwwwrwwwwk...', '..kwwwwrwwwwwk..', '.kwwwwwrwwwwwwk.',
      '.kwwwwwrwwwwwwk.', 'kwwwwwwrwwwwwwwk', 'kwwwwwwrrrrrwwwk', 'kwwwwwwwwwwwwwwk', 'kwwwwwwwwwwwwwwk',
      '.kwwwwwwwwwwwwk.', '.kwwwwwwwwwwwwk.', '..kwwwwwwwwwwk..', '...kwwwwwwwwk...', '....kkwwwwkk....',
      '......kkkk......'], {'k': NAVY, 'w': WHITE, 'r': RED}),                     # 0 speed (a clock)
    (['.....oooooo.....', '...ooyyyyyyoo...', '..oyyyywwyyyyo..', '.oyyyyowwoyyyyo.', '.oyyyoyyyyoyyyo.',
      'oyyyyoyyyyyyyyyo', 'oyyyyyooyyyyyyyo', 'oyyyyyyyooyyyyyo', 'oyyyyyyyyyoyyyyo', 'oyyyyoyyyyoyyyyo',
      '.oyyyyooooyyyyo.', '.oyyyyyoowyyyyo.', '..oyyyyyyyyyyo..', '...ooyyyyyyoo...', '.....oooooo.....',
      '................'], {'o': ORANGE, 'y': YELLOW, 'w': WHITE}),               # 1 coins (income)
    (['......wwww......', '.....wbbbbw.....', '......wbbw......', '....ooooooooo...', '...oyyyyyyyyyo..',
      '..oyyyyowyyyyyo.', '.oyyyyowwoyyyyyo', '.oyyyyoyyyyyyyyo', '.oyyyyyooyyyyyyo', '.oyyyyyyyoyyyyyo',
      '.oyyyyoyyyoyyyyo', '.oyyyyyoooyyyyyo', '..oyyyyyyyyyyyo.', '...ooooooooooo..', '................',
      '................'], {'w': WOOD, 'b': BROWN, 'o': ORANGE, 'y': YELLOW}),    # 2 coin pack (a bag)
    (['................', '................', 'oooooooooooooooo', 'oyyyyyyyyyyyyyyo', 'oyyoooyyyyyyyyyo',
      'oyyoyyyyywyyyyyo', 'oyyoyoyyywyyyyyo', 'oyyoooyyywyyyyyo', 'oyyyyyyyywyyyyyo', 'oyyyyyyyyyyyyyyo',
      'oywywywywywywyyo', 'oyyyyyyyyyyyyyyo', 'oooooooooooooooo', '................', '................',
      '................'], {'o': ORANGE, 'y': YELLOW, 'w': WHITE}),               # 3 golden ticket
    (['.......pp.......', '......pppp......', '.....ppwwpp.....', '....ppwwpppp....', '...pppppppppp...',
      '..pppppppppppp..', '.pppppppppppppp.', 'pppppppppppppppp', '.pppppppppppppp.', '..pppppppppppp..',
      '...pppppppppp...', '....pppppppp....', '.....pppppp.....', '......pppp......', '.......pp.......',
      '................'], {'p': PURPLE, 'w': PINK}),                              # 4 gem
    (['.....bbbbbb.....', '....bbbbbbbb....', '...yyyyyyyyyy...', '....ssssssss....', '....swssswss....',
      '....ssssssss....', '.....ssrrss.....', '......ssss......', '...bbbbbbbbbb...', '..bbbbbybbbbbb..',
      '..bbbbbbbbbbbb..', '..bbbbbybbbbbb..', '..ss.bbbbbb.ss..', '.....bb..bb.....', '.....kk..kk.....',
      '................'], {'b': BLUE, 'y': YELLOW, 's': SKIN, 'w': INK, 'r': RED, 'k': INK}),   # 5 porter
    (['....hhhhhhhh....', '...hhhhhhhhhh...', '...hssssssssh...', '...sswsssswss...', '....ssssssss....',
      '....sssrrsss....', '.....ssssss.....', '...wwwwwwwwww...', '..wwwwwrrwwwww..', '..wwwwwrrwwwww..',
      '..wwwwwwwwwwww..', 'llllllllllllllll', 'lwwwwwwwwwwwwwwl', 'llllllllllllllll', '................',
      '................'], {'h': BROWN, 's': SKIN, 'w': WHITE, 'r': RED, 'l': WOOD}),           # 6 clerk
    (['...nnnnnnnnnn...', '..nnnnnnnnnnnn..', '...yyyyyyyyyy...', '....ssssssss....', '....swssswss....',
      '....ssssssss....', '.....ssssss.....', '...nnnnnnnnnn...', '..nnnynnnnynnn..', '..nnnnnnnnnnnn..',
      '..nnnynnnnynnn..', '..ssnnnnnnnnss..', '....nnnnnnnn....', '....nn....nn....', '....kk....kk....',
      '................'], {'n': NAVY, 'y': YELLOW, 's': SKIN, 'w': INK, 'k': INK}),           # 7 conductor
    (['.....rrrrrr.....', '....rrrrrrrr....', '..yyyyyyyyyyyy..', '....ssssssss....', '....swssswss....',
      '....ssssssss....', '....kssssssk....', '.....kkkkkk.....', '...rrrrrrrrrr...', '..rrryrrrryrrr..',
      '..rrrrrrrrrrrr..', '..rrryyyyyyrrr..', '..ssrrrrrrrrss..', '....rr....rr....', '....kk....kk....',
      '................'], {'r': RED, 'y': YELLOW, 's': SKIN, 'w': INK, 'k': INK}),            # 8 station master
    (['.......yy.......', '.......yy.......', '......yyyy......', '......yyyy......', 'yyyyyyyyyyyyyyyy',
      '.yyyyyyyyyyyyyy.', '..yyyyyyyyyyyy..', '...yyyyyyyyyy...', '....yyyyyyyy....', '....yyyyyyyy....',
      '...yyyyyyyyyy...', '...yyyy..yyyy...', '..yyy......yyy..', '..yy........yy..', '.y............y.',
      '................'], {'y': YELLOW}),                                         # 9 star (a task)
]


def icon_rects(rows, cm):
    rects = []
    for y, row in enumerate(rows):
        x = 0
        while x < len(row):
            ch = row[x]
            if ch in cm:
                x0 = x
                while x < len(row) and row[x] == ch:
                    x += 1
                rects.append((x0, y, x - x0, 1, cm[ch]))
            else:
                x += 1
    return rects


def icons_s():
    o = ['IconTab:\tdc.l\t' + ','.join('Icon%d' % i for i in range(len(ICONS)))]
    for i, (rows, cm) in enumerate(ICONS):
        o.append('Icon%d:\tdc.w\t' % i + ','.join('%d,%d,%d,%d,%d' % r for r in icon_rects(rows, cm)) + ',-1')
    o.append('BigIcons:\tdc.l\t' + ','.join('BigIcon%d' % i for i in range(len(ICONS16))))
    for i, (rows, cm) in enumerate(ICONS16):
        assert all(len(r) == 16 for r in rows) and len(rows) == 16, i
        o.append('BigIcon%d:\tdc.w\t' % i + ','.join('%d,%d,%d,%d,%d' % r for r in icon_rects(rows, cm)) + ',-1')
    return o


def main():
    font_s()
    sprites_s()
    sts = [station(False, k) for k in range(5)]
    st = sts[0]
    sh = sheet()
    tt = title(False)
    ld = title(True)
    prev = station(True, 0)
    prev.png('station.png'); sh.png('sheet.png')
    for k in range(5):
        sts[k].png('station%d.png' % k, PAL[:22] + list(CITYCOL[k]) + PAL[27:]); tt.png('title.png'); ld.png('loading.png')
    with open(os.path.join(B, 'Station.pic'), 'wb') as f:
        f.write(ld.planes())
        for c in PAL:
            f.write(bytes([c >> 8, c & 255]))
    o = ['; generated by tools/make_art.py - do not edit', '\tsection\tgendata,data']
    o.append('Palette:\tdc.w\t' + ','.join('$%03x' % c for c in PAL))
    o.append('CityCols:\tdc.w\t' + ','.join('$%03x' % c for t in CITYCOL for c in t))
    o += icons_s()
    o.append('; V0.4 shop items: x, sheet y, w, h, station y (0 barrier, 1-3 kiosks, 4-8 decor, 9-12 signs)')
    o.append('ShopPatches:')
    for (sx, sy, w, h, fn) in SHOPITEMS:
        o.append('\tdc.w\t%d,%d,%d,%d,%d' % (sx, sy, w, h, SHOPDEST[fn.__name__]))
    o.append('Pow95:\tdc.w\t' + ','.join(str(min(65535, round(65536 * 0.95 ** n))) for n in range(256)))
    # V0.4: the world map of ROUTES
    import make_map
    allowed = [i for i in range(32) if i not in (22, 23, 24, 25, 26)]
    wm, wxy = make_map.render([rgb(c) for c in PAL], allowed)
    wmp = Pic(0)
    wmp.a[:, :] = wm
    wmp.png('worldmap.png')
    o.append('; V0.4 the cities on the world map (x, y): Paris London Berlin Rome Tokyo Ravenmoor')
    o.append('CityMapXY:\tdc.w\t' + ','.join('%d,%d' % (round(wxy[n][0]), round(wxy[n][1]))
                                          for n in ('PARIS', 'LONDON', 'BERLIN', 'ROME', 'TOKYO', 'RAVENMOOR')))
    sizes = []
    o.append('StationPics:\tdc.l\t' + ','.join('StationPic%d' % k for k in range(5)))
    for name, pic in [('TitlePic', tt), ('SheetPic', sh), ('WorldPic', wmp)] + [('StationPic%d' % k, sts[k]) for k in range(5)]:
        pk = lzpack(pic.planes())
        sizes.append('%s %d' % (name, len(pk)))
        o += dcb(name, pk)
        o.append('\teven')
    o.append('\tsection\tcode,code')
    open(os.path.join(ROOT, 'src', 'gen.s'), 'w').write('\n'.join(o) + '\n')
    print('packed:', ', '.join(sizes))


if __name__ == '__main__':
    main()
