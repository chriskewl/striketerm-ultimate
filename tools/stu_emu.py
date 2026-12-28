"""(needs fullc64.py from SIDAmp's tools, py65 and the C64 ROMs; not in this repo)
Run StrikeTerm Ultimate's release .prg in fullc64 (py65) with an emulated
REU and Ultimate command interface (DOS on a folder, network, control), to
find where start-up hangs."""
import os, sys, time
sys.path.insert(0, '/home/claude/sidamp-src/tools')
import fullc64

ROOT = '/tmp/uci'                      # the Ultimate's filesystem
HOME = '/USB1/1-DEV/stu/'      # where the program is run from


class UCI:
    def __init__(self, m):
        self.m = m
        self.cmd = []
        self.data = []
        self.stat = []
        self.state = 0                 # 0 idle, $20 data last
        self.err = 0
        self.path = os.environ.get('UISTART', HOME)
        self.f = None
        self.log = []

    def read(self, a):
        if a == 0xDF1C:
            v = self.state | self.err
            if self.data: v |= 0x80
            if self.stat: v |= 0x40
            return v
        if a == 0xDF1D: return 0xC9
        if a == 0xDF1E: return self.data.pop(0) if self.data else 0
        if a == 0xDF1F: return self.stat.pop(0) if self.stat else 0
        return 0xFF

    def write(self, a, v):
        if a == 0xDF1D:
            self.cmd.append(v)
        elif a == 0xDF1C:
            if v & 1: self.run()
            if v & 2:                                                    # acknowledged
                q = getattr(self, 'queue', [])
                if q:
                    d = q.pop(0); self.data = list(d); self.stat = []
                    self.state = 0x30 if q else 0x20
                else:
                    self.state = 0; self.data = []; self.stat = []
            if v & 4: self.state = 0; self.data = []; self.stat = []; self.queue = []
            if v & 8: self.err = 0

    def answer(self, data=b'', st='00,OK'):
        self.data = list(data)
        self.stat = list(st.encode())
        self.state = 0x20

    def full(self, name):
        p = name if name.startswith('/') else self.path + name
        return ROOT + p

    def run(self):
        c = self.cmd; self.cmd = []
        t, op, args = c[0], c[1], bytes(c[2:])
        # the Ultimate's buffer: this command over the last one's leftovers
        old = getattr(self, 'cbuf', b'')
        self.cbuf = bytes(c) + old[len(c):]
        if op == 0x08:                 # FILE_STAT doesn't end the name: it reads
            tail = self.cbuf[2:]       # on into what the last command left
            args = tail.split(b'\0', 1)[0]
        self.log.append((t, op, args[:40]))
        if t == 1:                     # DOS
            if op == 0x11:             # CHANGE_DIR
                p = args.decode('latin1')
                q = p if p.startswith('/') else self.path + p
                if not q.endswith('/'): q += '/'
                q = os.path.normpath(q).replace('\\', '/') + '/'
                if q == '//': q = '/'
                if os.path.isdir(ROOT + q): self.path = q; self.answer()
                else: self.answer(st='84,DIRECTORY NOT FOUND')
            elif op == 0x15:           # COPY_UI_PATH: the menu's folder (UIPATH)
                u = os.environ.get('UIPATH')
                if u and os.environ.get('UIMOVE'): self.path = u; self.answer()
                elif u: self.answer(u.encode())          # issue 1185: the path, no move
                else: self.answer(st='21,UNKNOWN COMMAND')
            elif op == 0x17:           # COPY_HOME_PATH (HOMEDIR): there, and its path
                u = os.environ.get('HOMEDIR')
                if u and os.path.isdir(ROOT + u): self.path = u; self.answer(u.encode())
                else: self.answer(st='83,NO HOME')
            elif op == 0x12:           # GET_PATH
                self.answer(self.path.encode())
            elif op == 0x02:           # OPEN_FILE
                mode, name = args[0], args[1:].decode('latin1')
                fp = self.full(name)
                if mode & 2:
                    self.f = open(fp, 'wb'); self.answer()
                elif os.path.isfile(fp):
                    self.f = open(fp, 'rb'); self.answer()
                else:
                    self.answer(st='62,FILE NOT FOUND')
            elif op == 0x04:           # READ_DATA
                n = args[0] | args[1] << 8
                d = self.f.read(n) if self.f else b''
                self.answer(d)
            elif op == 0x05:           # WRITE_DATA
                if self.f: self.f.write(args[2:])
                self.answer()
            elif op == 0x03:           # CLOSE_FILE
                if self.f: self.f.close()
                self.f = None; self.answer()
            elif op == 0x09:           # DELETE_FILE
                fp = self.full(args.decode('latin1'))
                if os.path.isfile(fp): os.remove(fp); self.answer()
                else: self.answer(st='62,FILE NOT FOUND')
            elif op == 0x0A:           # RENAME_FILE: old, 0, new
                a, b = args.split(b'\0', 1)
                os.rename(self.full(a.decode('latin1')), self.full(b.decode('latin1'))); self.answer()
            elif op == 0x08:           # FILE_STAT: size(4) date time ext attrib name
                fp = self.full(args.decode('latin1'))
                if os.path.exists(fp):
                    n = os.path.getsize(fp)
                    self.answer(n.to_bytes(4, 'little') + bytes(4) + b'   ' + bytes([0x10 if os.path.isdir(fp) else 0]) + os.path.basename(fp).encode())
                else: self.answer(st='62,FILE NOT FOUND')
            elif op == 0x07:           # FILE_INFO (the open file)
                if self.f:
                    n = os.fstat(self.f.fileno()).st_size
                    self.answer(n.to_bytes(4, 'little') + bytes(4) + b'   ' + b'\0' + b'x')
                else: self.answer(st='44,NO FILE OPEN')
            elif op == 0x06:           # FILE_SEEK
                if self.f: self.f.seek(int.from_bytes(args[:4], 'little'))
                self.answer()
            elif op == 0x16:           # CREATE_DIR
                fp = self.full(args.decode('latin1'))
                try: os.mkdir(fp); self.answer()
                except OSError: self.answer(st='83,CANNOT CREATE DIR')
            elif op == 0x13:           # OPEN_DIR
                self.dirl = sorted(os.listdir(ROOT + self.path))
                self.answer()
            elif op == 0x14:           # READ_DIR: a packet a name
                pk = []
                for nme in getattr(self, 'dirl', []):
                    full = ROOT + self.path + nme
                    pk.append(bytes([0x10 if os.path.isdir(full) else 0]) + nme.encode('latin1'))
                if not pk: self.answer(st='00,OK'); return
                self.data = list(pk[0]); self.stat = list(b'00,OK')
                self.queue = pk[1:]
                self.state = 0x30 if self.queue else 0x20
            elif op == 0x26:           # GET_TIME
                self.answer(b'SUN 2026/12/13 22:50:00' if args[:1] == b'\x01' else b'2026/12/13 22:50:00')
            else:
                self.answer(st='21,UNKNOWN COMMAND')
        elif t == 3:                   # network
            if op == 0x02: self.answer(b'\x01')
            elif op == 0x07:           # OPEN_TCP: port, host -> a real socket
                import socket as _s
                port = args[0] | args[1] << 8
                host = args[2:].split(b'\0')[0].decode('latin1')
                try:
                    so = _s.create_connection((host, port), 5)
                    so.setblocking(False)
                    self.socks = getattr(self, 'socks', {})
                    sid = len(self.socks) + 1
                    self.socks[sid] = so
                    self.answer(bytes([sid]))
                except OSError:
                    self.answer(st='03,CONNECTION REFUSED')
            elif op == 0x10:           # READ_SOCKET: sock, max
                so = getattr(self, 'socks', {}).get(args[0])
                n = args[1] | args[2] << 8
                if os.environ.get('RANDCHUNK'):
                    import random; n = random.randint(1, n)
                try:
                    d = so.recv(n) if so else b''
                    if not d: self.answer(b'\0\0', '01,CONNECTION CLOSED BY HOST')
                    else: self.answer(bytes([len(d) & 255, len(d) >> 8]) + d)
                except BlockingIOError:
                    self.answer(b'\0\0', '02,NO DATA')
                except OSError:
                    self.answer(b'\0\0', '01,CONNECTION CLOSED BY HOST')
            elif op == 0x11:           # WRITE_SOCKET: sock, bytes
                so = getattr(self, 'socks', {}).get(args[0])
                try:
                    if so:
                        so.setblocking(True); so.sendall(args[1:]); so.setblocking(False)
                    self.answer()
                except OSError:
                    self.answer(st='01,CONNECTION CLOSED BY HOST')
            elif op == 0x09:           # CLOSE_SOCKET
                so = getattr(self, 'socks', {}).pop(args[0], None)
                if so: so.close()
                self.answer()
            elif op == 0x05: self.answer(bytes([192, 168, 0, 177, 255, 255, 255, 0, 192, 168, 0, 1]))
            else: self.answer(st='21,UNKNOWN COMMAND')
        elif t == 4:                   # control
            if op == 0x28: self.answer(b'C64 Ultimate')
            else: self.answer(st='21,UNKNOWN COMMAND')
        else:
            self.answer(st='21,UNKNOWN COMMAND')


class REU:
    def __init__(self, m):
        self.m = m
        self.ram = bytearray(16 << 20)
        self.r = [0] * 11

    def read(self, a):
        i = a - 0xDF00
        if i == 0: return 0x10         # status: 512K+ chips
        if i < 11: return self.r[i]
        return 0xFF

    def write(self, a, v):
        i = a - 0xDF00
        self.r[i] = v
        if i == 1 and v & 0x80:
            mem = self.m.mem
            c64 = self.r[2] | self.r[3] << 8
            reu = self.r[4] | self.r[5] << 8 | self.r[6] << 16
            n = self.r[7] | self.r[8] << 8 or 65536
            for k in range(n):
                ca = (c64 + k) & 0xFFFF; ra = (reu + k) & 0xFFFFFF
                if v & 3 == 0: self.ram[ra] = mem.ram[ca] if not (0xD000 <= ca < 0xE000) else mem[ca]
                elif v & 3 == 1:
                    if 0xD000 <= ca < 0xE000: mem[ca] = self.ram[ra]   # (I/O: the color RAM)
                    else: mem.ram[ca] = self.ram[ra]
            if not v & 0x20:           # no autoload: the registers move on
                c64 += n; reu += n
                self.r[2], self.r[3] = c64 & 255, c64 >> 8 & 255
                self.r[4], self.r[5], self.r[6] = reu & 255, reu >> 8 & 255, reu >> 16 & 255


class Hooks:
    def __init__(self, m):
        self.u = UCI(m); self.reu = REU(m)
    def read(self, a):
        return self.u.read(a) if a >= 0xDF1C else self.reu.read(a)
    def write(self, a, v):
        return self.u.write(a, v) if a >= 0xDF1C else self.reu.write(a, v)


def scr(m):
    out = []
    for r in range(25):
        s = ''
        for c in range(40):
            v = m.mem.ram[0xC000 + r * 40 + c] & 0x7F
            if 1 <= v <= 26: s += chr(96 + v)
            elif 0x41 <= v <= 0x5A: s += chr(v)
            elif 32 <= v < 64: s += chr(v)
            else: s += '.'
        out.append(s.rstrip())
    return '\n'.join(out)


def boot(prg, maxcyc=200_000_000, until=None, turbo=True):
    d = '/tmp/blank.d64'
    if not os.path.exists(d): open(d, 'wb').write(bytes(174848))
    m = fullc64.C64(d)
    m.turbo_reg = turbo
    h = Hooks(m)
    m.mem.reu_read = h.read; m.mem.reu_write = h.write
    m.booted()
    data = open(prg, 'rb').read()
    la = data[0] | data[1] << 8
    for i, b in enumerate(data[2:]): m.mem.ram[la + i] = b
    m.acc = True
    m.mpu.pc = 0x080D
    m.mpu.sp = 0xF6
    return m, h


if __name__ == '__main__':
    import collections
    prg = sys.argv[1]
    m, h = boot(prg)
    seen = collections.Counter()
    step = 2_000_000
    for i in range(int(sys.argv[2]) if len(sys.argv) > 2 else 60):
        m.run(step)
        pcs = m.mpu.pc
        print('t=%d pc=$%04x  uci cmds=%d last=%s' % (i, pcs, len(h.u.log), h.u.log[-1] if h.u.log else None))
        if i % 5 == 4: print(scr(m))
