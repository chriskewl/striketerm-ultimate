#!/usr/bin/env python3
"""StrikeTerm Ultimate - CCGMS's 80 column font into STU's two font files.
by Chris Kewl

usage: python3 tools/ccgmsfont.py

Both fonts are 4 x 8 pixels in a byte's high nibble; CCGMS's go in the low
one (ansi.asm's afont picks). From third-party/ccgms/charset.s (CCGMS Future:
Craig Smith, Alwyz, Michael Steil; BSD license beside it; the characters are
"80COLUMNS"'s, freeware, author unknown). Run it after ansifont.py or
c64font80.py.

It has the C64's lowercase set and ASCII. So these stay StrikeTerm's: ANSI's
line drawing and accented letters, and the uppercase set's graphics. Its
backslash is its slash again: turned over here.
"""
import os, re
H = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
S = os.path.join(H, 'src', 'stu')
src = open(os.path.join(H, 'third-party', 'ccgms', 'charset.s')).read()
main, rest = src.split('charset_ascii_patches:\n')
rest = rest.split('charset_petscii_patches:\n')[0]
rows = lambda t: [int(x, 2) for x in re.findall(r'^\s+dnyb %([01]{4})', t, re.M)]
cut = lambda r: [r[i:i + 8] for i in range(0, len(r), 8)]
pet = cut(rows(main))
assert len(pet) == 128
asc = list(pet)
for k, g in zip(re.findall(r'^; ([0-9A-F]{2}):', rest, re.M), cut(rows(rest))):
    asc[int(k, 16)] = g
flip = lambda g: [int(format(b, '04b')[::-1], 2) for b in g]
assert flip(asc[0x1c])[1] == 0b1000
asc[0x1c] = flip(asc[0x1c])


def code(c):                            # ASCII c's place (by screen code)
    if 0x61 <= c <= 0x7a: return c - 0x60
    if 0x7b <= c <= 0x7e: return c - 0x20
    if c == 0x60: return 0x40
    if c == 0x40 or 0x5b <= c <= 0x5f: return c - 0x40
    return c


def put(name, pick):
    p = os.path.join(S, name)
    b = bytearray(open(p, 'rb').read())
    for c in range(256):
        g = pick(c) or [x >> 4 for x in b[c * 8:c * 8 + 8]]
        for r in range(8):
            b[c * 8 + r] = b[c * 8 + r] & 0xf0 | g[r]
    open(p, 'wb').write(b)
    print(name, 'CCGMS too')


put('ansifont.bin', lambda c: asc[code(c)] if 32 < c < 127 else None)
put('c64font80.bin', lambda c: pet[c - 128] if c > 127 else pet[c + 64] if 1 <= c <= 26
    else pet[c] if c < 64 else None)
