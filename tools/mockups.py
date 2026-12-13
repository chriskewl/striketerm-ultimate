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
    x = (W - 24) // 2
    s.put(0, x, 'StrikeTerm', WHITE)
    s.put(0, x + 11, 'Ultimate', YELLOW)
    s.put(0, x + 20, VERSION.lower(), LGREY)


BOARDS = [('Commodore Server', 'commodoreserver.com', '1541', 'C64', '40', 'never'),
          ('My Home BBS', 'bbs.example.com', '6400', 'C64', '40', 'today'),
          ('ANSI Art Board', 'ansi.example.com', '23', 'ANSI', '80', '12/01/26'),
          ('Wide C64 Board', 'wide.example.com', '6400', 'C64', '80', 'never'),
          ('Small ANSI Board', 'small.example.com', '2323', 'ANSI', '40', 'never')]
BOARDS += [('Example Board %02d' % i, 'example.com', '6400', 'C64', '40', 'never') for i in range(6, 41)]
FAVS = {'My Home BBS', 'ANSI Art Board'}
PAGE = 18                # boards a screen


def board_list(sel=1, first=0):
    """the main screen: the phone book, one board a line, details of the
    chosen one in a rounded box (c64u-2600's game list), on the full frame"""
    s = scr()
    header(s)
    sbar(s, 1, [('Board List', 'TITLE')])
    top, n = 3, len(BOARDS)
    s.put(2, 1, 'Name', DGREY)
    s.put(2, 29, 'Port', DGREY)
    s.put(2, 35, 'Type', DGREY)
    s.put(2, 41, 'Col', DGREY)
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
    s.put(23, 25, 'Last call', MGREY); s.put(23, 35, last, LGREY)
    s.put(24, 2, host + ':' + port, LGREY)
    s.put(24, 25, term + ', ' + cols + ' columns', LGREY)
    sbar(s, 27, [('%d-%d of %d boards' % (first + 1, first + PAGE, n), 'INFO')])
    fkeys(s, [('F1', 'Connect'), ('F3', 'Session'), ('F5', 'Help'), ('F7', 'Config')],
             [('F2', 'Edit'), ('F4', 'Favs'), ('F6', 'About'), ('F8', 'Quit')])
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


def board_edit(sel=7, unsaved=True):
    """F2 on the list: one board's own settings (config style)"""
    s = scr()
    header(s)
    sbar(s, 1, [('Edit Board', 'TITLE')])
    groups = [('Connection', [('Name', 'My Home BBS'), ('Host', 'bbs.example.com'), ('Port', '6400')]),
              ('Terminal', [('Type', '< C64 >'), ('Columns', '< 40 >'), ('Palette', '< Standard >'),
                            ('Protocol', '< Zmodem >')]),
              ('Files', [('Save to', 'downloads/My Home BBS/')]),
              ('Login', [('User name', 'Chris'), ('Password', '********')])]
    r, i = 3, 0
    for head, items in groups:
        s.put(r, 5, head, WHITE)
        r, i = setting_rows(s, r + 2, items, sel, i, keyw=12)
        r += 1
    s.center(25, 'CRSR picks, RETURN edits, left/right changes', DGREY)
    sbar(s, 27, [('Not saved yet', 'WARN')] if unsaved else [('Saved', 'INFO')])
    fkeys(s, [('F1', 'Save'), ('F3', 'Delete'), ('', ''), ('←', 'Back')],
             [('', ''), ('', ''), ('', ''), ('', '')])
    return s


CONFIG = [
    [('New boards start with', [('Type', '< C64 >'), ('Columns', '< 40 >'), ('Palette', '< Standard >')]),
     ('Screen', [('80 columns', '< Full width >'), ('ANSI 40 letters', '< C64 style >'),
                 ('Status bar', '< On >')]),
     ('Terminal', [('Local echo', '< Off >')]),
     ('Buffer', [('Capture', '< Off >'), ('Buffer size', '< 8 MB >')])],
    [('File transfers', [('Protocol', '< Zmodem >'), ('Zmodem auto', '< On >'), ('Save to', '< downloads/ >')]),
     ('System', [('CPU speed', '< Menu setting >'), ('Screenshots', '< screenshots/ >'), ('Mouse', '< On >')])],
]


def config(page=0, sel=1, unsaved=True):
    """F7 on the list: every setting in one place, grouped, in pages"""
    s = scr()
    header(s)
    sbar(s, 1, [('Config', 'TITLE')])
    r, i = 3, 0
    for head, items in CONFIG[page]:
        s.put(r, 5, head, WHITE)
        r, i = setting_rows(s, r + 2, items, sel, i)
        r += 1
    s.center(24, 'CRSR up/down picks, left/right changes', DGREY)
    s.center(25, '+ and - turn the page', DGREY)
    sbar(s, 27, [('Not saved yet' if unsaved else 'Saved', 'WARN' if unsaved else 'INFO'),
                 ('Page %d/%d' % (page + 1, len(CONFIG)), 'PLAIN')])
    fkeys(s, [('F1', 'Save'), ('F3', 'Defaults'), ('', ''), ('←', 'Back')],
             [('', ''), ('', ''), ('', ''), ('', '')])
    return s


def session(online=True):
    """C= TAB while online: switch to this page and back; the board's screen
    is kept (and keeps updating) while it shows"""
    s = scr()
    header(s)
    sbar(s, 1, [('Session', 'TITLE')])
    if online:
        s.put(4, 4, ' Online ', BLACK, GREEN)
        s.put(4, 13, '00:12:40', WHITE)
    else:
        s.put(4, 4, ' Offline ', BLACK, LRED)
        s.put(4, 14, 'Lost at 00:12:40', WHITE)
    box(s, 6, 2, 10, W - 4)
    rows = [('Board', 'The Example BBS'), ('Host', 'bbs.example.com:6400'), ('Screen', 'ANSI 80x25'),
            ('Received', '412 KB'), ('Sent', '3 KB'), ('Scrollback', '1,204 lines'), ('Capture', 'Off')]
    for i, (k, v) in enumerate(rows):
        s.put(7 + i, 5, k, MGREY)
        s.put(7 + i, 18, v, LGREY)
    if online:
        s.center(19, "The board's screen is kept", LGREY)
        s.center(20, '12 new lines since you switched', YELLOW)
    else:
        s.center(19, "The board's last screen is kept", LGREY)
        s.center(20, 'F1 shows it, F3 redials', YELLOW)
    sbar(s, 27, [('C= TAB switches back', 'INFO')])
    fkeys(s, [('F1', 'Board'), ('F3', 'Redial' if not online else 'Download'), ('F5', 'Upload'), ('F7', 'Shot')],
             [('F2', 'Buffer'), ('F4', 'Files'), ('F6', 'Hang up'), ('F8', 'List')],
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
    sbar(s, 1, [('About', 'TITLE')])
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
    s.put(10, x + 1, 'StrikeTerm Ultimate', WHITE)
    s.put(11, x + 1, 'by Chris Kewl', LGREY)
    # what it is: up to 26 characters a line, rows 13-17
    s.put(13, x + 1, 'A BBS terminal for the', LGREY)
    s.put(14, x + 1, 'C64 Ultimate: calls boards', LGREY)
    s.put(15, x + 1, 'straight over the network', LGREY)
    s.put(16, x + 1, 'in ANSI or PETSCII, 40 or', LGREY)
    s.put(17, x + 1, '80 columns, full screen.', LGREY)
    s.put(4 + size, x + 1, 'Info and updates:', LGREY)
    s.put(5 + size, x + 1, 'chriskewl.com', CYAN)
    s.center(23, 'See page 2 for the StrikeTerm family', DGREY)
    sbar(s, 27, [('Page 1/3', 'PLAIN')])
    s.put(29, 1, '+', BLACK, CYAN); s.put(29, 3, 'Next page', LGREY)
    s.put(29, W - 8, '←', BLACK, CYAN); s.put(29, W - 6, 'Back', LGREY)
    return s


def about2():
    """F6 page 2: where StrikeTerm comes from"""
    s = scr()
    header(s)
    sbar(s, 1, [('About: The StrikeTerm Family', 'TITLE')])
    # the boxes (19 rows) centered between the top bar (row 1) and the bottom one (row 27)
    family = [('Novaterm', '1989-2001', 'Nick Rossi', ' (contributions by Errol Smith)',
               'The C64 terminal to beat', LGREY),
              ('Striketerm 2013 & 2014', '2012-2014', 'Alwyz of Afterlife', '',
               'A streamlined hack of Novaterm 9.6c', LGREY),
              ('StrikeTerm Ultimate', '2026', 'Chris Kewl', '',
               'New code, built for the C64 Ultimate', YELLOW)]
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
    sbar(s, 27, [('Page 2/3', 'PLAIN')])
    s.put(29, 1, '-', BLACK, CYAN); s.put(29, 3, 'Prev page', LGREY)
    s.put(29, 18, '+', BLACK, CYAN); s.put(29, 20, 'Next page', LGREY)
    s.put(29, W - 8, '\u2190', BLACK, CYAN); s.put(29, W - 6, 'Back', LGREY)
    return s


def thanks():
    """F6 page 3, like sidamp-cbm's GREETZ and c64u-2600's THANKS: a name in
    its own color, what they did under it"""
    s = scr()
    header(s)
    sbar(s, 1, [('About: Thanks', 'TITLE')])
    e = [('Nick Rossi', 14, ['Novaterm, where it all started,', 'and for making it free']),
         ('Errol Smith', 3, ['Finishing Novaterm 10']),
         ('Alwyz', 4, ['Striketerm 2013 and 2014']),
         ('Gideon Zweijtzer', 13, ['The Ultimate 64, the C64U and the', 'command interface']),
         ('SIDAmp', 10, ['The look and feel of the menus']),
         ('Run Stop Restored', 7, ['The .fpi picture format (screenshots)'])]
    r = 4
    for name, c, lines in e:
        s.put(r, 4, name, c)
        r += 1
        for t in lines:
            s.put(r, 6, t, LGREY)
            r += 1
        r += 1
    s.put(r + 1, 4, '...and you, for calling!', WHITE)
    sbar(s, 27, [('Page 3/3', 'PLAIN')])
    s.put(29, 1, '-', BLACK, CYAN); s.put(29, 3, 'Prev page', LGREY)
    s.put(29, W - 8, '\u2190', BLACK, CYAN); s.put(29, W - 6, 'Back', LGREY)
    return s


FOLDERS = ['.. (up)', 'ANSI Art', 'Demos', 'Games', 'My Home BBS', 'PETSCII', 'SID Tunes', 'Text Files',
           'Utilities']


def folder_picker(sel=4, new=False):
    """choosing where files go: walks the C64U's storage (SD, USB) through the
    command interface; F3 makes a new folder"""
    s = scr()
    header(s)
    sbar(s, 1, [('Save To', 'TITLE')])
    s.put(3, 1, 'Folder', MGREY)
    s.put(3, 8, '/Usb0/striketerm-ultimate/downloads', WHITE)
    for i, name in enumerate(FOLDERS):
        r = 5 + i
        on = i == sel
        if on:
            s.put(r, 0, ' ' * W, BLACK, WHITE)
        s.put(r, 2, name + ('' if name.startswith('..') else '/'), BLACK if on else (MGREY if name.startswith('..') else LGREY),
              WHITE if on else None)
    box(s, 22, 0, 4, W)
    s.put(23, 2, 'Files from My Home BBS go to', MGREY)
    s.put(24, 2, '.../downloads/My Home BBS/', WHITE)
    sbar(s, 27, [('9 folders', 'INFO')])
    fkeys(s, [('F1', 'Use it'), ('F3', 'New'), ('F5', 'Help'), ('\u2190', 'Back')],
             [('', ''), ('', ''), ('', ''), ('', '')])
    if new:
        left, w, top = 7, 30, 10
        for r in range(top - 1, top + 7):
            s.put(r, left - 1, ' ' * (w + 4), LGREY, BLACK)
        box(s, top, left, 6, w + 2, LGREY)
        t = ' New Folder '
        s.put(top, left + 1 + (w - len(t)) // 2, t, BLACK, WHITE)
        s.put(top + 2, left + 2, 'Name:', MGREY)
        s.put(top + 2, left + 8, 'Retro Board', WHITE)
        s.put(top + 2, left + 19, ' ', BLACK, WHITE)                     # cursor
        s.put(top + 4, left + 2, 'RETURN makes it, \u2190 cancels', DGREY)
    return s


def quit_dialog():
    s = board_list()
    dialog(s, 'Quit', 'You sure you wish to quit?', ['No', 'Yes'], top=12)
    return s


if __name__ == '__main__':
    fontpath = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else 'docs/mockups'
    os.makedirs(out, exist_ok=True)
    font = ImageFont.truetype(fontpath, 8)
    screens = {'board-list': board_list(), 'board-edit': board_edit(),
               'config-1': config(0), 'config-2': config(1, 0, False),
               'session': session(), 'session-lost': session(False), 'setup-needed': needs(), 'setup-needed-c64': needs_plain(),
               'about': about(fontpath), 'about-2': about2(), 'about-3': thanks(), 'quit': quit_dialog(), 'save-to': folder_picker(), 'save-to-new': folder_picker(new=True)}
    for name, s in screens.items():
        s.render(font, os.path.join(out, name + '.png'))
    print('written', out)
