"""StrikeTerm Ultimate - screen mockups.
by Chris Kewl

usage: python3 tools/mockups.py FONT.ttf [OUTDIR]
FONT is the SIDAmp C64 Mono font (chriskewl/sidamp-android,
app/src/main/res/font/c64_mono.ttf). Writes PNGs to OUTDIR (docs/mockups).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from c64screen import (Screen, BLACK, WHITE, RED, CYAN, PURPLE, GREEN, BLUE, YELLOW, ORANGE,  # noqa
                       BROWN, LRED, DGREY, MGREY, LGREEN, LBLUE, LGREY)

HLINE = 64          # ─ in both character sets
ARROW = '{31}'      # ←
RAINBOW = [PURPLE, LBLUE, CYAN, LGREEN, YELLOW, LRED, WHITE, LGREY, MGREY, DGREY]


def title(s, left_text):
    """top line: screen name on the left, the rainbow StrikeTerm Ultimate on the right"""
    s.put(0, 2, left_text, WHITE)
    col = 21
    for i, ch in enumerate('StrikeTerm'):
        s.put(0, col + i, ch, RAINBOW[i])
    s.put(0, 32, 'Ultimate', WHITE)


def line(s, row, color=LBLUE):
    s.fill(row, 0, 40, HLINE, color)


def key(s, row, col, k, label):
    """2014 style: key in light red, ) in brown, label in yellow"""
    s.runs(row, col, [(k, LRED), (')', BROWN), (' ' + label, YELLOW)])


def stat(s, row, col, label, value):
    """2014 style: first letter reversed light green, rest of the label yellow, value white"""
    s.runs(row, col, [(label[0], LGREEN, True), (label[1:] + ':', YELLOW), (' ' + value, WHITE)])


def main_menu():
    s = Screen()
    title(s, 'Main Menu')
    line(s, 1)
    key(s, 2, 0, 'f1', 'Main Menu');        key(s, 2, 20, 'f3', 'Terminal')
    key(s, 3, 0, 'f5', 'Dialer');           key(s, 3, 20, 'f7', 'Buffer Menu')
    key(s, 4, 1, 'g', 'Edit Signatures');   key(s, 4, 21, '@', 'Files')
    key(s, 5, 1, 'a', 'Advanced Config');   key(s, 5, 21, '*', 'Hang Up')
    key(s, 6, 1, 'l', 'Load Config');       key(s, 6, 21, 's', 'Save Config')
    line(s, 7)
    s.put(8, 1, 'Built for the C64 Ultimate: straight', WHITE)
    s.put(9, 2, 'to the network, big REU buffers and', WHITE)
    s.put(10, 1, 'turbo speed. No modem needed.', WHITE)
    s.runs(11, 2, [('HINT:', DGREY, True), (' F7 in the terminal saves a', LGREY)])
    s.put(12, 1, 'screenshot to your screenshots folder', LGREY)
    line(s, 13)
    stat(s, 14, 0, 'Connect', 'Network');   stat(s, 14, 20, 'Status', 'Offline')
    line(s, 15)
    stat(s, 16, 0, 'CPU', '16 MHz');        stat(s, 16, 20, 'Term', 'Commodore')
    line(s, 17)
    stat(s, 18, 0, 'Protocol', 'Zmodem');   stat(s, 18, 20, 'REU', '16 MB')
    line(s, 19)
    stat(s, 20, 0, 'Folder', '/Usb0/striketerm-ultimate')
    line(s, 21)
    s.runs(22, 0, [('Free REU: ', YELLOW), ('15.9 MB', WHITE)])
    s.put(22, 25, 'by Chris Kewl', LGREY)
    s.center(23, 'Based on Striketerm 2014 by Alwyz', DGREY)
    return s


def setup_check():
    s = Screen()
    title(s, 'Setup Check')
    line(s, 1)
    s.center(3, 'StrikeTerm Ultimate needs:', WHITE)
    rows = [('C64 Ultimate or Ultimate 64', 'OK'),
            ('Command interface', 'OK'),
            ('Network', 'MISSING'),
            ('REU', 'OK'),
            ('Turbo registers', '16 MHz')]
    for i, (what, state) in enumerate(rows):
        r = 5 + 2 * i
        s.put(r, 3, what, LGREY)
        dots = 37 - 3 - len(what) - len(state) - 2
        s.put(r, 3 + len(what) + 1, '.' * dots, DGREY)
        s.put(r, 37 - len(state), state, LRED if state == 'MISSING' else LGREEN)
    line(s, 15, DGREY)
    s.put(16, 1, 'The network is off. Turn it on in the', WHITE)
    s.put(17, 1, "C64U's settings menu, or run StrikeTerm", WHITE)
    s.put(18, 1, 'Ultimate from its folder so its .cfg', WHITE)
    s.put(19, 1, 'file can set it up for you.', WHITE)
    s.center(22, 'Press any key to check again', YELLOW)
    return s


def dialer():
    s = Screen()
    title(s, 'Dialer')
    line(s, 1)
    s.runs(2, 1, [('#', MGREY), ('  Name', MGREY)])
    s.put(2, 34, 'Port', MGREY)
    book = [('Commodore Server', '1541'), ('My Home BBS', '6400'), ('Club BBS', '23'),
            ('Retro Board', '6502')]
    for i in range(12):
        r = 3 + i
        num = '%2d' % (i + 1)
        if i < len(book):
            name, port = book[i]
            if i == 0:
                s.put(r, 0, ' ' * 40, WHITE, True)
                s.put(r, 0, num, WHITE, True)
                s.put(r, 4, name, WHITE, True)
                s.put(r, 38 - len(port), port, WHITE, True)
            else:
                s.put(r, 0, num, MGREY)
                s.put(r, 4, name, WHITE)
                s.put(r, 38 - len(port), port, LGREY)
        else:
            s.put(r, 0, num, DGREY)
            s.put(r, 4, '(empty)', DGREY)
    s.fill(3, 39, 12, 102, DGREY)                     # scroll bar track (checkerboard)
    s.fill(3, 39, 4, 160, MGREY)                      # thumb
    line(s, 16)
    s.runs(17, 1, [('Host: ', YELLOW), ('commodoreserver.com', WHITE)])
    s.runs(18, 1, [('Port: ', YELLOW), ('1541', WHITE)])
    s.runs(18, 20, [('Term: ', YELLOW), ('Commodore', WHITE)])
    s.runs(19, 1, [('Last call: ', YELLOW), ('never', WHITE)])
    line(s, 21)
    s.runs(22, 0, [('RETURN', LRED), (' Dial  ', YELLOW), ('E', LRED), (' Edit  ', YELLOW),
                   ('N', LRED), (' New  ', YELLOW), ('D', LRED), (' Delete', YELLOW)])
    s.runs(23, 0, [(ARROW, LRED), (' Back', YELLOW)])
    return s


def terminal():
    s = Screen()
    s.put(0, 0, 'Connecting to commodoreserver.com:1541', LGREY)
    s.put(1, 0, 'Connected.', LGREEN)
    s.put(3, 0, '*' * 40, BLUE)
    s.center(5, 'Welcome to My Home BBS', WHITE)
    s.center(6, 'Running on a Commodore 64', CYAN)
    s.put(8, 0, '*' * 40, BLUE)
    s.put(10, 0, 'Enter your handle, or NEW to sign up.', YELLOW)
    s.put(12, 0, 'Handle: ', WHITE)
    s.put(12, 8, ' ', WHITE, True)                    # cursor
    s.put(24, 0, ' ' * 40, LBLUE, True)
    s.put(24, 1, 'Online 00:02:15', LBLUE, True)
    s.put(24, 18, 'Commodore', LBLUE, True)
    s.put(24, 30, 'F1 Menu', LBLUE, True)
    return s


def menu_2014():
    """the StrikeTerm 2014 main menu exactly as captured from the release
    (screen and color memory), for comparison"""
    d = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'menu2014.json')))
    s = Screen(border=d['border'], bg=d['bg'])
    s.chars, s.cols = d['scr'], d['col']
    return s


SCREENS = {'menu-2014': menu_2014, 'main-menu': main_menu, 'setup-check': setup_check,
           'dialer': dialer, 'terminal': terminal}

if __name__ == '__main__':
    font = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else 'docs/mockups'
    os.makedirs(out, exist_ok=True)
    for name, make in SCREENS.items():
        make().render(font, os.path.join(out, name + '.png'))
        print('wrote', os.path.join(out, name + '.png'))
