#!/usr/bin/env python3
"""make_hd_icons.py - Workbench 1.3 icons for the hard disk installer:
build/Install-HD.info (a tool) and build/drawer.info (the drawer the
installer makes).  Colours of Workbench 1.3: 0 blue, 1 white, 2 black,
3 orange.  52 x 26, 2 planes, like tools/make_icon.py."""
import os
import sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HDR = bytes.fromhex(
    'e310000100000000000000000034001b0005000300010000000100000000000000000000000000000000000000000000'
    '030000000000000000008000000080000000000000000000000000002000000000000034001a000200000001030000000000')
W, H = 52, 26


def ghost(d, cx, cy, r):
    """(a small computer monitor, where Ghost Zappers had a ghost)"""
    d.rectangle([cx - r, cy - r, cx + r, cy + r - 2], fill=1, outline=2)
    d.rectangle([cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 4], fill=2)
    d.rectangle([cx - 2, cy + r - 1, cx + 2, cy + r], fill=2)


def planes(im):
    data = bytearray()
    for p in range(2):
        for y in range(H):
            for wd in range(4):
                v = 0
                for b in range(16):
                    x = wd * 16 + b
                    if x < W and (im.getpixel((x, y)) >> p) & 1:
                        v |= 0x8000 >> b
                data += v.to_bytes(2, 'big')
    return bytes(data)


def save(name, im, kind):
    hdr = bytearray(HDR)
    obj, img = hdr[:78], hdr[78:]
    extra = b''
    if kind == 'tool':
        obj[48] = 3                                     # WBTOOL
        obj[74:78] = (4096).to_bytes(4, 'big')          # stack
    else:
        obj[48] = 2                                     # WBDRAWER
        obj[66:70] = (1).to_bytes(4, 'big')             # do_DrawerData
        nw = bytearray(48)                              # the NewWindow of the drawer
        nw[0:2] = (60).to_bytes(2, 'big')
        nw[2:4] = (30).to_bytes(2, 'big')
        nw[4:6] = (400).to_bytes(2, 'big')
        nw[6:8] = (110).to_bytes(2, 'big')
        nw[8] = nw[9] = 255
        nw[38:40] = (90).to_bytes(2, 'big')             # min / max size
        nw[40:42] = (40).to_bytes(2, 'big')
        nw[42:44] = (640).to_bytes(2, 'big')
        nw[44:46] = (256).to_bytes(2, 'big')
        nw[46:48] = (1).to_bytes(2, 'big')              # WBENCHSCREEN
        extra = bytes(nw) + bytes(8)                    # + dd_CurrentX, dd_CurrentY
    open(os.path.join(ROOT, 'build', name), 'wb').write(bytes(obj) + extra + bytes(img) + planes(im))
    pal = [0x00, 0x55, 0xaa, 0xff, 0xff, 0xff, 0, 0, 0, 0xff, 0x88, 0]
    im.putpalette(pal + [0] * (768 - len(pal)))
    im.convert('RGB').resize((W * 4, H * 8), Image.NEAREST).save(os.path.join(ROOT, 'build', name + '.png'))


# the installer: a hard disk with an arrow going in, and a ghost
im = Image.new('P', (W, H), 0)
d = ImageDraw.Draw(im)
d.rectangle([4, 14, 40, 24], fill=2)
d.rectangle([5, 15, 39, 22], fill=1)
d.rectangle([30, 18, 35, 19], fill=3)                   # the light
d.line([8, 21, 24, 21], fill=2)
d.rectangle([17, 3, 21, 9], fill=3)                     # the arrow
d.polygon([(13, 9), (25, 9), (19, 14)], fill=3)
d.line([(13, 9), (19, 14), (25, 9)], fill=2)
ghost(d, 44, 7, 6)
save('Install-HD.info', im, 'tool')

# the drawer: a drawer with a ghost peeking out
im = Image.new('P', (W, H), 0)
d = ImageDraw.Draw(im)
d.rectangle([6, 8, 42, 25], fill=2)
d.rectangle([7, 9, 41, 24], fill=3)
d.rectangle([7, 9, 41, 12], fill=1)
d.rectangle([19, 16, 29, 18], fill=2)                   # the handle
ghost(d, 24, 5, 5)
d.rectangle([7, 9, 41, 12], fill=1)
d.line([6, 8, 42, 8], fill=2)
save('drawer.info', im, 'drawer')
print('icons: build/Install-HD.info, build/drawer.info')
