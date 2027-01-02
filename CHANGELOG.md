# Changelog

## Next (not released yet)

- Every screen has the new look: a box around each page, dialog boxes, and the same keys everywhere (Chris Kewl's CBM Text-Based GUI Standard).
- User port modems: UP9600, Zimodem and normal modems, with Modem Setup (join WiFi, set the speed) and Test Modem. Network Fallback calls over the network when the modem doesn't answer.
- Runs on a C64 without an Ultimate: an REU (256K), a disk drive and a modem. Settings, downloads and uploads use the disk.
- A disk starts in about a minute from a 1541: packed files and a loader of its own.
- Settings are saved on the Ultimate's Flash Disk, with a backup in the folder if you want one. Several computers can share a folder.
- A crash screen with a code to scan, instead of a hang.
- System Properties lists every SID, the REU, the CPU speed and the rest.
- Start-up checks: REU transfers are looked at and repeated, and a file that comes in short is read again.
- Zmodem, Ymodem and Punter uploads work from a disk drive, which can't say how long a file is.
- Start In (Config, Connection): the board list, or your modem's own prompt, for dialing by hand with ATDT. Asked for by Jim Drew. When a board hangs up you stay at the prompt.
- The up arrow key starts the screensaver on any page, even with Delay off. During a call and in text boxes it types, as before.
- About has a Testers page: Jim Drew (cbmstuff.com) and Leif Bloomquist (jammingsignal.com).
- 80 Column Font (Config, Terminal): StrikeTerm's, or CCGMS's.
- Without an Ultimate the status bars start with no Border Gap, so they stay on a real C64's screen.
- After Test Modem, opening a list in Config (Baud Rate, Connect With) could freeze the C64 (found by Jim Drew). Fixed.
- On a C64 without the turbo, ANSI boards made the picture blink when a menu choice moved (found by Jim Drew). Fixed.
- After a board hung up, Modem Setup and Test Modem stayed gray until STU was restarted (found by Jim Drew). Fixed.
- Test Modem crashed when you kept UP9600 for a modem it found working as a normal one. Fixed.
- Test Modem says which modem it found, like WiModem 7.10, and how it works: UP9600 or Normal Modem, and its speed.
- Without an REU that works and has 256 KB, STU stops on the start-up screen and says why. It could go on and then say stu.ovl isn't there, in the wrong letters. Fixed.
- The list of files to send draws its page first, then shows a Reading Folder box with a count and Cancel if it takes a while. From a disk drive it takes half as long.
- With the turbo on, a UP9600 modem was sometimes taken for a normal one. Fixed.
- The list of files to send is in ABC order, folders first.
- Adding or removing a favorite says so on the status bar, with the board's name (Favorited: Cottonwood BBS). Ask to Remove has its own group in Config, Favorites.
- The start-up screen lists every SID it finds, with its address and chip.
- Files from different builds are always noticed at start-up.
- While a disk drive works, the status bars are off: on a real C64 they flickered (found by Jim Drew).

## 0.45

- Bars for TVs that hide the borders. Older TVs cover the picture's edges
  with their frame, and STU's bars with it. The Status Bar Editor puts
  them where you can read them. Open it from CONFIG (Status Bar, RETURN)
  or during a call with C= SHIFT F3; the call stays on, and what the board
  sends meanwhile waits:
    Top and Bottom      in the top and bottom borders, as before
    Sides, Horizontal   in the side borders, short words, one under
                        the other: the call on the left, the keys on
                        the right
    Sides, Vertical     the same, turned: the left one reads from the
                        bottom up, the right one from the top down
    First and Last Row  over the board's own first and last rows; what
                        the board has there is kept, and always put back
    Off
  It shows each one on your own screen, as a call would: CRSR up/down
  for the place, CRSR left/right for the Border Gap (how far the bars are
  from the text: None, Half or Full), RETURN to accept it, F8 to go back
  with nothing changed. The thin frame is the edge of the screen: all
  outside it is border. What you accept is used until you quit. To keep
  it, save in CONFIG (F1), or say Yes when quitting asks.
  The sides need the turbo: without it, or with View on Standard, the
  editor shows them in dark grey and skips them, and bars set to the
  sides show at the top and bottom.
- C= SHIFT F1 during a call turns the bars off, wherever they are, and brings
  them back. With the bars set to Off, it shows the last ones you had.
  CONFIG's Bars at Start: Show, or Hide them until C= SHIFT F1.
- STU's own screens keep their bar at the bottom. With NTSC over
  composite or S-Video, some of the top bar may not show at Half or
  Full: try None, or the sides.
  In stu.ini: statusbar=on/horizontal/vertical/rows/off,
  bargap=none/half/full, barstart=hide.
- Ports go up to 65535: a higher one is refused (it was saved as some
  other number). A port typed in a board's address (bbs.example.com:6400)
  goes to its Port, and works in boardlist.ini too.
- File transfers: Punter, Multi-Punter, Xmodem, Xmodem-CRC, Xmodem-1K,
  Ymodem, Zmodem and Kermit, both ways (see FILE TRANSFERS).
- A screen saver, notes and hotkeys for each board (see below).
- CONFIG's Screen Saver group has In Terminal (Off to start with). On, the
  saver starts on the board's own screen during a call too, when there's
  been no key and nothing from the board for the Delay. The call stays on;
  what the board sends while the saver shows waits, and a key brings the
  screen back. With a call open, on any screen, the saver says ACTIVE
  SESSION in red under its logo. In stu.ini: terminalsaver=on.
- stu.prg is now a small loader: it finds the folder, checks the machine
  and says what's missing, then starts the program (stu.reu).
- Modems: a board can be called by modem instead of the network. The
  modem is an ACIA (6551): the Ultimate's own modem emulation (Ultimate
  II+, Ultimate 64, C64U), a SwiftLink or Turbo232, or a WiFi modem on
  one. In the board editor, Connect picks Network or Modem (RETURN
  changes it; modem=yes in boardlist.ini). A modem board dials
  ATDT host:port, the way the Ultimate's modem and WiFi modems take an
  address; with no port (leave it empty) it dials just the host, for a
  phone number. RUN/STOP stops the dialing; CONNECT starts the call;
  NO CARRIER, BUSY, NO ANSWER or ERROR shows why it didn't. Hanging up
  sends +++ and ATH, and lets DTR go. When the modem's carrier (DCD)
  goes, the call shows Connection Lost, as a network call does (set the
  Ultimate's DCD Behavior to Active when connected for this). The file
  transfers all work over the modem.
  CONFIG's Modem group (under Terminal, Ultimate): Interface (Off, ACIA at
  $DE00, ACIA at $DF80: as in the Ultimate's Modem Settings, with NMI;
  $DF00 is the REU's), Baud Rate (38400, 19200, 9600, 2400: a real
  ACIA's speed to its modem; the Ultimate's emulation doesn't need it)
  Flow Control (RTS/CTS: the modem waits while STU catches up, or
  None, for a modem that ignores RTS) and NO CARRIER (Hide: the
  modem's own NO CARRIER at a call's end isn't printed on the board's
  screen, the Connection Lost box says it; or Show). In stu.ini:
  modem=off/de00/df80, portspeed=38400/19200/9600/2400,
  flowcontrol=rtscts/none, nocarrier=show (hide when it's left out).
  Ultimate: in its menu (F2), Modem Settings: Modem Interface ACIA /
  SwiftLink, its mapping DE00/NMI (or DF80/NMI), Hardware Mode SwiftLink.
- Modules: add-ons in StrikeTerm's modules/ folder, .stm files, each a
  download of its own. StrikeTerm runs the same with none; delete one's
  file and that feature is gone. The start-up screen gives each one a
  line: [  OK  ] with its name, version and file; [ WARN ] for one built
  for a newer StrikeTerm or a file that isn't a module (it's skipped); a
  grey line when there are none. (The start-up lines now scroll up, like
  a Linux boot, when there are more than fit.)
  CONFIG lists them as its last group, Modules (CONFIG now scrolls, with
  a scroll bar): each one On or Off (from the next start-up), and a
  Config button (CRSR right, RETURN) for one with settings of its own.
  F1 writes modules/modules.ini along with the settings.
  One module at a time can keep running during calls (it has a slot of
  its own); the others only have settings pages.
  First modules: ANSI Music (ansimusic.stm: the tunes ANSI boards send,
  once built in) and Demo (demo.stm: an example for module writers).
  Writing one: src/modules/ in the repository (stmapi.asm is the API).
- C64 80: C64 boards in 80 columns, for C128 boards that run in 80-column
  mode (and Synchronet's 80-column PETSCII port). In the board editor,
  RETURN on a C64 board's Columns picks 40 or 80 (columns=80 in
  boardlist.ini). It's the C128's 80-column screen: PETSCII on the ANSI
  screen, in Novaterm's 80-column font (its graphics and both cases), in
  the C128's 80-column colors (orange shows as dark purple, brown as dark
  yellow, dark grey as dark cyan, as on a real 128). Reverse, the cursor
  keys, DEL and INST, upper and lower case, and the C128's tab work; a
  line feed is ignored, as on a C64 (boards end lines with RETURN and
  one). The C128's underline, flash and ESC codes are left out
  (SyncTERM leaves them out too, and boards written for it don't send
  them): they're dropped, not printed. Keys go to the board as PETSCII.
  Upper and lower case switch for what comes next; what's already on the
  screen stays as it was.
- VT102 boards, for UNIX and Linux shells: a fourth Type in the board
  editor (C64, ANSI, ANSI UTF-8, VT102). On top of ANSI it has scrolling
  regions (ESC[r, so full-screen programs like vi, less, top and nano
  scroll only their part), inserting and deleting lines and characters,
  reverse index, the DEC line-drawing set (ESC(0), the cursor keys in
  both modes (ESC[ and ESC O), DEL as the PC's delete (127) and the
  "who are you?" answer (VT102). It reads UTF-8. Set the shell's TERM
  to vt102.
- VT52 boards: a fifth Type (after VT102), for systems that only offer
  DEC's older terminal. ESC A B C D move the cursor, ESC H homes it, ESC Y
  row column puts it anywhere, ESC I goes up a line (scrolling down at the
  top), ESC J and ESC K erase to the end of the screen or line, ESC F and
  ESC G turn VT52's graphics on and off, and ESC Z gets the VT52's answer
  (ESC / Z). The cursor keys send ESC A to ESC D, and DEL sends 127. Set
  the shell's TERM to vt52.

## 0.4

- CONFIG (F7 on the board list), for every board, in four groups
  (Terminal, Board List, Screen Saver, Transfers; a scroll bar shows when
  they're more than the screen holds):
  Cursor: Off (the default), Steady or Blinking.
  View: Ultimate, max speed (the turbo at its top speed: 64 MHz on a
  C64U, 48 on a U64 Elite) or Standard (1 MHz). Without a turbo it
  stays Standard.
  Status Bar (its editor), Bars at Start: where the bars go (see NEW IN
  0.45).
  Display Speed: Full, 38400, 19200, 9600, 2400, 1200 or 300. Slower shows
  a board's text at that modem speed, so ANSI art drawn to be watched
  as it arrives plays as it did. Nothing is lost: the rest waits in the
  Ultimate's network buffer.
  ANSI Colors: PC colors (the default) or C64 colors. PC colors loads
  the PC's 16 colors into the palette while an ANSI board shows (C64U and
  Ultimate 64 family), so every ANSI color is exact, bright magenta and
  bright cyan included; the C64's colors come back for menus and C64
  boards, and when you quit. Never saved to the Ultimate's settings.
  Without a palette it stays C64 colors.
  Start List: All or Favorites (see below).
  Style, Delay and In Terminal: the screen saver (see below).
  When Done: Back to Board or Show Results, after a transfer (see FILE
  TRANSFERS).
  Auto-Start: On (the default) or Off. On: when a board starts a
  Zmodem, Kermit or Multi-Punter transfer, STU starts its side by
  itself (see FILE TRANSFERS).
  CRSR up/down picks a setting (its name in a cyan bar, its value in
  pink between < >); RETURN, space or CRSR right changes it
  (CRSR left goes back one). F8 goes back using them for now (until you
  quit); F1 also saves them to stu.ini, so they stay. Unsaved
  changes show as a red * before F7 Config (and "Unsaved Changes" in
  CONFIG's bar); quitting asks whether to save them first.
- The settings are a [config] section in stu.ini:
  cursor=off/steady/blink, view=ultimate/standard, statusbar=on/off (and more: NEW IN 0.45),
  speed=full/38400/19200/9600/2400/1200/300, colors=pc/c64,
  after=board/results, autostart=on/off, modem=off/de00/df80,
  portspeed=38400/19200/9600/2400, flowcontrol=rtscts/none,
  nocarrier=show. An ini
  without one (0.3's)
  gives the defaults. (view=C64U from earlier 0.4 builds still reads.)
- ANSI in the Ultimate view: every character has its own background
  color, not one shared by two characters. Sprites behind the text
  carry the colors (each stretch of 12 characters in a band of about
  5 rows can show black plus 3 colors; a spot busier than that falls
  back to shared cells, as before). The Standard view stays as it was.
- The status bar's color band waits until the turbo is running (the
  first seconds after start-up show its text only): at 1 MHz it would
  shimmer.
- Capture: F7 on the session page saves all the board sends, exactly as
  it came, to downloads/capture.ans; F7 again (or hanging up) ends it. Handy to send in when a screen looks wrong.
- ANSI: 256 colors and true color show as the nearest of the 16.
- ANSI: blink shows as a bright background (iCE colors, the way ANSI
  art uses it), and 100-107 give bright backgrounds too.
- ANSI music: tunes a board sends (ESC[M, ESC[N or ESC[| with GW-BASIC
  PLAY notes, ended by Ctrl-N) play on the SID, in the background. From
  0.4 this is a module: ansimusic.stm in modules/ (see Modules).
- A start-up screen (like SIDAmp's): STU and the version in big letters,
  then a line for each check and file: [  OK  ], [ WARN ], [  --  ]
  (optional, not there) or [FAILED]. If something StrikeTerm needs is
  missing (the command interface, the network, the REU), it says how to
  fix it and checks again when you press a key. stu.ovl is read
  once here and kept in the REU, so Help, About and CONFIG open at once.
- Help (F5 on the board list): two pages of keys. Keys joined in one
  cap are pressed together (C= F1); keys with a gap are either one (F1 F7).
- About (F6): three pages: a QR code for chriskewl.com, the Ultimate's
  name (from its firmware), the view and the network address; the
  StrikeTerm family; thanks (Novaterm's software assets used with
  permission). On Help and About, + and - (or the cursor
  keys) change pages.
- Favorites: * on the board list puts a heart on a board, or takes it
  away; favorites stay where they are in the list. F4 shows only your
  favorites (no hearts there: they all are), F4 again all the boards; *
  there takes a board off and the list closes up. Saved in
  boardlist.ini as favorite=yes. CONFIG's Start List picks the list
  StrikeTerm opens on: All or Favorites (list= in [config]).
- Screen saver (CONFIG's Screen Saver group: Style, Delay): Logo (the
  start-up screen's big STU, StrikeTerm, Ultimate and the version),
  Rainbow 64 or Clock (the time over the date, from the Ultimate's
  clock; the Logo if there's no clock), hopping on black, after 1, 2, 5, 10 or 30 minutes with no key
  pressed (5 to start with). On every screen but a live call's own:
  never on the board's screen during a call, but on its session page,
  CONFIG, Help, About and the rest, call or not (In Terminal: On, new in
  0.45, lets it start there too). Any key brings
  the screen back and does nothing else. None turns it off.
- "Quick Connect" (light blue, before "+ Add a board") calls any address
  you type, like bbs.example.com:6400 (port 23 if you leave it out).
- Back is F8 on every page, at the bottom right (<- still works).
- Scrollback on C64 boards keeps each line's case: lines a board sent
  in upper case/graphics come back that way, even after it switches.
- Save To (a board's download folder) holds 32 characters.
- Start-up needs the command interface, the network and the REU (every
  Ultimate has one; turn it on in the Ultimate menu). No turbo shows as
  [  --  ]: StrikeTerm runs at 1 MHz too.
- The info line, in the top border during a call: the board (green
  online, red offline), REC while capturing, the mode (PET, ANSI, UTF8)
  and the time online (it stops when the call ends).
- The status bar at the bottom shows the keys on the board's screen:
  C=F1 Menu, C=F3 Xfer, C=F5 Scroll, C=F7 End (hang up); after the
  call ends, C=F5 Scroll still works and F8 goes to the board list.
  Plain F-keys still go to the board. On StrikeTerm's other screens the
  bar shows the network ("IP:" and the address, or "No network" in red) and the date
  and time from the Ultimate's clock.
- Scrollback (C= F5): the lines that scroll off the top,
  and each screen before the board clears it. CRSR up/down a line, F1/F7
  a page, HOME the oldest; RUN/STOP, RETURN or C= F5 back. Meanwhile the
  info line shows SCROLL: BACK and how far, in yellow, and the bar shows
  only C=F5 Scroll. While you look, the board waits: nothing
  it sends is lost. It starts empty with each call.
- Yes/No before anything that ends a call: hanging up, quitting, or
  calling a board while one is open. Y or N, or the cursor keys and
  RETURN; No is picked first; RUN/STOP is No.
- CONNECTION LOST: Redial, View the last screen or Board list, picked
  with the cursor keys and RETURN, or R, V, B.
- The call's bytes are always kept (in the REU, from the start of the
  call): F5 Save on the session page writes them to downloads/, named
  after the board, the date and the time, e.g. RetroCampusANSI-1213-2005.ans
  (.seq for PETSCII boards). It works after the call has ended too, until
  you dial another board. The session page's Buffer line says how much is
  kept.
- The board list: up to 128 boards, kept in the REU ("+ Add a board"
  goes away when it's full). A scroll
  bar shows when the list is longer than the
  screen. DEL on a board deletes it (Yes/No first).
- ANSI boards: CTRL + A-Z sends codes 1-26 (Ctrl-C, Ctrl-X and so on),
  as a PC does.
- You start stu.prg, which loads stu.reu (the program), with stu.ovl (Help and
  About), stu.xfr (transfers), stu.cfg, boardlist.ini
  (the boards) and stu.ini (the settings), in the stu folder
  (C64-friendly names).

## 0.3

- The status bar, at the very bottom of the picture, in the border:
  green "Online" with the board and the time online, red "Offline" when
  the line is gone, grey with StrikeTerm's name when there's no call. It
  shows on every screen, so you can see you're still online from the
  menus. (The bottom border is opened; the text is sprites, in the bar's
  narrow font. Works on any C64.)
- On a C64U, StrikeTerm runs at 64 MHz (badline timing off) as soon as
  the turbo comes on; About (F6) says which view is running.
- No timer interrupt: keys and the clock are read once a frame instead.

## 0.2

- ANSI boards: 80 x 25, the PC's characters (box lines, blocks, shades,
  accented letters) in StrikeTerm's own narrow font, ANSI colors, cursor
  moves, erasing, and the cursor-position question many boards ask to
  detect ANSI.
- Type: C64 (PETSCII), ANSI (the PC's CP437 set, most ANSI BBSs) or
  ANSI UTF-8 (Linux-style boards). UTF-8 box lines (heavy, rounded and dashed
  ones too), blocks and accented letters become StrikeTerm's CP437 ones;
  what CP437 hasn't got shows as ?. The first 16 of the 256 colors
  (ESC[38;5;n) work too. A CP437 board that sends UTF-8 box lines anyway
  is switched to UTF-8 for that call by itself.
- RetroCampus: ANSI on 8088 (CP437), Linux on 8086 (UTF-8), PETSCII on
  6510. On its port 23 menu, 6 is CP437 and 8 is UTF-8.
- Your boards: boardlist.ini, read at start-up, written when you
  save a board or a favorite. Your settings: stu.ini, written
  only when you save CONFIG (F1) or say Yes on quitting. Both are plain
  text: you can edit them on a PC too.
- F2 on the board list edits a board: Name, Host, Port, Type (C64,
  ANSI, ANSI UTF-8, or VT102 and VT52 from 0.4), Columns, Save To, Notes, Hotkey 1-4. CRSR up/down
  moves between fields; RETURN changes Type; Columns follow it (C64 40,
  ANSI 80; from 0.4 RETURN makes a C64 board 40 or 80). Save To left empty means the downloads folder next to
  the program. F1 saves, F7 twice deletes, F8 goes back.
  "+ Add a board" at the end of the list makes a new one.
- Notes (63 characters): anything you want to remember about a board,
  like your user number or handle; shown on its session page (C= F1).
- Hotkeys 1-4 (15 characters each): text sent with RETURN, like your
  handle at a login prompt. On a call: C= F1 (the session page), then
  1-4 sends that hotkey and goes straight back to the board. C64 boards
  get it in PETSCII, ANSI boards as typed. They're saved as plain text in
  boardlist.ini (note=, key1= ... key4=): keep passwords out of them if
  anyone else sees your files.
- No cursor in the terminal (turning one on is a choice for CONFIG later).
- After a board hangs up and you stay, F8 goes to the board list.
