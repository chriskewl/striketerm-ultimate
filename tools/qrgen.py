"""StrikeTerm Ultimate - the About page's QR code as screen codes in
StrikeTerm's font (the C64's lowercase set, quarter blocks), 13 x 13 with
its quiet zone. Writes src/stu/qrcode.asm.
by Chris Kewl

usage: python3 tools/qrgen.py CHARGEN.bin
"""
import sys
import segno

PATCHED = {0x5b, 0x5c, 0x5e, 0x5f, 0x1c}      # StrikeTerm's own glyphs


def quads(chargen):
    lower = chargen[0x800:0x1000]
    found = {}
    for code in range(256):
        base = code & 0x7f
        if base in PATCHED:
            continue
        g = lower[base * 8:base * 8 + 8]
        if code & 0x80:
            g = bytes(b ^ 0xff for b in g)
        # a quarter-block glyph: each 4x4 quarter all on or all off
        q = []
        ok = True
        for qy in (0, 4):
            for qx in (0, 4):
                bits = [(g[qy + y] >> (7 - qx - x)) & 1 for y in range(4) for x in range(4)]
                if all(bits):
                    q.append(1)
                elif not any(bits):
                    q.append(0)
                else:
                    ok = False
        if ok:
            found.setdefault(tuple(q), code)
    return found


def main():
    chargen = open(sys.argv[1], 'rb').read()
    q = quads(chargen)
    assert len(q) == 16, sorted(q)
    m = [list(r) for r in segno.make('HTTPS://CHRISKEWL.COM', error='l', boost_error=False, micro=False).matrix]
    bq = 2
    n = len(m) + 2 * bq + 1                     # 26: an even number of modules
    light = [[1] * n for _ in range(n)]
    for y in range(n):                          # (the extra row and column: dark)
        light[y][0] = light[0][y] = 0
    for y, r in enumerate(m):
        for x, v in enumerate(r):
            light[y + bq + 1][x + bq + 1] = 0 if v else 1
    rows = []
    for r in range(n // 2):
        rows.append([q[(light[2 * r][2 * c], light[2 * r][2 * c + 1],
                        light[2 * r + 1][2 * c], light[2 * r + 1][2 * c + 1])] for c in range(n // 2)])
    with open('src/stu/qrcode.asm', 'w') as f:
        f.write('; the About page\'s QR code (HTTPS://CHRISKEWL.COM), 13 x 13 screen codes\n')
        f.write('; in StrikeTerm\'s font: made by tools/qrgen.py\n')
        for r in rows:
            f.write('        !byte ' + ', '.join('$%02x' % c for c in r) + '\n')
    print('quads', {k: hex(v) for k, v in sorted(q.items())})


main()
