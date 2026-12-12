"""StrikeTerm Ultimate - font drafts.
by Chris Kewl

Three fonts:
  ANSI 40  8x8 cells: CP437 (the IBM PC set ANSI boards use)
  ANSI 80  narrow cells (4 wide): CP437
  C64 80   narrow cells (4 wide): PETSCII

Glyphs are bitmaps: a list of rows, each a list of 0/1. How they are made:
- NARROW: our own 3-pixel-wide letters, digits and punctuation (below),
  drawn for StrikeTerm Ultimate.
- CP437 graphics (box lines, blocks, shades, arrows): drawn by code for any
  cell size, so lines always meet their neighbors.
- ANSI 40 letters and C64 80 graphics come from the C64's own character
  ROM. On the machine they are built at start-up from the ROM that is
  already there, so no ROM data ships with StrikeTerm. For the mockups the
  ROM shapes come from the SIDAmp C64 Mono font.
"""
from fontTools.ttLib import TTFont
from fontTools.pens.pointInsidePen import PointInsidePen

# ---------------------------------------------------------------- narrow letters
# 3 wide. Rows: 0-6 = capital height, 7-8 = descenders. Lowercase x-height
# starts at row 2. '/' separates rows; missing rows are blank.
NARROW = {
    ' ': '', 'A': '.#./#.#/#.#/###/#.#/#.#/#.#', 'B': '##./#.#/#.#/##./#.#/#.#/##.',
    'C': '.##/#../#../#../#../#../.##', 'D': '##./#.#/#.#/#.#/#.#/#.#/##.',
    'E': '###/#../#../##./#../#../###', 'F': '###/#../#../##./#../#../#..',
    'G': '.##/#../#../#.#/#.#/#.#/.##', 'H': '#.#/#.#/#.#/###/#.#/#.#/#.#',
    'I': '###/.#./.#./.#./.#./.#./###', 'J': '..#/..#/..#/..#/..#/#.#/.#.',
    'K': '#.#/#.#/##./#../##./#.#/#.#', 'L': '#../#../#../#../#../#../###',
    'M': '#.#/###/###/#.#/#.#/#.#/#.#', 'N': '#.#/###/###/###/#.#/#.#/#.#',
    'O': '.#./#.#/#.#/#.#/#.#/#.#/.#.', 'P': '##./#.#/#.#/##./#../#../#..',
    'Q': '.#./#.#/#.#/#.#/#.#/##./.##', 'R': '##./#.#/#.#/##./#.#/#.#/#.#',
    'S': '.##/#../#../.#./..#/..#/##.', 'T': '###/.#./.#./.#./.#./.#./.#.',
    'U': '#.#/#.#/#.#/#.#/#.#/#.#/###', 'V': '#.#/#.#/#.#/#.#/#.#/.#./.#.',
    'W': '#.#/#.#/#.#/#.#/###/###/#.#', 'X': '#.#/#.#/.#./.#./.#./#.#/#.#',
    'Y': '#.#/#.#/#.#/.#./.#./.#./.#.', 'Z': '###/..#/..#/.#./#../#../###',
    'a': '.../.../##./..#/.##/#.#/.##', 'b': '#../#../##./#.#/#.#/#.#/##.',
    'c': '.../.../.##/#../#../#../.##', 'd': '..#/..#/.##/#.#/#.#/#.#/.##',
    'e': '.../.../.#./#.#/###/#../.##', 'f': '.##/#../###/#../#../#../#..',
    'g': '.../.../.##/#.#/#.#/#.#/.##/..#/##.', 'h': '#../#../##./#.#/#.#/#.#/#.#',
    'i': '.#./.../##./.#./.#./.#./###', 'j': '..#/.../.##/..#/..#/..#/..#/#.#/.#.',
    'k': '#../#../#.#/#.#/##./#.#/#.#', 'l': '##./.#./.#./.#./.#./.#./###',
    'm': '.../.../#.#/###/###/#.#/#.#', 'n': '.../.../##./#.#/#.#/#.#/#.#',
    'o': '.../.../.#./#.#/#.#/#.#/.#.', 'p': '.../.../##./#.#/#.#/#.#/##./#../#..',
    'q': '.../.../.##/#.#/#.#/#.#/.##/..#/..#', 'r': '.../.../#.#/##./#../#../#..',
    's': '.../.../.##/#../.#./..#/##.', 't': '.#./.#./###/.#./.#./.#./..#',
    'u': '.../.../#.#/#.#/#.#/#.#/.##', 'v': '.../.../#.#/#.#/#.#/.#./.#.',
    'w': '.../.../#.#/#.#/###/###/#.#', 'x': '.../.../#.#/#.#/.#./#.#/#.#',
    'y': '.../.../#.#/#.#/#.#/#.#/.##/..#/##.', 'z': '.../.../###/..#/.#./#../###',
    '0': '###/#.#/#.#/#.#/#.#/#.#/###', '1': '.#./##./.#./.#./.#./.#./###',
    '2': '##./..#/..#/.#./#../#../###', '3': '##./..#/..#/.#./..#/..#/##.',
    '4': '#.#/#.#/#.#/###/..#/..#/..#', '5': '###/#../#../##./..#/..#/##.',
    '6': '.##/#../#../##./#.#/#.#/.#.', '7': '###/..#/..#/.#./.#./.#./.#.',
    '8': '.#./#.#/#.#/.#./#.#/#.#/.#.', '9': '.#./#.#/#.#/.##/..#/..#/##.',
    '!': '.#./.#./.#./.#./.#./.../.#.', '"': '#.#/#.#', '#': '.../#.#/###/#.#/###/#.#',
    '$': '.#./.##/#../.#./..#/##./.#.', '%': '#.#/..#/..#/.#./#../#../#.#',
    '&': '.#./#.#/.#./.#./#.#/#.#/.##', "'": '.#./.#.', '(': '..#/.#./#../#../#../.#./..#',
    ')': '#../.#./..#/..#/..#/.#./#..', '*': '.../#.#/.#./###/.#./#.#',
    '+': '.../.../.#./###/.#.', ',': '.../.../.../.../.../.#./.#./#..', '-': '.../.../.../###',
    '.': '.../.../.../.../.../.../.#.', '/': '..#/..#/.#./.#./.#./#../#..',
    ':': '.../.#./.../.../.../.#.', ';': '.../.#./.../.../.../.#./.#./#..',
    '<': '.../..#/.#./#../.#./..#', '=': '.../.../###/.../###', '>': '.../#../.#./..#/.#./#..',
    '?': '##./..#/..#/.#./.#./.../.#.', '@': '.#./#.#/###/###/#../#../.##',
    '[': '##./#../#../#../#../#../##.', '\\': '#../#../.#./.#./.#./..#/..#',
    ']': '.##/..#/..#/..#/..#/..#/.##', '^': '.#./#.#', '_': '.../.../.../.../.../.../.../###',
    '`': '#../.#.', '{': '..#/.#./.#./#../.#./.#./..#', '|': '.#./.#./.#./.#./.#./.#./.#.',
    '}': '#../.#./.#./..#/.#./.#./#..', '~': '.../.../#../###/..#',
    '£': '.##/#../#../###/#../#../###', '↑': '.#./###/.#./.#./.#./.#./.#.',
    '←': '.../.#./#../###/#../.#.', '¢': '.../.#./.##/#../#../.##/.#.',
    '¥': '#.#/#.#/.#./###/.#./###/.#.', 'ƒ': '..#/.#./###/.#./.#./.#./#..',
    '¬': '.../.../###/..#', '⌐': '.../.../###/#..', '«': '.../.../.../#.#/.#.#'[:11],
    '»': '.../.../.../#.#', '¡': '.#./.../.#./.#./.#./.#./.#.',
    '¿': '.#./.../.#./.#./#../#../.##', 'ª': '##./..#/.##/#.#/.##',
    'º': '.#./#.#/.#./.../###',
}
ACCENTS = {'acute': '..#', 'grave': '#..', 'circ': '.#.', 'uml': '#.#', 'ring': '.#.',
           'tilde': '##.'}
COMPOSE = {  # CP437 accented letters: base letter + mark in the row above it
    0x81: ('u', 'uml'), 0x82: ('e', 'acute'), 0x83: ('a', 'circ'), 0x84: ('a', 'uml'),
    0x85: ('a', 'grave'), 0x86: ('a', 'ring'), 0x88: ('e', 'circ'), 0x89: ('e', 'uml'),
    0x8A: ('e', 'grave'), 0x8B: ('i', 'uml'), 0x8C: ('i', 'circ'), 0x8D: ('i', 'grave'),
    0x8E: ('A', 'uml'), 0x8F: ('A', 'ring'), 0x90: ('E', 'acute'), 0x93: ('o', 'circ'),
    0x94: ('o', 'uml'), 0x95: ('o', 'grave'), 0x96: ('u', 'circ'), 0x97: ('u', 'grave'),
    0x98: ('y', 'uml'), 0x99: ('O', 'uml'), 0x9A: ('U', 'uml'), 0xA0: ('a', 'acute'),
    0xA1: ('i', 'acute'), 0xA2: ('o', 'acute'), 0xA3: ('u', 'acute'), 0xA4: ('n', 'tilde'),
    0xA5: ('N', 'tilde'),
}
CP437_TEXT = {0x9B: '¢', 0x9C: '£', 0x9D: '¥', 0x9F: 'ƒ', 0xA6: 'ª',
              0xA7: 'º', 0xA8: '¿', 0xA9: '⌐', 0xAA: '¬', 0xAD: '¡',
              0xAE: '«', 0xAF: '»'}


def narrow_bits(ch):
    rows = [r for r in NARROW[ch].split('/') if r] if NARROW[ch] else []
    rows = (rows + ['...'] * 9)[:9]
    return [[1 if c == '#' else 0 for c in r] for r in rows]


def place(bits3x9, cw, chh, top):
    """3x9 narrow glyph into a cw x chh cell, glyph row 0 at cell row top"""
    cell = [[0] * cw for _ in range(chh)]
    for y, row in enumerate(bits3x9):
        cy = top + y
        if 0 <= cy < chh:
            for x, b in enumerate(row):
                if x < cw:
                    cell[cy][x] = b
    return cell


# ---------------------------------------------------------------- CP437 graphics by code
# box chars: (up, down, left, right) with 0 none, 1 single, 2 double
BOX = {
    0xB3: (1, 1, 0, 0), 0xB4: (1, 1, 1, 0), 0xB5: (1, 1, 2, 0), 0xB6: (2, 2, 1, 0),
    0xB7: (0, 2, 1, 0), 0xB8: (0, 1, 2, 0), 0xB9: (2, 2, 2, 0), 0xBA: (2, 2, 0, 0),
    0xBB: (0, 2, 2, 0), 0xBC: (2, 0, 2, 0), 0xBD: (2, 0, 1, 0), 0xBE: (1, 0, 2, 0),
    0xBF: (0, 1, 1, 0), 0xC0: (1, 0, 0, 1), 0xC1: (1, 0, 1, 1), 0xC2: (0, 1, 1, 1),
    0xC3: (1, 1, 0, 1), 0xC4: (0, 0, 1, 1), 0xC5: (1, 1, 1, 1), 0xC6: (1, 1, 0, 2),
    0xC7: (2, 2, 0, 1), 0xC8: (2, 0, 0, 2), 0xC9: (0, 2, 0, 2), 0xCA: (2, 0, 2, 2),
    0xCB: (0, 2, 2, 2), 0xCC: (2, 2, 0, 2), 0xCD: (0, 0, 2, 2), 0xCE: (2, 2, 2, 2),
    0xCF: (1, 0, 2, 2), 0xD0: (2, 0, 1, 1), 0xD1: (0, 1, 2, 2), 0xD2: (0, 2, 1, 1),
    0xD3: (2, 0, 0, 1), 0xD4: (1, 0, 0, 2), 0xD5: (0, 1, 0, 2), 0xD6: (0, 2, 0, 1),
    0xD7: (2, 2, 1, 1), 0xD8: (1, 1, 2, 2), 0xD9: (1, 0, 1, 0), 0xDA: (0, 1, 0, 1),
}


def box_glyph(code, cw, chh):
    """box line pieces; a single line on the cell's center column/row, a
    double line one pixel either side of it"""
    u, d, l, r = BOX[code]
    cell = [[0] * cw for _ in range(chh)]
    cx, cy = (cw - 1) // 2, (chh - 1) // 2
    def vline(x, y0, y1):
        for y in range(max(0, y0), min(chh, y1 + 1)):
            if 0 <= x < cw:
                cell[y][x] = 1
    def hline(y, x0, x1):
        for x in range(max(0, x0), min(cw, x1 + 1)):
            if 0 <= y < chh:
                cell[y][x] = 1
    vx = [cx] if max(u, d) < 2 else [cx - 1, cx + 1]
    hy = [cy] if max(l, r) < 2 else [cy - 1, cy + 1]
    for x in ([cx] if u == 1 else [cx - 1, cx + 1] if u == 2 else []):
        vline(x, 0, max(hy) if (l or r) else cy)
    for x in ([cx] if d == 1 else [cx - 1, cx + 1] if d == 2 else []):
        vline(x, min(hy) if (l or r) else cy, chh - 1)
    for y in ([cy] if l == 1 else [cy - 1, cy + 1] if l == 2 else []):
        hline(y, 0, max(vx) if (u or d) else cx)
    for y in ([cy] if r == 1 else [cy - 1, cy + 1] if r == 2 else []):
        hline(y, min(vx) if (u or d) else cx, cw - 1)
    if max(u, d) == 2 and max(l, r) == 2:            # double meets double: open the inner corners
        for dx, h in ((-1, l), (1, r)):
            for dy, v in ((-1, u), (1, d)):
                if h and v:
                    cell[cy][cx + dx] = 0
                    cell[cy + dy][cx] = 0
    return cell


def shade(cw, chh, level):
    """0xB0-0xB2: light (1 pixel in 4), medium (checkerboard), dark (3 in 4)"""
    light = lambda x, y: (x + 2 * y) % 4 == 0
    pat = {0: light,
           1: lambda x, y: (x + y) % 2 == 0,
           2: lambda x, y: not light(x, y)}[level]
    return [[1 if pat(x, y) else 0 for x in range(cw)] for y in range(chh)]


def blocks(code, cw, chh):
    full = lambda f: [[1 if f(x, y) else 0 for x in range(cw)] for y in range(chh)]
    return {0xDB: full(lambda x, y: True), 0xDC: full(lambda x, y: y >= chh // 2),
            0xDD: full(lambda x, y: x < cw // 2), 0xDE: full(lambda x, y: x >= cw // 2),
            0xDF: full(lambda x, y: y < chh // 2),
            0xFE: full(lambda x, y: cw // 4 <= x < cw - cw // 4 and chh // 3 <= y < chh - chh // 3),
            0xF9: full(lambda x, y: x == (cw - 1) // 2 and y == (chh - 1) // 2),
            0xFA: full(lambda x, y: x == (cw - 1) // 2 and y == (chh - 1) // 2),
            0x10: full(lambda x, y: x - 0 <= min(y - chh // 4, chh - 1 - chh // 4 - y) and chh // 4 <= y < chh - chh // 4),
            0x11: full(lambda x, y: cw - 1 - x <= min(y - chh // 4, chh - 1 - chh // 4 - y) and chh // 4 <= y < chh - chh // 4),
            0x1E: full(lambda x, y: abs(x - (cw - 1) / 2) <= (y - chh // 4) / 2 and chh // 4 <= y < chh - chh // 4),
            0x1F: full(lambda x, y: abs(x - (cw - 1) / 2) <= (chh - chh // 4 - 1 - y) / 2 and chh // 4 <= y < chh - chh // 4),
            }.get(code)


def cp437_graphic(code, cw, chh):
    if code in BOX:
        return box_glyph(code, cw, chh)
    if 0xB0 <= code <= 0xB2:
        return shade(cw, chh, code - 0xB0)
    return blocks(code, cw, chh)


# ---------------------------------------------------------------- C64 ROM shapes (mockups)
class Rom:
    """the C64 character ROM shapes, read from the SIDAmp C64 Mono font:
    set 0 = uppercase/graphics, set 1 = lowercase/uppercase"""
    def __init__(self, path):
        t = TTFont(path)
        self.gs, self.cmap, self.cache = t.getGlyphSet(), t.getBestCmap(), {}

    def bits(self, cs, code):
        key = (cs, code)
        if key not in self.cache:
            g = self.gs[self.cmap[0xE000 + 0x100 * cs + code]]
            rows = []
            for r in range(8):
                row = []
                for x in range(8):
                    pen = PointInsidePen(self.gs, (50 + 100 * x, 650 - 100 * r))
                    g.draw(pen)
                    row.append(1 if pen.getResult() else 0)
                rows.append(row)
            self.cache[key] = rows
        return self.cache[key]


def squeeze(bits8, cw, chh):
    """an 8x8 C64 graphic into a narrow cell: pairs of columns ORed together,
    rows stretched to the cell height so lines still meet"""
    out = []
    for y in range(chh):
        sy = min(7, y * 8 // chh)
        row = bits8[sy]
        out.append([1 if any(row[x * 8 // cw:(x + 1) * 8 // cw]) else 0 for x in range(cw)])
    return out


# ---------------------------------------------------------------- the three fonts
def ascii_char(code):
    if 32 <= code < 127:
        return chr(code)
    return CP437_TEXT.get(code)


def ansi_narrow(code, cw=4, chh=10, top=1):
    """ANSI 80: CP437 code -> cw x chh bitmap, or None if not drawn yet"""
    g = cp437_graphic(code, cw, chh)
    if g is not None:
        return g
    if code in COMPOSE:
        base, mark = COMPOSE[code]
        cell = place(narrow_bits(base), cw, chh, top)
        my = top - 1 if base.isupper() else top + 1
        if my >= 0:
            for x, c in enumerate(ACCENTS[mark]):
                cell[my][x] = 1 if c == '#' else 0
        return cell
    ch = ascii_char(code)
    if ch is not None and ch in NARROW:
        return place(narrow_bits(ch), cw, chh, top)
    return None


# ASCII -> C64 lowercase-set screen code (letters swapped: a-z 1-26, A-Z 65-90)
def ascii_to_screen_lower(ch):
    o = ord(ch)
    if 'a' <= ch <= 'z':
        return o - 96
    if 'A' <= ch <= 'Z':
        return o
    if ch == '@':
        return 0
    if ch in '[]':
        return {'[': 27, ']': 29}[ch]
    if 32 <= o <= 63:
        return o
    return None


ANSI40_OWN = {  # ASCII the C64 ROM lacks, drawn 8x8 for ANSI 40
    '\\': ['##......', '.##.....', '..##....', '...##...', '....##..', '.....##.', '......##', '........'],
    '^': ['...##...', '..####..', '.##..##.', '........', '........', '........', '........', '........'],
    '_': ['........'] * 7 + ['########'],
    '`': ['..##....', '...##...', '....##..', '........', '........', '........', '........', '........'],
    '{': ['....###.', '...##...', '...##...', '.##.....', '...##...', '...##...', '....###.', '........'],
    '|': ['...##...'] * 7 + ['........'],
    '}': ['.###....', '...##...', '...##...', '.....##.', '...##...', '...##...', '.###....', '........'],
    '~': ['........', '........', '.###..##', '##.###..', '........', '........', '........', '........'],
}


def ansi40(rom, code):
    """ANSI 40: CP437 code -> 8x8, letters from the C64 ROM, graphics drawn"""
    g = cp437_graphic(code, 8, 8)
    if g is not None:
        return g
    ch = ascii_char(code)
    if ch in ANSI40_OWN:
        return [[1 if c == '#' else 0 for c in r] for r in ANSI40_OWN[ch]]
    if ch is not None and len(ch) == 1 and ord(ch) < 127:
        sc = ascii_to_screen_lower(ch)
        if sc is not None:
            return rom.bits(1, sc)
    suits = {3: 0x53, 4: 0x5A, 5: 0x58, 6: 0x41}         # hearts, diamonds, clubs, spades
    if code in suits:
        return rom.bits(0, suits[code])
    if code in COMPOSE:
        base, mark = COMPOSE[code]
        if base.islower():
            b = [row[:] for row in rom.bits(1, ascii_to_screen_lower(base))]
            m = ACCENTS[mark]
            b[0] = [0, 0] + [1 if m[i // 2] == '#' else 0 for i in range(6)]
            return b
    return None


def c64_narrow(rom, sc, cw=4, chh=10, top=1):
    """C64 80: lowercase-set screen code -> narrow bitmap: letters, digits and
    punctuation from our narrow font, PETSCII graphics squeezed from the ROM"""
    rev = sc & 0x80
    sc &= 0x7f
    ch = None
    if 1 <= sc <= 26:
        ch = chr(sc + 96)
    elif 65 <= sc <= 90:
        ch = chr(sc)
    elif sc == 0:
        ch = '@'
    elif 32 <= sc <= 63:
        ch = chr(sc)
    elif sc == 27:
        ch = '['
    elif sc == 28:
        ch = '£'
    elif sc == 29:
        ch = ']'
    elif sc == 30:
        ch = '↑'
    elif sc == 31:
        ch = '←'
    g = place(narrow_bits(ch), cw, chh, top) if ch else squeeze(rom.bits(1, sc), cw, chh)
    if rev:
        g = [[1 - b for b in row] for row in g]
    return g


# ---------------------------------------------------------------- micro font (status strip)
# 3x5, capitals, digits and a little punctuation: fits the 6 pixel lines left
# under a full 80x25 screen of 10-line rows.
MICRO = {
    ' ': '.../.../.../.../...', 'A': '.#./#.#/###/#.#/#.#', 'B': '##./#.#/##./#.#/##.',
    'C': '.##/#../#../#../.##', 'D': '##./#.#/#.#/#.#/##.', 'E': '###/#../##./#../###',
    'F': '###/#../##./#../#..', 'G': '.##/#../#.#/#.#/.##', 'H': '#.#/#.#/###/#.#/#.#',
    'I': '###/.#./.#./.#./###', 'J': '..#/..#/..#/#.#/.#.', 'K': '#.#/#.#/##./#.#/#.#',
    'L': '#../#../#../#../###', 'M': '#.#/###/###/#.#/#.#', 'N': '##./#.#/#.#/#.#/#.#',
    'O': '.#./#.#/#.#/#.#/.#.', 'P': '##./#.#/##./#../#..', 'Q': '.#./#.#/#.#/##./.##',
    'R': '##./#.#/##./#.#/#.#', 'S': '.##/#../.#./..#/##.', 'T': '###/.#./.#./.#./.#.',
    'U': '#.#/#.#/#.#/#.#/###', 'V': '#.#/#.#/#.#/.#./.#.', 'W': '#.#/#.#/###/###/#.#',
    'X': '#.#/#.#/.#./#.#/#.#', 'Y': '#.#/#.#/.#./.#./.#.', 'Z': '###/..#/.#./#../###',
    '0': '###/#.#/#.#/#.#/###', '1': '.#./##./.#./.#./###', '2': '##./..#/.#./#../###',
    '3': '##./..#/.#./..#/##.', '4': '#.#/#.#/###/..#/..#', '5': '###/#../##./..#/##.',
    '6': '.##/#../###/#.#/###', '7': '###/..#/.#./.#./.#.', '8': '###/#.#/###/#.#/###',
    '9': '###/#.#/###/..#/##.', ':': '.../.#./.../.#./...', '.': '.../.../.../.../.#.',
    '-': '.../.../###/.../...', '/': '..#/..#/.#./#../#..', '=': '.../###/.../###/...',
    ',': '.../.../.../.#./#..', '+': '.../.#./###/.#./...', "'": '.#./.#./.../.../...',
    '*': '#.#/.#./#.#/.../...', '>': '#../.#./..#/.#./#..', '<': '..#/.#./#../.#./..#',
}


def micro_bits(ch):
    rows = MICRO.get(ch.upper(), MICRO[' ']).split('/')
    return [[1 if c == '#' else 0 for c in r] for r in rows]
