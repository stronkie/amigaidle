#!/usr/bin/env python3
"""make_icon.py - Workbench 1.3 tool icon (52x26, 2 planes) for Stronkie Station Tycoon.
Colours of Workbench 1.3: 0 blue, 1 white, 2 black, 3 orange."""
import sys
from PIL import Image, ImageDraw

HDR = bytes.fromhex(
    'e310000100000000000000000034001b0005000300010000000100000000000000000000000000000000000000000000'
    '030000000000000000008000000080000000000000000000000000002000000000000034001a000200000001030000000000')
W, H = 52, 26

im = Image.new('P', (W, H), 0)
d = ImageDraw.Draw(im)
# a train at a platform with passengers (WB colours: 0 blue, 1 white, 2 black, 3 orange)
d.rectangle([2, 8, 46, 20], fill=1, outline=2)       # the car
d.rectangle([46, 11, 50, 20], fill=1, outline=2)     # the nose
for x in (6, 16, 26, 36):
    d.rectangle([x, 11, x + 6, 15], fill=3, outline=2)   # windows, people on the seats
d.line([2, 18, 50, 18], fill=2)
d.line([0, 23, 51, 23], fill=2)                      # the rails
for x in range(1, 51, 5):
    d.line([x, 22, x + 2, 22], fill=3)
for x in (8, 18, 30, 40):
    d.point([(x, 3), (x + 1, 3), (x, 4), (x + 1, 4)], fill=3)   # passengers waiting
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
hdr = bytearray(HDR)
tail = b''
if len(sys.argv) > 3 and sys.argv[2] == 'project':
    # a project icon: double click starts the default tool (WHDLoad)
    # with these tool types
    tool = sys.argv[3].encode() + b'\0'
    tts = [t.encode() + b'\0' for t in sys.argv[4:]]
    hdr[48] = 4                                  # WBPROJECT
    hdr[50:54] = (1).to_bytes(4, 'big')          # do_DefaultTool (any non-zero)
    hdr[54:58] = (1).to_bytes(4, 'big')          # do_ToolTypes
    hdr[74:78] = (16384).to_bytes(4, 'big')      # stack
    tail += len(tool).to_bytes(4, 'big') + tool
    tail += ((len(tts) + 1) * 4).to_bytes(4, 'big')
    for t in tts:
        tail += len(t).to_bytes(4, 'big') + t
open(sys.argv[1], 'wb').write(bytes(hdr) + bytes(data) + tail)
pal = [0x00, 0x55, 0xaa, 0xff, 0xff, 0xff, 0, 0, 0, 0xff, 0x88, 0]
im.putpalette(pal + [0] * (768 - len(pal)))
im.convert('RGB').resize((W * 4, H * 4 * 2), Image.NEAREST).save(sys.argv[1] + '.png')
