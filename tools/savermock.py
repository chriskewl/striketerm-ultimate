"""StrikeTerm Ultimate - the screen saver: Chris Kewl's Rainbow 64 logo
(tools/rainbow64_logo.py, from SIDAmp's design) drifting on a black screen.
the time under it. Two frames, for review.
by Chris Kewl

usage: python3 tools/savermock.py FONT.ttf OUTDIR
"""
import os
import sys

from PIL import ImageFont, Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from c64screen import put_code, DGREY, MGREY  # noqa
from aboutmock import scr
import rainbow64_logo


def frame(row, col, clock):
    s = scr()
    for r, cells in enumerate(rainbow64_logo.logo()):
        for c, (code, color) in enumerate(cells):
            if code != 32:
                put_code(s, row + r, col + c, code, color)
    pass                                         # (no time: not every machine has a clock)
    return s


if __name__ == '__main__':
    fp, out = sys.argv[1], sys.argv[2]
    font = ImageFont.truetype(fp, 8)
    names = []
    for n, s in (('saver-1', frame(5, 6, '9:26 PM')), ('saver-2', frame(15, 23, '9:31 PM'))):
        p = os.path.join(out, n + '.png')
        s.render(font, p)
        names.append(p)
    ims = [Image.open(p) for p in names]
    w, h = ims[0].size
    sheet = Image.new('RGB', (w * 2 + 8, h), (40, 40, 40))
    for i, im in enumerate(ims):
        sheet.paste(im, (i * (w + 8), 0))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(os.path.join(out, 'saver.png'))
