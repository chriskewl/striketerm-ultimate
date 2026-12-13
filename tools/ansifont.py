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


def glyph(code):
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
