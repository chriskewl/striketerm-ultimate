"""StrikeTerm Ultimate - screen mockups in the shared sidamp-cbm / c64u-2600 look.
by Chris Kewl

usage: python3 tools/mockups.py FONT.ttf [OUTDIR]
FONT is the SIDAmp C64 Mono font (chriskewl/sidamp-android,
app/src/main/res/font/c64_mono.ttf). Writes PNGs to OUTDIR (docs/mockups).
Needs Pillow, fontTools and segno (QR code on the About page).
"""
import os
import sys

from PIL import ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from c64screen import (Screen, sbar, fkeys, box, dialog, put_code, big_text, qr_cells,  # noqa
                       BLACK, WHITE, CYAN, YELLOW, DGREY, MGREY, LGREY)

LBLUE, LRED, LGREEN, GREEN = 14, 10, 13, 5
VERSION = 'V0.1'


W, H = 46, 30           # the whole C64U frame in 8x8 cells, less a cell all round


def scr():
    return Screen(full=True)


def header(s):
    """name line, centered: STRIKETERM white, ULTIMATE yellow, version light grey"""
    s.put(0, 12, 'STRIKETERM', WHITE)
    s.put(0, 23, 'ULTIMATE', YELLOW)
    s.put(0, 32, VERSION, LGREY)


BOARDS = [('COMMODORE SERVER', 'COMMODORESERVER.COM', '1541', 'C64', '40', 'NEVER'),
          ('MY HOME BBS', 'BBS.EXAMPLE.COM', '6400', 'C64', '40', 'TODAY'),
          ('ANSI ART BOARD', 'ANSI.EXAMPLE.COM', '23', 'ANSI', '80', '12/01/26'),
          ('WIDE C64 BOARD', 'WIDE.EXAMPLE.COM', '6400', 'C64', '80', 'NEVER'),
          ('SMALL ANSI BOARD', 'SMALL.EXAMPLE.COM', '2323', 'ANSI', '40', 'NEVER')]
BOARDS += [('EXAMPLE BOARD %02d' % i, 'EXAMPLE.COM', '6400', 'C64', '40', 'NEVER') for i in range(6, 41)]
FAVS = {'MY HOME BBS', 'ANSI ART BOARD'}
PAGE = 18                # boards a screen


def board_list(sel=1, first=0):
    """the main screen: the phone book, one board a line, details of the
    chosen one in a rounded box (c64u-2600's game list), on the full frame"""
    s = scr()
    header(s)
    sbar(s, 1, [('BOARD LIST', 'TITLE')])
    top, n = 3, len(BOARDS)
    s.put(2, 1, 'NAME', DGREY)
    s.put(2, 29, 'PORT', DGREY)
    s.put(2, 35, 'TYPE', DGREY)
    s.put(2, 41, 'COL', DGREY)
    for i in range(PAGE):
        name, host, port, term, cols, last = BOARDS[first + i]
        r = top + i
        on = first + i == sel
        fg, bg = (BLACK, WHITE) if on else (LGREY, None)
        if on:
            s.put(r, 0, ' ' * (W - 1), fg, bg)
        if name in FAVS:
            s.put(r, 0, '♥', BLACK if on else LRED, bg)
        s.put(r, 1, name, fg, bg)
        s.put(r, 28, port.rjust(5), fg, bg)
        s.put(r, 35, term, fg, bg)
        s.put(r, 42, cols, fg, bg)
    tsize = max(1, PAGE * PAGE // n)                      # scroll bar
    tpos = top + (PAGE - tsize) * first // max(1, n - PAGE)
    for r in range(top, top + PAGE):
        put_code(s, r, W - 1, 0x66, DGREY)
    for r in range(tpos, tpos + tsize):
        put_code(s, r, W - 1, 0x20, MGREY, MGREY)
    name, host, port, term, cols, last = BOARDS[sel]
    box(s, 22, 0, 4, W)
    s.put(23, 2, name, WHITE)
    s.put(23, 25, 'LAST CALL', MGREY); s.put(23, 35, last, LGREY)
    s.put(24, 2, host + ':' + port, LGREY)
    s.put(24, 25, term + ', ' + cols + ' COLUMNS', LGREY)
    sbar(s, 27, [('%d-%d OF %d BOARDS' % (first + 1, first + PAGE, n), 'INFO')])
    fkeys(s, [('F1', 'CONNECT'), ('F3', 'SESSION'), ('F5', 'HELP'), ('F7', 'CONFIG')],
             [('F2', 'EDIT'), ('F4', 'FAVS'), ('F6', 'ABOUT'), ('F8', 'QUIT')])
    return s


def setting_rows(s, r, items, sel, i0, keyw=18, left=5):
    """config-style rows: setting medium grey, value light grey, white bar cursor"""
    i = i0
    for k, v in items:
        line = (' ' + (k + ' ' * keyw)[:keyw] + v + ' ' * 40)[:38]
        if i == sel:
            s.put(r, left, line, BLACK, WHITE)
        else:
            s.put(r, left, line[:keyw + 1], MGREY)
            s.put(r, left + keyw + 1, line[keyw + 1:], LGREY)
        r += 1
        i += 1
    return r, i


def board_edit(sel=1, unsaved=True):
    """F2 on the list: one board's own settings (config style)"""
    s = scr()
    header(s)
    sbar(s, 1, [('EDIT BOARD', 'TITLE')])
    groups = [('CONNECTION', [('NAME', 'MY HOME BBS'), ('HOST', 'BBS.EXAMPLE.COM'), ('PORT', '6400')]),
              ('TERMINAL', [('TYPE', '< C64 >'), ('COLUMNS', '< 40 >'), ('PALETTE', '< STANDARD >'),
                            ('PROTOCOL', '< ZMODEM >')]),
              ('LOGIN', [('USER NAME', 'CHRIS'), ('PASSWORD', '********')])]
    r, i = 4, 0
    for head, items in groups:
        s.put(r, 5, head, WHITE)
        r, i = setting_rows(s, r + 2, items, sel, i)
        r += 1
    s.center(23, 'CRSR UP/DOWN PICKS, RETURN EDITS', DGREY)
    s.center(24, 'LEFT/RIGHT CHANGES < > SETTINGS', DGREY)
    sbar(s, 27, [('NOT SAVED YET', 'WARN')] if unsaved else [('SAVED', 'INFO')])
    fkeys(s, [('F1', 'SAVE'), ('F3', 'DELETE'), ('', ''), ('←', 'BACK')],
             [('', ''), ('', ''), ('', ''), ('', '')])
    return s


CONFIG = [
    [('NEW BOARDS START WITH', [('TYPE', '< C64 >'), ('COLUMNS', '< 40 >'), ('PALETTE', '< STANDARD >')]),
     ('SCREEN', [('80 COLUMNS', '< FULL WIDTH >'), ('ANSI 40 LETTERS', '< C64 STYLE >'),
                 ('STATUS BAR', '< ON >')]),
     ('TERMINAL', [('LOCAL ECHO', '< OFF >')]),
     ('BUFFER', [('CAPTURE', '< OFF >'), ('BUFFER SIZE', '< 8 MB >')])],
    [('FILE TRANSFERS', [('PROTOCOL', '< ZMODEM >'), ('ZMODEM AUTO', '< ON >'), ('SAVE TO', '< DOWNLOADS/ >')]),
     ('SYSTEM', [('CPU SPEED', '< MENU SETTING >'), ('SCREENSHOTS', '< SCREENSHOTS/ >'), ('MOUSE', '< ON >')])],
]


def config(page=0, sel=1, unsaved=True):
    """F7 on the list: every setting in one place, grouped, in pages"""
    s = scr()
    header(s)
    sbar(s, 1, [('CONFIG', 'TITLE')])
    r, i = 3, 0
    for head, items in CONFIG[page]:
        s.put(r, 5, head, WHITE)
        r, i = setting_rows(s, r + 2, items, sel, i)
        r += 1
    s.center(24, 'CRSR UP/DOWN PICKS, LEFT/RIGHT CHANGES', DGREY)
    s.center(25, '+ AND - TURN THE PAGE', DGREY)
    sbar(s, 27, [('NOT SAVED YET' if unsaved else 'SAVED', 'WARN' if unsaved else 'INFO'),
                 ('PAGE %d/%d' % (page + 1, len(CONFIG)), 'PLAIN')])
    fkeys(s, [('F1', 'SAVE'), ('F3', 'DEFAULTS'), ('', ''), ('←', 'BACK')],
             [('', ''), ('', ''), ('', ''), ('', '')])
    return s


def session(online=True):
    """C= TAB while online: switch to this page and back; the board's screen
    is kept (and keeps updating) while it shows"""
    s = scr()
    header(s)
    sbar(s, 1, [('SESSION', 'TITLE')])
    if online:
        s.put(4, 4, ' ONLINE ', BLACK, GREEN)
        s.put(4, 13, '00:12:40', WHITE)
    else:
        s.put(4, 4, ' OFFLINE ', BLACK, LRED)
        s.put(4, 14, 'LOST AT 00:12:40', WHITE)
    box(s, 6, 2, 10, W - 4)
    rows = [('BOARD', 'THE EXAMPLE BBS'), ('HOST', 'BBS.EXAMPLE.COM:6400'), ('SCREEN', 'ANSI 80X25'),
            ('RECEIVED', '412 KB'), ('SENT', '3 KB'), ('SCROLLBACK', '1,204 LINES'), ('CAPTURE', 'OFF')]
    for i, (k, v) in enumerate(rows):
        s.put(7 + i, 5, k, MGREY)
        s.put(7 + i, 18, v, LGREY)
    if online:
        s.center(19, "THE BOARD'S SCREEN IS KEPT", LGREY)
        s.center(20, '12 NEW LINES SINCE YOU SWITCHED', YELLOW)
    else:
        s.center(19, "THE BOARD'S LAST SCREEN IS KEPT", LGREY)
        s.center(20, 'F1 SHOWS IT, F3 REDIALS', YELLOW)
    sbar(s, 27, [('C= TAB SWITCHES BACK', 'INFO')])
    fkeys(s, [('F1', 'BOARD'), ('F3', 'REDIAL' if not online else 'DOWNLOAD'), ('F5', 'UPLOAD'), ('F7', 'SHOT')],
             [('F2', 'BUFFER'), ('F4', 'FILES'), ('F6', 'HANG UP'), ('F8', 'LIST')],
          off=() if online else ('F5', 'F6'))
    return s


def needs(net=False):
    """shown at start-up when the machine can't run StrikeTerm Ultimate. This
    one stays a plain 40x25 C64 screen with the C64's own header layout:
    a machine without the C64U's turbo can't draw the full frame"""
    s = Screen()
    s.put(0, 8, 'STRIKETERM', WHITE)
    s.put(0, 19, 'ULTIMATE', YELLOW)
    s.put(0, 28, VERSION, LGREY)
    sbar(s, 1, [('SETUP NEEDED', 'ALERT')])
    s.center(4, 'STRIKETERM ULTIMATE NEEDS AN', LGREY)
    s.center(5, 'ULTIMATE 64 OR C64 ULTIMATE', WHITE)
    box(s, 8, 4, 9, 32)
    for i, (name, ok) in enumerate((('ULTIMATE 64 / C64U', True), ('TURBO REGISTERS', True),
                                    ('REU ENABLED', True), ('COMMAND INTERFACE', True),
                                    ('NETWORK', net))):
        s.put(10 + i, 7, name, LGREY)
        s.put(10 + i, 33 - (2 if ok else 7), 'OK' if ok else 'MISSING', GREEN if ok else YELLOW)
    s.center(19, 'TURN ON IN THE ULTIMATE MENU (F2):', LGREY)
    s.center(20, 'NETWORK SETTINGS', WHITE)
    s.center(22, 'OR USE STRIKETERM-ULTIMATE.CFG', DGREY)
    sbar(s, 24, [('PRESS ANY KEY TO RESET', 'INFO')])
    return s


def needs_plain():
    """a C64 with no Ultimate at all: everything missing"""
    s = Screen()
    s.put(0, 8, 'STRIKETERM', WHITE)
    s.put(0, 19, 'ULTIMATE', YELLOW)
    s.put(0, 28, VERSION, LGREY)
    sbar(s, 1, [('SETUP NEEDED', 'ALERT')])
    s.center(4, 'STRIKETERM ULTIMATE NEEDS AN', LGREY)
    s.center(5, 'ULTIMATE 64 OR C64 ULTIMATE', WHITE)
    box(s, 8, 4, 9, 32)
    for i, name in enumerate(('ULTIMATE 64 / C64U', 'TURBO REGISTERS', 'REU ENABLED',
                              'COMMAND INTERFACE', 'NETWORK')):
        s.put(10 + i, 7, name, LGREY)
        s.put(10 + i, 26, 'MISSING', YELLOW)
    s.center(19, 'THIS C64 CAN STILL CALL BOARDS', LGREY)
    s.center(20, 'WITH STRIKETERM 2014', WHITE)
    sbar(s, 24, [('PRESS ANY KEY TO RESET', 'INFO')])
    return s


def about(fontpath):
    """F6: like sidamp-cbm's and c64u-2600's About"""
    s = scr()
    header(s)
    sbar(s, 1, [('ABOUT', 'TITLE')])
    # QR code and the big STU V0.1 as one group, centered across the frame
    # with equal margins: QR 15, gap 2, ST U 12, gap 1, V0.1 14 (the dot
    # tucked in between 0 and 1) = 44 of 48, 2 each side
    q = (W - 44) // 2
    size = qr_cells(s, fontpath, 5, q, 'https://chriskewl.com')
    x = q + size + 2
    big_text(s, fontpath, 5, 'ST', (WHITE,) * 4, x)
    big_text(s, fontpath, 5, 'U', (YELLOW,) * 4, x + 8)
    v = x + 13
    big_text(s, fontpath, 5, '.', (LGREY,) * 4, v + 7)       # the dot first: its blank cells
    big_text(s, fontpath, 5, 'V0', (LGREY,) * 4, v)          # are then covered by 0 and 1
    big_text(s, fontpath, 5, '1', (LGREY,) * 4, v + 10)
    s.put(10, x + 1, 'STRIKETERM ULTIMATE', WHITE)
    s.put(11, x + 1, 'BY CHRIS KEWL', LGREY)
    # what it is: up to 26 characters a line, rows 13-17
    s.put(13, x + 1, 'A BBS TERMINAL FOR THE', LGREY)
    s.put(14, x + 1, 'C64 ULTIMATE: CALLS BOARDS', LGREY)
    s.put(15, x + 1, 'STRAIGHT OVER THE NETWORK', LGREY)
    s.put(16, x + 1, 'IN ANSI OR PETSCII, 40 OR', LGREY)
    s.put(17, x + 1, '80 COLUMNS, FULL SCREEN.', LGREY)
    s.put(4 + size, x + 1, 'INFO AND UPDATES:', LGREY)
    s.put(5 + size, x + 1, 'CHRISKEWL.COM', CYAN)
    s.center(23, 'SEE PAGE 2 FOR THE STRIKETERM FAMILY', DGREY)
    sbar(s, 27, [('PAGE 1/3', 'PLAIN')])
    s.put(29, 1, '+', BLACK, CYAN); s.put(29, 3, 'NEXT PAGE', LGREY)
    s.put(29, W - 8, '←', BLACK, CYAN); s.put(29, W - 6, 'BACK', LGREY)
    return s


def about2():
    """F6 page 2: where StrikeTerm comes from"""
    s = scr()
    header(s)
    sbar(s, 1, [('ABOUT: THE STRIKETERM FAMILY', 'TITLE')])
    # the boxes (19 rows) centered between the top bar (row 1) and the bottom one (row 27)
    family = [('NOVATERM', '1989-2001', 'NICK ROSSI', ' (CONTRIBUTIONS BY ERROL SMITH)',
               'THE C64 TERMINAL TO BEAT', LGREY),
              ('STRIKETERM 2013 & 2014', '2012-2014', 'ALWYZ OF AFTERLIFE', '',
               'A STREAMLINED HACK OF NOVATERM 9.6C', LGREY),
              ('STRIKETERM ULTIMATE', '2026', 'CHRIS KEWL', '',
               'NEW CODE, BUILT FOR THE C64 ULTIMATE', YELLOW)]
    left, w, top = 0, W, 5
    for i, (name, years, who, extra, what, colr) in enumerate(family):
        r = top + i * 7
        box(s, r, left, 5, w, MGREY if i < 2 else LGREY)
        s.put(r + 1, left + 2, name, WHITE if i < 2 else YELLOW)
        s.put(r + 1, left + w - 2 - len(years), years, MGREY)
        s.put(r + 2, left + 2, who, colr)
        s.put(r + 2, left + 2 + len(who), extra, MGREY)
        s.put(r + 3, left + 2, what, DGREY if i < 2 else LGREY)
        if i < 2:                                        # joined by a line down the middle
            mid = left + w // 2
            put_code(s, r + 5, mid, 0x5D, MGREY)
            put_code(s, r + 6, mid, 0x5D, MGREY)
    sbar(s, 27, [('PAGE 2/3', 'PLAIN')])
    s.put(29, 1, '-', BLACK, CYAN); s.put(29, 3, 'PREV PAGE', LGREY)
    s.put(29, 18, '+', BLACK, CYAN); s.put(29, 20, 'NEXT PAGE', LGREY)
    s.put(29, W - 8, '\u2190', BLACK, CYAN); s.put(29, W - 6, 'BACK', LGREY)
    return s


def thanks():
    """F6 page 3, like sidamp-cbm's GREETZ and c64u-2600's THANKS: a name in
    its own color, what they did under it"""
    s = scr()
    header(s)
    sbar(s, 1, [('ABOUT: THANKS', 'TITLE')])
    e = [('NICK ROSSI', 14, ['NOVATERM, WHERE IT ALL STARTED,', 'AND FOR MAKING IT FREE']),
         ('ERROL SMITH', 3, ['FINISHING NOVATERM 10']),
         ('ALWYZ', 4, ['STRIKETERM 2013 AND 2014']),
         ('GIDEON ZWEIJTZER', 13, ['THE ULTIMATE 64, THE C64U AND THE', 'COMMAND INTERFACE']),
         ('SIDAMP', 10, ['THE LOOK AND FEEL OF THE MENUS']),
         ('RUN STOP RESTORED', 7, ['THE .FPI PICTURE FORMAT (SCREENSHOTS)'])]
    r = 4
    for name, c, lines in e:
        s.put(r, 4, name, c)
        r += 1
        for t in lines:
            s.put(r, 6, t, LGREY)
            r += 1
        r += 1
    s.put(r + 1, 4, '...AND YOU, FOR CALLING!', WHITE)
    sbar(s, 27, [('PAGE 3/3', 'PLAIN')])
    s.put(29, 1, '-', BLACK, CYAN); s.put(29, 3, 'PREV PAGE', LGREY)
    s.put(29, W - 8, '\u2190', BLACK, CYAN); s.put(29, W - 6, 'BACK', LGREY)
    return s


def quit_dialog():
    s = board_list()
    dialog(s, 'QUIT', 'YOU SURE YOU WISH TO QUIT?', ['NO', 'YES'], top=12)
    return s


if __name__ == '__main__':
    fontpath = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else 'docs/mockups'
    os.makedirs(out, exist_ok=True)
    font = ImageFont.truetype(fontpath, 8)
    screens = {'board-list': board_list(), 'board-edit': board_edit(),
               'config-1': config(0), 'config-2': config(1, 0, False),
               'session': session(), 'session-lost': session(False), 'setup-needed': needs(), 'setup-needed-c64': needs_plain(),
               'about': about(fontpath), 'about-2': about2(), 'about-3': thanks(), 'quit': quit_dialog()}
    for name, s in screens.items():
        s.render(font, os.path.join(out, name + '.png'))
    print('written', out)
