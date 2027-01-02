# StrikeTerm Ultimate

**by Chris Kewl**

StrikeTerm Ultimate is the next StrikeTerm: a bigger, faster terminal program
for the **Commodore 64 Ultimate** (and Ultimate 64), built on the code of
StrikeTerm 2014.

More about Chris Kewl's projects: https://chriskewl.com

## Status

**v0.45** is the latest release. What's new since then is in [CHANGELOG.md](CHANGELOG.md); how to use it is in `dist/readme.txt`.

STU calls PETSCII (40 and 80 columns), ANSI (CP437 and UTF-8), VT102 and VT52 boards, over an Ultimate's network or a modem, with Punter, Xmodem, Ymodem, Zmodem and Kermit transfers. It's new code in machine language (`src/stu/`), with StrikeTerm 2014 as the spec for how it works; see `docs/PLAN.md`. The 2014 code and modules here are for reference.

## What you need

For the next version:

| Setup | What it gets |
| --- | --- |
| Stock C64 | Nothing: an REU is needed |
| C64 with an SD2IEC | Nothing: an REU is needed |
| C64 with an REU (256K) | Everything except network calls and what needs turbo |
| C64 with an SD2IEC and an REU (256K, not tested yet) | The same, with room for more downloads |
| C64 with an Ultimate II+ (REU on) | Everything except what needs turbo |
| C64 Ultimate or Ultimate 64 (REU on) | Everything |
| Turbo CPU | Not Needed, except for View: Ultimate, bars in the side borders, and a normal modem over 2400 baud |
| Modem | Needed, unless there's an Ultimate for network calls |

Build it (needs ACME and zip):

```
tools/build.sh          # build/striketerm-ultimate-v0.45.zip, the folder for the C64U
tools/disk.sh OUT.d64   # then: the disk for a C64 with a drive and an REU (or OUT.d81)
tools/build.sh vice     # build/stu-vice.prg and .ovl: no machine check, a pretend board, for VICE
```

## Layout

| Path | What it is |
|---|---|
| `src/striketerm.bas` | Main program source, in BASIC (petcat text format). Starts as the StrikeTerm 2014 tester listing |
| `modules/` | Every file from the StrikeTerm 2014 final release disk, extracted as `.prg` files with readable names. One is changed: `term.standard.prg` has Joe's (wordbbs) fix, so full 25-row screens no longer roll with the status bar off (issue 1); the original is on the disk image in `reference/` |
| `modules/manifest.csv` | Maps each `.prg` to its exact name on the C64 disk, its load address and size |
| `reference/st2014final.d64` | The StrikeTerm 2014 final release disk, untouched |
| `reference/st2014-tester.d64` | The StrikeTerm 2014 tester disk, untouched |
| `reference/blitz compiler.prg` | The Blitz! BASIC compiler, from the tester disk |
| `tools/` | Disk-building scripts used by the Makefile |
| `Makefile` | Builds the development disk |

**Releases run from a folder** on the C64U's storage, like c64u-2600 (see
`docs/PLAN.md`). The D81 built by `make` is only a test disk for the 2014
BASIC code. The 2014 disks in `reference/` stay D64 as they were.

### Modules

The program loads its parts from disk at run time:

- **Core machine language:** `strike1.ml`, `strike2.ml`, `strike-rtl.ml`
- **Terminal emulations** (`term.`, with `asc.` translation tables): standard,
  ANSI, ANSI-40col, VT102, VT52
- **Fonts** (`font.`, `font80.`, `font81.`)
- **File transfer protocols** (`prt.`): Zmodem, Ymodem, Xmodem, Punter,
  Multi-Punter, Kermit, WXmodem
- **Drivers:** modem (`modem.`), RAM expansion (`ram.`), 80 columns
  (`80col.`), serial (`serial.`) and clock (`time.`)

Names on the C64 disk use PETSCII, so some of them can't be written exactly
as Windows or Linux file names. `manifest.csv` keeps the exact disk name in
hex for each file.

`striketerm 2014 compiled.prg` is the release's main program as compiled
with Blitz!. It's kept for reference; `src/striketerm.bas` is the source.

## Building

Needs `petcat` and `c1541` from the [VICE](https://vice-emu.sourceforge.io/)
emulator, and Python 3.

```
make
```

This tokenizes `src/striketerm.bas` and writes `build/striketerm-ultimate.d81`
with, in this order: the new build as `striketerm`, `blitz compiler`, then
every module from `modules/` under its exact C64 name (including the 2014
release program, `striketerm 2014`).

The tokenized program is byte-identical to `ST2014` on the tester disk.

### It has to be compiled to run

The uncompiled program is too big for the memory map it sets up. It runs
from `$0801` to `$8311`, but line 38 lowers the top of BASIC to `$7C00`, and
`strike1.ml` loads at `$7F50`, on top of the program's end. Run uncompiled,
it stops with `?OUT OF MEMORY ERROR IN 38`. That's why StrikeTerm 2014
shipped compiled with Blitz!: the compiled program is smaller and ends at
`$6ED6`.

To get a runnable build on the dev disk:

1. `LOAD"BLITZ COMPILER",8` and `RUN`
2. Give it `STRIKETERM` as the program to compile
3. Load and run the compiled program it writes

StrikeTerm Ultimate will move off BASIC, which removes this step.

## History

- **StrikeTerm 2014** is archived at
  [chriskewl/striketerm](https://github.com/chriskewl/striketerm). This
  repository carries its full history.
- The BASIC text listing and original Makefile are by Daniel Schwen
  ([dschwen/striketerm](https://github.com/dschwen/striketerm)).

Enjoying this? It's free, and it always will be. If you'd like to
say thanks, you can buy me a cold brew: https://ko-fi.com/chriskewl

## License

GNU General Public License v3; see `LICENSE`. The CCGMS choice of 80 Column Font is
from [CCGMS Future](https://github.com/mist64/ccgmsterm) (BSD 3-Clause), in `third-party/ccgms`.
