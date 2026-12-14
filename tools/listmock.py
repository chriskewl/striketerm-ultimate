"""StrikeTerm Ultimate - board list with Manual dial and favorites, and the
Help pages, at 40x25, for review.
by Chris Kewl

usage: python3 tools/listmock.py FONT.ttf OUTDIR
"""
import os
import sys

from PIL import ImageFont, Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from c64screen import (sbar, box, put_code, BLACK, WHITE, CYAN, YELLOW, DGREY, MGREY, LGREY)  # noqa
from aboutmock import scr, header, key, W

LBLUE, LRED, LGREEN = 14, 10, 13

BOARDS = [('Cottonwood BBS', '6502', 'C64', '40', 1), ('Particles! BBS', '6400', 'C64', '40', 0),
          ('The Oasis BBS', '6400', 'C64', '40', 0), ('The Cabin BBS', '6400', 'C64', '40', 0),
          ('Citadel 64', '6400', 'C64', '40', 0), ('C64U Club', '6400', 'C64', '40', 0),
          ('Taco Pronto', '2064', 'C64', '40', 0), ('RetroBBS', '6402', 'C64', '40', 1),
          ('RetroCampus ANSI', '8088', 'ANSI', '80', 0), ('RetroCampus PETSCII', '6510', 'C64', '40', 0),
          ('RetroCampus Linux', '8086', 'UTF8', '80', 0)]


def fkey(s, r, c, cap, word, on=True):
    s.put(r, c, cap, BLACK, CYAN if on else DGREY)
    s.put(r, c + 3, word, LGREY if on else DGREY)


def board_list(sel=7, favs=False):
    s = scr()
    header(s, 'Favorites' if favs else 'Board List')
    s.put(2, 1, 'Name', DGREY)
    s.put(2, 25, 'Port', DGREY)
    s.put(2, 30, 'Type', DGREY)
    s.put(2, 36, 'Col', DGREY)
    rows = [(b[0], b[1], b[2], b[3], b[4], LGREY) for b in BOARDS if b[4] or not favs]
    if not favs:
        rows.append(('Quick Connect', '', '', '', 0, LBLUE))
        rows.append(('+ Add a board', '', '', '', 0, DGREY))
    for i, (name, port, typ, col, fav, c) in enumerate(rows[:13]):
        r = 3 + i
        on = i == sel
        fg, bg = (BLACK, WHITE) if on else (c, None)
        if on:
            s.put(r, 0, ' ' * W, fg, bg)
        if fav and not favs:                    # (the favorites list: no hearts)
            s.put(r, 0, '♥', BLACK if on else LRED, bg)
        s.put(r, 1, name, fg, bg)
        s.put(r, 25, port, fg, bg)
        s.put(r, 30, typ, fg, bg)
        s.put(r, 36, col, fg, bg)
    if not favs:
        for r in range(3, 16):                   # scroll bar: 14 entries
            put_code(s, r, 39, 0x66, DGREY)
        for r in range(3, 15):
            put_code(s, r, 39, 0x20, MGREY, MGREY)
    box(s, 17, 0, 5, W, LGREY)                   # a blank line under the list,
    b = [x for x in BOARDS if x[4] or not favs][sel]   # the box down to the bar
    s.put(18, 2, b[0], WHITE)
    if b[4] and not favs:
        s.put(18, 27, '♥', LRED)
        s.put(18, 29, 'Favorite', LGREY)
    s.put(19, 2, {'RetroBBS': 'lu8fjh-c64.ddns.net:6402',
                  'Cottonwood BBS': 'cottonwoodbbs.dyndns.org:6502'}[b[0]], LGREY)
    s.put(20, 2, 'C64, 40 columns', LGREY)
    sbar(s, 22, [('2 favorites' if favs else '12 boards', 'INFO')])
    fkey(s, 23, 0, 'F1', 'Connect')
    fkey(s, 23, 11, 'F3', 'Session', False)
    fkey(s, 23, 22, 'F5', 'Help')
    fkey(s, 23, 31, 'F7', 'Config')
    fkey(s, 24, 0, 'F2', 'Edit')
    fkey(s, 24, 11, 'F4', 'All' if favs else 'Favs')
    fkey(s, 24, 22, 'F6', 'About')
    fkey(s, 24, 33, 'F8', 'Quit')
    return s


def help1():
    s = scr()
    header(s, 'Help')
    r = 3
    for title, items in (
            ('Board list', [('CRSR', 'Choose a board'), ('RETURN', 'Call it (or F1)'),
                            ('F2', 'Edit it'), ('*', 'Favorite on or off'),
                            ('F4', 'Favorites only, or all'),
                            ('DEL', 'Delete it')]),
            ('On a board', [('C= F1', 'Menu: the session page'), ('C= F3', 'Record to a file'),
                            ('C= F5', 'Scroll back'), ('C= F7', 'End the call'),
                            ('CTRL A-Z', 'Control codes (ANSI boards)')])):
        s.put(r, 1, title, WHITE)
        r += 1
        for k, t in items:
            c = 2
            for cap in (k if isinstance(k, tuple) else (k,)):   # separate keys: either one
                s.put(r, c, cap, BLACK, CYAN)
                c += len(cap) + 1
            s.put(r, 12, t, LGREY)
            r += 1
        r += 1
    s.put(r, 1, 'F1-F8 alone go to the board.', MGREY)
    sbar(s, 23, [('Page 1/2', 'PLAIN')])
    key(s, 24, 0, '+', 'Next page')
    key(s, 24, 33, 'F8', 'Back')
    return s


def help2():
    s = scr()
    header(s, 'Help')
    r = 3
    for title, items in (
            ('Scrolling back', [('CRSR', 'A line'), ('F1 F7', 'A page'), ('HOME', 'The oldest'),
                                ('RUN/STOP', 'Back to the board')]),
            ('Session page', [('F3', 'Capture on or off'), ('F5', 'Save the whole call'),
                              ('F6', 'Hang up'), ('F8', 'Board list')])):
        s.put(r, 1, title, WHITE)
        r += 1
        for k, t in items:
            s.put(r, 2, k, BLACK, CYAN)
            s.put(r, 12, t, LGREY)
            r += 1
        r += 1
    s.put(r, 1, 'Files go in st-ultimate/downloads.', MGREY)
    s.put(r + 1, 1, 'More: chriskewl.com', MGREY)
    sbar(s, 23, [('Page 2/2', 'PLAIN')])
    key(s, 24, 0, '-', 'Prev page')
    key(s, 24, 33, 'F8', 'Back')
    return s


if __name__ == '__main__':
    fp, out = sys.argv[1], sys.argv[2]
    font = ImageFont.truetype(fp, 8)
    names = []
    for n, s in (('list-40', board_list()), ('favs-40', board_list(1, True)), ('help-40-1', help1())):
        p = os.path.join(out, n + '.png')
        s.render(font, p)
        names.append(p)
    ims = [Image.open(p) for p in names]
    w, h = ims[0].size
    sheet = Image.new('RGB', (w * 3 + 16, h), (40, 40, 40))
    for i, im in enumerate(ims):
        sheet.paste(im, (i * (w + 8), 0))
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(os.path.join(out, 'list-help-40.png'))
