"""Make the file names on a D81 match modules/manifest.csv byte for byte.

c1541 writes names from ASCII, so a few PETSCII names that use alternate
character codes (like "serial.WinVice" and "serial.Comet") come out as
different bytes that look the same on screen. This puts back the exact
bytes from the 2014 release disk.
Usage: python3 tools/fixnames.py DISK.d81
"""
import csv, os, sys


def canon(b):
    # $61-$7A and $C1-$DA show the same shifted letters; compare them as one
    return bytes(0xC0 | (c & 0x1F) if 0x61 <= c <= 0x7A else c for c in b)

disk = sys.argv[1]
here = os.path.dirname(os.path.abspath(__file__))
want = {}
with open(os.path.join(here, "..", "modules", "manifest.csv"), newline="") as f:
    for row in csv.DictReader(f):
        b = bytes.fromhex(row["c64_name_petscii_hex"])
        want[canon(b)] = b

data = bytearray(open(disk, "rb").read())
off = lambda t, s: ((t - 1) * 40 + s) * 256
t, s, fixed = 40, 3, 0
while t:
    base = off(t, s)
    for i in range(8):
        e = base + i * 32
        if data[e + 2] == 0:
            continue
        name = bytes(data[e + 5:e + 21]).rstrip(b"\xa0")
        exact = want.get(canon(name))
        if exact and exact != name:
            data[e + 5:e + 5 + len(exact)] = exact
            fixed += 1
    t, s = data[base], data[base + 1]
open(disk, "wb").write(data)
print(f"fixnames: {fixed} name(s) corrected")
