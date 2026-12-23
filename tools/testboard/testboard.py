#!/usr/bin/env python3
"""STU Test Board: a small BBS for testing StrikeTerm Ultimate's file transfers.

by Chris Kewl - part of https://github.com/chriskewl/striketerm-ultimate

Every transfer protocol StrikeTerm Ultimate supports, both ways, with known
test files, and every upload checked byte for byte (PASS or FAIL):

  Punter (C1), Multi-Punter, Xmodem, Xmodem-CRC, Xmodem-1K, Ymodem batch,
  Zmodem, Kermit

Xmodem, Ymodem and Zmodem run through lrzsz (sx/sb/sz, rx/rb/rz) and Kermit
through G-Kermit, so the terminal is tested against reference programs.
Punter and Multi-Punter are done here (no standard Unix program has them).

Two ports: 6464 speaks telnet (IAC escaping, CR NUL), 6465 is raw TCP. C64
boards come both ways, so StrikeTerm is tested on both.

Run:  python3 testboard.py [--data DIR] [--telnet-port 6464] [--raw-port 6465]
For a test network only: no logins, and anyone who connects can upload.
"""

import argparse
import hashlib
import os
import random
import select
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time
import zlib

VERSION = "1.1"
IDLE = 600                      # seconds with no key: hang up
START = 120                     # seconds to set up the other side (hub tests are slow)
RZT = "300"                     # lrzsz receivers: tenths of a second a try (default 100)
UPMAX = 4 * 1024 * 1024         # bytes one upload session may write
LOG_LOCK = threading.Lock()


def log(*a):
    with LOG_LOCK:
        print(time.strftime("%Y-%m-%d %H:%M:%S"), *a, flush=True)


# ---------------------------------------------------------------------------
# The test files: the same bytes on every board (a fixed seed), with the
# troublesome bytes in them on purpose: 255 (telnet's IAC, twice in a row
# too), CR NUL, CR LF, XON/XOFF, CAN, ^Z, and Punter's handshake words.

TRICKY = (b"\xff\xff\xff\x00\x0d\x00\x0d\x0a\x11\x13\x18\x18\x18\x1a\x1a"
          b"\x03\x04\x09\x7f\x80\x8d\xfe\xfd\xfb\xfaGOOBADACKS/BSYN\xff\x0d")

# name, size, Punter/Multi-Punter type (P = PRG, S = SEQ), what it tests
FILES = [
    ("small.prg", 100, "P", "one short block"),
    ("exact.prg", 4096, "P", "exactly 32 Xmodem blocks, 4 of 1K"),
    ("punter.prg", 2480, "P", "exactly 10 full Punter blocks"),
    ("odd.seq", 12345, "S", "an odd size, a SEQ file"),
    ("large.prg", 65537, "P", "over 64K: 16-bit block counts"),
]


def make_file(name, size):
    rnd = random.Random(zlib.crc32(name.encode()))
    data = bytearray(rnd.getrandbits(8) for _ in range(size))
    if name.endswith(".prg") and size >= 2:
        data[0:2] = b"\x01\x08"            # a load address: $0801
    pos = 2
    while pos + len(TRICKY) < size:        # the hard bytes, all through it
        data[pos:pos + len(TRICKY)] = TRICKY
        pos += 997
    if size > 2:
        data[-1] = 0xff                    # and as the very last byte
    return bytes(data)


def setup_files(ddir):
    os.makedirs(ddir, exist_ok=True)
    out = {}
    for name, size, ptype, why in FILES:
        data = make_file(name, size)
        path = os.path.join(ddir, name)
        if not os.path.exists(path) or open(path, "rb").read() != data:
            with open(path, "wb") as f:
                f.write(data)
        out[name] = data
    return out


def crc_text(data):
    return "%08X" % (zlib.crc32(data) & 0xffffffff)


# ---------------------------------------------------------------------------
# The line: telnet or raw, with a byte buffer and timeouts

IAC, DONT, DO, WONT, WILL, SB, SE = 255, 254, 253, 252, 251, 250, 240
O_BINARY, O_ECHO, O_SGA = 0, 1, 3


class Hangup(Exception):
    pass


class Line:
    def __init__(self, sock, telnet):
        self.sock = sock
        self.telnet = telnet
        self.buf = bytearray()
        self.tstate = 0           # telnet decoder state
        self.tverb = 0
        self.cr = False           # (the last byte in was a CR)
        self.bin_in = False       # the client sends binary (no CR NUL)
        self.bin_out = False      # we send binary
        self.petscii = False
        self.last = time.time()
        if telnet:
            self.raw_send(bytes([IAC, WILL, O_ECHO, IAC, WILL, O_SGA,
                                 IAC, DO, O_SGA, IAC, WILL, O_BINARY,
                                 IAC, DO, O_BINARY]))

    # out
    def raw_send(self, data):
        try:
            self.sock.sendall(data)
        except OSError:
            raise Hangup()

    def send(self, data):
        if self.telnet:
            data = data.replace(b"\xff", b"\xff\xff")
            if not self.bin_out:
                out = bytearray()
                for b in data:
                    out.append(b)
                    if b == 13:
                        out.append(0)      # NVT: a bare CR is CR NUL
                data = bytes(out)
        self.raw_send(data)

    # in
    def _decode(self, chunk):
        if not self.telnet:
            self.buf += chunk
            return
        for b in chunk:
            st = self.tstate
            if st == 0:
                if b == IAC:
                    self.tstate = 1
                    continue
                if self.cr and not self.bin_in and b == 0:
                    self.cr = False         # CR NUL: just the CR
                    continue
                self.cr = (b == 13)
                self.buf.append(b)
            elif st == 1:
                if b == IAC:
                    self.tstate = 0
                    self.cr = False
                    self.buf.append(255)
                elif b == SB:
                    self.tstate = 3
                elif b in (WILL, WONT, DO, DONT):
                    self.tverb = b
                    self.tstate = 2
                else:
                    self.tstate = 0
            elif st == 2:
                self.tstate = 0
                self._option(self.tverb, b)
            elif st == 3:
                if b == IAC:
                    self.tstate = 4
            elif st == 4:
                self.tstate = 0 if b == SE else 3

    def _option(self, verb, opt):
        if opt == O_BINARY:
            if verb == DO:
                self.bin_out = True
            elif verb == DONT:
                self.bin_out = False
            elif verb == WILL:
                self.bin_in = True
            elif verb == WONT:
                self.bin_in = False
        elif verb == DO and opt not in (O_ECHO, O_SGA, O_BINARY):
            self.raw_send(bytes([IAC, WONT, opt]))
        elif verb == WILL and opt not in (O_SGA, O_BINARY):
            self.raw_send(bytes([IAC, DONT, opt]))

    def fill(self, timeout):
        """Wait up to timeout for bytes; False on a timeout."""
        try:
            r, _, _ = select.select([self.sock], [], [], timeout)
        except (OSError, ValueError):
            raise Hangup()
        if not r:
            return False
        try:
            chunk = self.sock.recv(4096)
        except OSError:
            raise Hangup()
        if not chunk:
            raise Hangup()
        self.last = time.time()
        self._decode(chunk)
        return True

    def getbyte(self, timeout):
        end = time.time() + timeout
        while not self.buf:
            left = end - time.time()
            if left <= 0 or not self.fill(left):
                if not self.buf:
                    return None
        return self.buf.pop(0)

    def drain(self, seconds):
        end = time.time() + seconds
        while True:
            left = end - time.time()
            if left <= 0:
                break
            self.fill(left)
        self.buf.clear()

    # text
    def text(self, s):
        if self.petscii:
            out = bytearray()
            for ch in s:
                o = ord(ch)
                if ch == "\n":
                    out.append(13)
                elif "a" <= ch <= "z":
                    out.append(o - 32)          # PETSCII lowercase
                elif "A" <= ch <= "Z":
                    out.append(o + 128)         # PETSCII uppercase
                elif ch == "\f":
                    out.append(147)             # clear the screen
                elif o < 128:
                    out.append(o)
                else:
                    out.append(32)
            self.send(bytes(out))
        else:
            s = s.replace("\f", "\x1b[2J\x1b[H").replace("\n", "\r\n")
            self.send(s.encode("ascii", "replace"))

    def key(self, timeout=IDLE):
        """One key, upper case; '\\r' for RETURN."""
        while True:
            b = self.getbyte(timeout)
            if b is None:
                raise Hangup()
            if b in (10, 0):
                continue
            if self.telnet and (b == 13 or b >= 32):
                self.send(bytes([b]))       # (telnet: we said WILL ECHO)
            if b == 13:
                return "\r"
            if self.petscii and 0xc1 <= b <= 0xda:
                b -= 128
            if 32 <= b < 127:
                return chr(b).upper()


# ---------------------------------------------------------------------------
# External programs (lrzsz, G-Kermit): the line relayed to their stdin and
# stdout, through the telnet layer

def run_external(line, argv, cwd, upload_dir=None):
    log("run", " ".join(argv))
    try:
        proc = subprocess.Popen(argv, cwd=cwd, stdin=subprocess.PIPE,
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                start_new_session=True)
    except OSError as e:
        return -1, "can't run %s: %s" % (argv[0], e)
    errbuf = bytearray()
    out_fd = proc.stdout.fileno()
    err_fd = proc.stderr.fileno()
    in_fd = proc.stdin.fileno()
    open_fds = [out_fd, err_fd]
    last_check = time.time()
    last_byte = time.time()
    try:
        while open_fds:
            if line.buf:                         # bytes already decoded
                data = bytes(line.buf)
                line.buf.clear()
                try:
                    os.write(in_fd, data)
                except OSError:
                    pass
            r, _, _ = select.select(open_fds + [line.sock], [], [], 1.0)
            now = time.time()
            if line.sock in r:
                line.fill(0)
                last_byte = now
            for fd in (out_fd, err_fd):
                if fd in r:
                    try:
                        chunk = os.read(fd, 8192)
                    except OSError:
                        chunk = b""
                    if not chunk:
                        open_fds.remove(fd)
                    elif fd == out_fd:
                        line.send(chunk)
                        last_byte = now
                    else:
                        errbuf += chunk
            if now - last_check > 1:
                last_check = now
                if upload_dir and dir_size(upload_dir) > UPMAX:
                    errbuf += b"\nupload too big: stopped\n"
                    break
                if now - last_byte > 120:
                    errbuf += b"\nnothing for 2 minutes: stopped\n"
                    break
    except Hangup:
        errbuf += b"\nthe caller hung up\n"
        kill(proc)
        raise
    finally:
        kill(proc)
    rc = proc.wait()
    msg = errbuf.decode("ascii", "replace").strip()
    log("exit", rc, msg[-300:].replace("\n", " | "))
    return rc, msg


def kill(proc):
    if proc.poll() is None:
        try:
            os.killpg(proc.pid, signal.SIGTERM)
        except OSError:
            pass
        try:
            proc.wait(3)
        except subprocess.TimeoutExpired:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass


def dir_size(d):
    total = 0
    for root, _, files in os.walk(d):
        for f in files:
            try:
                total += os.path.getsize(os.path.join(root, f))
            except OSError:
                pass
    return total


# ---------------------------------------------------------------------------
# Punter (C1) and Multi-Punter
#
# From the C1 protocol as Steve Punter's 6502 code and its descendants run it
# (see pagetable.com/?p=1663, Michael Steil's write-up, and CCGMS Future's
# punter.s). Handshakes are three-letter words; a block is a 7-byte header
# (additive checksum, cyclic checksum, next block's size, block number; all
# little-endian) and up to 248 bytes of data. The checksums cover the block
# from its fifth byte on.

GOO, BAD, ACK, SB_, SYN = b"GOO", b"BAD", b"ACK", b"S/B", b"SYN"
WORDS = (GOO, BAD, ACK, SB_, SYN)
PMAX = 248


class PunterError(Exception):
    pass


def p_checksums(block):
    add = 0
    clc = 0
    for b in block[4:]:
        add = (add + b) & 0xffff
        clc ^= b
        clc = ((clc << 1) | (clc >> 15)) & 0xffff
    return add, clc


def p_block(nextsize, index, payload):
    blk = bytearray(7) + payload
    blk[4] = nextsize & 0xff
    blk[5] = index & 0xff
    blk[6] = index >> 8 & 0xff
    add, clc = p_checksums(blk)
    blk[0:4] = bytes([add & 0xff, add >> 8, clc & 0xff, clc >> 8])
    return bytes(blk)


class Punter:
    def __init__(self, line):
        self.line = line
        self.window = b""

    def word(self, timeout):
        """The next handshake word (any of the five), or None."""
        end = time.time() + timeout
        while True:
            left = end - time.time()
            if left <= 0:
                return None
            b = self.line.getbyte(left)
            if b is None:
                return None
            self.window = (self.window + bytes([b]))[-3:]
            if self.window in WORDS:
                w = self.window
                self.window = b""
                return w

    def hs(self, send, want, tries=10, timeout=1.0):
        """Send `send` (resent on every timeout) till `want` comes back."""
        for _ in range(tries):
            if send:
                self.line.send(send)
            got = self.word(timeout)
            while got is not None and got != want:
                got = self.word(timeout)
            if got == want:
                return True
        return False

    def expect(self, want, timeout=10.0):
        end = time.time() + timeout
        while time.time() < end:
            w = self.word(end - time.time())
            if w == want:
                return True
        return False

    # --- sending (the board's downloads) ---

    def send_block(self, blk):
        for _ in range(10):
            if not self.hs(ACK, SB_):
                raise PunterError("no S/B for a block")
            self.line.send(blk)
            end = time.time() + 10
            got = None
            while time.time() < end:
                got = self.word(end - time.time())
                if got in (GOO, BAD):
                    break
            if got == GOO:
                return
            # BAD (or nothing): the receiver says BAD till our ACK
        raise PunterError("a block failed ten times")

    def end_off(self):
        if not self.hs(ACK, SB_):
            raise PunterError("no S/B at end-off")
        if not self.hs(SYN, SYN):
            raise PunterError("no SYN at end-off")
        for _ in range(3):
            self.line.send(SB_)
            self.line.drain(1.0)

    def send_file(self, data, ptype):
        """One file, Punter C1. ptype: 'P' or 'S'."""
        # Phase A: the file type (1 PRG, 2 SEQ, as CCGMS and others send it)
        if not self.hs(GOO, GOO, tries=START):
            raise PunterError("the other side never said GOO")
        self.send_block(p_block(0, 0xffff, bytes([1 if ptype == "P" else 2])))
        self.end_off()
        # Phase B: the data
        if not self.expect(GOO, 20):
            raise PunterError("no GOO before the data")
        chunks = [data[i:i + PMAX] for i in range(0, len(data), PMAX)] or [b""]
        self.send_block(p_block(len(chunks[0]) + 7, 0, b""))
        for i, chunk in enumerate(chunks):
            last = i == len(chunks) - 1
            nxt = 0 if last else len(chunks[i + 1]) + 7
            self.send_block(p_block(nxt, 0xffff if last else i + 1, chunk))
        self.end_off()

    # --- receiving (the board's uploads) ---

    def recv_block(self, size):
        for _ in range(10):
            self.line.send(SB_)
            blk = bytearray()
            ok = True
            while len(blk) < size:
                b = self.line.getbyte(5.0)
                if b is None:
                    ok = False
                    break
                blk.append(b)
                if len(blk) == 3 and bytes(blk) in (ACK, SB_):
                    blk.clear()               # a late handshake, not data
            if ok:
                add, clc = p_checksums(blk)
                if blk[0] | blk[1] << 8 == add and blk[2] | blk[3] << 8 == clc:
                    if not self.hs(GOO, ACK):
                        raise PunterError("no ACK after GOO")
                    return bytes(blk)
            if not self.hs(BAD, ACK):
                raise PunterError("no ACK after BAD")
        raise PunterError("a block failed ten times")

    def recv_file(self):
        """One file, Punter C1: (type 'P'/'S', data)."""
        self.word(float(START))                   # the sender's GOO
        if not self.hs(GOO, ACK, tries=30):
            raise PunterError("the sender never started")
        tblk = self.recv_block(8)
        ptype = {2: "S", 3: "U"}.get(tblk[7], "P")    # 1 PRG, 2 SEQ, 3 USR
        if not self.hs(SB_, SYN):
            raise PunterError("no SYN after the type block")
        self.hs(SYN, SB_)
        self.line.drain(2.5)                      # the other S/Bs
        if not self.hs(GOO, ACK, tries=20):
            raise PunterError("the data never started")
        blk = self.recv_block(7)
        nxt = blk[4]
        data = bytearray()
        while True:
            if nxt < 7:
                raise PunterError("a bad block size: %d" % nxt)
            blk = self.recv_block(nxt)
            data += blk[7:]
            nxt = blk[4]
            if blk[6] == 0xff:                    # the last block
                break
            if len(data) > UPMAX:
                raise PunterError("upload too big")
        if self.hs(SB_, SYN):
            self.hs(SYN, SB_)
        return ptype, bytes(data)

    # --- Multi-Punter ---

    def send_multi(self, files):
        for i, (name, data, ptype) in enumerate(files):
            if i:
                self.line.drain(3.0)
            self.line.send(b"\x09" * 16 + name.upper().encode() + b"," +
                           ptype.encode() + b"\x0d")
            self.send_file(data, ptype)
        self.line.drain(3.0)
        self.line.send(b"\x09" * 16 + b"\x04" * 16 + b"\x0d")

    def recv_multi(self):
        got = []
        while True:
            head = bytearray()
            end = time.time() + 60
            while True:
                b = self.line.getbyte(max(0.1, end - time.time()))
                if b is None:
                    if got:
                        return got
                    raise PunterError("no file name came")
                if b == 13 and 9 in head:
                    break
                head.append(b)
            if 4 in head:
                return got
            text = bytes(head[head.rindex(9) + 1:])
            name, _, t = text.partition(b",")
            name = name.decode("latin-1").strip() or "file%d" % (len(got) + 1)
            ptype, data = self.recv_file()
            got.append((name, data))


# ---------------------------------------------------------------------------
# The checking of uploads

def verdict(name, data, refs):
    """PASS / FAIL for one uploaded file against the test files."""
    for rname, ref in refs.items():
        if data == ref:
            return True, "PASS: same as %s (%d bytes)" % (rname, len(ref))
    for rname, ref in refs.items():           # Xmodem pads its last block
        if len(data) > len(ref) and data[:len(ref)] == ref:
            pad = data[len(ref):]
            if all(b in (0x1a, 0x00) for b in pad) and len(data) % 128 == 0:
                return True, "PASS: %s plus %d bytes of padding (Xmodem has no size)" % (rname, len(pad))
    best = None
    for rname, ref in refs.items():
        if rname.lower() == os.path.basename(name).lower() or len(ref) == len(data):
            best = (rname, ref)
            break
    if best is None:
        best = min(refs.items(), key=lambda kv: abs(len(kv[1]) - len(data)))
    rname, ref = best
    diff = next((i for i in range(min(len(ref), len(data))) if ref[i] != data[i]),
                min(len(ref), len(data)))
    return False, ("FAIL: %d bytes, nearest is %s (%d bytes); first difference at byte %d"
                   % (len(data), rname, len(ref), diff))


# ---------------------------------------------------------------------------
# The board

PROTOS = [
    # key, name, batch?, how it downloads, how it uploads
    ("1", "Punter", False),
    ("2", "Multi-Punter", True),
    ("3", "Xmodem", False),
    ("4", "Xmodem-CRC", False),
    ("5", "Xmodem-1K", False),
    ("6", "Ymodem", True),
    ("7", "Zmodem", True),
    ("8", "Kermit", True),
]


class Session:
    def __init__(self, line, data_dir, refs, peer):
        self.line = line
        self.data_dir = data_dir
        self.refs = refs
        self.peer = peer

    def t(self, s):
        self.line.text(s)

    def run(self):
        L = self.line
        L.drain(0.5)
        L.text("\r\n\r\nSTU TEST BOARD\r\n\r\n1 = C64 (PETSCII)\r\n2 = ANSI / ASCII\r\n\r\n? ")
        while True:
            k = L.key()
            if k in ("1", "2"):
                break
        L.petscii = k == "1"
        if L.petscii:
            L.send(bytes([14]))            # lower/upper case
        while True:
            self.main_menu()

    def head(self, title):
        self.t("\f")
        if self.line.petscii:
            self.line.send(bytes([5]))     # white
        self.t("STU Test Board %s\n" % VERSION)
        self.t("%s\n" % ("-" * 39))
        self.t("%s\n\n" % title)

    def main_menu(self):
        self.head("Main Menu")
        self.t("D  Download (the board sends)\n")
        self.t("U  Upload (you send)\n")
        self.t("F  The test files\n")
        self.t("H  Help\n")
        self.t("Q  Quit\n\n")
        self.t("telnet" if self.line.telnet else "raw TCP")
        self.t(" port, %s\n\n? " % ("PETSCII" if self.line.petscii else "ASCII"))
        k = self.line.key()
        if k == "D":
            self.proto_menu(True)
        elif k == "U":
            self.proto_menu(False)
        elif k == "F":
            self.file_list()
        elif k == "H":
            self.help()
        elif k == "Q":
            self.t("\nBye!\n")
            time.sleep(0.5)
            raise Hangup()

    def wait_return(self):
        self.t("\nPress RETURN ")
        while self.line.key() != "\r":
            pass

    def file_list(self):
        self.head("The Test Files")
        for i, (name, size, ptype, why) in enumerate(FILES):
            self.t("%d %-11s %6d %s\n" % (i + 1, name, size, crc_text(self.refs[name])))
            self.t("  %s\n" % why)
        self.t("\n(name, bytes, CRC-32)\n")
        self.t("Upload any of them back to check it.\n")
        self.wait_return()

    def help(self):
        self.head("Help")
        self.t("Download a test file with a protocol,\n")
        self.t("then upload it back with the same or\n")
        self.t("another one. The board checks every\n")
        self.t("upload byte for byte: PASS or FAIL.\n\n")
        self.t("Xmodem pads the last block, so a\n")
        self.t("padded copy still passes.\n\n")
        self.t("The files hold the hard bytes on\n")
        self.t("purpose: 255, CR NUL, XON, CAN, ^Z.\n\n")
        self.t("Port 6464: telnet. Port 6465: raw.\n")
        self.wait_return()

    def proto_menu(self, down):
        self.head("Download: the board sends" if down else "Upload: you send")
        for key, name, batch in PROTOS:
            self.t("%s  %s%s\n" % (key, name, " (batch)" if batch else ""))
        self.t("\n<- or RETURN: back\n\n? ")
        while True:
            k = self.line.key()
            if k in ("\r", "_", "\x5f") or k == chr(95):
                return
            for p in PROTOS:
                if p[0] == k:
                    if down:
                        self.download(p)
                    else:
                        self.upload(p)
                    return

    def pick_files(self, batch):
        self.t("\nWhich file?\n")
        for i, (name, size, ptype, why) in enumerate(FILES):
            self.t("%d  %-11s %6d bytes\n" % (i + 1, name, size))
        if batch:
            self.t("A  All five\n")
        self.t("\n? ")
        while True:
            k = self.line.key()
            if k == "\r":
                return None
            if batch and k == "A":
                return list(FILES)
            if k.isdigit() and 1 <= int(k) <= len(FILES):
                return [FILES[int(k) - 1]]

    def countdown(self, what):
        self.t("\n%s\nStart yours now.\n" % what)
        time.sleep(1.0)

    def download(self, proto):
        key, pname, batch = proto
        files = self.pick_files(batch)
        if not files:
            return
        names = [f[0] for f in files]
        paths = [os.path.join(self.data_dir, n) for n in names]
        self.countdown("Sending %s by %s." % (", ".join(names), pname))
        log(self.peer, "download", pname, names)
        ok, msg = False, ""
        try:
            if pname in ("Punter", "Multi-Punter"):
                P = Punter(self.line)
                if pname == "Punter":
                    P.send_file(self.refs[names[0]], files[0][2])
                else:
                    P.send_multi([(f[0].split(".")[0], self.refs[f[0]], f[2]) for f in files])
                ok = True
            else:
                argv = {
                    "Xmodem": ["sx", "-b", "-vv"] + paths,
                    "Xmodem-CRC": ["sx", "-b", "-vv"] + paths,
                    "Xmodem-1K": ["sx", "-b", "-k", "-vv"] + paths,
                    "Ymodem": ["sb", "-b", "-k", "-vv"] + paths,
                    "Zmodem": ["sz", "-b", "-vv"] + paths,
                    "Kermit": ["gkermit", "-X", "-i", "-s"] + paths,
                }[pname]
                rc, msg = run_external(self.line, argv, self.data_dir)
                ok = rc == 0
        except PunterError as e:
            msg = str(e)
        self.line.drain(2.0)
        log(self.peer, "download", pname, "OK" if ok else "FAILED", msg[-200:])
        self.t("\f")
        self.head("Download: %s" % pname)
        if ok:
            self.t("The board sent it all.\n\n")
            for f in files:
                self.t("%-11s %6d bytes, CRC %s\n" % (f[0], f[1], crc_text(self.refs[f[0]])))
            self.t("\nUpload it back to check what you got.\n")
        else:
            self.t("FAILED on the board's side:\n%s\n" % (last_lines(msg) or "(no reason given)"))
        self.wait_return()

    def upload(self, proto):
        key, pname, batch = proto
        updir = tempfile.mkdtemp(prefix="up-", dir=os.path.join(self.data_dir, "uploads"))
        self.countdown("Ready to receive by %s." % pname)
        log(self.peer, "upload", pname)
        got = []                                   # (name, data)
        msg = ""
        try:
            if pname == "Punter":
                ptype, data = Punter(self.line).recv_file()
                got.append(("(punter %s)" % ("PRG" if ptype == "P" else "SEQ"), data))
            elif pname == "Multi-Punter":
                got = Punter(self.line).recv_multi()
            else:
                argv = {
                    "Xmodem": ["rx", "-b", "-t", RZT, "-vv", "upload.bin"],
                    "Xmodem-CRC": ["rx", "-b", "-c", "-t", RZT, "-vv", "upload.bin"],
                    "Xmodem-1K": ["rx", "-b", "-c", "-t", RZT, "-vv", "upload.bin"],
                    "Ymodem": ["rb", "-b", "-E", "-t", RZT, "-vv"],
                    "Zmodem": ["rz", "-b", "-E", "-R", "-t", RZT, "-vv"],
                    "Kermit": ["gkermit", "-X", "-i", "-b", "15", "-r", "-w"],
                }[pname]
                rc, msg = run_external(self.line, argv, updir, upload_dir=updir)
                for fn in sorted(os.listdir(updir)):
                    p = os.path.join(updir, fn)
                    if os.path.isfile(p):
                        got.append((fn, open(p, "rb").read()))
        except PunterError as e:
            msg = str(e)
        finally:
            shutil.rmtree(updir, ignore_errors=True)
        self.line.drain(2.0)
        self.head("Upload: %s" % pname)
        if not got:
            self.t("Nothing arrived.\n%s\n" % last_lines(msg))
            log(self.peer, "upload", pname, "NOTHING", msg[-200:])
        for name, data in got:
            ok, why = verdict(name, data, self.refs)
            self.t("%s\n%s\n\n" % (name, why))
            log(self.peer, "upload", pname, name, len(data), why)
        self.wait_return()


def last_lines(msg, n=4):
    lines = [l.strip() for l in msg.replace("\r", "\n").split("\n") if l.strip()]
    return "\n".join(l[:39] for l in lines[-n:])


def serve(port, telnet, data_dir, refs):
    try:                                    # IPv6 and IPv4 where it can
        srv = socket.socket(socket.AF_INET6)
        srv.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_V6ONLY, 0)
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind(("::", port))
    except OSError:
        srv = socket.socket(socket.AF_INET)
        srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        srv.bind(("0.0.0.0", port))
    srv.listen(8)
    log("listening on port", port, "(telnet)" if telnet else "(raw)")
    while True:
        sock, addr = srv.accept()
        sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        threading.Thread(target=session, args=(sock, addr, telnet, data_dir, refs),
                         daemon=True).start()


def session(sock, addr, telnet, data_dir, refs):
    peer = "%s:%s" % (addr[0], addr[1])
    log(peer, "connected", "telnet" if telnet else "raw")
    try:
        Session(Line(sock, telnet), data_dir, refs, peer).run()
    except Hangup:
        pass
    except Exception as e:                      # never take the board down
        log(peer, "error:", repr(e))
    finally:
        try:
            sock.close()
        except OSError:
            pass
        log(peer, "gone")


def main():
    ap = argparse.ArgumentParser(description="STU Test Board")
    ap.add_argument("--data", default="/var/lib/stu-testboard")
    ap.add_argument("--telnet-port", type=int, default=6464)
    ap.add_argument("--raw-port", type=int, default=6465)
    a = ap.parse_args()
    for tool in ("sx", "sb", "sz", "rx", "rb", "rz", "gkermit"):
        if not shutil.which(tool):
            sys.exit("missing %s: install lrzsz and gkermit" % tool)
    files_dir = os.path.join(a.data, "files")
    refs = setup_files(files_dir)
    os.makedirs(os.path.join(files_dir, "uploads"), exist_ok=True)
    log("STU Test Board", VERSION, "files in", files_dir)
    threading.Thread(target=serve, args=(a.raw_port, False, files_dir, refs), daemon=True).start()
    serve(a.telnet_port, True, files_dir, refs)


if __name__ == "__main__":
    main()
