"""StrikeTerm Ultimate - render C64 text screens to PNG for mockups.
by Chris Kewl

Uses the SIDAmp C64 Mono font (github.com/chriskewl/sidamp-android,
app/src/main/res/font/c64_mono.ttf). Its private-use glyphs are the C64's
own character sets: U+E000 + screen code is the uppercase/graphics set,
U+E100 + screen code the lowercase/uppercase set. Each character is an
8x8 cell, the screen 40x25 cells (320x200) in a border, scaled up.
Adapted from c64u-2600's tools/c64screen.py.
"""
import re

from PIL import Image
from fontTools.ttLib import TTFont
from fontTools.pens.pointInsidePen import PointInsidePen

# C64 palette (Pepto)
PAL = [(0, 0, 0), (255, 255, 255), (104, 55, 43), (112, 164, 178), (111, 61, 134), (88, 141, 67),
       (53, 40, 121), (184, 199, 111), (111, 79, 37), (67, 57, 0), (154, 103, 89), (68, 68, 68),
       (108, 108, 108), (154, 210, 132), (108, 94, 181), (149, 149, 149)]
(BLACK, WHITE, RED, CYAN, PURPLE, GREEN, BLUE, YELLOW, ORANGE, BROWN, LRED, DGREY, MGREY,
 LGREEN, LBLUE, LGREY) = range(16)

_FONTS = {}


def glyph(fontpath, charset, code):
    """8x8 bitmap of a screen code, read from the font's outlines (100 units a
    pixel, rows from y=700 down to -100): exact, unlike rasterizing at 8 pt"""
    if fontpath not in _FONTS:
        t = TTFont(fontpath)
        _FONTS[fontpath] = (t.getGlyphSet(), t.getBestCmap(), {})
    gs, cmap, cache = _FONTS[fontpath]
    key = (charset, code)
    if key not in cache:
        g = gs[cmap[0xE000 + 0x100 * charset + code]]
        rows = []
        for r in range(8):
            row = []
            for x in range(8):
                pen = PointInsidePen(gs, (50 + 100 * x, 650 - 100 * r))
                g.draw(pen)
                row.append(pen.getResult())
            rows.append(row)
        cache[key] = rows
    return cache[key]


def screen_code(ch, lower):
    """screen code of a character; in the lowercase set a-z are lowercase and
    A-Z uppercase, in the uppercase set both are uppercase"""
    o = ord(ch)
    if ch == '@':
        return 0
    if 'a' <= ch <= 'z':
        return o - 96
    if 'A' <= ch <= 'Z':
        return o if lower else o - 64
    if ch == '[':
        return 27
    if ch == '£':
        return 28
    if ch == ']':
        return 29
    if 32 <= o <= 63:
        return o
    raise ValueError('no screen code for %r' % ch)


class Screen:
    def __init__(self, lower=True, border=BLACK, bg=BLACK):
        self.lower = lower
        self.border, self.bg = border, bg
        self.chars = [32] * 1000
        self.cols = [LGREY] * 1000

    def put(self, row, col, text, color=LGREY, rev=False):
        """text at row/col; {nn} is a raw screen code"""
        i = 0
        while i < len(text):
            if text[i] == '{':
                j = text.index('}', i)
                code = int(text[i + 1:j])
                i = j + 1
            else:
                code = screen_code(text[i], self.lower)
                i += 1
            if rev:
                code |= 0x80
            if 0 <= col < 40:
                self.chars[row * 40 + col] = code
                self.cols[row * 40 + col] = color
            col += 1
        return col

    def runs(self, row, col, parts):
        """several (text, color[, rev]) runs one after another"""
        for p in parts:
            col = self.put(row, col, *p)
        return col

    def fill(self, row, col, n, code, color, rev=False):
        self.put(row, col, ('{%d}' % code) * n, color, rev)

    def center(self, row, text, color=LGREY, rev=False, width=40, left=0):
        n = len(re.sub(r'\{\d+\}', '.', text))
        self.put(row, left + (width - n) // 2, text, color, rev)

    def render(self, fontpath, path, scale=3, bordw=32):
        w, h = 320 + 2 * bordw, 200 + 2 * bordw
        img = Image.new('RGB', (w, h), PAL[self.border])
        px = img.load()
        cs = 1 if self.lower else 0
        for i in range(1000):
            r, c = divmod(i, 40)
            code = self.chars[i]
            bits = glyph(fontpath, cs, code & 0x7f)
            rev = code & 0x80
            fg, bg = PAL[self.cols[i]], PAL[self.bg]
            for y in range(8):
                for x in range(8):
                    on = bits[y][x] != bool(rev)
                    px[bordw + c * 8 + x, bordw + r * 8 + y] = fg if on else bg
        img = img.resize((w * scale, h * scale), Image.NEAREST)
        img.save(path)
