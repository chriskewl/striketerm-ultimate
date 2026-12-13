"""StrikeTerm Ultimate - font and 80-column screen mockups.
by Chris Kewl

usage: python3 tools/fontmockups.py FONT.ttf [OUTDIR]
FONT is the SIDAmp C64 Mono font (for the C64 ROM shapes). Writes PNGs.
The full frame is 384 x 256 (the C64U picture, borders included).
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fonts  # noqa

PEPTO = [(0, 0, 0), (255, 255, 255), (104, 55, 43), (112, 164, 178), (111, 61, 134), (88, 141, 67),
         (53, 40, 121), (184, 199, 111), (111, 79, 37), (67, 57, 0), (154, 103, 89), (68, 68, 68),
         (108, 108, 108), (154, 210, 132), (108, 94, 181), (149, 149, 149)]
# ANSI's 16 colors (the usual PC values): what an ANSI palette on the C64U would hold
VGA = [(0, 0, 0), (170, 0, 0), (0, 170, 0), (170, 85, 0), (0, 0, 170), (170, 0, 170), (0, 170, 170),
       (170, 170, 170), (85, 85, 85), (255, 85, 85), (85, 255, 85), (255, 255, 85), (85, 85, 255),
       (255, 85, 255), (85, 255, 255), (255, 255, 255)]
ANSI_TO_C64 = [0, 2, 5, 8, 6, 4, 3, 15, 11, 10, 13, 7, 14, 4, 3, 1]
SCALE = 3


class Grid:
    """a text screen: per cell a glyph code, foreground and background (ANSI colors 0-15)"""
    def __init__(self, cols, rows):
        self.cols, self.rows = cols, rows
        self.code = [[32] * cols for _ in range(rows)]
        self.fg = [[7] * cols for _ in range(rows)]
        self.bg = [[0] * cols for _ in range(rows)]

    def put(self, r, c, text, fg=7, bg=0):
        """text: str (CP437 for ANSI: chars < 256 used as codes) or list of codes"""
        for i, ch in enumerate(text):
            code = ch if isinstance(ch, int) else ord(ch)
            if 0 <= c + i < self.cols and 0 <= r < self.rows:
                self.code[r][c + i] = code
                self.fg[r][c + i] = fg
                self.bg[r][c + i] = bg
        return c + len(text)

    def runs(self, r, c, parts):
        for p in parts:
            c = self.put(r, c, *p)
        return c


def frame(grid, glyph, widths, ch, pal, x0, y0, border=(0, 0, 0)):
    """draw a grid into the 384 x 256 frame; widths: pixel width of each column"""
    im = Image.new('RGB', (384, 256), border)
    px = im.load()
    y = y0
    for r in range(grid.rows):
        x = x0
        for c in range(grid.cols):
            w = widths[c]
            g = glyph(grid.code[r][c], w, ch)
            fg, bg = pal[grid.fg[r][c]], pal[grid.bg[r][c]]
            for yy in range(ch):
                for xx in range(w):
                    on = g is not None and xx < len(g[0]) and yy < len(g) and g[yy][xx]
                    if 0 <= x + xx < 384 and 0 <= y + yy < 256:
                        px[x + xx, y + yy] = fg if on else bg
            x += w
        y += ch
    return im


def save(im, path):
    im.resize((im.width * SCALE, im.height * SCALE), Image.NEAREST).save(path)


# ---------------------------------------------------------------- sample screens
B = {k: v for k, v in (('tl', 0xC9), ('tr', 0xBB), ('bl', 0xC8), ('br', 0xBC), ('h', 0xCD), ('v', 0xBA),
                       ('lt', 0xCC), ('rt', 0xB9), ('stl', 0xDA), ('str', 0xBF), ('sbl', 0xC0),
                       ('sbr', 0xD9), ('sh', 0xC4), ('sv', 0xB3))}


def ansi_board(cols):
    """an ANSI board's main menu (made up), cols = 80 or 40"""
    g = Grid(cols, 25)
    w = cols
    g.put(0, 0, [B['tl']] + [B['h']] * (w - 2) + [B['tr']], 9)
    for r in range(1, 6):
        g.put(r, 0, [B['v']], 9)
        g.put(r, w - 1, [B['v']], 9)
    g.put(6, 0, [B['bl']] + [B['h']] * (w - 2) + [B['br']], 9)
    shade = [0xB0, 0xB1, 0xB2, 0xDB]
    name = ' THE EXAMPLE BBS ' if w == 80 else ' EXAMPLE BBS '
    left = (w - len(name) - 8) // 2
    g.put(2, left, shade, 4)
    g.put(2, left + 4, name, 15, 4)
    g.put(2, left + 4 + len(name), shade[::-1], 4)
    sub = 'Running on a Commodore 64 Ultimate, est. 2026' if w == 80 else 'Running on a C64 Ultimate'
    g.put(4, (w - len(sub)) // 2, sub, 11)
    menu = [('M', 'Message Areas'), ('F', 'File Areas'), ('B', 'Bulletins'), ('C', 'Chat with Sysop'),
            ('W', "Who's Online"), ('D', 'Door Games'), ('U', 'Your Settings'), ('G', 'Goodbye')]
    half = 4
    for i, (k, label) in enumerate(menu):
        r = 8 + (i % half) * 2 if w == 80 else 8 + i
        c = (6 if i < half else 44) if w == 80 else 3
        g.runs(r, c, [('[', 8), (k, 14), (']', 8), (' ' + label, 7)])
    if w == 80:
        top = 16
        g.put(top, 4, [B['stl']] + [B['sh']] * 70 + [B['str']], 8)
        g.put(top, 6, ' Last Callers ', 13)
        rows = [('Chris Kewl', 'Texas', '4:51pm', 'C64U'), ('Retro Rick', 'Ohio', '4:12pm', 'PC'),
                ('PETSCII Pat', 'Ontario', '3:58pm', 'C128')]
        for i, (n, frm, t, sysm) in enumerate(rows):
            r = top + 1 + i
            g.put(r, 4, [B['sv']], 8)
            g.runs(r, 7, [(n.ljust(20), 15), (frm.ljust(14), 3), (t.ljust(10), 7), (sysm, 10)])
            g.put(r, 75, [B['sv']], 8)
        g.put(top + 4, 4, [B['sbl']] + [B['sh']] * 70 + [B['sbr']], 8)
        g.runs(23, 2, [('Main Menu', 14), (' [', 8), ('42 min left', 15), (']', 8), (' Command: ', 7)])
        g.put(23, 37, [0xDB], 7)
    else:
        g.runs(18, 1, [('[', 8), ('42 min', 15), (']', 8), (' Command: ', 7)])
        g.put(18, 18, [0xDB], 7)
    return g


def c64_board():
    """a C64 board at 80 columns (made up), lowercase-set screen codes;
    colors here are C64 color numbers"""
    g = Grid(80, 25)
    sc = lambda t: [fonts.ascii_to_screen_lower(c) for c in t]
    g.put(0, 0, [112] + [64] * 78 + [110], 14)
    for r in range(1, 4):
        g.put(r, 0, [93], 14)
        g.put(r, 79, [93], 14)
    g.put(4, 0, [109] + [64] * 78 + [125], 14)
    title = sc(' The Example 64 BBS ')
    g.put(2, 30, [c | 0x80 for c in title], 7)
    g.put(2, 26, [102, 102, 102], 11)
    g.put(2, 51, [102, 102, 102], 11)
    items = [('M', 'Message Bases', 'P', 'PETSCII Art Gallery'), ('F', 'File Library', 'S', 'Sid Tune Jukebox'),
             ('E', 'E-Mail', 'V', 'Voting Booth'), ('W', "Who's Online", 'G', 'Goodbye')]
    for i, (k1, l1, k2, l2) in enumerate(items):
        r = 7 + i * 2
        for c, k, l in ((8, k1, l1), (46, k2, l2)):
            g.put(r, c, sc(k), 1)
            g.put(r, c + 1, [93], 12)
            g.put(r, c + 3, sc(l), 3)
    g.put(16, 6, [64] * 68, 11)
    g.put(17, 8, sc('Today: 37 calls, 12 new files, 3 new messages for you.'), 15)
    g.put(19, 8, sc('Your choice, Chris: '), 7)
    g.put(19, 28, [160], 7)
    return g


C64_PAL = PEPTO


def c64_frame(g, cw_list, ch, x0, y0, rom):
    def glyph(code, w, h):
        return fonts.c64_narrow(rom, code, w, h, top=1 if h >= 10 else 0)
    return frame(g, glyph, cw_list, ch, C64_PAL, x0, y0)


def ansi_glyph_narrow(code, w, h):
    top = 1 if h >= 10 else 0
    if w == 5:                                            # wide cell: graphics fill it, letters get a gap
        gr = fonts.cp437_graphic(code, 5, h)
        if gr is not None:
            return gr
        g4 = fonts.ansi_narrow(code, 4, h, top)
        return None if g4 is None else [[0] + row for row in g4]
    return fonts.ansi_narrow(code, w, h, top)


def font_sheet(glyph, cw, ch, title_pal=(170, 170, 170)):
    """16 x 16 table of all 256 codes; codes not drawn yet show as a dim box"""
    pad = 3
    cellw, cellh = cw + pad, ch + pad
    im = Image.new('RGB', (16 * cellw + pad, 16 * cellh + pad), (0, 0, 0))
    px = im.load()
    for code in range(256):
        g = glyph(code)
        x0, y0 = pad + (code % 16) * cellw, pad + (code // 16) * cellh
        for y in range(ch):
            for x in range(cw):
                if g is None:
                    on = x in (0, cw - 1) or y in (0, ch - 1)
                    px[x0 + x, y0 + y] = (40, 40, 40) if on else (0, 0, 0)
                else:
                    px[x0 + x, y0 + y] = (255, 255, 255) if g[y][x] else (25, 25, 60)
    return im


def strip(im, y0, parts, bg):
    """the status strip: micro-font text in the 6 lines under the board's
    25 rows; parts = [(text, rgb)], laid out left to right, 4 pixels a char"""
    px = im.load()
    for y in range(y0, 256):
        for x in range(384):
            px[x, y] = bg
    x = 2
    for text, colr in parts:
        for ch in text:
            for gy, row in enumerate(fonts.micro_bits(ch)):
                for gx, b in enumerate(row):
                    if b and x + gx < 384:
                        px[x + gx, y0 + 1 + gy] = colr
            x += 4
    return im


def lost_dialog(g):
    """CONNECTION LOST: drawn over the board's screen (kept underneath)"""
    w, h, left, top = 48, 7, 16, 8
    g.put(top, left, [0xC9] + [0xCD] * (w - 2) + [0xBB], 15, 1)
    for r in range(top + 1, top + h - 1):
        g.put(r, left, [0xBA] + [32] * (w - 2) + [0xBA], 15, 1)
    g.put(top + h - 1, left, [0xC8] + [0xCD] * (w - 2) + [0xBC], 15, 1)
    t = ' CONNECTION LOST '
    g.put(top, left + (w - len(t)) // 2, t, 1, 15)
    g.put(top + 2, left + 5, 'The Example BBS hung up after 0:12:40', 15, 1)
    g.runs(top + 4, left + 5, [(' Redial ', 1, 15), ('   ', 7, 1), (' Stay here ', 15, 1), ('   ', 7, 1),
                                (' Board list ', 15, 1)])
    return g


def c64_board40():
    """a C64 board's main menu at 40x25 (made up): lowercase-set screen codes,
    C64 colors"""
    g = Grid(40, 25)
    sc = lambda t: [fonts.ascii_to_screen_lower(c) for c in t]
    g.put(0, 0, [112] + [64] * 38 + [110], 14)
    for r in range(1, 4):
        g.put(r, 0, [93], 14)
        g.put(r, 39, [93], 14)
    g.put(4, 0, [109] + [64] * 38 + [125], 14)
    t = sc(' The Example 64 BBS ')
    g.put(2, 10, [c | 0x80 for c in t], 7)
    items = [('M', 'Message Bases'), ('F', 'File Library'), ('P', 'PETSCII Art Gallery'),
             ('S', 'Sid Tune Jukebox'), ('E', 'E-Mail'), ('V', 'Voting Booth'), ('W', "Who's Online"),
             ('G', 'Goodbye')]
    for i, (k, l) in enumerate(items):
        r = 6 + i * 2
        g.put(r, 6, sc(k), 1)
        g.put(r, 7, [93], 12)
        g.put(r, 9, sc(l), 3)
    g.put(22, 2, sc('Today: 37 calls, 12 new files.'), 15)
    g.put(24, 2, sc('Your choice, Chris: '), 7)
    g.put(24, 22, [160], 7)
    return g


def border_text(im, rom, y, x, text, colr, cs=0, rev=False, bg=None):
    """8x8 C64 characters drawn anywhere in the frame (borders too);
    cs 0 = uppercase set"""
    px = im.load()
    for i, ch in enumerate(text):
        o = ord(ch)
        set_ = cs
        if ch == '@':
            code = 0
        elif 'A' <= ch <= 'Z':                   # StrikeTerm's mixed-case font: letters
            code, set_ = o, 1                    # from the lowercase set
        elif 'a' <= ch <= 'z':
            code, set_ = o - 96, 1
        elif ch == '\u2190':
            code = 31
        else:
            code = o if 32 <= o < 64 else 32
        bits = rom.bits(set_, code)
        for yy in range(8):
            for xx in range(8):
                on = bool(bits[yy][xx]) != rev
                X, Y = x + i * 8 + xx, y + yy
                if 0 <= X < 384 and 0 <= Y < 256:
                    if on:
                        px[X, Y] = colr
                    elif bg is not None:
                        px[X, Y] = bg
    return x + len(text) * 8


def band(im, y0, y1, colr, x0=0, x1=384):
    px = im.load()
    for y in range(y0, y1):
        for x in range(x0, x1):
            px[x, y] = colr


def screen40(rom, state='online', ansi=False):
    """40x25 in the middle of the 384 x 256 frame (32 left, 28 top), with
    StrikeTerm's own lines up in the top border and down in the bottom one"""
    if ansi:
        im = frame(ansi_board(40), lambda c, w, h: fonts.ansi40(rom, c), [8] * 40, 8, VGA, 32, 28)
    else:
        g = c64_board40()
        def glyph(code, w, h):
            rev = code & 0x80
            b = rom.bits(1, code & 0x7f)
            return [[1 - v for v in row] for row in b] if rev else b
        im = frame(g, glyph, [8] * 40, 8, PEPTO, 32, 28)
    P = PEPTO
    # top border: name on the left, clock and buffer on the right
    border_text(im, rom, 10, 8, 'StrikeTerm', P[11])
    border_text(im, rom, 10, 96, 'Ultimate', P[11])
    border_text(im, rom, 10, 248, 'Buf', P[11])
    border_text(im, rom, 10, 280, 'off', P[12])
    border_text(im, rom, 10, 320, '5:19pm', P[15])
    # bottom border: the status bar on the very bottom lines; an info line
    # above it for whatever needs saying (transfers, warnings)
    BAR, INFO = 244, 233
    if state == 'lost':
        band(im, BAR, 256, P[2])
        border_text(im, rom, BAR + 2, 8, ' Offline ', P[0], bg=P[10])
        border_text(im, rom, BAR + 2, 88, 'Lost at 0:12:40', P[1])
        border_text(im, rom, BAR + 2, 224, 'The Example 64', P[15])
        border_text(im, rom, INFO, 8, 'The board hung up.', P[10])
        border_text(im, rom, INFO, 168, 'F1 Redial', P[7])
        border_text(im, rom, INFO, 256, 'F3 Board list', P[7])
    else:
        band(im, BAR, 256, P[6])
        border_text(im, rom, BAR + 2, 8, ' Online ', P[0], bg=P[5])
        border_text(im, rom, BAR + 2, 80, '0:12:40', P[1])
        border_text(im, rom, BAR + 2, 144, ('The Example BBS' if ansi else 'The Example 64 BBS'), P[15])
        border_text(im, rom, BAR + 2, 304, 'C= TAB', P[3])
        if state == 'download':
            border_text(im, rom, INFO, 8, 'Zmodem', P[15])
            border_text(im, rom, INFO, 64, 'sidtunes.d81', P[1])
            x0, x1 = 168, 256
            band(im, INFO + 2, INFO + 6, P[11], x0, x1)
            band(im, INFO + 2, INFO + 6, P[13], x0, x0 + int((x1 - x0) * 0.62))
            border_text(im, rom, INFO, 264, '62%', P[1])
            border_text(im, rom, INFO, 304, '9.8KB/s', P[12])
    return im


if __name__ == '__main__':
    rom = fonts.Rom(sys.argv[1])
    out = sys.argv[2] if len(sys.argv) > 2 else 'docs/mockups'
    os.makedirs(out, exist_ok=True)
    # font sheets
    save(font_sheet(lambda c: fonts.ansi40(rom, c), 8, 8), os.path.join(out, 'font-ansi40.png'))
    save(font_sheet(lambda c: fonts.ansi_narrow(c, 4, 10), 4, 10), os.path.join(out, 'font-ansi80.png'))
    save(font_sheet(lambda c: fonts.c64_narrow(rom, c, 4, 10) if c < 128 else None, 4, 10),
         os.path.join(out, 'font-c6480.png'))
    # ANSI 80, three layouts, ANSI palette
    a80 = ansi_board(80)
    save(frame(a80, ansi_glyph_narrow, [4] * 80, 10, VGA, 32, 3), os.path.join(out, 'ansi80-4x10.png'))
    save(frame(a80, ansi_glyph_narrow, [5, 5, 5, 5, 4] * 16, 10, VGA, 0, 3),
         os.path.join(out, 'ansi80-full-width.png'))
    g32 = Grid(80, 32)
    for r in range(25):
        g32.code[r], g32.fg[r], g32.bg[r] = a80.code[r], a80.fg[r], a80.bg[r]
    st = ' 00:12:40  The Example BBS  ANSI 80x25  C= menu '
    g32.put(26, (80 - len(st)) // 2, st, 0, 7)
    g32.put(28, 2, 'Scrollback: 1,204 lines in the REU   Capture: off   Zmodem: auto', 8)
    save(frame(g32, ansi_glyph_narrow, [4] * 80, 8, VGA, 32, 0), os.path.join(out, 'ansi80-80x32.png'))
    # the same board with the C64's own colors instead of an ANSI palette
    c64col = Grid(80, 25)
    for r in range(25):
        c64col.code[r] = a80.code[r]
        c64col.fg[r] = [ANSI_TO_C64[f] for f in a80.fg[r]]
        c64col.bg[r] = [ANSI_TO_C64[b] for b in a80.bg[r]]
    save(frame(c64col, ansi_glyph_narrow, [4] * 80, 10, PEPTO, 32, 3), os.path.join(out, 'ansi80-c64-colors.png'))
    # ANSI 40 on the normal screen
    a40 = ansi_board(40)
    im = frame(a40, lambda c, w, h: fonts.ansi40(rom, c), [8] * 40, 8, VGA, 32, 28)
    save(im, os.path.join(out, 'ansi40.png'))
    # C64 80
    save(c64_frame(c64_board(), [4] * 80, 10, 32, 3, rom), os.path.join(out, 'c6480-4x10.png'))
    # keeping track of the connection with no room for a status line
    full = [5, 5, 5, 5, 4] * 16
    im = frame(a80, ansi_glyph_narrow, full, 10, VGA, 0, 0)
    strip(im, 250, [('ONLINE', (85, 255, 85)), ('  00:12:40   THE EXAMPLE BBS   BBS.EXAMPLE.COM:6400', (170, 170, 170)),
                    ('     C= TAB: SESSION', (85, 255, 255))], (0, 0, 120))
    save(im, os.path.join(out, 'strip-online.png'))
    lost = Grid(80, 25)
    for r in range(25):
        lost.code[r], lost.fg[r], lost.bg[r] = a80.code[r][:], a80.fg[r][:], a80.bg[r][:]
    lost_dialog(lost)
    im = frame(lost, ansi_glyph_narrow, full, 10, VGA, 0, 0)
    strip(im, 250, [('OFFLINE', (255, 85, 85)), ('  CONNECTION LOST AT 0:12:40   THE EXAMPLE BBS   ', (170, 170, 170)),
                    ('SCREEN KEPT', (255, 255, 85))], (120, 0, 0))
    save(im, os.path.join(out, 'strip-lost.png'))
    for st in ('online', 'download', 'lost'):
        save(screen40(rom, st), os.path.join(out, 'c64-40-' + st + '.png'))
    save(screen40(rom, 'online', ansi=True), os.path.join(out, 'ansi40.png'))
    print('written', out)
