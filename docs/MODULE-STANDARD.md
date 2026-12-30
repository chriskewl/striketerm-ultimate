# Chris Kewl CBM Module Standard

**Draft 1**, December 30, 2026. Nothing here is built or decided yet. SIDAmp is asked first (December 30); UltiPix hasn't seen it. It starts from StrikeTerm Ultimate's modules (`src/modules/stmapi.asm`, API 1) and makes them something SIDAmp and UltiPix could load too.

## The idea

A module is one file in a program's `modules/` folder. Take the file away and that feature is gone; nothing else changes. With a shared standard, one file can work in every Chris Kewl program that offers what the module needs.

Examples: a joystick module (the GUI Standard already asks for one), a Sidplayer module (UltiPix, StrikeTerm), a picture module (StrikeTerm, SIDAmp).

## What stops today's modules from being shared

| Today (StrikeTerm's API 1) | In the standard |
| --- | --- |
| A module only runs at StrikeTerm's own addresses ($7300, $8600) | A module can be loaded at any page; the file lists the bytes to adjust |
| It calls StrikeTerm at fixed addresses ($9015 and up) | It's handed the address of the program's service table |
| It draws its own settings page | It only lists its settings; the program draws them in Config |
| The file says STM, and nothing about which programs it's for | A shared ID, and the services it needs |

## The file

`name.ckm`, a 256-byte header, then the code, then its adjust list.

| Bytes | What |
| --- | --- |
| 0-2 | `CKM` |
| 3 | The standard's version it was made for |
| 4-5 | Its own version (major, minor) |
| 6-21 | Its name, 16 at most |
| 22-58 | What it does, one line for the hint, 36 at most |
| 59-60 | The services it needs, a bit each |
| 61-62 | The machine it needs: REU, turbo, Ultimate, second SID |
| 63-64 | Length of the code that stays in memory |
| 65-66 | Length of its adjust list |
| 67-255 | Its settings, up to 8 |

**Any page.** The code is assembled for page 0. The adjust list says which bytes hold a page number, and the program adds the real page to each while loading. A tool makes the list by assembling the module twice and comparing, so whoever writes a module never sees it.

## Settings: listed, not drawn

Each setting is a line of data, the same kinds Config already has:

| Kind | Looks like |
| --- | --- |
| Checkbox | `[x]` |
| List | `[Centered   v]` |
| Number | `< 3 >` |

With its name, its choices and its hint. The program puts them in Config under the module's name, and does the yellow `*`, F3 Undo and F1 Save itself. The Demo module's page would need no drawing code at all, and it would look right in all three programs.

## What a module can do

It fills in the entry points it uses; the rest do nothing.

| Entry | When |
| --- | --- |
| Start | Once, after loading |
| Stop | Quitting, or anything that needs the machine to itself |
| Tick | Once a frame |
| Setting | One of its settings changed |
| Event | Something this program offers happened (a byte came in, a song began, a picture opened) |

## What a program gives it

A table of jumps, in the same order everywhere. A module asks for the groups it needs; a program that can't offer one leaves the module off and says why in Config.

| Group | Services |
| --- | --- |
| Basic (always there) | The program's name and version, PAL or NTSC, the machine |
| Screen | Text, a hint, a message on the status bar, a dialog box |
| Files | Open, read, write, close, in the program's own folder |
| REU | Ask for banks, copy in and out |
| Sound | Ask for the SID, give it back |
| StrikeTerm, SIDAmp, UltiPix | A group each, for what only that program has |

## Rules

- A module never touches the screen, a file, the SID or the REU except through the services.
- One module at a time owns the sound.
- A module that needs a newer standard than the program knows is refused, and Config says so.
- The Modules group in Config is the same everywhere: name, checkbox, then its settings.

## To settle

1. How much memory each program can spare. StrikeTerm has 1K for one module that stays in memory. SIDAmp and UltiPix have to say what they have; the smallest is the limit for a module meant for all three.
2. One module in memory at a time, or more.
3. Whether StrikeTerm's API 1 modules (ANSI Music and Demo) move over. There are only those two, so moving them is simpler than keeping both kinds.
4. Which one goes first. Demo proves it with the least risk; Joystick is the first useful one.
5. Where it lives: beside the GUI Standard, or as a chapter in it.
