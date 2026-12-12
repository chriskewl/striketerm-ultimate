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


def header(s):
    """name line, centered: STRIKETERM white, ULTIMATE yellow, version light grey"""
    s.put(0, 8, 'STRIKETERM', WHITE)
    s.put(0, 19, 'ULTIMATE', YELLOW)
    s.put(0, 28, VERSION, LGREY)


BOARDS = [('COMMODORE SERVER', 'COMMODORESERVER.COM', '1541', 'C64', '40', 'NEVER'),
          ('MY HOME BBS', 'BBS.EXAMPLE.COM', '6400', 'C64', '40', 'TODAY'),
          ('ANSI ART BOARD', 'ANSI.EXAMPLE.COM', '23', 'ANSI', '80', '12/01/26'),
          ('WIDE C64 BOARD', 'WIDE.EXAMPLE.COM', '6400', 'C64', '80', 'NEVER'),
          ('SMALL ANSI BOARD', 'SMALL.EXAMPLE.COM', '2323', 'ANSI', '40', 'NEVER')]
BOARDS += [('EXAMPLE BOARD %02d' % i, 'EXAMPLE.COM', '6400', 'C64', '40', 'NEVER') for i in range(6, 27)]
FAVS = {'MY HOME BBS', 'ANSI ART BOARD'}


def board_list(sel=1, first=0):
    """the main screen: the phone book, one board a line, details of the
    chosen one in a rounded box (c64u-2600's game list)"""
    s = Screen()
    header(s)
    sbar(s, 1, [('BOARD LIST', 'TITLE')])
    page, top, n = 12, 3, len(BOARDS)
    s.put(2, 1, 'NAME', DGREY)                            # column headings
    s.put(2, 24, 'PORT', DGREY)
    s.put(2, 30, 'TYPE', DGREY)
    s.put(2, 35, 'COL', DGREY)
    for i in range(page):
        name, host, port, term, cols, last = BOARDS[first + i]
        r = top + i
        on = first + i == sel
        fg, bg = (BLACK, WHITE) if on else (LGREY, None)
        if on:
            s.put(r, 0, ' ' * 39, fg, bg)
        if name in FAVS:
            s.put(r, 0, '♥', BLACK if on else LRED, bg)
        s.put(r, 1, name, fg, bg)
        s.put(r, 23, port.rjust(5), fg, bg)
        s.put(r, 30, term, fg, bg)
        s.put(r, 36, cols, fg, bg)
    tsize = max(1, page * page // n)                      # scroll bar
    tpos = top + (page - tsize) * first // max(1, n - page)
    for r in range(top, top + page):
        put_code(s, r, 39, 0x66, DGREY)
    for r in range(tpos, tpos + tsize):
        put_code(s, r, 39, 0x20, MGREY, MGREY)
    name, host, port, term, cols, last = BOARDS[sel]
    box(s, 16, 0, 5, 40)
    s.put(17, 2, name, WHITE)
    s.put(18, 2, host + ':' + port, LGREY)
    s.put(19, 2, term + ', ' + cols + ' COLUMNS', LGREY)
    s.put(19, 22, 'LAST CALL', MGREY); s.put(19, 32, last, LGREY)
    sbar(s, 22, [('%d-%d OF %d BOARDS' % (first + 1, first + page, n), 'INFO')])
    fkeys(s, [('F1', 'CONNECT'), ('F3', 'TERM'), ('F5', 'HELP'), ('F7', 'CONFIG')],
             [('F2', 'EDIT'), ('F4', 'FAVS'), ('F6', 'ABOUT'), ('F8', 'QUIT')])
    return s


def board_edit(sel=1, unsaved=True):
    """F2 on the list: one board's own settings (config style)"""
    s = Screen()
    header(s)
    sbar(s, 1, [('EDIT BOARD', 'TITLE')])
    items = [('NAME', 'MY HOME BBS'), ('HOST', 'BBS.EXAMPLE.COM'), ('PORT', '6400'),
             ('TYPE', '< C64 >'), ('COLUMNS', '< 40 >'), ('PALETTE', '< STANDARD >'),
             ('PROTOCOL', '< ZMODEM >'),
             ('USER NAME', 'CHRIS'), ('PASSWORD', '********')]
    for i, (k, v) in enumerate(items):
        r = 4 + i if i < 3 else (5 + i if i < 7 else 7 + i)
        line = (' ' + (k + ' ' * 12)[:12] + v + ' ' * 34)[:34]
        if i == sel:
            s.put(r, 3, line, BLACK, WHITE)
        else:
            s.put(r, 3, line[:13], MGREY)
            s.put(r, 16, line[13:], LGREY)
    s.put(3, 3, 'CONNECTION', WHITE)
    s.put(7, 3, 'TERMINAL', WHITE)
    s.put(13, 3, 'LOGIN', WHITE)
    s.center(19, 'CRSR UP/DOWN PICKS, RETURN EDITS', DGREY)
    s.center(20, 'LEFT/RIGHT CHANGES < > SETTINGS', DGREY)
    sbar(s, 22, [('NOT SAVED YET', 'WARN')] if unsaved else [('SAVED', 'INFO')])
    fkeys(s, [('F1', 'SAVE'), ('F3', 'DELETE'), ('', ''), ('←', 'BACK')],
             [('', ''), ('', ''), ('', ''), ('', '')])
    return s


CONFIG = [
    [('NEW BOARDS START WITH', [('TYPE', 'C64'), ('COLUMNS', '40'), ('PALETTE', 'STANDARD')]),
     ('TERMINAL', [('STATUS LINE', 'ON'), ('LOCAL ECHO', 'OFF')]),
     ('BUFFER', [('CAPTURE', 'OFF'), ('BUFFER SIZE', '8 MB')])],
    [('SCREEN', [('80 COLUMNS', 'FULL WIDTH'), ('ANSI 40 LETTERS', 'C64 STYLE')]),
     ('FILE TRANSFERS', [('PROTOCOL', 'ZMODEM'), ('ZMODEM AUTO', 'ON'), ('SAVE TO', 'DOWNLOADS/')])],
    [('SYSTEM', [('CPU SPEED', 'MENU SETTING'), ('SCREENSHOTS', 'SCREENSHOTS/'), ('MOUSE', 'ON')])],
]


def config(page=0, sel=1, unsaved=True):
    """F7 on the list: every setting in one place, grouped, in pages"""
    s = Screen()
    header(s)
    sbar(s, 1, [('CONFIG', 'TITLE')])
    r, i = 3, 0
    for head, items in CONFIG[page]:
        s.put(r, 3, head, WHITE)
        r += 2
        for k, v in items:
            line = (' ' + (k + ' ' * 16)[:16] + '< ' + v + ' >' + ' ' * 34)[:34]
            if i == sel:
                s.put(r, 3, line, BLACK, WHITE)
            else:
                s.put(r, 3, line[:17], MGREY)
                s.put(r, 20, line[17:], LGREY)
            r += 1
            i += 1
        r += 1
    s.center(19, 'CRSR UP/DOWN PICKS, LEFT/RIGHT CHANGES', DGREY)
    s.center(20, '+ AND - TURN THE PAGE', DGREY)
    sbar(s, 22, [('NOT SAVED YET' if unsaved else 'SAVED', 'WARN' if unsaved else 'INFO'),
                 ('PAGE %d/%d' % (page + 1, len(CONFIG)), 'PLAIN')])
    fkeys(s, [('F1', 'SAVE'), ('F3', 'DEFAULTS'), ('', ''), ('←', 'BACK')],
             [('', ''), ('', ''), ('', ''), ('', '')])
    return s


def terminal(hangup=False):
    """online: 24 lines for the board, a SIDAmp bar as the status line"""
    s = Screen()
    s.put(0, 0, 'CONNECTED TO BBS.EXAMPLE.COM:6400', LGREEN)
    s.put(2, 0, '*' * 40, LBLUE)
    s.center(4, 'WELCOME TO MY HOME BBS', WHITE)
    s.center(5, 'RUNNING ON A COMMODORE 64', CYAN)
    s.put(7, 0, '*' * 40, LBLUE)
    s.put(9, 0, 'ENTER YOUR HANDLE, OR NEW TO SIGN UP.', YELLOW)
    s.put(11, 0, 'HANDLE: ', WHITE)
    s.put(11, 8, ' ', WHITE, WHITE)
    sbar(s, 24, [('00:02:15', 'INFO'), ('MY HOME BBS', 'TITLE'), ('C= MENU', 'PLAIN')])
    if hangup:
        dialog(s, 'HANG UP', 'DISCONNECT FROM MY HOME BBS?', ['NO', 'YES'])
    return s


def terminal_menu():
    """C= in the terminal: the online menu, over the terminal screen"""
    s = terminal()
    left, w, top = 7, 24, 5
    for r in range(top - 1, top + 12):
        s.put(r, left - 1, ' ' * (w + 4), LGREY, BLACK)
    box(s, top, left, 11, w + 2, LGREY)
    t = ' ONLINE MENU '
    s.put(top, left + 1 + (w - len(t)) // 2, t, BLACK, WHITE)
    items = [('F1', 'UPLOAD'), ('F3', 'DOWNLOAD'), ('F5', 'BUFFER'), ('F7', 'SCREENSHOT'),
             ('F2', 'SIGNATURES'), ('F4', 'FILES'), ('F6', 'HANG UP'), ('←', 'BACK TO TERMINAL')]
    for i, (k, word) in enumerate(items):
        r = top + 1 + i + (1 if i >= 4 else 0)
        s.put(r, left + 2, k, BLACK, CYAN)
        s.put(r, left + 3 + len(k), word, LGREY)
    return s


def session(online=True):
    """C= TAB while online: switch to this page and back; the board's screen
    is kept (and keeps updating) while it shows"""
    s = Screen()
    header(s)
    sbar(s, 1, [('SESSION', 'TITLE')])
    if online:
        s.put(3, 2, ' ONLINE ', BLACK, GREEN)
        s.put(3, 11, '00:12:40', WHITE)
    else:
        s.put(3, 2, ' OFFLINE ', BLACK, LRED)
        s.put(3, 12, 'LOST AT 00:12:40', WHITE)
    box(s, 5, 0, 9, 40)
    rows = [('BOARD', 'THE EXAMPLE BBS'), ('HOST', 'BBS.EXAMPLE.COM:6400'), ('SCREEN', 'ANSI 80X25'),
            ('RECEIVED', '412 KB   SENT 3 KB'), ('SCROLLBACK', '1,204 LINES'), ('CAPTURE', 'OFF')]
    for i, (k, v) in enumerate(rows):
        s.put(6 + i, 2, k, MGREY)
        s.put(6 + i, 14, v, LGREY)
    if online:
        s.center(16, "THE BOARD'S SCREEN IS KEPT", LGREY)
        s.center(17, '12 NEW LINES SINCE YOU SWITCHED', YELLOW)
    else:
        s.center(16, "THE BOARD'S LAST SCREEN IS KEPT", LGREY)
        s.center(17, 'F1 SHOWS IT, F3 REDIALS', YELLOW)
    sbar(s, 22, [('C= TAB SWITCHES BACK', 'INFO')])
    fkeys(s, [('F1', 'BOARD'), ('F3', 'REDIAL' if not online else 'DOWNLD'), ('F5', 'UPLOAD'), ('F7', 'SHOT')],
             [('F2', 'BUFFER'), ('F4', 'FILES'), ('F6', 'HANG UP'), ('F8', 'LIST')],
          off=() if online else ('F5', 'F6'))
    return s


def needs(net=False):
    """shown at start-up when the machine can't run StrikeTerm Ultimate"""
    s = Screen()
    header(s)
    sbar(s, 1, [('SETUP NEEDED', 'ALERT')])
    s.center(4, 'STRIKETERM ULTIMATE NEEDS AN', LGREY)
    s.center(5, 'ULTIMATE 64 OR C64 ULTIMATE', WHITE)
    box(s, 8, 4, 8, 32)
    for i, (name, ok) in enumerate((('ULTIMATE 64 / C64U', True), ('REU ENABLED', True),
                                    ('COMMAND INTERFACE', True), ('NETWORK', net))):
        s.put(10 + i, 7, name, LGREY)
        s.put(10 + i, 33 - (2 if ok else 7), 'OK' if ok else 'MISSING', GREEN if ok else YELLOW)
    s.center(18, 'TURN ON IN THE ULTIMATE MENU (F2):', LGREY)
    s.center(19, 'NETWORK SETTINGS', WHITE)
    s.center(21, 'OR USE STRIKETERM-ULTIMATE.CFG', DGREY)
    sbar(s, 24, [('PRESS ANY KEY TO RESET', 'INFO')])
    return s


def about(fontpath):
    """F6: like sidamp-cbm's and c64u-2600's About"""
    s = Screen()
    header(s)
    sbar(s, 1, [('ABOUT', 'TITLE')])
    size = qr_cells(s, fontpath, 4, 1, 'https://chriskewl.com')
    big_text(s, fontpath, 5, 'ST', (WHITE,) * 4, 20)
    big_text(s, fontpath, 5, 'U', (YELLOW,) * 4, 28)
    s.put(8, 33, VERSION, LGREY)                          # version beside the big letters
    s.put(10, 19, 'STRIKETERM ULTIMATE', WHITE)
    s.put(11, 19, 'BY CHRIS KEWL', LGREY)
    s.put(13, 19, 'A TERMINAL FOR THE', LGREY)
    s.put(14, 19, 'C64 ULTIMATE', LGREY)
    s.put(3 + size, 19, 'INFO AND UPDATES:', LGREY)
    s.put(4 + size, 19, 'CHRISKEWL.COM', CYAN)
    s.center(21, 'BASED ON STRIKETERM 2014 BY ALWYZ', DGREY)
    sbar(s, 22, [('PAGE 1/2', 'PLAIN')])
    s.put(24, 1, '+', BLACK, CYAN); s.put(24, 3, 'NEXT PAGE', LGREY)
    s.put(24, 32, '←', BLACK, CYAN); s.put(24, 34, 'BACK', LGREY)
    return s


if __name__ == '__main__':
    fontpath = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else 'docs/mockups'
    os.makedirs(out, exist_ok=True)
    font = ImageFont.truetype(fontpath, 8)
    screens = {'board-list': board_list(), 'board-edit': board_edit(),
               'config-1': config(0), 'config-2': config(1, 0, False), 'config-3': config(2, 0, False),
               'terminal': terminal(), 'terminal-menu': terminal_menu(),
               'terminal-hangup': terminal(True), 'setup-needed': needs(), 'session': session(), 'session-lost': session(False),
               'about': about(fontpath)}
    for name, s in screens.items():
        s.render(font, os.path.join(out, name + '.png'))
    print('written', out)
