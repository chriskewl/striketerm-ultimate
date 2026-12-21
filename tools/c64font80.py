"""StrikeTerm Ultimate - the C64 80 font (PETSCII in 80 columns).
by Chris Kewl

usage: python3 tools/c64font80.py CHARGEN.bin
CHARGEN is the C64 character ROM (4K; not kept in git). Novaterm's font
comes from StrikeTerm 2014's disk (reference/st2014final.d64).

Writes src/stu/c64font80.bin: both C64 sets in screen-code order, 128
characters each (set 0 uppercase/graphics, then set 1 lowercase/uppercase),
4 x 8 pixels, 8 bytes each, the 4 pixels in the high nibble (bit 7 =
leftmost). Reverse characters are the plain ones with paper and ink swapped,
so they aren't stored.

Most of it is Novaterm's 80-column font (font80.novaterm, Nick Rossi's,
used with permission): letters, digits, punctuation and the C= key
graphics, with 1-pixel lines drawn for the 4-pixel cell. Novaterm's font is
for lowercase mode, so the uppercase set's shifted graphics (suits, circles,
diagonals and the rest) and the pound and arrows are ours: drawn, or
squeezed from the ROM (two pixels across become one; checkerboards and
other dithers kept as dithers).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fonts  # noqa: E402

CW, CH = 4, 8


def rom_bits(rom, cs, sc):
    base = 0x800 * cs + 8 * sc
    return [[(rom[base + y] >> (7 - x)) & 1 for x in range(8)] for y in range(8)]


def dithered(b):
    """a dither: some row has lit pixels that aren't side by side"""
    for row in b:
        s = ''.join(map(str, row))
        if '101' in s:
            return True
    return False


def squeeze(b):
    if dithered(b):
        return [[row[2 * x + (y & 1)] for x in range(CW)] for y, row in enumerate(b)]
    return [[1 if row[2 * x] or row[2 * x + 1] else 0 for x in range(CW)] for row in b]


def letter(cs, sc):
    """the text character at set cs screen code sc, or None for a graphic"""
    if sc == 0:
        return '@'
    if 1 <= sc <= 26:
        return chr(sc + (96 if cs else 64))
    if cs and 65 <= sc <= 90:
        return chr(sc)
    if 32 <= sc <= 63:
        return chr(sc)
    return {27: '[', 29: ']'}.get(sc)


def narrow(ch):
    g = fonts.place(fonts.narrow_bits(ch), CW, 9, 0)
    if any(g[8]):
        g = g[1:]
    return g[:CH]


# drawn for this font (4 x 8, rows from the top, '#' a pixel), both sets
# unless the set is given: suits, circles, the cross, arrows, pi, pound
DRAWN = {
    30: '.#../###./.#../.#../.#../.#..',                    # up arrow
    31: '..../.#../##../####/##../.#..',                    # left arrow
    28: '..#./.#.#/.#../###./.#../#.##/####',               # pound
    (0, 65): '..../.#../###./####/####/.#../###.',            # spade
    (0, 83): '..../#.#./####/####/###./.#..',                 # heart
    (0, 88): '..../.#../###./.#../####/####/.#../###.',       # club
    (0, 90): '..../.#../###./####/###./.#..',                 # diamond
    (0, 81): '..../.##./####/####/####/.##.',                 # ball
    (0, 87): '..../.##./#..#/#..#/#..#/.##.',                 # circle
    (0, 86): '#..#/#..#/.##./.##./.##./.##./#..#/#..#',       # cross
    (0, 94): '..../..../####/.#.#/.#.#/.#.#/.#.#',            # pi
}


def drawn(rows):
    cell = [[0] * CW for _ in range(CH)]
    for y, r in enumerate(rows.split('/')[:CH]):
        for x, c in enumerate(r[:CW]):
            cell[y][x] = 1 if c == '#' else 0
    return cell


def glyph(rom, cs, sc):
    for key in ((cs, sc), sc):
        if key in DRAWN:
            return drawn(DRAWN[key])
    ch = letter(cs, sc)
    if ch is not None and ch in fonts.NARROW:
        return narrow(ch)
    return squeeze(rom_bits(rom, cs, sc))


def d64_file(path, name):
    """a file's bytes (load address included) from a .d64"""
    d = open(path, 'rb').read()
    spt = [0] + [21] * 17 + [19] * 7 + [18] * 6 + [17] * 10

    def sector(t, s):
        o = (sum(spt[1:t]) + s) * 256
        return d[o:o + 256]
    t, s = 18, 1
    while t:
        b = sector(t, s)
        for i in range(8):
            e = b[i * 32:i * 32 + 32]
            if e[2] & 7 and e[5:21].split(b'\xa0')[0] == name.swapcase().encode('latin1'):
                out, ft, fs = b'', e[3], e[4]
                while ft:
                    blk = sector(ft, fs)
                    out += blk[2:] if blk[0] else blk[2:blk[1] + 1]
                    ft, fs = blk[0], blk[1]
                return out
        t, s = b[0], b[1]
    raise SystemExit('not on the disk: ' + name)


def nova_index(cs, sc):
    """where screen code sc of set cs is in Novaterm's font (PETSCII order),
    or None where the font has no such character"""
    if sc in (28, 30, 31):              # pound, up arrow, left arrow
        return None
    if cs == 0 and 65 <= sc <= 95 and sc not in (91, 92, 93):
        return None                     # the shifted graphics
    if sc == 0:
        return 64
    if 1 <= sc <= 26:
        return sc + (96 if cs == 0 else 64)
    if sc in (27, 29):                  # [ and ]: at their ASCII places
        return sc + 64
    if sc < 64:
        return sc
    if sc < 96:
        return sc + 128
    return sc + 64


# Novaterm's characters redrawn: the period (flat, 2 x 1, in the middle
# columns: it read as a dash leaning on the next letter) and the comma
# (leaning right too), as the colon's dots, in the letters' columns
NOVA_FIX = {
    46: '..../..../..../..../..../.#../.#..',              # .
    44: '..../..../..../..../..../.#../.#../#...',         # ,
}


def build(rom, nova=None):
    out = []
    for cs in (0, 1):
        for sc in range(128):
            i = nova_index(cs, sc) if nova else None
            if nova and sc in NOVA_FIX:
                out.append(drawn(NOVA_FIX[sc]))
            elif i is None:
                out.append(glyph(rom, cs, sc))
            else:
                out.append([[(nova[i * 8 + y] >> (7 - x)) & 1 for x in range(CW)] for y in range(CH)])
    return out


def novafont():
    here = os.path.dirname(os.path.abspath(__file__))
    return d64_file(os.path.join(here, '..', 'reference', 'st2014final.d64'), 'font80.novaterm')[2:]


def main():
    rom = open(sys.argv[1], 'rb').read()
    out = bytearray()
    for g in build(rom, novafont()):
        for row in g:
            out.append(sum(0x80 >> x for x, bit in enumerate(row) if bit))
    here = os.path.dirname(os.path.abspath(__file__))
    path = os.path.join(here, '..', 'src', 'stu', 'c64font80.bin')
    with open(path, 'wb') as f:
        f.write(out)
    print('wrote', os.path.normpath(path), len(out), 'bytes')


if __name__ == '__main__':
    main()
