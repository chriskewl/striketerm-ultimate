# Bars that old TVs don't hide

By Chris Kewl. Where StrikeTerm Ultimate's status bar and buttons can go when
a TV's bezel covers the top and bottom borders. Tests done on a C64U
(C64U-Gold, firmware 1.2.1, 64 MHz) on Dec 27, 2026. In STU since 0.45: see
"In STU" below.

## Design

Decided by Chris:
- Sides: status always on the left, buttons always on the right.
- Two readings. Horizontal: short words, left to right, stacked. Vertical:
  the left bar reads bottom to top, the right one top to bottom.
- Side bars are centered top to bottom. The C64U shows the text centered in
  both PAL (35 lines above, 37 below) and NTSC (20 and 20), so centered on
  the 200 lines of text is centered on the screen. (NTSC's were 7 lines lower
  for a while, from the old VIC-II's numbers; on the C64U that was wrong.)
- Bars on the first and last text rows, shown and hidden with a key.
- CONFIG gets a demo that shows each choice live (now the Status Bar Editor).
- The mockups (docs/mockups/bars-*.png) are approved.

Turned down or passed over: buttons and status together on one side; bars
moved closer to the text on their own (now Border Gap).

- The show/hide key is CTRL+F1 (SIDAmp's pick: the KERNAL gives no code for
  it, so nothing goes to the board. Read $CB = 4 with bit 2 of $028D, once a
  press). Also: Show Bars in the C=+F1 menu, and a setting that starts with
  the bars showing.
- On ANSI boards one background sprite is given up while side bars are on.

- Border Gap: how far every bar is from the text: None, Half or Full (3, 7 or
  11 pixels or lines). Half is the default (Chris, Dec 27, final). One setting
  for all the borders a program uses, top and bottom too. As GUI Demo's.

Not decided:
- Long board names. The mockups break one by hand over lines (horizontal);
  the vertical bar has room for about 100 pixels of name, then it must be cut.

Items, in the mockups' order. The mockups' colors are not all STU's: today's
bars have the keys and their words in cyan, PET light blue, ANSI cyan, and the
time in light grey with no highlight. Build with today's colors.
- Status: On (green, a highlight; red when the call ends), the board's name
  (light green), the time (grey and white; H:MM in horizontal, H:MM:SS in
  vertical), PET / ANSI / UTF8 (cyan), REC (red, only while capturing).
  Vertical has the name itself on the green highlight, and no "On".
- Buttons: the key on a grey highlight, its word in white: C=F1 Menu,
  C=F3 Xfer, C=F5 Scroll, C=F7 End.
- A bar is 21 pixels wide at most (horizontal; the vertical strip is 9), so
  Full still fits in the 32 pixels of border the hub's pictures show. All of
  the words fit: highlights have one pixel left and right, and "Scroll" has
  straight l's. "Board" (F8 Board list, after a call) is 23 and doesn't.
- Both readings sit against the text's side, so the gap is the same in both.
- Each line of a bar has one color. A blank line keeps the color above it:
  the next line's color is set while the right bar's far edge is still being
  drawn, which cut into it at Half and Full.

## In STU (0.45, Dec 27, 2026)

CONFIG (Terminal): Status Bar <Edit> (the Status Bar Editor: the place and
the Border Gap), Bars at Start. In a call: CTRL+F1 the bars off and on, any
place; CTRL+F3 the editor (the call kept, its own name and time shown).
src/stu/bars.asm has the interrupts and the row bars, barsu.asm the side bars'
drawing (run from RAM under the I/O chips), baredit.asm the editor, cview.asm the
top and bottom bars. What was settled on the way:
- The program goes on between lines, as sidetest3. The line is read from $d012
  each time, so a missed one costs only itself. A build with SLCOUNT=1 counts
  them ($03f0-$03f4): none missed in 1.36 million lines (PETSCII and ANSI
  calls on the network, clearing, scrolling, scrollback; PAL).
- REU transfers go in pieces of 40 bytes between two lines' moments (rgop).
- The code under the KERNAL runs with interrupts on while the sides are open
  (irqfe). The vector's high byte is $ffff, the open border's idle byte, so it
  jumps from zero page.
- The timer's start is measured by the timer, not a loop, so it should hold at
  48 MHz too (src/test/calib.asm measured it at 64).
- 9 sprites a side, 189 lines. ANSI's bank has room for 17 blocks: the left bar
  keeps to its middle 7. Vertical names are cut to what's left of 147 lines;
  horizontal ones go over 5 lines at most.
- The time is redrawn alone each second, while the picture isn't at it.
  The program waits for that moment (sdgo): when it only looked, once a turn of
  the terminal's loop, the time stuck for seconds (Chris, Dec 28).
- The sides are for the board's screen with the turbo on. STU's own screens,
  and 1 MHz, have the top and bottom bars. The editor follows the turbo (cview)
  as it runs: without it the sides are dark and skipped.
- Border Gap works at 1 MHz too (Dec 28): the bottom bar's sprites are set up
  right after the info line is done (sbpre), when they're idle, not at the
  picture's end, where it took 10 lines. The border is opened by an interrupt
  at 248 (249 with the turbo): at 249 it came a line too late, and the bars
  were gone at 1 MHz in the first 0.45 test builds. The keys are read with
  interrupts open. NTSC at Full has no line to spare: the top bar's set-up
  follows the bottom bar without an interrupt between. Exact on the Gold in
  PAL and NTSC, all three gaps, against the turbo's.
- CTRL+F1 and F3 are noted by the interrupt (rwscan): at 1 MHz a short press
  was missed while the board was drawing.
- Ultimate 64 Elite II (Dec 28): the editor in all places, PETSCII and ANSI
  calls, a Zmodem download: fine.
- First and last rows: both are kept in the REU and put back before anything the
  board sends is printed, so scrolling and scrollback see the board's own rows.
- Checked on the Gold: network and modem calls, transfers, the dialog and
  scrollback, C64 (40 and 80 columns) and ANSI boards in PAL; Bar Demo and an
  ANSI board in NTSC.
- Not tried: the first U64 Elite (48 MHz), an Ultimate II+, a real TV.
- The VICE test build (build.sh vice) no longer fits: its pretend board is too
  much with this. The emulator (tools/stu_emu.py) runs the real one.

## Art

tools/sidebars.py draws the mockups and writes the tests' sprites and tables
(src/test/sidespr*.bin, sidetab*.bin; *n: NTSC). The font is the status
bar's, tools/barfont.py. Vertical letters are the same ones, turned.

## The side borders

$d016 set to 38 columns in the microsecond between the two right edges
(x 335 and 344), and back to 40 after it, keeps both side borders open for
that line. It has to happen on every line. One sprite a side, used ten times
down the picture (y and pointer changed as it goes), color set per line.

Tests in src/test; F1 horizontal, F3 vertical:
- sidetest.asm: waits on the beam for the whole picture. PAL only. Its first
  five lines stay closed.
- sidetest2.asm: a CIA 1 timer interrupt a line. PAL and NTSC.
- sidetest3.asm: the one to build on. The interrupt reads the timer until the
  right moment, so an NMI in between doesn't put it off. Can also run a
  pretend modem (an NMI every 1.04 ms).

|                         | PAL      | NTSC     |
|-------------------------|----------|----------|
| timer A latch (line -1) | 62       | 64       |
| write when the timer is under | 58 | 60       |
| left sprite's x         | 504 - gap | 512 - gap |
| right sprite's x        | 344 + gap | 344 + gap |
| lines open              | 200 of 200 | 200 of 200 |
| CPU time taken          | about 10-17% | about 20% |
| lines missed, modem NMI on | 11 of 2000 | 27 of 3200 |

The 10% is sidetest2's first version; the later ones start their set-up at
line 30 and idle to line 50, which could be used.

Needs: 2 sprites; CIA 1's timer A; about 5 bytes of tables a line and 20
sprite blocks (1.25K) for one reading; the I/O chips mapped in. The turbo
with badline timing off.

A missed line shows the border color for one frame. With a black border
it's only a gap in the letters.

If the frame's interrupt comes after line 50, skip that frame: waiting for
line 50 then blocks everything, frame after frame.

Border Gap, checked on the Gold (Dec 27): every pixel of both bars compared
with the design, both readings, None / Half / Full, PAL and NTSC: none wrong.
(sidetest3: SPACE None, F5 Half, F7 Full.) Line 51, the first, stays closed on
the left, and nothing is drawn there. Not seen on a real CRT, where Full is
the likeliest to be cut off: that's what the Status Bar Editor is for.

## Top and bottom bars at the Border Gap

tools/gen_foursides.py makes the test: build/foursides-c64.prg and
foursides-ansi.prg (F1 None, F3 Half, F5 Full, F7 side bars on or off; the
fixed part is src/test/foursides.inc.asm). STU's own bars, 9 lines each, and
the 25 rows where they always are. Measured in the hub's screenshots from
C64U-Gold, Dec 27: exact in all 24 (both boards, three gaps, with and without
the side bars, PAL and NTSC), and steady.

| lines left outside the bar | None | Half | Full |
|---|---|---|---|
| NTSC, top and bottom | 8 | 4 | 0 (just fits) |
| PAL, top | 23 | 19 | 15 |
| PAL, bottom | 25 | 21 | 17 |

ANSI's background sprites (bands of 42 lines, the last one 219-260) are no
obstacle. Switch their stretch down ($d017) off for the last text row, right
after line 242's border moment: the row has one color a character, so its
sprite rows can all be the same, and they run out at line 250 instead of 260.
- Not near cycle 15 of a line: the sprites' row counters go wrong and they run
  on under the bar. After line 243 is a line too late; after 241 works too.
- Leave the last band's bottom sprite row empty.

With the side borders open, the last cell's paper of an ANSI row (bitmap mode)
runs on into the border. So the 6 background sprites that are left cover
characters 8-79, the cells there have black paper, and the first 8 characters
use the color cells' papers.

The order down the frame, for all four sides: the top bar's 8 sprites at y 28
(done by line 49, whatever the gap); backgrounds at y 50; side bars at y 57, 9
sprites a side (done by 246); the bottom bar at y 250 + gap. In PAL switch the
sprites off after the bottom bar (y wraps: 1 and 5 match again at the top).
In NTSC be ready for line 22 again in time.

Not known: NTSC over composite or S-Video. cview.asm puts the info line at
42-50 because an NTSC VIC-II blanks up to line 40. If the C64U does the same
there, None loses the top bar's first 2 lines, Half 6 and Full all 9. The
hub's pictures can't show that. The rule, if so: the largest gap that keeps
the whole bar visible, else where the line is today.

## Limits, and what isn't tested

- 1 MHz: not tried; it would take nearly all of the CPU. Turbo only, for now.
- U64 Elite (48 MHz) and the II+: not tried. The loops count 64 MHz cycles.
  SIDAmp's version of this (GUI Demo: src/border.s) works on an Ultimate
  64-II, PAL and NTSC, at 16 to 64 MHz with the same timing; not at 12 or less.
- Sprite 0 smears in the right border (SIDAmp: its data is fetched there); 2,
  6 and 7 don't. Look again when the bars move.
- The hub's screenshots ran during every test and did no harm.

## Without the turbo: no flicker (Dec 30, 2026)

Chris saw both bars flicker on his stock C64 with a UP9600. A byte coming in
at 9600 holds the CPU up for about 260 cycles (4 lines) at 1 MHz: one
interrupt as it ends, another as the next starts. In VICE, with text pouring
in, the bottom border was opened too late in 31% of the frames (none with the
line quiet), and the info line's colors came up to 6 lines late.
- The bottom border must be opened between line 248 and line 251's cycle 16.
  The interrupt is at line 247 now and does that before anything else (irqr,
  uopn: what $d011 gets). A UP9600's interrupts look at the line and open it
  themselves if they're in the way (mnr9, mnout).
- The two bars have sprites of their own (sdraw.asm, sbsep): the colors no
  longer change on one exact line. Bank 3's are at $d400, under the I/O chips
  (the side bars', which need the turbo); bank 2's, ANSI's, at $8600 (OVL,
  only while the terminal has nothing there). With the turbo all is as it was.
- NTSC: the info line's interrupt was sometimes set for a line gone by, and
  the frame went without any: it's at line 46 now. Interrupts due while one
  is still going are forgotten once a frame, or one late frame made all the
  next ones late, until the stack was full (NTSC, no Border Gap).
Measured in VICE (every write to $d011 and its line): 0 late of 700-1500
frames each, PAL and NTSC, all three Border Gaps, PETSCII and ANSI, UP9600 at
9600.
- The grey behind the IP address and the date (STU's own screens) is only drawn
  with the turbo: at 1 MHz its edges were jagged and shook (Chris). Black there,
  as in a call.
