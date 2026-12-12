# StrikeTerm Ultimate — Plan

StrikeTerm Ultimate is a new program. StrikeTerm 2014, as it runs from the
final release disk, is the spec for how it looks and what it does: the main
menu, dialer, terminal modes, file transfers, buffer menu and config. The
inside is new and written for the C64 Ultimate.

## Toolchain

- **ACME** assembler, all machine language (no BASIC, no Blitz!), the same
  toolchain as chriskewl/c64u-2600, so code can be shared between them.
- Python 3 for build tools.
- Tested in VICE first, then on a real C64U.

## Built for the C64U

| Feature | How |
|---|---|
| Network | Ultimate command interface, Network target ($03): TCP straight to `host:port`. No modem emulation, no serial chip, no baud-rate ceiling |
| Fast files | Ultimate DOS target: load and save on the Ultimate's storage without the serial bus, loading straight into the REU where that helps (as c64u-2600's loader does) |
| CPU turbo | `$D031` speed register (needs Turbo Control set to C64U Turbo Registers). Respect the speed the user set in the menu rather than forcing the top speed. Drop speed for anything timing-sensitive |
| Big buffers | The REU: scrollback, capture buffer, transfer buffers, phone book |
| Palettes | Ship `.VPL` palettes (an ANSI-tuned one first) with a matching ANSI-to-C64 color table per palette. Switching palettes from the program, if the firmware allows it, is still to be confirmed |
| Screenshots | Save the screen as a full-color `.fpi` (the format c64u-2600 uses, from Run Stop Restored's C64U Christmas Album remake, credited) |
| Settings | `striketerm.cfg` next to the program carries the Ultimate settings it needs; StrikeTerm's own settings go in `striketerm.ini` |

## Machine check

At start-up, check for the command interface, the network target and the
REU. If something is missing, show what it is and where to turn it on.

## Carried over from 2014

- Main menu layout and colors
- Dialer with a BBS phone book
- Terminal modes: Commodore, ANSI, VT102, VT52
- File transfers: Zmodem, Ymodem, Xmodem, Punter, Multi-Punter, Kermit
- Buffer menu, disk commands, signatures, config save and load
- Optional classic modem/serial mode for people with real modems

## Releases

D81 disk images (D64s are too slow), plus the `.cfg`/`.ini`. Release
candidates are tagged with R (v1.0R0, v1.0R1, ...).

## Open questions

- Can a program set the palette itself, or only through the menu and the
  default setting?
- Fast loading from a D81: does Ultimate DOS read files inside a mounted
  disk image, or only from folders? This decides how a D81 release gets
  the fast path.
