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
| Fast files | Ultimate DOS target: OPEN_DIR / READ_DIR / CHANGE_DIR / GET_PATH (long names), OPEN_FILE / READ_DATA, and LOAD_REU / SAVE_REU (a whole file into or out of the REU in one command). The screen keeps running during loads. Find its own folder at start-up and remember it |
| CPU turbo | `$D031` speed register (needs Turbo Control set to C64U Turbo Registers; reads `$FF` when it isn't). Respect the speed the user set in the menu rather than forcing the top speed. Drop to 1 MHz (keeping bit 7) around any serial-bus disk access and restore after: SIDAmp saw writes corrupt at high speed |
| Big buffers | The REU: scrollback, capture buffer, transfer buffers, phone book |
| Palettes | Ship palettes (an ANSI-tuned one first) with a matching ANSI-to-C64 color table per palette. Firmware 1.2.1+ lets a program set its own 16 colors (the Christmas Album remake gives each picture one); find the mechanism in Gideon's firmware source |
| Screenshots | Save the screen as a full-color `.fpi` (the format c64u-2600 uses, from Run Stop Restored's C64U Christmas Album remake, credited) |
| Mouse | USB mouse read as a 1351 (the firmware maps it); every click maps to a key, so keys still do everything |
| Settings | `striketerm-ultimate.cfg` next to the program carries the Ultimate settings it needs; StrikeTerm's own settings go in `striketerm-ultimate.ini` |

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

Like c64u-2600: a zip holding a `striketerm-ultimate` folder that runs
straight from the C64U's storage through the command interface (no disk
image, no serial bus): the program, `striketerm-ultimate.cfg` (Ultimate
settings) and `striketerm-ultimate.ini` (StrikeTerm's own), with
subfolders such as `downloads/` and `screenshots/`. Any folder that would
be empty gets a `.txt` file so FTP programs copy it. Release candidates are
tagged with R (v1.0R0, v1.0R1, ...).

## Open questions

- How a program sets the palette (firmware 1.2.1+).

## Lessons from SIDAmp

- Black screen while switching character sets, so screens never flash garbage.
- `.cfg` next to a same-named program is an Ultimate settings file; the
  program's own settings use `.ini`.
- ← always goes back one screen; standard keys shared with SIDAmp where they fit.
- Debug builds tested in VICE first, then the C64U, then testers.

## Screens

Same menu look as sidamp-cbm and c64u-2600 (`tools/c64screen.py` is
c64u-2600's screen helpers): the name line, SIDAmp bars, reverse-cyan F keys,
rounded info boxes, the white bar cursor. Everything to do with
configuration lives in CONFIG (F7), grouped and paged; a board's own
settings live in its EDIT page. Nothing set up from the main screen.

| Mockup | Screen |
|---|---|
| `board-list.png` | Main screen: the phone book (name, port, type, columns), details of the chosen board |
| `board-edit.png` | F2: one board: connection, type (C64 / ANSI ...), columns (40 / 80), palette, protocol, login |
| `config-1.png`, `config-2.png` | F7: what new boards start with, terminal, buffer, file transfers, system |
| `terminal.png` | Online, with the status bar |
| `terminal-menu.png` | C= while online: upload, download, buffer, screenshot, signatures, files, hang up |
| `terminal-hangup.png` | Hang-up confirmation |
| `setup-needed.png` | Start-up check |
| `about.png` | F6 About |
| `menu-2014.png` | The 2014 main menu, captured from the release, for comparison |

Made with `python3 tools/mockups.py c64_mono.ttf` (the SIDAmp C64 Mono font).
