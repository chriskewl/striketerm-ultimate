StrikeTerm Ultimate v0.1 (test build)
by Chris Kewl - https://chriskewl.com

A BBS terminal for the C64 Ultimate (and Ultimate 64): it calls boards
straight over the network through the Ultimate's command interface.
No modem needed.

INSTALL
Copy the striketerm-ultimate folder to your C64U's SD card or USB stick.
Run striketerm-ultimate.prg from that folder: the C64U applies
striketerm-ultimate.cfg (REU on, command interface on, C64U turbo
registers) while it runs. Your own settings come back when you switch off.

The network must be set up in the C64U's menu (F2) first.

WHAT TO TRY
- At start-up StrikeTerm checks the machine and says what is missing.
- The board list: CRSR up/down picks, RETURN or F1 calls the board.
  F5 (Dial) calls any address you type, like bbs.example.com:6400
  (port 23 if you leave it out). F6 About, F8 Quit.
- Online: a C64 (PETSCII) terminal, 40 x 25. The bottom border is the
  status band: green while online, red when the line is gone.
- C= F1 (hold C= and press F1): the session page (time online, bytes
  received and sent). F1 goes back to the board, exactly as it was.
  F6 hangs up, F8 goes to the board list.
- When the board hangs up: a CONNECTION LOST box. R redials, S stays on
  the board's last screen, L goes to the board list.

NOT IN THIS BUILD
Text in the borders (the band is just a color for now), full-frame
80 columns, ANSI, file transfers, CONFIG, editing boards, modules.

The built-in boards come from the Telnet BBS Guide (December 2026).
