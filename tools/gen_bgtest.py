"""StrikeTerm Ultimate - background test: the data, made ahead of time.
by Chris Kewl

An 80x25 ANSI page on the hires bitmap, with a background color for every
character from sprites behind the text: 7 multicolor sprites, stretched
both ways, so each sprite pixel is 4 x 2 screen pixels and a sprite row of
12 pixels spans 12 characters. 5 bands of 42 lines, the sprites reused
for each. Colors: black (none), blue (MC0), green (each sprite's own),
red (MC1).

Writes src/test/bgbmp.bin (bitmap, 8000 bytes, for $a000), bgspr.bin
(35 sprite blocks, for $8400) and bgmat.bin (the screen matrix, 1000
bytes, for $8000). StrikeTerm's own ANSI font, no ROM data.
"""
import os
here = os.path.dirname(os.path.abspath(__file__))
out = os.path.join(here, '..', 'src', 'test')
font = open(os.path.join(here, '..', 'src', 'stu', 'ansifont.bin'), 'rb').read()

ROWS, COLS = 25, 80
text = [[' '] * COLS for _ in range(ROWS)]
bg = [[0] * COLS for _ in range(ROWS)]   # 0 black, 1 blue, 2 green, 3 red
ink = [[1] * 40 for _ in range(ROWS)]    # C64 colors, per 8x8 cell

def put(r, c, s, b=None, cyc=None):
    for i, ch in enumerate(s):
        if c + i < COLS:
            text[r][c + i] = ch
            if cyc is not None:
                bg[r][c + i] = cyc[i % len(cyc)]
            elif b is not None:
                bg[r][c + i] = b

put(0, 0, ' Background test: a color behind every character (sprites behind the bitmap) ', 1)
put(2, 2, 'Each letter its own paper:')
put(3, 2, ' S T R I K E T E R M   U L T I M A T E ', cyc=[1, 2, 3, 0])
put(4, 2, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789', cyc=[1, 3, 2])
put(6, 2, 'Two characters share a C64 color cell; their papers here are separate:')
put(7, 2, 'ababababababababababababababababababababababababababababababababababababab', cyc=[2, 3])
put(8, 2, 'xyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxyxy', cyc=[3, 0, 1, 2])
put(10, 2, 'Stripes, then a checkerboard of characters:')
for r in range(11, 15):
    put(r, 2, ' ' * 76, cyc=[(r % 4), ((r + 1) % 4)])
for r in range(15, 19):
    put(r, 2, ''.join('#' if (c + r) % 2 else '.' for c in range(76)),
        cyc=[1, 3] if r % 2 else [3, 1])
put(20, 2, 'Band edges (lines 93, 135, 177, 219) should not show. The edges run')
put(21, 2, 'through rows 5, 10, 16, 21: look for a bad line there.')
put(23, 2, 'S: sprites on/off (off: the plain bitmap)   T: turbo on/off', 0)
put(24, 0, ' ' * 80, 2)
put(24, 2, 'StrikeTerm Ultimate - by Chris Kewl', 2)
for c in range(40):     # (the bar's cells: black ink on the green)
    ink[24][c] = 0

# the bitmap: two 4-pixel characters a cell
bmp = bytearray(8000)
for r in range(ROWS):
    for cx in range(40):
        for y in range(8):
            a = font[ord(text[r][cx * 2]) * 8 + y] & 0xf0
            b = font[ord(text[r][cx * 2 + 1]) * 8 + y] >> 4
            bmp[r * 320 + cx * 8 + y] = a | b
# the matrix: ink high nibble, paper (black) low
mat = bytearray(1024)
for r in range(ROWS):
    for cx in range(40):
        mat[r * 40 + cx] = ink[r][cx] << 4

# the sprites: band b (raster 51 + 42 b), sprite s (12 characters from
# 12 s), line j covers raster offsets 42 b + 2 j and + 1 -> its text row
spr = bytearray(35 * 64)
for b in range(5):
    for s in range(7):
        blk = (b * 7 + s) * 64
        for j in range(21):
            row = (42 * b + 2 * j) // 8
            bits = 0
            for k in range(12):
                c = s * 12 + k
                code = bg[row][c] if row < ROWS and c < COLS else 0
                bits = (bits << 2) | code
            spr[blk + j * 3: blk + j * 3 + 3] = bits.to_bytes(3, 'big')

for name, data in (('bgbmp.bin', bmp), ('bgmat.bin', mat), ('bgspr.bin', spr)):
    open(os.path.join(out, name), 'wb').write(data)
    print('wrote', name, len(data))
