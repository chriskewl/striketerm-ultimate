"""StrikeTerm Ultimate - the start-up (loading) screen, SIDAmp's way: a
line for each check and each file, [  OK  ] green, [ WARN ] yellow,
[  --  ] grey, [FAILED] red. For review.
by Chris Kewl

usage: python3 tools/bootmock.py FONT.ttf OUTDIR
"""
import os
import sys

from PIL import ImageFont, Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from c64screen import (sbar, put_code, glyph_bits, quad_chars, screen_code,  # noqa
                       WHITE, YELLOW, DGREY, MGREY, LGREY)
from aboutmock import scr, header

FP = None

GREEN, RED = 5, 2
TAGS = {'ok': ('  OK  ', GREEN), 'warn': (' WARN ', YELLOW), 'no': ('  --  ', DGREY),
        'fail': ('FAILED', RED), 'busy': ('  ─   ', LGREY)}


def big(s, row, text, color, col0, cs=0):
    """twice the C64's size: 8x8 pixels as 4x4 cells of quarter blocks
    (cs 1: the lowercase set, for the v)"""
    q = quad_chars(FP)
    for i, ch in enumerate(text):
        b = glyph_bits(FP, screen_code(ch), cs)
        for cy in range(4):
            for cx in range(4):
                pat = (b[2 * cy][2 * cx], b[2 * cy][2 * cx + 1], b[2 * cy + 1][2 * cx], b[2 * cy + 1][2 * cx + 1])
                code = q[tuple(int(x) for x in pat)]
                if code != 32:
                    put_code(s, row + cy, col0 + 4 * i + cx, code, color)


def logo(s):
    """STU v0.4 in big letters, StrikeTerm Ultimate under it"""
    x = 6                                    # 12 + 2 + 14 = 28 wide, centered
    big(s, 1, 'ST', WHITE, x)
    big(s, 1, 'U', YELLOW, x + 8)
    v = x + 14
    big(s, 1, '.', LGREY, v + 7)             # the dot first: 0 and 4 cover its blank cells
    big(s, 1, 'v', LGREY, v, 1)
    big(s, 1, '0', LGREY, v + 4)
    big(s, 1, '4', LGREY, v + 10)
    s.put(5, 10, 'StrikeTerm', WHITE)
    s.put(5, 21, 'Ultimate', YELLOW)
    s.center(6, 'by Chris Kewl', LGREY)
    s.center(7, 'December 13, 2026', MGREY)


def boot(lines, bottom, color=LGREY):
    s = scr()
    logo(s)
    for i, (tag, text) in enumerate(lines):
        r = 9 + i
        if tag == 'more':                       # a line more: under the text
            s.put(r, 9, text, LGREY)
            continue
        t, c = TAGS[tag]
        s.put(r, 0, '[', WHITE)
        s.put(r, 1, t, c)
        s.put(r, 7, ']', WHITE)
        s.put(r, 9, text, WHITE if tag != 'no' else LGREY)
    s.center(23, bottom, color)
    return s


def c64u_fixed():
    return boot([('ok', 'C64 Ultimate'),
                 ('ok', 'Command interface'),
                 ('ok', 'Network: 192.168.0.177'),
                 ('ok', 'Turbo: Ultimate view'),
                 ('ok', 'REU: 16 MB'),
                 ('ok', 'Folder: /Usb0/st-ultimate'),
                 ('ok', '12 boards (st-ultimate.ini)'),
                 ('ok', 'Help, About (st-ultimate.ovl)')], 'Starting...')


def u2plus():
    return boot([('ok', 'Ultimate II+'),
                 ('ok', 'Command interface'),
                 ('ok', 'Network: 192.168.0.177'),
                 ('no', 'Turbo: none, Standard view'),
                 ('warn', 'No REU: 20 boards, no scroll'),
                 ('ok', 'Folder: /Usb0/st-ultimate'),
                 ('ok', '12 boards (st-ultimate.ini)'),
                 ('fail', 'No st-ultimate.ovl: no Help,'),
                 ('more', 'About')], 'Starting...')


def failing():
    return boot([('ok', 'C64 Ultimate'),
                 ('ok', 'Command interface'),
                 ('fail', 'Network: not connected'),
                 ('more', 'Set it up in the Ultimate menu'),
                 ('more', '(F2), then press a key.')], 'Press Any Key to Check Again', YELLOW)


if __name__ == '__main__':
    fp, out = sys.argv[1], sys.argv[2]
    FP = fp
    font = ImageFont.truetype(fp, 8)
    names = []
    for n, s in (('boot-c64u', c64u_fixed()), ('boot-u2', u2plus()), ('boot-fail', failing())):
        p = os.path.join(out, n + '.png')
        s.render(font, p)
        names.append(p)
    ims = [Image.open(p) for p in names]
    w, h = ims[0].size
    sheet = Image.new('RGB', (w * 3 + 16, h), (40, 40, 40))
    for i, im in enumerate(ims):
        sheet.paste(im, (i * (w + 8), 0))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(os.path.join(out, 'boot.png'))
