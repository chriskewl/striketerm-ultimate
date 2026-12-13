"""StrikeTerm Ultimate - border test: the drawing code, made ahead of time.
by Chris Kewl

Writes src/test/blocka.bin (the bottom-border text, 17 pixel rows of 384
pixels, one write per pixel) and src/test/lineb.bin (one raster line of
per-character backgrounds: $d021 changed every 4 pixels), from StrikeTerm's
own ANSI font (no ROM data).

Block A, each row: ldx #ink, ldy #paper, then per pixel stx/sty $d020 and
two NOPs (8 cycles: one pixel at 64 MHz), then jsr LINEEND.
"""
import os
here = os.path.dirname(os.path.abspath(__file__))
font = open(os.path.join(here, '..', 'src', 'stu', 'ansifont.bin'), 'rb').read()
BLOCKA, LINEB, LINEEND, FIRSTSYNC = 0x2800, 0xa800, 0x27f0, 0x27f3
TDRAW, TPIX = 0xb300, 0xc000   # the table way (StrikeTerm 0.3's)

def glyph_row(ch, r):
    b = font[ord(ch) * 8 + r] >> 4
    return [(b >> (3 - x)) & 1 for x in range(4)]

def text_pixels(text, r, wide):
    px = []
    for ch in text:
        g = glyph_row(ch, r)
        px += [p for p in g for _ in range(2)] if wide else g
    return (px + [0] * 384)[:384]

L1 = 'StrikeTerm Ultimate  -  border test  ' + '0123456789'   # 8 px letters
L2 = ('ANSI 80 font in the border: The quick brown fox jumps over the lazy '
      'dog. 0123456789 !?*+-/<=> ')
rows = []
for r in range(8):
    rows.append((1, 6, text_pixels(L1, r, True)))        # white on blue
rows.append((6, 6, [0] * 384))                            # gap
for r in range(8):
    rows.append((13, 0, text_pixels(L2, r, False)))      # light green on black
code = bytearray()
for ink, paper, px in rows:
    code += bytes([0xa2, ink, 0xa0, paper])
    for p in px:
        code += bytes([0x8e if p else 0x8c, 0x20, 0xd0, 0xea, 0xea])
    code += bytes([0x20, LINEEND & 255, LINEEND >> 8])
code.append(0x60)
open(os.path.join(here, '..', 'src', 'test', 'blocka.bin'), 'wb').write(code)

lb = bytearray([0xea] * 128)                              # 256 cycles: the left border
rainbow = [2, 8, 7, 5, 3, 14, 4, 10, 9, 13, 6, 12, 11, 15, 1, 0]
for c in range(80):
    lb += bytes([0xa9, rainbow[c % 16], 0x8d, 0x21, 0xd0]) + bytes([0xea] * 13)
lb += bytes([0xa9, 0x00, 0x8d, 0x21, 0xd0, 0x60])        # paper back to black
open(os.path.join(here, '..', 'src', 'test', 'lineb.bin'), 'wb').write(lb)

# block C, StrikeTerm 0.3's way: one routine, LDA TPIX + p * 8, X / STA $D020,
# X = the pixel row; the colors in a table (8 a pixel column)
td = bytearray()
for p in range(384):
    a = TPIX + p * 8
    td += bytes([0xbd, a & 255, a >> 8, 0x8d, 0x20, 0xd0])
td.append(0x60)
open(os.path.join(here, '..', 'src', 'test', 'tdraw.bin'), 'wb').write(td)
tp = bytearray(384 * 8)
for r in range(8):
    px = text_pixels('Table way (0.3): ' + L1, r, True)
    for p in range(384):
        tp[p * 8 + r] = 1 if px[p] else 2              # white on red
open(os.path.join(here, '..', 'src', 'test', 'tpix.bin'), 'wb').write(tp)

with open(os.path.join(here, '..', 'src', 'test', 'consts.asm'), 'w') as f:
    f.write('; made by tools/gen_bordertest.py\n')
    f.write('BLOCKA = $%04x\nLINEB = $%04x\nLINEEND = $%04x\nFIRSTSYNC = $%04x\n' % (BLOCKA, LINEB, LINEEND, FIRSTSYNC))
    f.write('NROWS = %d\n' % len(rows))
    f.write('TDRAW = $%04x\nTPIX = $%04x\n' % (TDRAW, TPIX))
    # cycles of one line outside LINEEND's own (slot + jmp () + sled + rts)
    f.write('KFIXA = %d\n' % (4 + 384 * 8 + 6))
    f.write('KFIXB = %d\n' % (6 + 256 + 80 * 32 + 6 + 6 + 5 + 2 + 6 + 3))
print('block A', len(code), 'bytes; line B', len(lb))
