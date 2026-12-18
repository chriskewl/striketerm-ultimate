# STU Test Board

A small test BBS for StrikeTerm Ultimate's file transfers. Every protocol
StrikeTerm supports works both ways, with known test files. The board checks
every upload byte for byte and shows **PASS** or **FAIL**.

| Protocol | Done by |
|---|---|
| Punter (C1) | the board itself |
| Multi-Punter (batch) | the board itself |
| Xmodem, Xmodem-CRC, Xmodem-1K | lrzsz (`sx`, `rx`) |
| Ymodem (batch) | lrzsz (`sb`, `rb`) |
| Zmodem (batch) | lrzsz (`sz`, `rz`) |
| Kermit (batch) | G-Kermit |

So StrikeTerm is tested against the standard programs, not against itself.

For a test network only: there are no logins, and anyone who connects can
upload (uploads are checked, then deleted).

## Ports

- **6464: telnet.** The board escapes byte 255 (IAC) and sends a bare CR as
  CR NUL, unless the terminal agrees to binary mode. This is how most
  telnet BBSes behave.
- **6465: raw TCP.** Bytes go through untouched, as on many C64 boards.

StrikeTerm should pass on both.

## Install

On a Debian 12+ or Ubuntu 22.04+ container or VM (a Proxmox LXC with 512 MB
RAM and 2 GB of disk is plenty), as root:

```
curl -fsSL https://raw.githubusercontent.com/chriskewl/striketerm-ultimate/main/tools/testboard/install.sh | sh
```

It installs `python3`, `lrzsz` and `gkermit`, puts the board in
`/opt/stu-testboard`, and starts it as the systemd service `stu-testboard`.
Run the same line again to update.

- Status: `systemctl status stu-testboard`
- Log (every call and transfer, with each PASS or FAIL): `journalctl -u stu-testboard -f`
- Other ports: `TELNET_PORT=7000 RAW_PORT=7001 sh install.sh`
- Remove: `systemctl disable --now stu-testboard; rm -rf /opt/stu-testboard /var/lib/stu-testboard /etc/systemd/system/stu-testboard.service; userdel stutest`

## Using it

Call it from StrikeTerm and pick **1** (C64, PETSCII) or **2** (ANSI/ASCII).
Then:

- **D Download:** pick a protocol, then a file (batch protocols can send all
  five). Start the receive on your side.
- **U Upload:** pick a protocol and send one of the test files back. The board
  shows PASS or FAIL for each file, with the first byte that differs.
- **F** lists the test files with their sizes and CRC-32s.

## The test files

| File | Bytes | Tests |
|---|---|---|
| small.prg | 100 | one short block |
| exact.prg | 4096 | exactly 32 Xmodem blocks (4 of 1K) |
| punter.prg | 2480 | exactly 10 full Punter blocks |
| odd.seq | 12345 | an odd size; a SEQ file for Punter |
| large.prg | 65537 | over 64K: 16-bit block counts |

They are the same bytes on every board (a fixed seed), and they hold the
bytes that break transfers, on purpose:
- 255 (telnet's IAC), two and three in a row, and as the last byte
- CR NUL and CR LF
- XON, XOFF, CAN, ^Z
- Punter's handshake words

Xmodem pads its last block, so a padded copy still passes, with a note.

## Self-test

`selftest.py` runs every protocol both ways on both ports against reference
clients: lrzsz, G-Kermit, and CCGMS Future's Punter code (`punter.c`, BSD
2-Clause, from github.com/mist64/ccgmsterm, compiled with
`punterclient.c`). It needs lrzsz, gkermit and a C compiler:

```
python3 selftest.py            # everything (about 40 minutes)
python3 selftest.py --quick    # fewer files on the second and third modes
python3 selftest.py --only punter,zmodem
```

## Punter notes

Punter C1 follows Steve Punter's original and CCGMS Future:
- The file-type block is 1 = PRG, 2 = SEQ, 3 = USR.
- Blocks are a 7-byte header plus up to 248 bytes.
- The end-off sends S/B three times, a second apart.

Multi-Punter sends 16 TABs, `NAME,P` (or `,S`) and CR before each file, and
16 TABs, 16 EOTs and CR at the end, as CCGMS does.

Michael Steil's write-up is the best description of the protocol:
https://www.pagetable.com/?p=1663
