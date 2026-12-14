"""StrikeTerm Ultimate - the About pages at 40x25, for review.
by Chris Kewl

usage: python3 tools/aboutmock.py FONT.ttf OUTDIR
"""
import os
import sys

from PIL import ImageFont, Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from c64screen import (Screen, sbar, box, put_code, big_text, qr_cells,  # noqa
                       BLACK, WHITE, CYAN, YELLOW, DGREY, MGREY, LGREY)

LBLUE, LRED, LGREEN, GREEN = 14, 10, 13, 5
W = 40


def scr():
    s = Screen()
    s.mixed = True
    return s


def header(s, title):
    x = (W - 24) // 2
    s.put(0, x, 'StrikeTerm', WHITE)
    s.put(0, x + 11, 'Ultimate', YELLOW)
    s.put(0, x + 20, 'v0.4', LGREY)
    sbar(s, 1, [(title, 'TITLE')])


def key(s, row, col, cap, word):
    s.put(row, col, cap, BLACK, CYAN)
    s.put(row, col + len(cap) + 1, word, LGREY)


def keys(s, page):
    sbar(s, 23, [('Page %d/3' % page, 'PLAIN')])
    if page < 3:
        key(s, 24, 0, '+', 'Next page')
    if page > 1:
        key(s, 24, 14 if page < 3 else 0, '-', 'Prev page')
    key(s, 24, 33, 'F8', 'Back')


def page1(fp):
    s = scr()
    header(s, 'About')
    size = qr_cells(s, fp, 3, 0, 'HTTPS://CHRISKEWL.COM', error='l')
    x = size + 2
    # the text beside the QR code, centered on it (rows 3-15)
    s.put(4, x, 'StrikeTerm', WHITE)
    s.put(5, x, 'Ultimate', YELLOW)
    s.put(5, x + 9, 'v0.4', LGREY)
    s.put(6, x, 'by Chris Kewl', LGREY)
    s.put(9, x, 'A BBS terminal for all', LGREY)
    s.put(10, x, 'C64 variants, including', LGREY)
    s.put(11, x, 'the Ultimates!', LGREY)
    s.put(14, x, 'Info and updates:', MGREY)
    s.put(15, x, 'chriskewl.com', CYAN)
    s.put(18, 1, 'Test build 0.4', DGREY)
    s.put(19, 1, 'C64 Ultimate   Ultimate view (turbo)', DGREY)
    put_code(s, 19, 14, 0x5D, DGREY)           # PETSCII's vertical line
    s.put(20, 1, 'Network: 192.168.0.177', DGREY)
    keys(s, 1)
    return s


def page2():
    s = scr()
    header(s, 'The StrikeTerm Family')
    family = [('Novaterm', '1989-2001', 'Nick Rossi', 'The C64 terminal to beat', LGREY),
              ('Striketerm 2013 & 2014', '2012-2014', 'Alwyz', 'A streamlined Novaterm 9.6c', LGREY),
              ('StrikeTerm Ultimate', '2026', 'Chris Kewl', 'New code for the C64 Ultimate', YELLOW)]
    for i, (name, years, who, what, colr) in enumerate(family):
        r = 3 + i * 7
        box(s, r, 0, 5, W, MGREY if i < 2 else LGREY)
        s.put(r + 1, 2, name, WHITE if i < 2 else YELLOW)
        s.put(r + 1, W - 2 - len(years), years, MGREY)
        s.put(r + 2, 2, who, colr)
        if i == 0:
            s.put(r + 2, 2 + len(who), ' (and Errol Smith)', MGREY)
        s.put(r + 3, 2, what, DGREY if i < 2 else LGREY)
        if i < 2:
            put_code(s, r + 5, W // 2, 0x5D, MGREY)
            put_code(s, r + 6, W // 2, 0x5D, MGREY)
    keys(s, 2)
    return s


def page3():
    s = scr()
    header(s, 'Thanks')
    e = [('Nick Rossi', 14, ['Novaterm, where it all started,', 'and for making it free']),
         ('Errol Smith', 3, ['Finishing Novaterm 10']),
         ('Alwyz', 4, ['Striketerm 2013 and 2014']),
         ('Gideon Zweijtzer', 13, ['The Ultimate 64, the C64U and', 'the command interface']),
         ('SIDAmp', 10, ['The look and feel of the menus'])]
    r = 3
    for name, c, lines in e:
        s.put(r, 2, name, c)
        r += 1
        for t in lines:
            s.put(r, 4, t, LGREY)
            r += 1
        r += 1
    s.put(r, 2, '...and you, for calling!', WHITE)
    keys(s, 3)
    return s


if __name__ == '__main__':
    fp, out = sys.argv[1], sys.argv[2]
    font = ImageFont.truetype(fp, 8)
    names = []
    for n, s in (('about-40-1', page1(fp)), ('about-40-2', page2()), ('about-40-3', page3())):
        p = os.path.join(out, n + '.png')
        s.render(font, p)
        names.append(p)
    ims = [Image.open(p) for p in names]
    w, h = ims[0].size
    sheet = Image.new('RGB', (w * 3 + 16, h), (40, 40, 40))
    for i, im in enumerate(ims):
        sheet.paste(im, (i * (w + 8), 0))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(os.path.join(out, 'about-40.png'))
