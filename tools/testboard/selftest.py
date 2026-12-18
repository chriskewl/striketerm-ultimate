#!/usr/bin/env python3
"""Self-test for the STU Test Board: every protocol, both ways, on the telnet
port (as StrikeTerm talks: no binary mode, and with binary mode) and the raw
port, against reference clients:

  lrzsz (sx/sb/sz, rx/rb/rz)   Xmodem, Xmodem-CRC, Xmodem-1K, Ymodem, Zmodem
  G-Kermit                     Kermit
  CCGMS Future's punter.c      Punter (built from tools/testboard/punter.c)
  the board's own Punter code  Multi-Punter's framing

Usage: python3 selftest.py [--quick] [--only PROTOCOL]
Needs lrzsz, gkermit and a C compiler.
"""
import argparse
import os
import select
import socket
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import testboard as tb  # noqa: E402

IAC, DONT, DO, WONT, WILL = 255, 254, 253, 252, 251


class Client(tb.Line):
    """The caller's side: telnet like StrikeTerm (binary=False: it says WONT
    to everything but echo and SGA) or a binary-capable terminal."""

    def __init__(self, sock, telnet, binary):
        self.sock = sock
        self.telnet = telnet
        self.buf = bytearray()
        self.tstate = 0
        self.tverb = 0
        self.cr = False
        self.binary = binary
        self.bin_in = False
        self.bin_out = False
        self.petscii = False
        self.last = time.time()

    def _option(self, verb, opt):
        if verb == DO:
            if opt == 0 and self.binary:
                self.bin_out = True
                self.raw_send(bytes([IAC, WILL, opt]))
            else:
                self.raw_send(bytes([IAC, WONT, opt]))
        elif verb == WILL:
            if opt == 0 and self.binary:
                self.bin_in = True
                self.raw_send(bytes([IAC, DO, opt]))
            elif opt in (1, 3):
                self.raw_send(bytes([IAC, DO, opt]))
            else:
                self.raw_send(bytes([IAC, DONT, opt]))

    def until(self, text, timeout=30):
        got = bytearray()
        end = time.time() + timeout
        want = text.encode()
        while want not in got:
            if self.buf:
                got += self.buf
                self.buf.clear()
                continue
            left = end - time.time()
            if left <= 0 or not self.fill(left):
                raise RuntimeError("timed out waiting for %r; got %r" % (text, bytes(got[-200:])))
        return got.decode("latin-1")


def relay(line, argv, cwd, timeout=600):
    p = subprocess.Popen(argv, cwd=cwd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                         stderr=subprocess.PIPE)
    out_fd, err_fd, in_fd = p.stdout.fileno(), p.stderr.fileno(), p.stdin.fileno()
    fds = [out_fd, err_fd]
    err = bytearray()
    end = time.time() + timeout
    while fds and time.time() < end:
        if line.buf:
            try:
                os.write(in_fd, bytes(line.buf))
            except OSError:
                pass
            line.buf.clear()
        r, _, _ = select.select(fds + [line.sock], [], [], 0.5)
        if line.sock in r:
            line.fill(0)
        for fd in (out_fd, err_fd):
            if fd in r:
                c = os.read(fd, 8192)
                if not c:
                    fds.remove(fd)
                elif fd == out_fd:
                    line.send(c)
                else:
                    err += c
    if p.poll() is None:
        p.kill()
    return p.wait(), err.decode("latin-1")


def client_multi_recv(line, cwd):
    got = tb.Punter(line).recv_multi()
    for name, data in got:
        with open(os.path.join(cwd, name.lower()), "wb") as f:
            f.write(data)
    return 0, ""


def client_multi_send(line, cwd, files, refs):
    tb.Punter(line).send_multi([(n.split(".")[0], refs[n], t) for n, _, t, _ in files])
    return 0, ""


DOWN = {   # the caller's receiving program
    "Xmodem": lambda f: ["rx", "-b", f[0]],
    "Xmodem-CRC": lambda f: ["rx", "-b", "-c", f[0]],
    "Xmodem-1K": lambda f: ["rx", "-b", "-c", f[0]],
    "Ymodem": lambda f: ["rb", "-b"],
    "Zmodem": lambda f: ["rz", "-b"],
    "Kermit": lambda f: ["gkermit", "-X", "-i", "-r"],
}
UP = {     # the caller's sending program
    "Xmodem": lambda p: ["sx", "-b"] + p,
    "Xmodem-CRC": lambda p: ["sx", "-b"] + p,
    "Xmodem-1K": lambda p: ["sx", "-b", "-k"] + p,
    "Ymodem": lambda p: ["sb", "-b", "-k"] + p,
    "Zmodem": lambda p: ["sz", "-b"] + p,
    "Kermit": lambda p: ["gkermit", "-X", "-i", "-s"] + p,
}


def session(port, telnet, binary):
    s = socket.create_connection(("127.0.0.1", port))
    line = Client(s, telnet, binary)
    line.until("? ")
    line.send(b"2")
    return line


def go_menu(line, keys):
    line.until("? ")
    for k in keys:
        line.send(k.encode())
        time.sleep(0.05)


def check_download(pname, files, cwd, refs):
    bad = []
    for name, size, _, _ in files:
        path = os.path.join(cwd, name)
        if not os.path.exists(path):
            cands = [f for f in os.listdir(cwd) if f.lower().startswith(name.split(".")[0])]
            path = os.path.join(cwd, cands[0]) if cands else None
        if not path:
            bad.append("%s: not received" % name)
            continue
        data = open(path, "rb").read()
        ok, why = tb.verdict(name, data, {name: refs[name]})
        if not ok:
            bad.append("%s: %s" % (name, why))
    return bad


def run_one(port, telnet, binary, pname, files, down, refs, ddir, punterclient):
    key = [p[0] for p in tb.PROTOS if p[1] == pname][0]
    batch = [p[2] for p in tb.PROTOS if p[1] == pname][0]
    line = session(port, telnet, binary)
    cwd = tempfile.mkdtemp(prefix="cli-")
    try:
        if down:
            pick = "A" if (batch and len(files) > 1) else str(tb.FILES.index(files[0]) + 1)
            go_menu(line, ["D", key])
            line.until("? ")
            line.send(pick.encode())
            line.until("Start yours now.")
            if pname == "Punter":
                rc, err = relay(line, [punterclient, "recv", os.path.join(cwd, files[0][0])], cwd)
            elif pname == "Multi-Punter":
                rc, err = client_multi_recv(line, cwd)
            else:
                rc, err = relay(line, DOWN[pname]([f[0] for f in files]), cwd)
            screen = line.until("Press RETURN", 60)
            bad = check_download(pname, files, cwd, refs)
            if "sent it all" not in screen:
                bad.append("board: " + screen.strip().replace("\r\n", " / ")[-160:])
        else:
            go_menu(line, ["U", key])
            line.until("Start yours now.")
            paths = [os.path.join(ddir, f[0]) for f in files]
            if pname == "Punter":
                rc, err = relay(line, [punterclient, "send", paths[0]], cwd)
            elif pname == "Multi-Punter":
                rc, err = client_multi_send(line, cwd, files, refs)
            else:
                rc, err = relay(line, UP[pname](paths), cwd)
            screen = line.until("Press RETURN", 90)
            passes = screen.count("PASS")
            bad = [] if passes == len(files) and "FAIL" not in screen else \
                ["board said: " + screen.strip().replace("\r\n", " / ")[-220:]]
        line.send(b"\r")
        line.until("? ", 10)
        line.send(b"Q")
        return bad
    finally:
        try:
            line.sock.close()
        except OSError:
            pass


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--quick", action="store_true", help="fewer files on the other modes")
    ap.add_argument("--only", help="one protocol (or several, comma separated)")
    ap.add_argument("--port", type=int, default=16464, help="the telnet port (raw: +1)")
    a = ap.parse_args()
    build = tempfile.mkdtemp(prefix="stb-")
    punterclient = os.path.join(build, "punterclient")
    subprocess.check_call(["cc", "-O1", "-o", punterclient, os.path.join(HERE, "punterclient.c"),
                           os.path.join(HERE, "punter.c")], stderr=subprocess.DEVNULL)
    data = os.path.join(build, "data")
    tport, rport = a.port, a.port + 1
    board = subprocess.Popen([sys.executable, os.path.join(HERE, "testboard.py"), "--data", data,
                              "--telnet-port", str(tport), "--raw-port", str(rport)],
                             stdout=open(os.path.join(build, "board.log"), "w"), stderr=subprocess.STDOUT)
    time.sleep(1.5)
    refs = {n: tb.make_file(n, s) for n, s, _, _ in tb.FILES}
    ddir = os.path.join(data, "files")
    modes = [("telnet, as StrikeTerm (no binary)", tport, True, False),
             ("telnet, binary", tport, True, True),
             ("raw", rport, False, False)]
    results = []
    try:
        for mname, port, telnet, binary in modes:
            for _, pname, batch in tb.PROTOS:
                if a.only and pname.lower() not in [o.strip().lower() for o in a.only.split(',')]:
                    continue
                full = mname.startswith("telnet, as") or not a.quick
                sets = ([list(tb.FILES)] if batch else []) + \
                       [[f] for f in tb.FILES if full or f[0] in ("odd.seq", "large.prg")]
                for files in sets:
                    for down in (True, False):
                        what = "%-34s %-12s %-4s %s" % (mname, pname, "down" if down else "up",
                                                        "+".join(f[0] for f in files))
                        t0 = time.time()
                        try:
                            bad = run_one(port, telnet, binary, pname, files, down, refs, ddir,
                                          punterclient)
                        except Exception as e:
                            bad = ["error: %r" % e]
                        status = "PASS" if not bad else "FAIL"
                        print("%s %s (%.0fs)%s" % (status, what, time.time() - t0,
                                                    "" if not bad else "\n     " + "\n     ".join(bad)),
                              flush=True)
                        results.append(status)
    finally:
        board.terminate()
    print("\n%d passed, %d failed; the board's log: %s" % (results.count("PASS"),
                                                           results.count("FAIL"),
                                                           os.path.join(build, "board.log")))
    sys.exit(1 if "FAIL" in results else 0)


if __name__ == "__main__":
    main()
