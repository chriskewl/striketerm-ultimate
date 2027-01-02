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
| Palettes | Ship palettes (an ANSI-tuned one first) with a matching ANSI-to-C64 color table per palette. The control target ($04) sets them: CTRL_CMD_GET_PALETTE $51, SET_PALETTE $52 (16 x RGB, 48 bytes), SET_PALETTE_COLOR $53 (one color), RESET_PALETTE $54 (Ultimate 64 family; in Gideon's source as of commit dc4ca52, December 2026) |
| Screenshots | Save the screen as a full-color `.fpi` (the format c64u-2600 uses, from Run Stop Restored's C64U Christmas Album remake, credited) |
| Mouse | USB mouse read as a 1351 (the firmware maps it); every click maps to a key, so keys still do everything |
| Settings | `striketerm-ultimate.cfg` next to the program carries the Ultimate settings it needs; StrikeTerm's own settings go in `striketerm-ultimate.ini` |

## Fonts and the full screen

Our own fonts, drawn for StrikeTerm Ultimate (none copied from 2014 or
elsewhere):

- **ANSI 40**: 40 columns with the IBM PC (CP437) set ANSI boards use: box
  lines, shades, blocks.
- **ANSI 80**: the same set, narrow, for 80 columns.
- **C64 80**: PETSCII, narrow, for 80-column C64 boards.

80 columns use the whole frame the C64U can show, borders included: the
384 x 256 picture that .fpi screenshots also hold. The turbo CPU draws it
by racing the beam, as c64u-2600 and the Christmas Album remake do. Cell
size to settle by a render test on the C64U:

| Layout | Cell | Notes |
|---|---|---|
| 80 x 25 | 4 x 10 | 320 wide, taller rows than a normal C64 screen: easier to read |
| 80 x 25 | 4.8 x 10 | all 384 across, cells 5,5,5,5,4 pixels wide in turn |
| 80 x 32 | 4 x 8 | 320 wide, 7 extra rows (status line, scrollback peek) |

All three are kept and offered in CONFIG (SCREEN, 80 COLUMNS): FULL WIDTH
(the default: the wider the better), NARROW 80X25 and 80X32. Looks are a
matter of taste, so where there is more than one good way, StrikeTerm
offers them all and lets people choose; ANSI 40's letters (C64 style or PC
style) likewise.

Racing the beam for changing text is harder than for a picture: each line
of pixels has to be turned into unrolled color writes when the text on it
changes. That makes it the riskiest part of the project, so it gets its own
render test early. A plain 80-column bitmap mode (320 x 200, no borders)
stays as the fallback.

## Knowing you're online

The board gets its whole screen, but you should always be able to tell
whether you're still connected. Three ways, all on together:

- **Status strip.** A full 80x25 screen of 10-line rows uses 250 of the
  frame's 256 lines; the 6 left at the bottom hold a strip in a tiny 3x5
  font: ONLINE (green) or OFFLINE (red), time online, board, host. In
  80x32 there's room for a normal status line instead. CONFIG can turn the
  strip off.
- **Borders at 40 columns.** The board keeps all 40x25 (C64 boards are
  written for the full 25 rows); StrikeTerm's lines go in the borders of the
  384 x 256 frame, in the normal 8x8 font. The status bar sits on the very
  bottom lines of the frame (ONLINE / OFFLINE, time, board); anything else
  that needs showing goes on an info line just above it (a transfer's file,
  progress bar and speed; why the line dropped and what to press). Top border: the program's name, buffer state
  and clock. The borders are StrikeTerm's own space for anything else
  later.
- **Session page (C= TAB).** Switches between the board's screen and a
  StrikeTerm page with the connection's state, time, traffic, scrollback
  and the online keys (download, upload, buffer, screenshot, hang up).
  The board's screen is kept and keeps updating underneath; switching back
  shows it exactly as it is now, and the page says how many lines came in
  meanwhile.
- **Connection lost.** When the board hangs up or the network drops, a
  CONNECTION LOST box opens over the board's last screen (which is kept),
  the strip turns red, with REDIAL, STAY HERE (read the last screen) or
  BOARD LIST.

## Upper and lower case

The C64 flips the whole screen between its two character sets, and boards
flip it too (CHR$(14) lowercase, CHR$(142) uppercase). StrikeTerm keeps
that from ever showing:

- **The case belongs to the session.** A board's CHR$(14) / CHR$(142) is
  kept with that board's screen, like its colors; switching to StrikeTerm's
  screens and back restores it exactly.
- **StrikeTerm's screens have their own font**: one mixed-case font that
  also holds every graphic the menus use (box corners, checkerboard,
  heart, key caps), so they never switch sets and nothing a board does
  changes them. (SIDAmp and c64u-2600 use all capitals; this may go back
  into them later.)
- **Drawn pixel by pixel.** The full-frame screens are drawn by the turbo
  CPU from fonts in memory, so the C64's set switch doesn't apply to them.
- **C= SHIFT is StrikeTerm's.** The KERNAL's case toggle is locked; changing
  a board's case by hand is a terminal command, saved with the session.
- **SIDAmp's fix wherever a real switch happens.** Go to black, switch the
  set, come back in the right case, so no one sees the change (the same
  routine SIDAmp and SIDAmp Studio use on every screen change).

## Command interface reference

From Gideon's firmware source (GideonZ/1541ultimate, `software/filemanager/dos.h`
and `software/io/command_interface/control_target.h`, commit dc4ca52):

| Target | Commands StrikeTerm uses |
|---|---|
| DOS ($01) | OPEN_FILE $02, CLOSE_FILE $03, READ_DATA $04, WRITE_DATA $05, FILE_STAT $08, DELETE_FILE $09, RENAME_FILE $0A, CHANGE_DIR $11, GET_PATH $12, OPEN_DIR $13, READ_DIR $14, **CREATE_DIR $16** (makes a folder in the current one), COPY_HOME_PATH $17, LOAD_REU $21, SAVE_REU $22, GET_TIME $26 (the clock in the top border) |
| Network ($03) | TCP connections to the board |
| Control ($04) | GET_HWINFO $28, LOAD_CONFIG $50, GET/SET/SET_COLOR/RESET_PALETTE $51-$54 |

## Where files go

Downloads, screenshots and captures each have a folder, `downloads/`,
`screenshots/` and `captures/` in StrikeTerm's folder to start with.

- **Any folder the Ultimate can reach.** "Save to" opens a folder browser
  (`save-to.png`) that walks the C64U's storage (SD, USB) through the
  command interface's folder commands, with long names. F1 uses the folder
  shown, F3 makes a new one (`save-to-new.png`), for example one for a new
  board.
- **Per board.** A board's EDIT page has its own "Save to"; blank means the
  global folder.
- **Folder per board** (CONFIG, on/off): files go under the board's name,
  made the first time it is needed.
- **Ask each time** (CONFIG): the folder browser opens when a download
  starts.
- **Name clashes**: a file that already exists gets `-1`, `-2` ... added,
  unless Overwrite is on.

## Add-on modules

StrikeTerm Ultimate takes add-on modules, so features can arrive later
without a new StrikeTerm: the Novaterm family's module idea, done for the
C64U.

- **Files in `modules/`** in StrikeTerm's folder. At start-up StrikeTerm
  lists them, loads each one into the REU through the command interface,
  and brings it into memory only while it runs.
- **A header on each module:** an ID, its name and version, the module API
  version it was built for (StrikeTerm refuses one that is too new), and
  its entry points.
- **Entry points** a module can fill in: start-up and shut-down; a tick
  called 50/60 times a second from the timer interrupt (for music); a key
  handler (its own hot keys); a line of text for the info line; and a page
  of its own, opened from the session page or the board list.
- **Services StrikeTerm gives modules**, through a jump table: open, read
  and write files; borrow REU space; draw text on StrikeTerm's screens;
  show a dialog; read the connection's state; and, for protocol modules,
  send and receive bytes on the connection.
- **CONFIG lists the modules** with an on/off switch for each and their
  own settings.
- **Optional, always.** A module is one file; leave it out and that
  feature is simply not there. Nothing in StrikeTerm needs one, so
  people only spend disk space on what they use (Chris).

Done in 0.4 (Dec 20, 2026): API 1 (src/modules/stmapi.asm). A .stm file:
a 128-byte header (STM, API, flags, version, name, CONFIG's line, the
images' lengths, 8 settings), then a slot image (at MSLOT, $7300-$76ff:
init, stop, tick, tune start, tune byte) and/or a page image (at OVL,
2304 bytes: its settings page, with CONFIG's services at $9015). Start-up keeps
each file in the REU's bank 1 (4K each, 5 at most; the list at $a000),
a line each; modules/modules.ini has On / Off and the settings. CONFIG
lists them as its last group (CONFIG scrolls): On / Off, a Config button.
While CONFIG is open its modules code (part 9) sits at $9000, the board
screen's keep, which is kept in the REU meanwhile. ANSI music became the first
slot module (ansimusic.stm); demo.stm is the example page module. Each
is a download of its own (build/modules/stu-<name>.zip).

First modules planned, none of them needed for 1.0:

- **SIDAmp Lite**: background music while online, with SIDAmp's engine
  (.SAX, .MUS/.STR, stereo), songs held in the REU, now playing on the info
  line. Waits for SIDAmp's clean-room engine.
- **ANSI music**: plays the tunes some ANSI boards send, through the SID.
- **RetroBBS (Turbo56K)**: the multimedia protocol RetroBBS boards speak
  (github.com/retrocomputacion/retrobbs): pictures, PCM audio and SID tunes
  streamed by the board, and fast downloads. The protocol is documented in
  Retroterm's `docs/turbo56k.md` (github.com/retrocomputacion/retroterm),
  which already has an Ultimate build to compare against. On the C64U the
  pictures could use the full frame and the REU.
- File transfer protocols and terminal emulations could also live as
  modules, as they did in Novaterm.

## Machine check

At start-up, check for the Ultimate (U64 / C64U), its turbo registers, the
REU, the command interface and the network. If anything is missing, show a
plain 40x25 C64 screen (it has to work on any C64) saying what is missing
and where to turn it on. The full-frame screens only start once all of it
is there.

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

- Which C64U firmware version first has the palette commands (Commodore ships its own build of the firmware).

## Lessons from SIDAmp

- Black screen while switching character sets, so screens never flash garbage.
- `.cfg` next to a same-named program is an Ultimate settings file; the
  program's own settings use `.ini`.
- ← always goes back one screen; standard keys shared with SIDAmp where they fit.
- Debug builds tested in VICE first, then the C64U, then testers.

## Screens

StrikeTerm's own screens use the whole C64U frame, borders included:
384 x 256 (the turbo CPU draws the border area), not the C64's 40 x 25:
46 x 30 characters, leaving one character of breathing room on every side.
Only the terminal (the board's own screen, with its status bar and info
line) uses the frame edge to edge. Same menu look as sidamp-cbm and c64u-2600
(`tools/c64screen.py` is c64u-2600's screen helpers, extended to the full
frame): the name line, SIDAmp bars, reverse-cyan F keys,
rounded info boxes, the white bar cursor. Everything to do with
configuration lives in CONFIG (F7), grouped and paged; a board's own
settings live in its EDIT page. Nothing set up from the main screen.

| Mockup | Screen |
|---|---|
| `board-list.png` | Main screen: the phone book (name, port, type, columns), 20 boards a page, details of the chosen board |
| `board-edit.png` | F2: one board: connection, type (C64 / ANSI ...), columns (40 / 80), palette, protocol, login |
| `config-1.png`, `config-2.png` | F7: what new boards start with, screen, terminal, buffer; file transfers, system |
| `quit.png` | F8: the quit pop-up |
| `save-to.png`, `save-to-new.png` | Picking a folder for downloads, and making a new one |
| `session.png`, `session-lost.png` | C= TAB: the session page, online and after the line dropped |
| `strip-online.png`, `strip-lost.png` | Full-width 80x25 with the status strip; connection lost |
| `c64-40-online.png`, `c64-40-download.png`, `c64-40-lost.png` | A C64 board at 40x25, StrikeTerm's lines in the borders: online, during a download, connection lost |
| `setup-needed.png`, `setup-needed-c64.png` | Start-up check: a plain 40x25 C64 screen on purpose, since a machine without the C64U's turbo can't draw the full frame; on a C64U with a setting off, and on a stock C64 |
| `about.png`, `about-2.png`, `about-3.png` | F6 About; page 3: thanks; page 2: the lineage (Novaterm 1989-2001 by Nick Rossi with contributions by Errol Smith, Striketerm 2013 & 2014 by Alwyz, StrikeTerm Ultimate) |
| `menu-2014.png` | The 2014 main menu, captured from the release, for comparison |

Font and 80-column drafts (`tools/fontmockups.py`, glyphs in `tools/fonts.py`):

| Mockup | What |
|---|---|
| `font-ansi40.png`, `font-ansi80.png`, `font-c6480.png` | All 256 codes of each font; dim boxes are still to draw |
| `ansi80-4x10.png` | ANSI 80x25, 4x10 cells, ANSI palette |
| `ansi80-full-width.png` | ANSI 80x25 across all 384 pixels (cells 5,5,5,5,4) |
| `ansi80-80x32.png` | ANSI 80x32, 4x8 cells: the board's 25 rows plus a status area |
| `ansi80-c64-colors.png` | ANSI 80x25 with the C64's own 16 colors instead of an ANSI palette |
| `ansi40.png` | ANSI 40 on the normal screen |
| `c6480-4x10.png` | A C64 board at 80x25, 4x10 cells |

Made with `python3 tools/mockups.py c64_mono.ttf` and
`python3 tools/fontmockups.py c64_mono.ttf` (the SIDAmp C64 Mono font).

## Next release: small fixes

- (done in 0.3) Edit screen: the help line one row higher (row 20), a blank row between it and the bar.
- C64 80 columns: PETSCII boards in 80 columns are out there, especially C128 ones. Test board: Taco Pronto (tacopronto.bbs.io) serves 80-column PETSCII on port 2128 (40 columns on 2064). When C64 80 exists, Columns gets 40 / 80 for C64 boards.

## Where 0.3 stands (Dec 12, 2026)

- Status bar: sprites in the opened bottom border, its own proportional
  font (tools/barfont.py), any C64. Border painting by the turbo CPU gave
  uneven 1-pixel text (the video chip's memory turns), so it's kept for
  4-pixel things.
- C64U: turbo watched for (it comes on a few seconds late), 64 MHz with
  badline timing off; no timer interrupt (an interrupt waiting holds the
  turbo back): keys and clock from the raster interrupt.
- Next: ANSI per-character backgrounds ($d021 every 4 pixels; the first
  line of each text row needs its own timing: the badline), CONFIG (cursor,
  view, colors), downloads, the info line above the status bar.
- The 80-column ANSI font stays (M/W can't be done well in 4 pixels).

## 0.4: CONFIG (Dec 13, 2026)

- F7 on the board list: Cursor (Off / Steady / Blinking), View (C64U,
  64 MHz / Standard, 1 MHz; Standard only without the turbo), Status bar
  (On / Off). Same layout as the edit screen; F1 saves and uses, <- backs
  out. Kept as `[config]` in striketerm-ultimate.ini (cursor=, view=,
  statusbar=); an ini without it gives the defaults, which are 0.3's.
- Blinking: every 16 jiffies, from the terminal's wait loop (ablink).
- Status bar off: the border stays closed, the sprites off; the session
  clock still runs.
- Room: the ANSI font now sits at the program's end and is copied to
  $8800 at start-up (the boards load over it), about 2K back for code.
- Test hooks: WTEST (the ini writer's output kept at $9c00).
- Next: ANSI per-character backgrounds, downloads, the info line above
  the status bar.

## 0.4, later on Dec 13

- CONFIG: View "Ultimate, max speed" (the U64 Elite tops out at 48 MHz),
  Baud rate (Full to 300: netread asks the Ultimate for no more than the
  rate allows each frame, capped so a pause doesn't save up a burst).
- About: GET_HWINFO's name (firmware 3.15 on; else a guess from the
  turbo), the IP address. Turbo optional; the REU is needed (0.5).
- ANSI: iCE colors (blink = bright paper, 100-107), ANSI music
  (music.asm, tools/musictab.py: GW-BASIC PLAY on SID voice 1, from the
  raster interrupt).
- The VICE test build keeps its boards at $c600 (20); the release has
  about 470 bytes left below $6800, so the next big piece needs memory
  moved around (candidates: $c600-$cfff, $9c00-$9fff).
- Background test (src/test/bgtest.asm, tools/gen_bgtest.py): every
  character its own paper from 7 multicolor sprites, X and Y expanded,
  behind the bitmap, reused in 5 bands of 42 lines (pointers switched
  on the band's last line; at 1 MHz too late by a line, the turbo
  should make it clean). Papers per band: black, MC0, MC1, the
  sprite's own color.
- Later: the Kawari's 80-column text mode (a third view) and the II+
  on a stock C64, once the C64U version is tidied up.

## ANSI backgrounds (in StrikeTerm, Dec 13)

- bgansi.asm: ABG ($9c00, a nibble a character), sprite blocks $8600
  (35), bands rebuilt when dirty (bgsync in the terminal loop). Per band:
  MC0/MC1 = the colors in the most 12-character stretches, each sprite's
  own = its stretch's commonest other; the rest falls back to the color
  cell. Interrupts: line 10 band 0 (bgtop), then lines 90/132/174/216:
  y first, pointers after the CIA delay on the band's line - 1, colors on
  its first line. bgbar gives the status bar its set-up back at line 261.
- The ANSI font is kept once ($7800); CONFIG runs from $c600.
- Next: border test 4 (full-frame text, timing compensated per line, as
  the Christmas Album remake's scenes), then the top info line, then
  modems (user port, SwiftLink/Turbo232, the II+'s modem; Nick Rossi
  has said Novaterm's code may be used).

## Border test 4 results (Dec 13, C64U)

- Reads from the C64's chips wait for the 1 MHz bus (about a microsecond);
  writes ($d020) don't. One read (bit $dc04) after catching the raster
  line puts every line on the same beat: the stripes run straight.
- F7 timing: about 62 turbo cycles a CIA tick; the ruler (projector
  capture) gives 7.875 cycles a pixel. At W 7.875 the 1-, 2- and 4-pixel
  rulers measure even across all 384 pixels: single pixels can be timed.
- The wall is memory, not timing: drawing code is about 1-2 KB a raster
  line, a full 80x25 screen is 200 lines (200-300 KB), and the C64 has 64
  KB. A line buffer read by fixed code (lda abs / sta $d020, 7 of 8 abs and
  1 zero page to make 7.875) needs 384 bytes a line refilled in the 14
  microseconds between lines: too slow. So full-frame ANSI stays out;
  80 columns keep the bitmap with sprite backgrounds and PC colors.
- What racing can still do: short pieces in the borders (a line or two),
  if they're worth the memory.

## Later: key consistency pass (after the features work)
- "Back out" keys differ: F8 (board list: Quit; session page: List; offline
  board screen: Board list) and the <- key (Edit, About: Back). Settle one
  rule across every screen. During a call <- is ESC on ANSI boards, so a
  back key on the board's screen can only work offline.

## 0.5: what's in it (decided Dec 18, 2026)

- CONFIG in stu.ovl, and the REU required for now (done, tested
  on the C64U). A stop on the way: the loader below lifts the REU rule
  again before 0.5 ships, with fewer features on machines without one.
  (Dec 30: no, 0.5 keeps the rule.)
- Rainbow 64 screen saver, with Screen Saver and Saver Delay in CONFIG
- File transfers: Punter, Multi-Punter, Xmodem (CRC, 1K), Ymodem batch,
  Zmodem, Kermit (all in, Dec 19: every one passes both ways in the
  emulator against tools/testboard; next, the C64U against the STU Test
  Board). stu.xfr: an 8K core (the pages, the line, the files)
  and four 4K protocol parts, kept in the REU's bank 1; the core runs at
  $a000 and brings its part to $8000.
- Board notes and hotkeys
- Real modems, with the loader and one build for every machine. Done
  first (Dec 21): the ACIA (6551) at $DE00 or $DF80, which covers the
  Ultimate's modem emulation (II+, U64, C64U), SwiftLink / Turbo232 and
  WiFi modems on one. modem.asm stays in memory (the NMI filling a
  256-byte ring at $9900, RTS off when it's nearly full; mput, mputp,
  mrecv, mhang, moff); dial.asm is stu.ovl's part 11 (index 10:
  connect moved there, the network's OPEN_TCP and the modem's ATDT). A
  board's R_MODEM (record byte 125: Save To is 32 now), modem=yes;
  CONFIG's Modem group (Interface, Port Speed). netread, netsendb,
  hangup and the transfer core's lread / lflush go to the ring when mon
  is set. Still to come: the user port (1670 style, UP9600) and the
  loader.
- VT102 (with VT52)
- The module connector (below, "Add-on modules"): optional modules are
  files dropped into `modules/`. StrikeTerm runs the same with none of
  them; people add only what they want (it's their disk space). The
  start-up screen lists the ones it found. Turbo56K and SIDAmp plug in
  here later, so 0.5 ships the connector, not those modules.

Not in 0.5: Turbo56K (RetroBBS) and the SIDAmp micro module. SIDAmp is
built on the side, to try out against the connector.

## 0.5 and after: ideas (the order can change)

0.4 is out (Dec 14, 2026; pre-release, tested on the C64 Ultimate only).
For 0.5, from StrikeTerm 2014 and new:

- File transfers: Punter and Multi-Punter (C64 boards), Xmodem-CRC/1K,
  then Ymodem batch and Zmodem; Kermit later. Telnet boards need $FF
  doubled (IAC) in binary transfers. Downloads to the board's Save to
  folder.
- Screen saver: Chris Kewl's Rainbow 64 (designed for SIDAmp, never
  built; tools/rainbow64_logo.py makes its 3 x 12 cells: five stripes,
  screen code 97, and a quarter-block "64") on a black screen, the bars
  off, hopping to a new spot every few seconds (no per-frame changes:
  LCD image retention, see Bosbessen's Dell). No clock (not every
  machine has one). Counts idle time on StrikeTerm's screens and on a
  dropped call's screen (Connection Lost included); never during a live
  call, where a byte in or a key out resets it. Any key brings the screen
  back as it was and isn't acted on. CONFIG: Screen Saver (Off / Rainbow
  64, more later) and Saver Delay (1 / 5 / 10 minutes). CONFIG's code
  (HICODE) is full: move its texts or the ini read/write to overlay 2.
- Turbo56K (RetroBBS, retrocomputacion/retroterm docs/turbo56k.md, v0.7
  with some v0.8 drawing commands), as a module: $FF + a command ($80 up)
  + parameters, $FE ends. Memory transfers, 4-bit PCM audio, SID tune
  streaming, hi-res / multicolor bitmaps, split screen and text window,
  cursor and color, file downloads; $A2 asks the terminal's ID ("RT" +
  version), $A3 / $A4 what it supports. $FF is also telnet's IAC: a
  board type (Turbo56K / raw) so those bytes reach the module.
- SIDAmp micro, as a module: a small build of SIDAmp's player
  (chriskewl/sidamp-cbm, published) inside StrikeTerm, to play the
  Sidplayer music (.MUS / .STR) a board sends or that's in downloads/,
  without leaving StrikeTerm. Scope to settle: the files it plays, and
  whether it keeps playing during a call (the raster interrupt is
  shared with the bars and ANSI music).
  The SIDs: SIDAmp's engine plays a .MUS with all three voices of SID 1,
  its filter and its volume register ($D418), and a .STR the same way on
  the second SID (the address set in SIDAmp: $D420-$D7E0 or $DE00-$DFE0,
  but not $DF00-$DFE0 here: the REU is there). A mono song can play on
  both. So the player needs whole SIDs, not spare voices. StrikeTerm's
  own sound is only ANSI music: voice 1 of SID 1, and it writes $D418
  (full volume, filter off).
  Decided (Chris): ANSI music wins. A tune of 1 or 2 notes (a beep) just
  plays over the song; that's no big deal. A tune of 3 notes or more
  pauses the song (its SIDs silenced, its place kept), plays the tune,
  then the song picks up where it was. The tune is collected whole before
  it plays (up to Ctrl-N), so its note count is known in time.
  A CONFIG setting, added with the module: ANSI Music: Pause Song (the
  default, as above) or Off (tunes are dropped, the song never stops).
  To do with the module: ANSI music writes its SID through one base
  address and touches only the volume bits of $D418, and the module gets
  pause and resume calls for the tune's start and end.
  Who gets the SID depends on the board's type (Chris): each type has its
  own rule for a playing song.
  - PETSCII and ANSI boards: only ANSI music (the rule above).
  - Turbo56K boards (RetroBBS): the board can stream audio itself, 4-bit
    PCM through $D418's volume bits and SID streams (register writes,
    all voices). Any stream pauses the song for as long as it runs,
    however short; the song resumes when the stream ends. A plain beep
    or tune follows the ANSI rule. Decided (Chris): the song pauses
    whenever anything comes through a stream, long ones (internet radio)
    included, and resumes after. To settle with the Turbo56K module:
    its commands that start and end each stream.
  - The ANSI Music setting may grow into one setting per kind of board
    sound, once Turbo56K is in.
- Board notes and hotkeys (Novaterm's macros): a Notes line per board
  (handle, user number...) shown in the list's details box and on the
  session page; and a few strings per board sent by C= + 1-8 during the
  call (plain and C= F-keys are taken). In the ini as notes= / key1=...
  under [board]. Passwords: plain text on the card, so warn or leave
  out. Room: the 128-byte record is full; notes and keys go beside the
  boards in the REU (without one: fewer, shorter keys).
- After that: real modems (user port, SwiftLink/Turbo232, Hayes; a C64
  with no Ultimate at all), VT102/VT52, buffer memory besides the REU
  (GeoRAM and others), macros.
- One build for every machine (Chris): no separate stock version.
  stu.prg becomes a small loader: it shows the start-up screen,
  checks the hardware (Ultimate command interface, network, REU, turbo,
  a modem), then loads the modules that hold the program and runs it.
  Its own memory is free after that. The pieces:
  - the core (screens, terminal, board list)
  - one connection driver: the Ultimate's network, or a modem (user
    port, SwiftLink/Turbo232, the II+'s modem)
  - boards in the REU (up to 250), or a no-REU part: about 20 boards in
    RAM, no scrollback, no call saving
  - Help, About, CONFIG and the other pages: from the REU when there is
    one, from disk when they're opened otherwise
  Files come through the command interface on an Ultimate and through
  the KERNAL otherwise. Adding an REU or moving to a C64U only unlocks
  more; nobody switches versions.

## Bars on old TVs (Dec 27, 2026)

CRTs and other old TVs hide the borders behind their bezels, and the bars
with them. Settled before the loader; the whole story: docs/BARS.md.

## The loader (Dec 27, 2026)

Step 1 done, tested on the Gold (start-up, a PETSCII and an ANSI call, a
five-file Zmodem download byte for byte) and in the emulator
(tools/loadertest.py: each way it can fail):

- stu.prg is a small loader (loader.asm, 2.8K). It runs at $c000, checks the
  command interface, finds StrikeTerm's folder (home.asm), loads stu.reu to
  $0801, checks it's this build's ($0810: end_of_program) and starts it, with
  the folder at HAND ($0340).
- stu.reu is the program that was stu.prg. The folder search is gone from it:
  end_of_program $6bf7 (was $728c), the same with or without STU_HOME.
- Shared by both: hw.asm, uci.asm, dosfn.asm.
- Fixed on the way: since the rename to stu.*, the drives' search never
  recognized stu.ovl in a folder (it compared 15 letters).
- Deploy four files now: stu.prg, stu.reu, stu.ovl, stu.xfr.

Done after that (0.45): the bars for old TVs (docs/BARS.md); the session page is
in stu.ovl now (part 11), and ANSI's font only there. Next: the network and
modem code as parts loaded per board; stu.mem for an Ultimate with its REU
off, picked by the loader.

Done (Dec 27): stu.cfg has both names of the turbo setting, for the C64U and
the Ultimate 64 (C64U 2600 tested the same two lines on both).

Released: v0.45, Dec 28, 2026 (pre-release), by the publish job
(.github/workflows/publish-release.yml: pushing release/publish.txt publishes;
only after Chris's own yes). Fixes from here on go into 0.5 (Chris).
The release's zip was replaced the same morning, by Chris on GitHub (the 4:15 AM
build, MD5 937ab40dd503391fa8d50df02d7964a6: the pop-up boxes' corners; the
3:38 AM one was c8da5688...). The v0.45 tag is still the first build's commit.

0.5's board list: WORD BBS (wordbbs.hopto.org:64128, C64, 40 columns) is in
dist/boardlist.ini. Joe (wordbbs) said yes on issue 1, Dec 28.

0.5 is the GUI release (Chris, Dec 28): everything on screen moves to the GUI
Standard v1.0 (mailbox/shared/gui-standard: STANDARD.md, ck.fnt, GUI Demo).
Mockups first (tools/guimock.py, docs/mockups/gui-*.png), then building.
Start-up screen approved Dec 29 (docs/LOGO.md). Board list to v1.2:
tools/guimock3.py, docs/mockups/gui-board-list.png, approved Dec 29: hearts and names as in GUI
Demo, one column with details (the default) or two (CONFIG's List Columns);
F1 Dial, F3 Quick, during a call F3 Term ("Terminal" doesn't fit) and
"Online: <board>" in yellow on the status bar.
One place for how STU connects (Chris, Dec 29), not Interface: Network (only
with an Ultimate), SwiftLink $DE00 / $DF80, UP9600, Zimodem, Normal Modem.
The board list says that name. The group Connection, the setting Connect With, first in
CONFIG: approved Dec 29 (docs/mockups/gui-connection.png). Baud Rate: Auto by default, slower
when text is garbled. With Network too (Chris): it's 0.45's Display Speed,
which goes away as a setting of its own; Auto is full speed there. STU still looks at the wiring, to say
so when the pick doesn't match. Boards lose their own Network / Modem
choice (modem=yes): one list, each board once (Chris, Dec 29); Modem Commands
shows only with a modem picked. Two more from Chris: Network Fallback (a
checkbox; "Fall Back to Network" is too long): a board the modem can't do
(RetroBBS without a Zimodem) goes by the network; gray without an Ultimate.
Also when the modem
doesn't answer at all (Chris: yes); STU says Using Network. Not when it's busy. Test Modem: a button that checks
the modem is the type picked, and never falls back. Turbo56K is what a board speaks, not a modem: a board
Type, when it comes.
Hotkeys on the board's own screen (Chris, Dec 29): CTRL F1 / F3 / F5 / F7 send
Hotkeys 1 to 4. The bars on / off move to C= SHIFT F1, the Status Bar Editor
to C= SHIFT F3 (rwscan in bars.asm: the KERNAL gives no codes for them either;
three keys that don't ghost on the C64's keyboard, to try on a real one). The
GUI Standard says CTRL F1 for the bars: it has to change too. Not C= CTRL: with
F3 it looks like CRSR right.
Setting up the modem itself is in 0.5 (Chris, Dec 29), as a module for each
modem type: its settings, and how it's told and asked them (WiFi network and
password, speed, flow control; WiModem AT*..., Zimodem ATW / ATB / ATF). No
answer in Test Modem: say what to try.
Download names (Chris, Dec 29, WORD BBS): a SID (ride.sid) was saved as
ride.prg. gwatch (watch.asm) only knows .prg, .seq and .usr names on the
screen, so it took another one shown before. To do in 0.5: .sid and the other
usual types too, kept in the name (ride.sid.prg); and what starts with PSID or
RSID is a .sid, whatever the screen said. The same for archer64.d81
(saved as download.prg): .d64, .d71, .d81 too. That one was 14,208 bytes, a
program, no disk image: a .d81 has 819,200 (.d64 174,848), so a disk's name on
a file that starts as a program ($01 $08) should stay a .prg.
Chris, Dec 29: finish the testing before building the new screens.
Session page to v1.2: tools/guimock7.py, docs/mockups/gui-session.png (approved
Dec 30): F1 Term, F3 Files (not Xfer), CTRL F1-F7 beside the hotkeys,
Online: light green, not yellow, the board list's too, the board's name on the top bar the
same light green; Offline: light red, both (approved Dec 30). F2 List, F4 Hang Up; Capture a checkbox,
Save Whole Call a button; Connection says what STU is calling with.
File transfer screens to v1.2: tools/guimock8.py, docs/mockups/gui-files-setup.png and
gui-files-transfer.png (approved Dec 30): the page is Files (F3 opens and closes
it); [ ] before each file to send, RETURN checks (was *); <- cancels at once, no question (RUN/STOP too);
one page for done and failed.
Modem Setup: tools/guimock9.py, docs/mockups/gui-modem-setup.png and gui-modem-saving.png
(sent Dec 30, not approved): a row in Config's Connection; ATI says which modem it is
(WiModem, Zimodem; else "Unknown", his words, and Enter Commands). Networks: WiModem AT*N, AT*NS#,password (its
maker says AT*SSID can't do spaces); Zimodem ATW, ATW"name,password". Save is AT&W; Use
Once isn't (Chris's Zimodem keeps its Turbo56K setup that way). Good to Chris (Dec 30)
"as long as it works and I can change my network away from home". Password: the letter
typed shows for a second, then * (his idea, as on Android). Scans tried Dec 30 on the
real modems, 9600: WiModem 7.00 AT*N, 23 s, "7 - Name (-75 dBm), WPA2" a line, no OK at
the end; Zimodem 3.7.1 ATW, 3 s, "Name (-66)*" a line (* locked), a name more than once.
To check: joining (his password, typed by him), whether it's kept without AT&W, and
AT*NS on another network; Type a Name for hidden ones (AT*SSID, no spaces).
The speed on the top bar in a call, after the board's name (Chris, Dec 30):
tools/guimock10.py, docs/mockups/gui-top-bar-speed.png (sent, not approved): "9600 bps",
the number alone beside a long name; sprite 4 (REC's) moves beside the name while not
capturing. The network: only when Baud Rate slows it down. The bar's F3 says Files.
Status Bar Editor, Quick, dialing, scrollback to v1.2: tools/guimock11.py,
docs/mockups/gui-bar-editor.png and gui-quick-scroll.png (approved Dec 30):
the editor's ball goes with the cursor (Chris, Dec 30): leaving keeps the one lit, F3 Undo
brings back the one before (an exception to the standard, STU's own; SIDAmp not told); its rows 0 and 24 stay free (the bars can be there), the sides dimmed without the
turbo; Quick gets a Type (new: 0.45's calls are always C64, 40 columns); dialing and no
answer are boxes over the board list; scrollback's bar names its keys.
Help, About, Quit, the crash screen to v1.2: tools/guimock12.py, docs/mockups/gui-help.png,
gui-about.png, gui-quit-crash.png (approved Dec 30: all the screens are settled, building
can start). Crash code asked of the server chat Dec 30 (mailbox ..._striketerm_crashpage);
screen codes: BL list, EB board editor, QK Quick, DL dialing, TM terminal, SB scrollback,
SS session, FL files, FP picker, XF transfer, MS modem setup, BE bar editor.
It's acb4 (s.chriskewl.com/acb4), live Dec 30; BUILD in hex; the crash screen's words and
colors as the standard has them since Dec 30 (no date on it). Testers: Joe and Leif
stay out until Chris has asked each how he wants to be named (handle or real name). To settle: the testers'
names and links (About 1 as SIDAmp's; the family page as 0.45's, round boxes: their corners
in four of ck.fnt's media icons' places, STU's copy only); STU's own crash link (a crash-tagged s.chriskewl.com code).
Board editor to v1.2: tools/guimock6.py, docs/mockups/gui-edit-board.png (approved
Dec 29): no Connect; Host is Address; Favorite is new; Delete
Board is a button that asks; leaving with changes asks.
A module's own settings: "Configure", with the right arrow (Chris).
CONFIG's Status Bar shows where the bars are, not "Edit" (Chris, Dec 29): Top
and Bottom; Sides, Across; Sides, Up/Down; First/Last Row; Off. RETURN opens
the Status Bar Editor as before.
CONFIG to v1.2: tools/guimock4.py, docs/mockups/gui-config.png (approved Dec 29).
New in it, from the standard: Ask to Remove, Hint Position,
Hint Style, Time and Date Style; Delay 2 minutes (was 5). The standard's
alert sounds: left out of 0.5 for memory (Claude's proposal, Chris to say).
The GUI Standard is about to change (Chris, Dec 29): the top line's speed and
REU (64 MHz, REU 16MB) are off by default, with a Config setting to turn them
on. Its name and place: from the standard when it's updated.

Also in 0.5 (Chris, Dec 28): STU on a plain C64, with UP9600. In steps:
1. Files without the command interface: the same routines through the KERNAL
   to a disk drive (8-30): loading the parts, stu.ini, boardlist.ini,
   downloads. No network, no clock from the Ultimate: those go quiet.
2. The user port driver (UP9600; plain user port modems at lower speeds
   later, if wanted), beside modem.asm's ACIA, chosen by CONFIG's Interface.
   To measure: 9600 baud against the bars' interrupts at 1 MHz.
   tools/modemtest: a test program that tells a UP9600 from a normal user
   port modem (works in VICE; Chris has two modems to try it on).
   Dec 28: Chris's modem on his stock C64 is a UP9600 (the test says yes).
   Same C64, Ultimate II+: v0.45 started from the FTP share and called
   RetroCampus over the network, the first run on an Ultimate II+.
   The driver: src/stu/up9600.asm (with modem.asm, dial.asm), tried in VICE
   (tools/uptest.sh; VICE's own UP9600 fixed to sample the line at PB7's
   clocks): 9600, 2400 and 1200, PAL and NTSC, no errors in 14,000 bytes.
   Next: on Chris's C64 with his WiModem OLED. Address "at" (by modem) is the
   modem itself, for its own commands. To do: 300 baud (a WiModem's factory
   speed); a flicker under the bottom bar at 1 MHz while bytes pour in; the
   readme; the loader taking stu.reu from another STU folder it was in last.
5. A Zimodem (Chris has one, Turbo56K style) next, after UP9600. Later, maybe:
   a WiModem module (WiFi, speed, saving) from its manual.
   Order (Chris, Dec 28): UP9600 done first, then the Zimodem, then normal
   user port modems (PA2 out, PB0 in; 300, 1200, 2400 if it can). Idea for
   those: one "User Port" choice in CONFIG, the wiring looked for as
   tools/modemtest does (not decided). His second WiModem, the cream one, was
   set up for a PET: no UP9600 wiring, answers at 300 the normal way: the one
   to test that with. The black one is the UP9600 (1200, no WiFi yet).
   300 baud is in the UP9600 driver (tried in VICE only).
   Dec 29, on his stock PAL C64 with the black WiModem (firmware 7.00) at
   9600: RetroCampus PETSCII and ANSI, WORD BBS whole; hung up, called again;
   a call left on from before is hung up first. What it took: AT&K1 on a line
   of its own (AT&K1&D2 says OK and leaves &K0), RTS off at 96 bytes, OK only
   as a line of its own, UALIGN with the port's interrupt off (it ran the
   stack full). A WiModem doesn't look at DTR; +++ works. From another
   computer: tools/modemtest/lab.asm, lab.py, u2.py (the U2+'s REST API; the
   paths are Claude's). Xmodem from WORD BBS (44,800 bytes)
   by modem three times: the same as over the Gold's network, 150 bytes a
   second to its 210; no byte late in the third (counted), 3 blocks tried
   again in each (why isn't known: not late bytes). Reading the U2+'s memory
   stops the C64 (a screen: a millisecond) and loses bytes: don't, while they
   come in. The board hanging up: PB4 other than
   it was before the call is the carrier (a WiModem changes it a moment after
   CONNECT). Speed: PETSCII at 1 MHz takes in
   all of 9600 baud's 960 characters a second now (petfast.asm; checked a
   byte at a time against the KERNAL's way by tools/petsim/sim.py). To do:
   ANSI at 1 MHz (about 300: acpop, acolors, acell).
   The modems (Dec 29): Starlight (.251) the UP9600, WiModem 7.00, at
   9600: works with the turbo too, PETSCII and ANSI. Gold (.250) the PET one,
   WiModem 5.11, no UP9600: left at 2400, not saved (300 after power off).
   The stock C64 with the U2+ (.182) the Zimodem: C64Net 3.7.1, at 57600.
   Normal modems are in STU (Dec 29): CONFIG's Interface "User Port": the
   wires looked at, UP9600 or normal (usrmodem.asm, up9600.asm: part 12;
   what stays, updrv.asm: part 0's end). Tried on the Gold with the turbo at
   9600 (commands, RetroCampus, hanging up); that modem's saved at 9600 now.
   To do: at 1 MHz on a real C64 (300 to 4800; in VICE 300 to 2400 fine, 4800
   not), 19200 and up in STU, the Zimodem at 57600.
   Zimodem (C64Net WiFi Firmware 3.7.1, stock C64, as a UP9600 at 9600,
   Dec 29): AT&K1 says OK and does nothing (its own F4, none, stays);
   ATF0 is RTS/CTS and holds everything until RTS is back. dial.asm asks
   ATI and sends ATF0 to a Zimodem only. Its DCD doesn't reach PB4 (ATS46
   changes nothing): with no carrier ever seen, NO CARRIER as the last line
   with 1.5 s of quiet after it ends the call (modem.asm, mrs). RetroCampus
   PETSCII and ANSI and WORD BBS whole; hangup, redial, the board hanging up
   (2.7 s) fine. RetroBBS: lu4fbu.ddns.net:6400 answers plain PETSCII up to
   its login (INS/DEL pressed when asked); jsanchez.ddns.net:6400 wants
   Turbo56K and hangs up.
   Transfers by the Zimodem (Dec 29, stock C64, test board): all eight
   protocols both ways, identical (a 65K Zmodem download too). Uploads: it
   can hold a block's last bytes till something else moves, so the board asks
   for a block again now and then (seen with a plain sender too, so not STU;
   the WiModem's three resends not looked into again).
   Tan modem, Gold with the turbo off, Dec 29: 300, 1200, 2400 connect; at
   2400 34 pages of text without a wrong letter, Zmodem and Xmodem-CRC down,
   Xmodem-CRC up identical. 4800 garbled: left out at 1 MHz.
   The same modem with the turbo, Dec 29 (Gold): 19200 and 38400: Zmodem (65K),
   Xmodem-CRC, Kermit down, Xmodem-CRC and Zmodem up, all identical. 57600:
   small files fine, but letters come in wrong now and then: 38400's the most
   to rely on for a normal modem. Three fixes from it: RTS on again while
   dialing (dial.asm, rtson: ATI's answer filled the ring at 38400 and the
   modem waited for good; an ACIA too); a byte's start noted before its clock
   (updrv.asm, nstart: all that came in could stop for good); the last call's
   speed looked for first (UPV + 11). 2400 at 1 MHz checked again: 106 pages,
   one letter wrong (REST reads can do that), Xmodem-CRC both ways.
   Reading the Gold's memory while it dials at 38400 and up spoils bytes.
   SwiftLink, Dec 29: the Gold's own modem emulation (ACIA, DE00/NMI). Connects
   in 6 s; all eight protocols down identical at 38400 (65K Zmodem too),
   Punter, Xmodem-CRC, Zmodem up; the board hanging up; with the turbo off at
   9600 Xmodem-CRC and Zmodem down. Not a real SwiftLink card, and the other
   uploads not. Three fixes: an NMI with no byte in went to UALIGN's end, not
   mnout, and STU fell to BASIC at CONNECT (since the user port; v0.45 is
   fine); RTS on again once, not over and over (the emulation stopped sending);
   RTS off while a call's screen is made (a byte was lost) and as a transfer
   ends (xexit, any modem now). The tan modem at 9600 again after it: fine.
   Zimodem with the turbo, Dec 29 (Starlight; it's there now, the black
   WiModem on the C64 with the U2+): found at 57600 by itself; calls and small
   files fine, 65K Zmodem down crawls (bytes lost, as the tan one). At 38400
   Zmodem (65K), Xmodem-CRC, Kermit down, Xmodem-CRC up identical; Zmodem UP
   stalled every time. Its source (bozimmerman/Zimodem) says why: an ESP8266
   one never lowers its RTS, holds 4K and writes each byte to WiFi by itself.
   xzmodem.asm: on a modem call each 1K ends in ZCRCQ and its ZACK is waited
   for: 12K twice and 65K up, all PASS, about 400 bytes a second (the
   Zimodem's own speed: Xmodem's the same). The black WiModem up and down
   again: fine. Not tried again with it: the tan one, SwiftLink, Zmodem
   uploads to real boards.
   The black WiModem had its own telnet on (AT*T1): only half of it, files came
   in wrong. dial.asm sends a WiModem AT*T0 now, as ATF0 to a Zimodem.
   Leif (new tester, v0.45 on a Commodore monitor): CTRL-L in bash put the
   prompt at column 53: clear's $<50> pads with NULs, printed as spaces; NUL
   is nothing now (ansi.asm). Keys a C64 lacks (vt102.asm, akext): SHIFT and
   pound |, up arrow ~, + {, - }, @ `, * _. Both tried on the Starlight.
   The crash screen (built Dec 31, build 39): src/stu/crash.asm, stu.ovl's
   parts 23-24, assembled on its own; brkh and brkchk in stu.asm bring it from
   the REU on a BRK. It works out the screen from what STU keeps (ovcur, svon,
   x2off, sbon), so nothing sets a code. No QT code (it says Board List), and
   a crash before stu.ovl is in shows nothing. A CPU jam can't be caught.
   Restart hangs up and starts stu.prg again; Quit hangs up and resets.
   RUN/STOP + RESTORE used to leave STU for garbage: nothing happens now.
   To try it: @ on the board list of a test build (screen ZZ, as in UltiPix;
   left out with PUBLIC=1), or elsewhere POKE:<rwscan's address>:00 in keys.txt (build/stu.lbl).
   Build 41: Restart closes files first and tries to open stu.prg for about
   12 seconds ("File Doesn't Exist" once, Dec 31, after a crash in a download
   into the same network folder). Open: the Gold's network stopped taking
   connections Dec 31 between 10:52 and 12:20 with STU idle in its saver after
   the crash tests (video still went out; a power cycle cured it). The same
   tests didn't bring it back at 21:40; an idle test was started at 21:47.
   Chris, real C64, build 41, Dec 31: the hang-up garbage is gone, @ and its
   QR code and Restart work (report logged 22:50).
   Clutch BBS by the black WiModem (7.00, 9600; it's on the real C64 since
   Dec 29, NOT the Zimodem) crashes the MODEM:
   ESP8266 Exception (29), a write near address 0, 16 s in, as the screen after
   ESC ESC starts. That screen is 10,011 bytes in hundreds of tiny packets in
   1.2 s; at 9600 it takes 10 s to pass on, so the modem likely runs out of
   memory (not proven). Clutch by the network is fine (Gold, and the real
   C64). A June 2026 post on cbmstuff.com's forum (tid 1270, WiModem232) has the
   same Exception (29), epc1 4000df64, before 7.00 came out (June 17, newest found).
   Build 42: a crash in a call, then Restart, only hung up the first time
   after power on: AGAIN ($07f0) was never cleared. Start-up clears it now
   (bovlln); two in a row checked on the C64CU. Real C64 with the UP9600: hangs
   up and comes back. Each such Restart before left the Ultimate's socket open:
   maybe what stuck the Gold's network on Dec 31 (not proven; it then ran fine
   from 21:43 to 23:14, when SIDAmp took it).
   Every screen's code tried on the Gold, Dec 31 (the list of files said XF:
   fixed in build 43). NTSC in VICE only: board list and crash screen fine.
   Uploads, build 42, Gold by the network, test board: all eight protocols PASS
   (five files with Zmodem, Ymodem, Kermit, Multi-Punter; odd.seq with Punter
   and the three Xmodems). Uploads to real boards still to do.
   A failed download: its file is deleted, whole or part (nothing resumes);
   the File name goes back to what it was (it grew: odd01, odd0101).
   Normal mode measured (tools/modemtest/labn.asm, ATI compared, nothing
   lost): 1 MHz, screen on: to 4800 (a bit an interrupt, looked at early);
   screen off: 9600; turbo, screen on: 19200, 38400, 57600.
   The boards that ship (0.5, Chris to say): no copies "by modem": with no
   Ultimate every board by modem; Taco Pronto 80 (2128) and Modem Commands
   added; RetroBBS didn't answer Dec 29.
   Still to do: the other protocols, uploads, 80 columns by eye, NTSC on a
   real C64, CONFIG's Baud Rate (does nothing for a UP9600).
3. Without an REU: no scrollback or whole-call save, parts read from disk as
   they're needed, fewer boards. The hardest: the board list, kept screens and
   the transfers' memory swaps all live in the REU now. Decided
   (Chris, Dec 30): 0.5 requires an REU, "for right now". The Ultimate isn't
   required: still to do, the loader halts without a command interface.
4. Release packages (GUI Standard v1.1, from the next release on):
   softiec.zip, iec.zip, .d81, .d64 and .crt, each explained on the release
   page and in a README.txt; one that isn't ready is named, with why.


Built, Dec 30: the shared screen parts (gui.asm) and the board list (list.asm,
stu.ovl's part 13), tested in VICE (PAL) and on the Gold; F3 Term goes to
the board's own screen. The other pages still have 0.45's layout.

Built, Dec 30: Config (cfgpage.asm, its words by tools/cfgtab.py in part 14, at
CFTXT; stu.ini's words in cfgini.asm) and Test Modem (mdmtest.asm, part 15).
Connect With is for every board; modem= in stu.ini and modem=yes in
boardlist.ini are left out, so it's Network until picked. The date in the
corner goes by Date Style (12-30-2026), with no weekday: no room. Tried on the
Gold: network, normal modem, fallback, a SwiftLink that isn't there. Not
tried: a SwiftLink that is (acopen now reads its command register back), the
stock C64. Next: Modem Setup (its row is gray), then Session, Files, the board
editor. The modules' own pages still draw themselves the old way.
Chris, Dec 30: a module standard SIDAmp and UltiPix could use too:
docs/MODULE-STANDARD.md, draft 1, for him to read; not sent to anyone.

## Modem Setup, built (Dec 30)
On the Gold's WiModem 7.00 ("Firmware:v7.00", a small v) and the Starlight's Zimodem 3.7.1:
read, scanned; Use Once with Flow Control (WiModem), Enter Commands (ANSI, named "Modem").
Joining, a wrong password, Save and a speed change: in VICE only, with pretend modems; to try
with Chris typing his password. The Zimodem was found set to R0 (CR only; not known by what):
STU's search takes "OK" after CR or LF now, and a call sends a Zimodem ATF0R1.
Save: ATZ first (back to its saved settings; both kinds stay on WiFi and at their speed, tried on
both, and in 3.7.1's source), then the changes, then AT&W: nothing a call has set gets saved.
The Zimodem's ATZ gives F0 R1: that's what is saved in it now, not F4 (ZIMODEM.md says F4).

## Session page, built (Dec 30)
sesspage.asm (part 11, its keys too), bufsave.asm (part 19). Tried in VICE and on the Gold.
CTRL F1-F7 send Hotkeys 1-4, C= SHIFT F1 the bars, C= SHIFT F3 their editor (rwscan, rwkey).
An address too long with its port has the port on a line of its own. Capture is gray with no
Ultimate (it hung there). To do: Help goes back to the board list, not the session; Save Whole
Call with no Ultimate says "Nothing to Save Yet"; the hotkeys in Help's words.
Chris, Dec 30: all of it goes in 0.5, nothing left for later. Next: Files.

## After 0.5: IRC as a module (Chris, Dec 30)
A chat beside the call: a small piece stays in and listens, the screen loads when switched to
(C= SHIFT F5 is free). Alerts on the top bar ("IRC 3"), sound if wanted; every message, or only
one's name and private messages. First: are two UCI sockets at once possible (Gold)? An empty
READ_SOCKET waits 40 ms: once a second. No TLS: plain, or a relay. A transfer holds it up:
reconnect. The module standard needs a module with both kinds in it (draft 4). After Demo and
Joystick. Nothing built.

## Files, built (Dec 30)
xpage.asm (the Files page), xpick.asm (the lists of files, the done page): parts 6 and 7 of stu.xfr,
4K each, in the REU's bank rph at $8000 (the list itself at $a000 there, 250 names). The core
has 4K free. On the Gold by network: Zmodem, Multi-Punter, Xmodem, Kermit down, Ymodem (5 files)
and Punter up, compared byte for byte; Cancel with Zmodem and Xmodem-1K. Cancel is now seen on every block
(it waited for a quiet line: a fast one never was), and what's still on its way is let go
(lquiet). C= F3's Back goes to the board. To do: by modem with these pages; at 1 MHz; Help
from here; the call's time on the top bar stands still during a transfer.

## Chris tried Modem Setup on the Gold (Dec 30): it works
His WiFi password typed on the C64, saved; a wrong one gives Not Connected. His changes: "Seconds: 30";
Cancel there has the Joining box too, till the saved network is back (it showed "(IP unset)", an
address starts with 1-9 now). The speed found is kept for the next search (upkeep), 9600 first
when nothing's known: Modem Setup 8 s, was 15. The speed on the top bar: dspeed (dial.asm), isroom
(cview.asm), First and Last Row too; not on the side bars. Not tried: Cancel on the real modem after this
change; joining with the Zimodem.

Done Dec 30 (toward 0.5), tested on the Gold:
- Board editor (edit.asm part 3, its words and typing edwrd.asm part 20 at
  CFTXT; $7800 and $9000 kept by cfdma0 meanwhile). Notes over 25 long end in
  "..."; Columns is dark but for C64. Saving drops the old modem=yes lines.
- Quick (ov2.asm), Dialing and No Connection (dial.asm): boxes over the list.
  A network call can't be stopped while the Ultimate opens it: no Cancel there.
- F3 is Term only during a call; C= F1 on the list opens the last call's
  Session page.
- Scrollback's keys: Up, Down, Top, Back (eight sprites: "Page Up" and
  "Page Down" don't fit), in all three border places.
- Status Bar Editor to the GUI Standard. C= SHIFT F1/F3 no longer turn the
  board's case over.
- Help goes back to where it was opened (helpa, helpbk).
Next: start-up screen, Help's words, About, Thanks, Testers, Quit, crash.

Chris on the real C64 (U2+, 1 MHz), Dec 30: the list and the typing line
flickered (rows were blanked, then written): shbeg/shend (gui.asm) draw a row
out of sight and copy it whole, the list's rows are moved when it scrolls. The
boxes over a board's screen: the font now changes at row 8's and row 17's
first line (SPLIT1, SPLIT2, splwt), the box is blanked before the font goes
back, cls blanks before it changes the font. Bars by modem at 9600, 1 MHz:
flash a tiny bit (none by network): likely the modem's NMIs holding up the
bars' interrupts; not measured.

Dec 30, late evening (toward 0.5):
- Start-up screen as in the GUI Standard: the loader (stu.prg) draws it at once (logo.asm, docs/LOGO.md), checks the
  machine, finds the folder, loads stu.reu; boot.asm carries on under its lines (boards, stu.ovl, stu.xfr, modules, CPU
  speed, Starting). 1 second at the end, 2 after a WARN; missing command interface or REU: the halt screen.
- Build number: tools/buildno, one up with each build; PUBLIC=1 leaves it off the build line. Still to do: Build Number on About.
- Still to do: the logo saver has the old big STU (Standard: the same logo and words as the start-up screen); files as
  .OBJ, as in the mockup, with the release packages.
- ANSI at 1 MHz about 1.6 times faster; ANSI colors scroll with their rows (v0.45 has that bug: say so in 0.5's notes).
- To look into: the top line garbled after a modem transfer at 57600; bars flashing a little at 9600.

0.5's release notes get a "Testers Wanted" part (Chris, Dec 30), just before Known
Issues or at the end; strike what has been tested by then:
- a real SwiftLink or Turbo232 cartridge (only the Ultimate's own was tried)
- a C64 with a real REU and no Ultimate
- an NTSC C64 or C128 in C64 mode, 1 MHz
- WiFi modems other than a Zimodem, and any at 57600
- uploads to real boards: Zmodem, Kermit, Multi-Punter, Xmodem
Ask for: the machine, the cartridge or modem and its speed, the build line, what happened.
- Help to the GUI Standard (help.asm, part 21): 4 pages, keys yellow; opens at the page for where it was opened.
- About to the new layout (about.asm, part 22; from UltiPix's mail Dec 30, SIDAmp's official text wins if it differs):
  QR code, System button -> System Properties, the family, Thanks. Testers (Jim Drew and Leif Bloomquist, Chris, Jan 1; Joe once Chris has asked him). Part 0
  holds only the modem drivers now, part 1 only PETSCII at 1 MHz.
- ANSI boards get F1 to F8 as a PC sends them (akey, ansi.asm): SyncTERM's codes; VT102: ESC O P to S, then xterm's; VT52: ESC P to S.
- Going to a board: ANSI's bars drawn before its screen shows (abars; the call's code at OVL leaves by freshgo, not a
  return: the sprites go over it); a C64 board's screen blank at once. About's light red words rotate (quip).

## Idea: MeshCore as a module, after 0.5 (Chris, Dec 31)
https://github.com/swannman/meshcore64 (MIT, C with cc65): a C64 chat program for MeshCore (LoRa mesh). SwiftLink at
9600, or the Ultimate's modem emulation; TCP to a MeshCore companion device's bridge (host:port). 8 channels, 32 direct
contacts, a message turns green when it's delivered, reconnects by itself. For STU: the same module as IRC's (a chat
page, its line on the top bar, a part that listens during a BBS call) with another protocol under it; needs a second
connection beside the board's (the Ultimate's network has them; a lone modem doesn't). Our own code; credit him.
Chris has a few radios with WiFi (Dec 31): with MeshCore's WiFi companion firmware the C64U can reach one straight (port 5000?), no bridge box. To check: which radios, and two sockets at once.
He has a LilyGo T-Deck. MeshCore's own firmware for it: USB, Bluetooth, no WiFi. With WiFi (TCP 5000, same protocol): MCLite (T-Deck Plus: github.com/laserir/MCLite), Meck (T-Deck Pro, Max: pelgraine/Meck); wadamesh (T-Deck, Plus: ALLFATHER-BV/wadamesh) to check. One app at a time?
He runs wadamesh on it already (Dec 31): try STU's socket to its port 5000 when the module's turn comes.
- The logo saver is the start-up screen's block (kept in the REU at start-up, svstud), 10 seconds a place; ACTIVE SESSION under its words in a call (Chris: mockup 4).
- GUI Standard v1.21 (SIDAmp's mail, Dec 31; a program moves to it at its next release: 0.5). STU has its About and
  System Properties, but two of the quips are 3 lines (the Standard: two, rows 19 and 20). Build numbers: on through
  steps, 1 again at 0.5 (tools/build.sh). To do, once Chris says when: settings in /Flash/saves/STU.INI? with a backup
  in STU's folder, FORMAT=n first, Backup Saves in Config, the old stu.ini still read; boardlist.ini stays in the
  folder. Its save messages: STANDARD.md, Where settings are saved. FILE_STAT needs a 0 after the name.
- Settings (GUI Standard v1.21, built Dec 31): /Flash/saves/stu.ini first, a backup in STU's folder (Backup Saves, Config's
  Saving group; off is asked). At the start: the folder's stu.ini read, then Flash's over it (bootset); none in Flash:
  the folder's go there (bootsv). First line format=1; a higher number: defaults, and it's left alone (cfnew). So each C64
  has its own settings though they share a folder. The release has no stu.ini any more. To do: readme.txt.
- 1 MHz: the bottom bar moves its sprites only once they're drawn (sbnow, sbhid); line 247's $d011 (uopn) right
  the frame ANSI's picture comes or goes (Chris's video: a dotted line, the keys on each other in white).
- Main memory: $72ac of $72f0. Config's words: 1726 of 1728.
- Config, Saving: Load Backup (rstset.asm, part 0): the folder's stu.ini over the defaults, to Flash, asked first (Chris's idea, Dec 31). The Standard hasn't got it: tell SIDAmp. One backup for all of his C64s stays (his choice).
- Backup: on hold (Chris, Dec 31): SIDAmp has a better idea; wait for its mail, then change STU's saving and Load Backup to it.

## GUI Standard v1.22 (Jan 1, 2027; Chris approved it in SIDAmp's chat)
Mail: mailbox/_archive/20270101T0545Z_sidamp_guistd122.json. For STU, when Chris says so:
- Saving: F1 to Flash only; Save To (Flash Only / Flash+Disk), Ask If Newer, Load Backup and Save
  Backup on one row; the first save asks once; at the start a newer backup in the folder asks. Takes
  the place of v1.21's Backup Saves. SAVED=, KEPT=, ASKED= in the file. /Temp/cache/ftp first.
- A module's row in Config: its checkbox, then [ Settings ] beside it. MODULE-STANDARD.md too.
- Restart (crash) and @: STU has both already; look at restart.s for differences.
- Built and tested Jan 1 (saving.asm, savewrd.asm; the Gold and the C64CU): first save, Save To, Save / Load Backup, a newer
  backup from another machine (asked once; Keep Current holds), no Flash copy, Quit's Save, a backup that can't be written,
  files from a newer STU (format=2: both copies left alone; Flash's newer = nothing saved). Then a call, 5 files down and
  up with Zmodem. A module's page: Save and Help gray; demo.stm shows the standard's fields.
- Left: a change on a module's page has no * beside its row (Quit does ask). The readme's settings parts, with the rest of 0.5's.

## The line for 0.5 (Chris, Jan 1, 2027, 04:43): decided

0.5 needs an REU (256K: to test), not an Ultimate. 0.6 is refactored to run without an REU ("that's fine, we can refactor
for 0.6 for use without an REU"). The table, in the GUI Standard's format (readme and release page; each row tested on
the real thing first):
| Stock C64 | Nothing: stops at start-up, an REU is needed |
| C64 with an SD2IEC | Nothing, the same |
| C64 with an REU (256K) | Everything except network calls and what needs turbo |
| C64 with an SD2IEC and an REU (256K) | The same, room for more downloads |
| C64 with an Ultimate II+ (REU on) | Everything except what needs turbo |
| C64 Ultimate or Ultimate 64 (REU on) | Everything |
| Turbo CPU | Not needed, except View: Ultimate, side bars, modem speeds over 9600 |
| Modem | Needed, unless there's an Ultimate for network calls |

## 0.6's line, as first proposed (Jan 1, 2027)

Without an REU STU is a terminal, with one it's everything: the table in the chat of Jan 1, 01:10 (stock: modem calls, PETSCII,
ANSI / VT at 1 MHz, about 24 boards, all protocols but Zmodem, short call menu, the rest from disk outside a call; REU: 128
boards, notes, hotkeys, Zmodem, auto-start, scrollback, saving the call, modules). Asked: is the line right, and is the
stock side 0.5's or the next release's? The format for the readme and release page: "Program Requirements", a GUI
Standard draft (handoff/gui-standard/DRAFT-program-requirements.md); a modem and the command interface get rows.
GUI Standard after 1.22: with no REU, a key that would load from a drive during a call is gray, but Help for the call's
own screen always works (so its words load with it). On an Ultimate II+ the REU can store a byte wrong right after a
start: the loader is to wait half a second and measure twice (loader.asm's reu: once now; reusize runs later, safe).

## Clutch by the Zimodem (Jan 1, 2027, 03:41 to 03:46, real C64, build 51)

Swapped: the Zimodem is on the real C64 (.182), set to 9600 and not saved; the black WiModem is on the Starlight (.251).
Two calls to Clutch at 9600: the whole screen (22 KB) both times, no crash: the crash is the WiModem 7.00's. The first
call had 5 garbled places: made by watching it with readmem (3 small reads a second stop the CPU longer than the
UP9600's 80 microseconds). The second, unwatched, is clean: the two saved calls differ only there and by the time the first
prompt stood. Never read the real C64's memory during a UP9600 call: use Save Whole Call and compare.
After a swap the U2+ read RAM wrong and runs failed ("Internal Error"): reseating the cartridge and modem cured it.

## Disk drives: stu.drv (Jan 1, 2027, builds 52 on)

No command interface: the loader loads stu.drv from the drive it came from; that loads stu.reu, puts the driver in the REU
(bank 0, $f800) and its doorstep over uci.asm's routines. Every file command the Ultimate's DOS has is answered from the
drive (src/stu/drv.asm says how). One folder: the disk. No turbo there (issue 1204: serial files go bad with it).
Tried: VICE, true 1541 and 1581 (JiffyDOS's drive ROMs; stock and JiffyDOS KERNAL to start), REU 256K, UP9600 at 9600: Zmodem
and Kermit down, five files (65K on the 1581), Multi-Punter (small ones), disk full, settings saved; a normal modem at 2400, Zmodem. The Gold as a
plain C64 (command interface and turbo off, REU 256K): start from a .d64, Config, a call at 9600 with the turbo, one file down.
A 1541 stops writing ("74, DRIVE NOT READY") after its directory is opened by a name a few times, from BASIC too: never done.
The test rig: /tmp/dt (drv.py: VICE's binary monitor, a modem to our own test board).
Starting (Jan 1, builds 73 on): the disk has stu.pk1-3 (tools/pack.py: 128K in 77K), unpacked at start-up (drvload.asm) and put in
the REU; a 1541 or 1571 is read by our own program in the drive (M-E; 2 bits every 16 cycles; a block every 14th on the disk: tools/mkd64.py):
RUN to the board list takes 65 s with the stock KERNAL (55 with JiffyDOS), a 1581 by LOAD 168 s. tools/disk.sh makes the .d64 and .d81.
Tried: VICE (PAL, NTSC, old NTSC, stock and JiffyDOS KERNAL, REU 256K to 16 MB: the REU's parts compared with the files), the Gold, the real C64
(Ultimate II+'s 1541, command interface off, REU 256K: start, save, System Properties, Zimodem at 9600: Zmodem down and up, the same bytes).
Every protocol down and up from a 1541 and a 1581 in VICE, compared. A drive can't tell a file's size: Zmodem and Ymodem don't claim one,
Punter reads ahead. JiffyDOS turns sprites off and waits 1.3 ms a byte if they're on: drv.asm's vwait has them off first.
Left: an SD2IEC; a 1571 and a stock 1541 ROM (only JiffyDOS's tried); .crt.
GUI Standard v1.23 (Jan 1): this program's table in the README and release page, each row tested on the real thing; the
REU wait (0.7 s on an Ultimate II+ with a cartridge image); every SID in System Properties; skip other versions' copies.

Jan 1, 2027: 80 Column Font (Config, Terminal): CCGMS's letters are in the low
nibbles of ansifont.bin and c64font80.bin (tools/ccgmsfont.py); afont picks. A
change during a call shows in what's drawn after it. cfgcon.asm is in the main
program again (Test Modem's title was written over it: Jim Drew's freeze).
To look at: Taco Pronto 80 by modem says "(Raw)", not "(Telnet)", and STU's
telnet answers (21 bytes) turn up as letters at its login; by the network fine.
The Starlight's WiModem: Test Modem said it isn't a UP9600: upwire clocked the
wires too fast for the turbo (fixed, build 149: a frame a step).
WiModem 7.10 (Jim Drew's fix, Jan 1): Clutch 7 of 7 calls, no crash (7.00: 7 of 12 crashed).
WiModem 7.00, factory reset saved (AT&F, AT*B9600, AT&W) and power cycled:
Clutch and ESC twice crashed it in 7 of 12 calls (Exception 29, epc1 0x4000df64).

Jan 1, later: the full box on every screen (Chris: "see how it looks on real
screens"; mockup stu-full-box-mockup.png): barbeg (gui.asm) draws the sides when a
status bar goes up. Columns 0 and 39 are the box's now: hearts at 1, scroll bars
at 38. Start In: cfstin, goterm (ov2.asm); mat (modem.asm) keeps a call to "at"
on when the carrier goes. Jim Drew can make the WiModem crash himself now.
The saver cuts a test build's line by a digit (three digits now): SVSTUW 35 runs
the main program into STMSET (an alignment), so left.

Scroll bars sit on the box's side, column 39 (Chris, Jan 1, on .253); bside skips what's there. Board names show 22 letters again.

## GUI Standard v1.23, STU checked against it (Jan 2, 2027)

Chris said yes to, and built (154): Favorited / Removed on the status bar (favs.asm), Config's Favorites group, files in ABC order,
every SID on the start-up screen, the saver's whole build line. Each file's stamp is the build number now (BSTAMP), not where the program ends.
Port stays as it is (checked on Save): "it's a specialty number"; GUI Standard asked for a clause.
Waiting for Chris (explained, mockups sent): blinking cursor and moving in text fields; gray settings' off values and notes; moving
checkerboards (Dialing, Test Modem; xpick's without redrawing ck.fnt); Scroll Back's + / - and F7 Help; 20 seconds for a silent Ultimate; .OBJ
names and the five packages. His call: board order, F2-F4 on the board list, the bars' key, sounds, Sizes and Number Separator.
Left of the start-up screen: both build numbers when files don't match.
After v1.23 (GUI Standard's mail, Jan 2, 07:28Z): a folder picker shows /ftp at the top only when FTP connections are saved in the
Ultimate: listing / never gives it (W12), so CHANGE_DIR /ftp, OPEN_DIR, READ_DIR; an entry or more: show it. Going into one: a Working box;
no answer: Can't Reach NAME, then the list again. For xpick.asm, when Chris says so. (An empty list on the Gold once, Jan 2: a network
folder that didn't answer shows as empty now, without a word.)

## The coffee line (Chris, Jan 2, 2027)

At the bottom of every release's notes from the next one on, word for word as in the README (Enjoying this? ... ko-fi.com/chriskewl).
Old releases stay as they are. Never in the program itself: no About page, start-up screen or pop-up.

## Mail of Jan 2, 2027, 08:08Z and 08:58Z

- Test Builds on GitHub (server chat; mailbox/shared/TEST-BUILDS.txt): Chris's yes (Jan 2, 3:57 AM): the job, builds
  going up without asking, and the list of files (.github/test-builds/approved.txt: a new line needs his yes). Build 154 was the first.
  Before each: it runs on a real machine from the very files that go up. Then build.txt and notes.md, and .github/test-builds/send.sh FOLDER.
- GUI Standard after v1.23: Credits is the last About page (Thanks and Testers in one list that scrolls; the names in a file, credits.seq;
  cbm/credtest, cbm/handoff/gui-standard/credtest-source.tgz). At the next update, when Chris says so.
- Credits page, later mail (10:08Z to 10:22Z): don't build the scrolling yet (it jumps now and then on Chris's real C64; GUI Standard writes when
  it's settled). Speed: a line of pixels every 2 frames; it moves on by itself as soon as up or down is let go. Key bars stay at columns 1, 11,
  21, 31: - Prev (1), + Next (11), SPC Pause (21), F6 Back (31). Help and About: the word one space after its key (Prev at 3, Next at 13).
