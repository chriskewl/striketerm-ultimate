"""StrikeTerm Ultimate - the loader (stu.prg) tried in the emulator: a normal
start, and each way it can go wrong. by Chris Kewl

Needs what tools/stu_emu.py needs, and a StrikeTerm folder at
/tmp/uci/USB1/1-DEV/stu/ (the build's files copied there).
python3 tools/loadertest.py [case ...]
"""
import os, sys, shutil
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stu_emu
stu_emu.HOME = '/USB1/1-DEV/stu/'
R = '/tmp/uci'; D = R + '/USB1/1-DEV/stu/'

def low(m):                              # the loader's screen, at $0400
    o = []
    for r in range(25):
        s = ''
        for c in range(40):
            v = m.mem.ram[0x400 + r * 40 + c] & 0x7f
            s += chr(96 + v) if 1 <= v <= 26 else chr(v) if 32 <= v < 91 else ' ' if v == 32 else '.'
        o.append(s.rstrip())
    return '\n'.join(x for x in o if x)

def go(path, ui=None, uci=True, n=120, want='Board List', poke=None):
    os.environ['UISTART'] = path
    os.environ.pop('UIPATH', None)
    if ui: os.environ['UIPATH'] = ui
    m, h = stu_emu.boot(D + 'stu.prg', turbo=False)
    if not uci:
        r = h.u.read; h.u.read = lambda a: 0xff
    seen = ''
    for i in range(n):
        m.run(500_000)
        s = stu_emu.scr(m)
        if want in s: return 'main', i, m, h
        l = low(m)
        if want in l: return 'loader', i, m, h
    return 'none', n, m, h

def case(name, want, **k):
    w, i, m, h = go(want=want, **k)
    print('%-34s %s (%s, %d steps)' % (name, 'OK' if w != 'none' else 'FAILED', w, i))
    if w == 'none': print(low(m)); print('---'); print(stu_emu.scr(m)); print('pc %04x' % m.mpu.pc, h.u.log[-6:])
    return m, h

def moved(f, fn):
    os.rename(D + f, D + f + '.x')
    try: fn()
    finally: os.rename(D + f + '.x', D + f)

T = {}
T['here'] = lambda: case('started in its folder', 'Board List', path='/USB1/1-DEV/stu/')
T['ui'] = lambda: case('the menu\'s folder ($15)', 'Board List', path='/', ui='/USB1/1-DEV/stu/')
T['search'] = lambda: case('searched for on the drives', 'Board List', path='/', n=400)
T['nouci'] = lambda: case('command interface off', 'Command Interface is off', path='/USB1/1-DEV/stu/', uci=False)
T['nomain'] = lambda: moved('stu.reu', lambda: case('stu.reu missing', "stu.reu isn't there", path='/USB1/1-DEV/stu/'))
def other():
    d = open(D + 'stu.reu', 'rb').read()
    shutil.copy(D + 'stu.reu', '/tmp/stu.reu.keep')
    try:
        open(D + 'stu.reu', 'wb').write(d[:0x811 - 0x7ff] + b'\x12' + d[0x812 - 0x7ff:])
        case('stu.reu of another version', "another version", path='/USB1/1-DEV/stu/')
        open(D + 'stu.reu', 'wb').write(b'')
        case('stu.reu empty', "another version", path='/USB1/1-DEV/stu/')
    finally: shutil.copy('/tmp/stu.reu.keep', D + 'stu.reu')
T['other'] = other
if __name__ == '__main__':
    for t in sys.argv[1:] or T: T[t]()
