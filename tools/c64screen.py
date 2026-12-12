"""StrikeTerm Ultimate - renders mockups of C64 text screens to PNG.
by Chris Kewl

The shared menu look of sidamp-cbm and c64u-2600: this is c64u-2600's
tools/c64screen.py (its screen helpers only), so all three match.

Uses the SIDAmp C64 Mono font (github.com/chriskewl/sidamp-android,
app/src/main/res/font/c64_mono.ttf), whose private-use glyphs U+E000 +
screen code are the C64's own uppercase character set. Each character is
an 8x8 cell, the screen 40x25 cells (320x200) in a border, scaled up.

"""
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont
from fontTools.ttLib import TTFont
from fontTools.pens.pointInsidePen import PointInsidePen

_GLYPHS = {}


def glyph_bits(fontpath, code):
    """8x8 bitmap of a screen code, read from the font's outlines (100 units
    a pixel, rows from y=700 down to -100): exact, unlike rasterizing at 8 pt"""
    key = (fontpath, code)
    if key not in _GLYPHS:
        if fontpath not in _GLYPHS:
            t = TTFont(fontpath)
            _GLYPHS[fontpath] = (t.getGlyphSet(), t.getBestCmap())
        gs, cmap = _GLYPHS[fontpath]
        gl = gs[cmap[0xE000 + code]]
        rows = []
        for r in range(8):
            row = []
            for x in range(8):
                pen = PointInsidePen(gs, (50 + 100 * x, 650 - 100 * r))
                gl.draw(pen)
                row.append(pen.getResult())
            rows.append(row)
        _GLYPHS[key] = rows
    return _GLYPHS[key]

# C64 palette (Pepto)
PAL = [(0, 0, 0), (255, 255, 255), (104, 55, 43), (112, 164, 178), (111, 61, 134), (88, 141, 67),
       (53, 40, 121), (184, 199, 111), (111, 79, 37), (67, 57, 0), (154, 103, 89), (68, 68, 68),
       (108, 108, 108), (154, 210, 132), (108, 94, 181), (149, 149, 149)]
BLACK, WHITE, CYAN, YELLOW, DGREY, MGREY, LGREY = 0, 1, 3, 7, 11, 12, 15
SCALE, BORDER = 3, 32


def screen_code(ch):
    o = ord(ch)
    if ch == '@':
        return 0
    if 'A' <= ch <= 'Z':
        return o - 64
    if 'a' <= ch <= 'z':
        return o - 96
    if ch == '[':
        return 27
    if ch == '£':
        return 28
    if ch == ']':
        return 29
    if ch == '↑':
        return 30
    if ch == '←':
        return 31
    if ch == '♥':
        return 0x53                              # PETSCII heart: favorites
    if 32 <= o <= 63:
        return o
    return 32


def put_code(s, row, col, code, fg, bg=None):
    s.cells[row + 3][col] = (code, fg, bg)


class Screen:
    def __init__(self, border=BLACK, bg=BLACK):
        self.cells = [[(32, LGREY, None) for _ in range(40)] for _ in range(31)]   # rows -3..27: borders too
        self.border, self.bg = border, bg
        self.pic = None                          # (PIL 'L' image of C64 color numbers, x, y)
        self.wide = []                           # engine text: (y, [(text, color)]), y in pixels
        self.dots = []                           # small sprites: (x, y, w, h, color) in pixels

    def put(self, row, col, text, fg=LGREY, bg=None):
        for i, ch in enumerate(text):
            if 0 <= col + i < 40:
                self.cells[row + 3][col + i] = (screen_code(ch), fg, bg)

    def center(self, row, text, fg=LGREY, bg=None):
        self.put(row, (40 - len(text)) // 2, text, fg, bg)

    def bar(self, row, text='', fg=BLACK, bg=MGREY):
        self.put(row, 0, ' ' * 40, fg, bg)
        if text:
            self.center(row, text, fg, bg)

    def render(self, font, path):
        w, h = 320 + 2 * BORDER, 200 + 2 * BORDER
        im = Image.new('RGB', (w, h), PAL[self.border])
        d = ImageDraw.Draw(im)
        d.fontmode = '1'                         # no smoothing: real pixels
        d.rectangle([BORDER, BORDER, BORDER + 319, BORDER + 199], fill=PAL[self.bg])
        if self.pic:                             # a picture under the text
            src, px, py = self.pic
            rgb = Image.new('RGB', src.size)
            rgb.putdata([PAL[v] for v in src.get_flattened_data()])
            im.paste(rgb, (BORDER + px, BORDER + py))
        for y0, parts in self.wide:              # the engine's own text: double-wide pixels,
            n = sum(len(t) for t, _ in parts)    # 20 characters across, under the picture
            x0 = BORDER + (320 - 16 * n) // 2
            for t, colr in parts:
                for ch in t:
                    bits = glyph_bits(font.path, screen_code(ch))
                    for gy in range(8):
                        for gx in range(8):
                            if bits[gy][gx]:
                                for dx in (0, 1):
                                    im.putpixel((x0 + 2 * gx + dx, BORDER + y0 + gy), PAL[colr])
                    x0 += 16
        for r in range(-3, 28):                  # rows outside 0-24 are drawn in the border
            for c in range(40):
                code, fg, bg = self.cells[r + 3][c]
                x, y = BORDER + c * 8, BORDER + r * 8
                if bg is not None:
                    d.rectangle([x, y, x + 7, y + 7], fill=PAL[bg])
                if code != 32:
                    bits = glyph_bits(font.path, code)
                    for gy in range(8):
                        for gx in range(8):
                            if bits[gy][gx]:
                                im.putpixel((x + gx, y + gy), PAL[fg])
        for x, y, dw, dh, colr in self.dots:     # (sprites: over the text)
            d.rectangle([BORDER + x, BORDER + y, BORDER + x + dw - 1, BORDER + y + dh - 1], fill=PAL[colr])
        im.resize((w * SCALE, h * SCALE), Image.NEAREST).save(path)


def fkeys(s, top, bottom, starts=(0, 11, 22), off=()):
    """two rows of F keys in four columns; the last column right-justified to
    the screen's edge, the others left-justified at even spacing"""
    for row, items in ((23, top), (24, bottom)):
        for i, (k, word) in enumerate(items):
            if not k:
                continue                                  # unused key: left blank
            text = f'{k} {word}'
            col = starts[i] if i < 3 else 40 - len(text)
            if k in off:                                  # not available: dark grey (as SIDAmp)
                s.put(row, col, k, BLACK, DGREY)
                s.put(row, col + len(k) + 1, word, DGREY)
                continue
            s.put(row, col, k, BLACK, CYAN)               # SIDAmp: key in reverse cyan
            s.put(row, col + len(k) + 1, word, LGREY)


def keys(s, row, items, width=10):
    """F-key line in columns: key names medium grey, words light grey"""
    for i, (k, word) in enumerate(items):
        col = i * width
        s.put(row, col, k, MGREY)
        s.put(row, col + len(k) + 1, word, LGREY)


def box(s, top, left, height, width, color=MGREY):
    """rounded PETSCII frame"""
    right, bottom = left + width - 1, top + height - 1
    put_code(s, top, left, 0x55, color)          # rounded corners
    put_code(s, top, right, 0x49, color)
    put_code(s, bottom, left, 0x4A, color)
    put_code(s, bottom, right, 0x4B, color)
    for c in range(left + 1, right):
        put_code(s, top, c, 0x40, color)         # horizontal line
        put_code(s, bottom, c, 0x40, color)
    for r in range(top + 1, bottom):
        put_code(s, r, left, 0x5D, color)        # vertical line
        put_code(s, r, right, 0x5D, color)


ROLE = {'TITLE': WHITE, 'ALERT': YELLOW, 'INFO': 14, 'WARN': 10, 'PLAIN': LGREY}


def sbar(s, row, items):
    """a SIDAmp bar (sidamp-cbm build_screen.py bar2): horizontal line in
    columns 1-38, labels reversed in their role color with a space each side
    (one centered; two left/right; three left/center/right), the line lit
    light grey within 2 characters of a label, medium grey within 4"""
    for c in range(40):
        s.cells[row + 3][c] = (32, LGREY, None)
    w = [len(t) + 2 for t, _ in items]
    n = len(items)
    pos = [(40 - w[0]) // 2] if n == 1 else ([3, 37 - w[1]] if n == 2 else [3, (40 - w[1]) // 2, 37 - w[2]])
    lv = [0] * 40
    for (t, role), p, wd in zip(items, pos, w):
        for d in (1, 2, 3, 4):
            for x in (p - d, p + wd - 1 + d):
                if 1 <= x <= 38:
                    lv[x] = max(lv[x], 2 if d <= 2 else 1)
    for c in range(1, 39):
        put_code(s, row, c, 0x40, (DGREY, MGREY, LGREY)[lv[c]])
    for (t, role), p in zip(items, pos):
        s.put(row, p, ' ' + t + ' ', BLACK, ROLE[role])     # reverse video



def dialog(s, title, text, choices, sel=0, top=9):
    """sidamp-cbm's pop-up (build_xplus.py QUIT TO BASIC): a 32-wide square
    box, the title reversed in the top line, a message, then the choices;
    left/right moves the reversed cursor, RETURN picks"""
    left, w = 4, 30
    for r in range(top - 1, top + 7):                     # a black margin all round, so it stands out
        s.put(r, left - 1, ' ' * (w + 4), LGREY, BLACK)   # solid black, even over a picture
    put_code(s, top, left, 0x70, LGREY, BLACK)
    put_code(s, top, left + w + 1, 0x6E, LGREY, BLACK)
    put_code(s, top + 5, left, 0x6D, LGREY, BLACK)
    put_code(s, top + 5, left + w + 1, 0x7D, LGREY, BLACK)
    for c in range(1, w + 1):
        put_code(s, top, left + c, 0x40, LGREY, BLACK)
        put_code(s, top + 5, left + c, 0x40, LGREY, BLACK)
    for r in range(1, 5):
        put_code(s, top + r, left, 0x5D, LGREY, BLACK)
        put_code(s, top + r, left + w + 1, 0x5D, LGREY, BLACK)
        s.put(top + r, left + 1, ' ' * w, LGREY, BLACK)   # the box hides what's under it
    t = ' ' + title + ' '
    s.put(top, left + 1 + (w - len(t)) // 2, t, BLACK, WHITE)
    s.put(top + 2, left + 1 + (w - len(text)) // 2, text, WHITE, BLACK)
    if len(choices) == 2:                                 # sidamp-cbm: NO at 8, YES at 18
        slots = [left + 1 + 9, left + 1 + 19]
    else:
        slots = [left + 1 + 5 + 10 * i for i in range(len(choices))]
    for i, (ch, x) in enumerate(zip(choices, slots)):
        lab = ' ' + ch + ' '
        if i == sel:
            s.put(top + 4, x - len(lab) // 2, lab, BLACK, WHITE)
        else:
            s.put(top + 4, x - len(lab) // 2, lab, LGREY, BLACK)



_QUAD = {}


def quad_chars(fontpath):
    """2x2-pixel patterns -> screen code, from the font itself (codes 0-255,
    so the reversed ones count too)"""
    if fontpath not in _QUAD:
        m = {}
        for code in range(256):
            b = glyph_bits(fontpath, code)
            q = []
            for qy in (0, 4):
                for qx in (0, 4):
                    v = {b[y][x] for y in range(qy, qy + 4) for x in range(qx, qx + 4)}
                    q.append(v.pop() if len(v) == 1 else None)
            if None not in q:
                m.setdefault(tuple(int(x) for x in q), code)
        _QUAD[fontpath] = m
    return _QUAD[fontpath]


def big_text(s, fontpath, row, text, colors, col0=None):
    """text at twice the C64's size: each letter's 8x8 pixels become 4x4
    cells of quarter-block characters (the C64 font itself, so no new art).
    colors: one per cell row (4)"""
    q = quad_chars(fontpath)
    if col0 is None:
        col0 = (40 - 4 * len(text)) // 2
    for i, ch in enumerate(text):
        b = glyph_bits(fontpath, screen_code(ch))
        for cy in range(4):
            for cx in range(4):
                pat = (b[2 * cy][2 * cx], b[2 * cy][2 * cx + 1], b[2 * cy + 1][2 * cx], b[2 * cy + 1][2 * cx + 1])
                code = q[tuple(int(x) for x in pat)]
                if code != 32:
                    put_code(s, row + cy, col0 + 4 * i + cx, code, colors[cy])


def qr_cells(s, fontpath, row, col, url, color=WHITE, error='m', bq=2):
    """sidamp-cbm's About QR code (build_help.py): light modules drawn in
    quarter blocks, two modules a character, with a quiet zone"""
    import segno
    m = [list(r) for r in segno.make(url, error=error, boost_error=False, micro=False).matrix]
    n = len(m) + 2 * bq + 1
    light = [[0] * n for _ in range(n)]
    for y in range(1, n):
        for x in range(1, n):
            light[y][x] = 1
    for y, r in enumerate(m):
        for x, v in enumerate(r):
            light[y + bq + 1][x + bq + 1] = 0 if v else 1
    q = quad_chars(fontpath)
    for r in range(n // 2):
        for c in range(n // 2):
            code = q[(light[2 * r][2 * c], light[2 * r][2 * c + 1], light[2 * r + 1][2 * c], light[2 * r + 1][2 * c + 1])]
            put_code(s, row + r, col + c, code, color)
    return n // 2


