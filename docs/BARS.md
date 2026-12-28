# Bars that old TVs don't hide

By Chris Kewl. Where StrikeTerm Ultimate's status bar and buttons can go when
a TV's bezel covers the top and bottom borders. Tests done on a C64U
(C64U-Gold, firmware 1.2.1, 64 MHz) on Dec 27, 2026. None of it is in STU yet.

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
- CONFIG gets a demo that shows each choice live.
- The mockups (docs/mockups/bars-*.png) are approved.

Turned down or passed over: buttons and status together on one side; bars
moved closer to the text (NTSC's top one is still hidden).

- The show/hide key is CTRL+F1 (SIDAmp's pick: the KERNAL gives no code for
  it, so nothing goes to the board. Read $CB = 4 with bit 2 of $028D, once a
  press). Also: Show Bars in the C=+F1 menu, and a setting that starts with
  the bars showing.
- On ANSI boards one background sprite is given up while side bars are on.

- Border Gap: how far the side bars are from the text, an option. As GUI
  Demo's: None, Half or Full (3, 7 or 11 pixels). Half is GUI Demo's default
  for now. All three work in both readings (below).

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
the likeliest to be cut off: that's what the Bar Demo is for.

## Limits, and what isn't tested

- 1 MHz: not tried; it would take nearly all of the CPU. Turbo only, for now.
- U64 Elite (48 MHz) and the II+: not tried. The loops count 64 MHz cycles.
  SIDAmp's version of this (GUI Demo: src/border.s) works on an Ultimate
  64-II, PAL and NTSC, at 16 to 64 MHz with the same timing; not at 12 or less.
- Sprite 0 smears in the right border (SIDAmp: its data is fetched there); 2,
  6 and 7 don't. Look again when the bars move.
- The hub's screenshots ran during every test and did no harm.
- REU transfers, UCI (network, disk) and a real call: not tried. A REU
  transfer stops the CPU, so a long one while the picture is drawn would
  miss lines.
- ANSI boards: STU's backgrounds use sprites 0-6. Side bars need two, so one
  must go; its columns fall back to the color cells. Not built.
- First and last row bars: a mockup only. No code yet, so saving and
  restoring the rows, and text that arrives meanwhile, are open.
- Room: the loader (Dec 27) freed about 1.7K in the main program, enough to
  start on this.
