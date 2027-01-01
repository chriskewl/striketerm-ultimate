StrikeTerm Ultimate
by Chris Kewl - https://chriskewl.com

A BBS terminal for the Commodore 64. On a C64 Ultimate, an Ultimate 64 or
an Ultimate II+ it calls boards straight over the network. With a modem it
works on any C64 with an REU.


WHAT YOU NEED

  Stock C64                 Nothing: an REU is needed
  C64 with an SD2IEC        Nothing: an REU is needed
  C64 with an REU (256K)    Everything except network calls and what
                            needs turbo
  C64 with an SD2IEC and    The same, with room for more downloads
  an REU (256K)             (not tested yet)
  C64 with an Ultimate II+  Everything except what needs turbo
  (REU on)
  C64 Ultimate or           Everything
  Ultimate 64 (REU on)
  Turbo CPU                 Not Needed, except for View: Ultimate, bars
                            in the side borders, and a normal modem over
                            2400 baud
  Modem                     Needed, unless there's an Ultimate for
                            network calls


STARTING IT ON AN ULTIMATE

Copy the stu folder to an SD card, a USB stick or a network folder, and
run stu.prg from the Ultimate's menu. stu.cfg, beside it, turns on what
STU needs while it runs: the REU, the command interface and the turbo
registers. Your own settings are back when you switch off. Set up the
network in the Ultimate's menu first.

Keep all the files together. stu.prg, stu.reu, stu.ovl, stu.xfr and
stu.drv belong to one version: copy all five when you update. Keep your
own boardlist.ini (your boards) and your settings.


STARTING IT FROM A DISK (a C64 with a drive and an REU)

  LOAD"STU",8
  RUN

Any drive number works. From a 1541 it takes about a minute, and with
JiffyDOS less. A 1581 takes about three minutes, or much less with
JiffyDOS in both.

- Settings, boards, downloads and saved calls all go on that disk. It has
  to stay in the drive, and can't be write protected.
- Use a copy of the disk, so the original stays clean.
- A disk has no folders, and file names have up to 16 letters.
- Downloads are written while the board waits, so they're slower than
  over the network. Zmodem is the safest pick.
- A disk drive can't say how long a file is, so Xmodem and Ymodem uploads
  from a disk may have a few bytes of padding at the end. Zmodem, Kermit
  and Punter don't.
- The turbo of an Ultimate stays off while STU runs from a drive.
- On an Ultimate the disk works too, by modem only: for network calls, use
  the folder instead.


CALLING A BOARD

CRSR up and down picks a board, RETURN or F1 dials it. Type letters to
jump to a name. F2 edits a board, F3 (Quick) dials any address you type,
like bbs.example.com:6400. * makes a board a favorite, and F4 shows only
your favorites. DEL deletes a board (it asks first).

On the board's screen:

  C= F1          Session Page: the call's facts, notes, hotkeys
  C= F3          Files: send or get files
  C= F5          Scroll Back
  C= F7          Hang Up
  CTRL F1 to F7  Hotkeys 1 to 4
  C= SHIFT F1    Bars On or Off
  C= SHIFT F3    Status Bar Editor

F1 to F8 by themselves go to the board. F7 is Help on every other screen.

Board types: C64 (PETSCII, 40 or 80 columns), ANSI, ANSI UTF-8, VT102 (for
UNIX and Linux shells) and VT52. On those, <- is ESC, and CTRL with a
letter sends its control code.


MODEMS

In Config, Connect With picks how STU calls:

  Network          the Ultimate's own network
  SwiftLink $DE00  a SwiftLink or Turbo232, or the Ultimate's own modem
  SwiftLink $DF80  emulation
  UP9600           a user port modem wired for 9600 baud
  Zimodem          a Zimodem on the user port
  Normal Modem     any other user port modem: up to 2400 baud, and
                   faster with a turbo

Test Modem says what answers, and how fast. Modem Setup joins a WiFi modem
to your network and sets its speed. With Network Fallback on, a board is
called over the network when the modem doesn't answer.


FILES

Start the board's side first. Zmodem, Kermit and Multi-Punter downloads,
and Zmodem uploads, then start by themselves (Auto-Start in Config). For
the others, press C= F3, pick Direction and Protocol, and F1.

Protocols: Punter, Multi-Punter, Xmodem, Xmodem-CRC, Xmodem-1K, Ymodem,
Zmodem and Kermit, both ways. Nothing is written over: a second file.prg
becomes file01.prg.


SETTINGS

F5 is Config. F1 there saves. On an Ultimate the settings go to its Flash
Disk (/Flash/saves/stu.ini). Save Backup, or Save To: Flash+Disk, keeps a
copy in STU's folder, which several computers can share. From a disk drive
there's one place: stu.ini on that disk.

boardlist.ini is plain text: you can edit it on a PC too. Hotkeys are in
it as you typed them, so keep passwords out if anyone else sees the file.


MODULES

Add-ons, each a download of its own: put the .stm file in the modules
folder, or on STU's disk. Config lists them in its last group, on or off,
with a Settings button for one that has any.


IF SOMETHING GOES WRONG

- NO REU, or THE REU IS TOO SMALL: turn it on in the Ultimate's menu, 256
  KB or more.
- STU.REU DOESN'T MATCH STU.PRG: the files are from two versions. Copy
  them all again.
- THE DISK CAN'T BE READ: try another copy of the disk.
- The crash screen has a code to scan, and the facts to send along.
- System Properties (F6, RETURN) has the facts about your computer.


CREDITS

Nick Rossi's Novaterm (its software assets used with permission), Errol
Smith, Alwyz's Striketerm 2013 and 2014, and Gideon Zweijtzer, who made
the Ultimate. CCGMS's 80 column font comes from CCGMS Future by Craig Smith,
Alwyz and Michael Steil (ccgms-license.txt); it was first 80COLUMNS's, author
unknown. The boards that come with it are from the Telnet BBS Guide
(December 2026).

Free software: GPL-3.0. Source and bug reports:
https://github.com/chriskewl/striketerm-ultimate
