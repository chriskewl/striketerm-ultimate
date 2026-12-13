"""StrikeTerm Ultimate - UTF-8 to CP437 tables for the ANSI terminal.
by Chris Kewl

Writes src/stu/utf8tab.asm: what a UTF-8 board's characters are in CP437
(the PC set StrikeTerm draws): Latin-1 (U+00A0-U+00FF), box drawing and
blocks (U+2500-U+259F) as tables, and the other CP437 characters (Greek,
math, arrows, the symbols below 32) as a list. 0 in a table: not in CP437
(drawn as ?).
"""
import os

import re
import unicodedata


def exact(ch):
    try:
        return ch.encode('cp437')[0]
    except UnicodeEncodeError:
        return 0


def cp437(cp):
    """the CP437 byte for cp, or the nearest: an accented letter's plain
    letter; a heavy, dashed or rounded box line's light one"""
    ch = chr(cp)
    b = exact(ch)
    if b:
        return b
    base = unicodedata.normalize('NFD', ch)[0]
    if base != ch:
        b = exact(base)
        if b:
            return b
    name = unicodedata.name(ch, '')
    if name.startswith('BOX DRAWINGS'):
        n = name.replace('HEAVY', 'LIGHT').replace('ARC', 'LIGHT')
        n = re.sub(r' (DOUBLE|TRIPLE|QUADRUPLE) DASH', '', n)
        n = re.sub(r'(LEFT|RIGHT|UP|DOWN) LIGHT AND (LEFT|RIGHT|UP|DOWN) LIGHT', r'LIGHT \1 AND \2', n)
        n = n.replace('LIGHT LIGHT', 'LIGHT')
        try:
            b = exact(unicodedata.lookup(n))
        except KeyError:
            b = 0
        if not b:
            if 'HORIZONTAL' in name:
                b = 0xc4
            elif 'VERTICAL' in name:
                b = 0xb3
        return b
    return 0

# the symbols CP437 draws for 1-31 and 127 (Python's codec maps them to
# control characters)
LOW = '☺☻♥♦♣♠•◘○◙♂♀♪♫☼►◄↕‼¶§▬↨↑↓→←∟↔▲▼'
# what's left of box drawing and blocks: the nearest CP437 shape
NEAR = {0x2571: ord('/'), 0x2572: ord('\\'), 0x2573: ord('X'),
        0x2581: 0xdc, 0x2582: 0xdc, 0x2583: 0xdc, 0x2585: 0xdc, 0x2586: 0xdc,
        0x2587: 0xdc, 0x2589: 0xdb, 0x258a: 0xdb, 0x258b: 0xdd, 0x258d: 0xdd,
        0x258e: 0xdd, 0x258f: 0xdd, 0x2594: 0xdf, 0x2595: 0xde,
        0x2596: 0xdc, 0x2597: 0xdc, 0x2598: 0xdf, 0x2599: 0xdb, 0x259a: 0xb1,
        0x259b: 0xdb, 0x259c: 0xdb, 0x259d: 0xdf, 0x259e: 0xb1, 0x259f: 0xdb,
        0xa7: 0x15, 0xb6: 0x14}


SHAPE = {frozenset('UDLR'): 0xc5, frozenset('UDR'): 0xc3, frozenset('UDL'): 0xb4,
         frozenset('DLR'): 0xc2, frozenset('ULR'): 0xc1, frozenset('DR'): 0xda,
         frozenset('DL'): 0xbf, frozenset('UR'): 0xc0, frozenset('UL'): 0xd9,
         frozenset('LR'): 0xc4, frozenset('UD'): 0xb3, frozenset('L'): 0xc4,
         frozenset('R'): 0xc4, frozenset('U'): 0xb3, frozenset('D'): 0xb3}


def junction(cp):
    """a box line that isn't in CP437 (heavy, dashed, rounded, mixed): the
    light one going the same ways"""
    n = unicodedata.name(chr(cp), '')
    if not n.startswith('BOX DRAWINGS'):
        return 0
    d = set()
    for w in n.split():
        d |= set({'VERTICAL': 'UD', 'HORIZONTAL': 'LR', 'UP': 'U', 'DOWN': 'D',
              'LEFT': 'L', 'RIGHT': 'R'}.get(w, ''))
    return SHAPE.get(frozenset(d), 0)


here = os.path.dirname(os.path.abspath(__file__))
out = ['; made by tools/utf8tab.py - UTF-8 to CP437', '']
lat = [NEAR.get(c) or cp437(c) for c in range(0xa0, 0x100)]
box = [NEAR.get(c) or exact(chr(c)) or junction(c) or cp437(c) for c in range(0x2500, 0x25a0)]
out.append('u8lat   ; U+00A0-U+00FF')
for i in range(0, 96, 16):
    out.append('        !byte ' + ', '.join('$%02x' % b for b in lat[i:i + 16]))
out.append('u8box   ; U+2500-U+259F')
for i in range(0, 160, 16):
    out.append('        !byte ' + ', '.join('$%02x' % b for b in box[i:i + 16]))
extra = {}
for b in range(0x80, 0x100):
    cp = ord(bytes([b]).decode('cp437'))
    if not (0xa0 <= cp <= 0xff or 0x2500 <= cp <= 0x259f):
        extra[cp] = b
for i, ch in enumerate(LOW):
    extra.setdefault(ord(ch), i + 1)
extra.setdefault(0x2302, 0x7f)
items = sorted(extra.items())
out.append('; the rest: code point (word), CP437 byte; $0000 ends it')
out.append('u8more')
for cp, b in items:
    out.append('        !word $%04x' % cp)
    out.append('        !byte $%02x' % b)
out.append('        !word 0')
open(os.path.join(here, '..', 'src', 'stu', 'utf8tab.asm'), 'w').write('\n'.join(out) + '\n')
print(len(items), 'more')
