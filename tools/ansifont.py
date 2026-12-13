"""StrikeTerm Ultimate - the ANSI 80 font for the program.
by Chris Kewl

Writes src/stu/ansifont.bin: 256 CP437 characters, 4 x 8 pixels, 8 bytes
each, the 4 pixels in the high nibble (bit 7 = leftmost). The program makes
the low-nibble copy itself at start-up.

Letters, digits and punctuation are our own 3-pixel narrow font (fonts.py);
box lines, blocks and shades are drawn for the 4 x 8 cell so they meet their
neighbors. Narrow glyphs are 9 rows tall with descenders: in 8 rows, a glyph
that uses its last row moves up one (lowercase letters leave row 0 empty).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import fonts  # noqa: E402

CW, CH = 4, 8

# drawn for this font (4 x 8; rows from the top, '#' a pixel): the CP437
# symbols below 32 and 127, letters and signs the narrow font lacks, Greek
# and math
EXTRA = {
    0x01: '.##./#..#/##.#/#..#/#.##/#..#/.##.',
    0x02: '.##./####/#.#./####/#..#/####/.##.',
    0x03: '.../#.#/###/###/.#.',
    0x04: '.../.#./###/###/.#.',
    0x05: '.#./.#./###/###/.#./###',
    0x06: '.#./###/###/###/.#./###',
    0x07: '.../.../.#./###/.#.',
    0x08: '####/####/####/#..#/#..#/####/####/####',
    0x09: '.../.../###/#.#/###',
    0x0a: '####/####/#..#/#.##/#.##/#..#/####/####',
    0x0b: '.../.##/..#/.#./#.#/.#.',
    0x0c: '.#./#.#/.#./###/.#.',
    0x0d: '.#./.##/.#./.#./##./##.',
    0x0e: '###/#.#/#.#/#.#/#.#/##./##.',
    0x0f: '.../#.#/.#./###/.#./#.#',
    0x12: '.#./###/.#./.#./###/.#.',
    0x13: '#.#/#.#/#.#/#.#/#.#/.../#.#',
    0x14: '.##/###/###/.##/.##/.##/.##',
    0x15: '.##/#../.#./#.#/.#./..#/##.',
    0x16: '.../.../.../.../###/###',
    0x17: '.#./###/.#./.#./###/.#./###',
    0x18: '.#./###/.#./.#./.#./.#./.#.',
    0x19: '.#./.#./.#./.#./.#./###/.#.',
    0x1a: '.../.#./..#/###/..#/.#.',
    0x1b: '.../.#./#../###/#../.#.',
    0x1c: '.../.../.../#../#../###',
    0x1d: '..../..../.##./####/.##.',
    0x7f: '.../.../.#./#.#/#.#/###',
    0x91: '.../.../##./.##/###/#../###',
    0x92: '.###/#.#./#.#./####/#.#./#.#./#.##',
    0x9e: '##./#.#/##./#.#/#.#',
    0xab: '#../#../#../.#./#.#/..#/.##',
    0xac: '#../#../#../.#./#.#/###/..#',
    0xae: '..../..../.#.#/#.#./.#.#',
    0xe0: '..../..../.#.#/#.#./#.#./.#.#',
    0xe1: '.#./#.#/#.#/##./#.#/#.#/##./#..',
    0xe2: '###/#../#../#../#../#../#..',
    0xe3: '.../.../###/#.#/#.#/#.#/#.#',
    0xe4: '###/#../.#./..#/.#./#../###',
    0xe5: '.../.../.##/#.#/#.#/#.#/.#.',
    0xe6: '.../.../#.#/#.#/#.#/###/#../#..',
    0xe7: '.../.../###/.#./.#./.#./..#',
    0xe8: '.#./###/#.#/#.#/###/.#.',
    0xe9: '.#./#.#/#.#/###/#.#/#.#/.#.',
    0xea: '.#./#.#/#.#/#.#/#.#/.#./#.#',
    0xeb: '.##/#../.#./#.#/#.#/#.#/.#.',
    0xec: '..../..../.##./#..#/.##.',
    0xed: '.#./.#./###/#.#/###/.#./.#.',
    0xee: '.../.../.##/#../##./#../.##',
    0xef: '.../.../.#./#.#/#.#/#.#/#.#',
    0xf0: '.../###/.../###/.../###',
    0xf1: '.#./###/.#./.../###',
    0xf2: '#../.#./..#/.#./#../.../###',
    0xf3: '..#/.#./#../.#./..#/.../###',
    0xf4: '..#/.#./.#./.#./.#./.#./.#./.#.',
    0xf5: '.#./.#./.#./.#./.#./.#./.#./#..',
    0xf6: '.../.#./.../###/.../.#.',
    0xf7: '..../.#.#/#.#./..../.#.#/#.#.',
    0xf8: '.#./#.#/.#.',
    0xfb: '..#/..#/..#/#.#/#.#/.#.',
    0xfc: '##./#.#/#.#',
    0xfd: '##./..#/.#./###',
}
# C cedilla: the letter, the hook under it
CEDILLA = {0x80: 'C', 0x87: 'c'}


def drawn(rows):
    cell = [[0] * CW for _ in range(CH)]
    for y, r in enumerate(rows.split('/')[:CH]):
        for x, c in enumerate(r[:CW]):
            cell[y][x] = 1 if c == '#' else 0
    return cell


def glyph(code):
    if code in EXTRA:
        return drawn(EXTRA[code])
    if code in CEDILLA:
        g = fonts.place(fonts.narrow_bits(CEDILLA[code]), CW, 9, 0)[:CH]
        g[7] = [0, 1, 0, 0]
        return g
    if code in fonts.COMPOSE and fonts.COMPOSE[code][0].isupper():
        base, mark = fonts.COMPOSE[code]   # a capital: one row down, the
        g = fonts.place(fonts.narrow_bits(base), CW, CH, 1)  # mark on top
        g[0] = [1 if c == '#' else 0 for c in fonts.ACCENTS[mark]] + [0]
        return g
    g = fonts.cp437_graphic(code, CW, CH)
    if g is not None:
        return g
    g = fonts.ansi_narrow(code, CW, 9, 0)
    if g is None:
        return [[0] * CW for _ in range(CH)]
    if any(g[8]):
        g = g[1:]
    return g[:CH]


def main():
    out = bytearray()
    for code in range(256):
        for row in glyph(code):
            b = 0
            for x, bit in enumerate(row[:CW]):
                if bit:
                    b |= 0x80 >> x
            out.append(b)
    here = os.path.dirname(os.path.abspath(__file__))
    path = os.path.join(here, '..', 'src', 'stu', 'ansifont.bin')
    with open(path, 'wb') as f:
        f.write(out)
    print('wrote', os.path.normpath(path), len(out), 'bytes')


if __name__ == '__main__':
    main()
