# Chris Kewl CBM Module Standard

**Draft 3**, December 30, 2026. Written by the StrikeTerm chat, reviewed by the SIDAmp chat; Chris has the last word. Nothing here is built, tested or published. Numbers marked (proposed) are first guesses.

## What a module is

A module adds a feature to a program. It is one file in the program's `modules/` folder. Take the file away and the feature is gone, and nothing else changes. One file works in every program that has what the module needs.

There are two kinds:

| Kind | Loaded | For example |
| --- | --- | --- |
| **Resident** | At the start, and it stays | Joystick, scrobbling |
| **On call** | When it's needed, then dropped | Screensavers, Extended Words, .ANI pictures |

A program can keep one of each kind in memory at the same time. More than one Resident module at once is up to the program.

## Memory

- A program sets aside a place, a **slot**, for each kind it takes. It starts on a page boundary, anywhere in memory.
- A Resident module is at most **1K**, its own work memory included (proposed; it's what StrikeTerm has).
- An On call module may be larger. Each program says how much it has, and a module that doesn't fit is refused.
- **An empty slot belongs to the program.** It decides once, at the start, before it uses the memory for anything else. So someone without a joystick module really gets that space back. A module turned on in Config therefore starts working the next time the program starts.
- Big data (pictures, a song) goes in the REU, through the services.

## The file

`name.ckm`, with no load address in front. Two-byte numbers have the low byte first. All text is mixed-case PETSCII and ends with a zero; the program turns it into screen codes.

The parts, in order: header, hint, settings, code, adjust list.

**Header, 64 bytes**

| Bytes | What |
| --- | --- |
| 0-2 | `CKM` in capitals: $C3 $CB $CD |
| 3 | The version of this standard it was made for |
| 4-5 | The module's own version: major, minor |
| 6 | Kind: 1 Resident, 2 On call |
| 7 | How many services it uses (the import list, below) |
| 8 | The machine it needs, a bit each: 1 REU, 2 turbo, 4 Ultimate, 8 the Ultimate's network, 16 a second SID |
| 9 | 0 |
| 10-11 | Where its code starts in the file |
| 12-13 | Length of the code |
| 14-15 | Length of the work memory it wants after the code (not in the file; the program fills it with zeros) |
| 16-17 | How many entries are in the adjust list |
| 18-34 | Its name: 16 characters at most, and the zero |
| 35-63 | 0, for later versions |

The **hint** follows: what the module does, in 36 characters at most, and the zero. Then come the settings, which take as much room as they need.

## Settings are listed, not drawn

The program draws a module's settings in its own Config, handles the changes, and saves them. So they look and work like all the others. How that looks is in the GUI Standard.

A module has up to 8 settings. Each one is:

| Part | What |
| --- | --- |
| 1 byte | Kind: 1 checkbox, 2 list, 3 number, 4 text |
| 1 byte | Its value to start with (0 for text) |
| 2 bytes | Checkbox: 0, 0. List: how many choices, 0. Number: lowest, highest. Text: longest it can be (40 at most), 0 |
| Text | Its name |
| Text | List only: each choice |
| Text | Its hint, 36 characters at most |

A zero byte where the next kind would be ends the list. A module with no settings has just that zero.

While it runs, a module asks for a setting with the *Setting* service. A checkbox is 0 or 1, a list counts from 0, a number is itself.

## The code

**It runs at any page.** The code is one block that starts on a page boundary, so only the high byte of an address inside it can change. The adjust list has the place of each of those bytes, two bytes each, counted from the start of the code. While loading, the program adds the slot's page number to every one.

**The tool makes the list.** It assembles the module twice, for $1000 and for $2100, and compares the two. A byte that's the same is left alone. A byte that's $11 higher is an address: it goes in the list, and its page is taken off. Any other difference is an error. (Not page 0: an assembler could pick the shorter zero page instructions there.)

**The code starts with its entries,** six of them, three bytes each: a `jmp`, or `rts` and two more bytes for one it doesn't use.

| At | Entry | Called |
| --- | --- | --- |
| 0 | Start | Once, after loading. Carry set on return: it can't work here, drop it |
| 3 | Stop | Before it's dropped, and before the program quits |
| 6 | Tick | About once a frame, Resident only. A = frames since the last one |
| 9 | Changed | One of its settings changed. A = which, from 0 |
| 12 | Event | Something happened. A = what, from the list below |
| 15 | Run | On call only: do one small piece of the job and return. Carry clear: call me again. Carry set: I'm done |

**Then the import list:** three bytes for each service it uses, right after the entries, at 18, 21, 24 and so on. In the file each one holds the service's number, a 0 (the module needs it) or 1 (it can do without), and a 0. While loading, the program puts a `jmp` to its own routine there. The adjust list never points into the import list; the tool checks that. So a module calls a service with a plain `jsr` to its own list, and never knows where the program keeps it.

If a program doesn't have a service the module needs, it refuses the module. If the module can do without it, the call comes back with carry set.

## How calls work

The same both ways, for the module's entries and for the services:

- Called with `jsr`, returns with `rts`. A, X and Y are free to change.
- Interrupts are on. A module never turns them off, and never hooks one.
- Every entry is called from the program's main loop, **never inside an interrupt**.
- Decimal mode is off, going in and coming out.
- **$01:** the I/O chips can be seen. The KERNAL and BASIC may not be there, so a module calls neither, and it never changes $01.
- **Zero page:** a module may use $FB-$FE. The program saves them if it needs them. They don't keep between calls, and a service may change them.
- **Stack:** 32 bytes at most (proposed).
- **Tick, Changed and Event are short:** 500 cycles at most, and usually much less. A longer job is done a piece at a time, over many ticks. A program may skip ticks when it's busy; A says how many frames went by.
- **Run** is called about once a frame, 2,000 cycles at most each time (proposed), or more if the *Program* service says there's time. The program does its own work in between, so music keeps playing. To end it early, the program stops calling Run and calls Stop.

## Services

The numbers are the same in every program and never change meaning. A program has the ones that fit it. Carry set on return always means it didn't work.

| Number | Service | |
| --- | --- | --- |
| **Basic** | | Every program has these |
| 1 | Program | Which one it is, its version, PAL or NTSC, the machine |
| 2 | Setting | A setting's value, or where its text is |
| 3 | Key | The next key pressed, or none |
| 4 | Press | Hands the program a key, as if it had been typed. Carry set: the last one hasn't been taken yet, try again |
| 5 | Message | A text on the status bar |
| 6 | Stick | A joystick port: directions, fire, and buttons 2 and 3 |
| **Screen** | | |
| 10 | Take Screen | The whole screen is the module's: the program draws nothing |
| 11 | Give Back | The program draws its own again, just as it was |
| 12 | Text | A text at a row and column, in a color |
| **Files** | | |
| 20-23 | Open, Read, Write, Close | One file at a time, in the program's own folder |
| **REU** | | |
| 30-33 | Ask, Free, Store, Fetch | Banks of its own, and copying to and from them |
| **Sound** | | |
| 40-41 | Borrow SID, Return SID | Refused while the program needs it |
| **Network** | | The Ultimate only |
| 50-54 | Open, State, Send, Receive, Close | One connection. Each call does a small piece and returns at once |
| **Song** | | SIDAmp |
| 60-62 | Song, Time, Levels | What's playing (title, author and length), where it is in the song, how loud each voice is |
| **Call** | | StrikeTerm |
| 70-71 | Board, Send | The board's name, and typing to it |

UltiPix would get its own group from 80. 

**The Basic group's registers** (proposed; the other groups' go in when the first module that needs them is written):

| Service | Going in | Coming out |
| --- | --- | --- |
| Program | A = what to ask: 0 which program, 1 its version, 2 the machine, 3 time for Run | 0: A = 1 SIDAmp, 2 StrikeTerm, 3 UltiPix. 1: A major, X minor. 2: A = the header's machine bits, X = 0 PAL, 1 NTSC. 3: A = thousands of cycles for each Run |
| Setting | A = which, from 0 | A = its value. Text: A low, X high, where it is |
| Key | | A = the key. Carry set: none |
| Press | A = the key | Carry set: not taken yet |
| Message | A low, X high: the text | |
| Stick | A = port, 1 or 2 | A = bits: 1 up, 2 down, 4 left, 8 right, 16 fire, 32 button 2, 64 button 3. A bit is 1 while it's held |

## Events

| Number | Event | From |
| --- | --- | --- |
| 1 | The program is about to do something that can't be disturbed (a disk, a transfer) | Any |
| 2 | That's over | Any |
| 10-13 | Song began, ended, paused, went on | SIDAmp |
| 20-21 | Call began, ended | StrikeTerm |
| 30-31 | Picture opened, closed | UltiPix |

## Rules

1. A module touches the screen, files, the REU, the SID and the network only through the services. After Take Screen it may use the video chip directly, and Give Back puts everything right.
2. A module never reads the joystick ports itself. The program owns the keyboard scan, so it picks the right moment, and *Stick* hands over what it found. The module decides what it means: repeating, holding for the Menu, going back.
3. The program comes first. When it needs the SID or the screen back, it gets it.
4. The program checks everything before it loads anything: the three letters, the standard's version, the machine, the services, the size.
5. A refused module doesn't stop the program. Config shows it in gray, and says why.

## An example

A whole Resident module, for the ACME assembler. It says hello when it starts, and has one checkbox. (Shown to explain the layout; it hasn't been run.)

```
; the code. Its header, hint and settings are listed for the tool
code    jmp start               ; 0  Start
        !byte $60, 0, 0         ; 3  Stop: not used
        !byte $60, 0, 0         ; 6  Tick
        !byte $60, 0, 0         ; 9  Changed
        !byte $60, 0, 0         ; 12 Event
        !byte $60, 0, 0         ; 15 Run

setting !byte 2, 0, 0           ; 18 service 2, Setting: needed
message !byte 5, 0, 0           ; 21 service 5, Message: needed

start   lda #0                  ; its first setting: say hello?
        jsr setting
        cmp #0
        beq done
        lda #<hello
        ldx #>hello             ; (this byte goes in the adjust list)
        jsr message
done    clc                     ; all is well
        rts
hello   !pet "Hello from a module", 0
```

## To settle

1. **The slot in SIDAmp:** how big and where, once R3's memory map is drawn. UltiPix hasn't been asked yet.
2. **Buttons 2 and 3** are read through the SID's paddle inputs. GUI Demo turns interrupts off for about 3 ms to do it, which would hold up music. SIDAmp's idea is to leave the port picked after each keyboard scan and read the value a frame later. Not tried yet.
3. **2,000 cycles for Run:** a first guess.
4. **Scrobbling** goes through a small relay program (Python or PHP) on a server; Chris expects that. The module sends the relay plain text over the network, and the relay does the encryption and talks to the service. The account's key can stay on the relay, so the module's settings are only the relay's address and port. The relay is its own piece of work, not part of this standard.
5. **StrikeTerm's own two modules,** ANSI Music and Demo, move to this standard and the old kind goes away.
6. **The order:** Demo first, to prove loading. Then Joystick, the first real one.
7. **Publishing:** on GitHub, like the GUI Standard. Where and when is Chris's call. Before that it needs the tool, and a module and a loader that have really run.

## Measured

SIDAmp, in the VICE emulator: v1.0 R2, PAL, 1 MHz, two SIDs, no REU, one .SAX song. A frame is 16,421 cycles. Its interrupt takes 3,263 on average and 7,351 at worst; a busier song will take more. $FB-$FE stayed the same through 1,200 interrupts, so they are free in SIDAmp and in GUI Demo.

## Changes from draft 2

From SIDAmp's review: Run does one small piece each call, so Leave is gone; *Stick* reads the joystick instead of the module; Changed and Event have Tick's limit; the song's author and length; what Press says when the last key is waiting; the tool checks the adjust list. New here: the Basic group's registers.

## Changes from draft 1

From SIDAmp's review: two kinds of module, settings as long as they need, a text setting, assembled at two normal pages instead of page 0, zero page and the calling rules spelled out, a limit on Tick, PETSCII named, what an empty slot is for, Take Screen and Leave, song events and the network. New here: the import list, which replaces the table of jumps and the groups a module asked for.
