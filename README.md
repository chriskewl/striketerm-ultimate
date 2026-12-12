# StrikeTerm Ultimate

**by Chris Kewl**

StrikeTerm Ultimate is the next StrikeTerm: a bigger, faster terminal program
for the **Commodore 64 Ultimate** (and Ultimate 64), built on the code of
StrikeTerm 2014.

More about Chris Kewl's projects: https://chriskewl.com

## Status

Just starting. The code in this repository is still StrikeTerm 2014; work on
the Ultimate version builds from here.

## Layout

| Path | What it is |
|---|---|
| `src/striketerm.bas` | Main program source, in BASIC (petcat text format). Starts as the StrikeTerm 2014 tester listing |
| `modules/` | Every file from the StrikeTerm 2014 final release disk, extracted as `.prg` files with readable names |
| `modules/manifest.csv` | Maps each `.prg` to its exact name on the C64 disk, its load address and size |
| `reference/st2014final.d64` | The StrikeTerm 2014 final release disk, untouched |
| `reference/st2014-tester.d64` | The StrikeTerm 2014 tester disk, untouched |
| `Makefile` | Builds a runnable development disk |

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
emulator.

```
make
```

This tokenizes `src/striketerm.bas` and writes
`build/striketerm-ultimate.d64`: a copy of the 2014 release disk with the new
build added as `striketerm`. Boot it with `LOAD"STRIKETERM",8` then `RUN`.

## History

- **StrikeTerm 2014** is archived at
  [chriskewl/striketerm](https://github.com/chriskewl/striketerm). This
  repository carries its full history.
- The BASIC text listing and original Makefile are by Daniel Schwen
  ([dschwen/striketerm](https://github.com/dschwen/striketerm)).

## License

GNU General Public License v3; see `LICENSE`.
