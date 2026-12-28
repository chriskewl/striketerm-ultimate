**StrikeTerm Ultimate v0.45** by Chris Kewl, a BBS terminal for the C64 Ultimate and Ultimate 64. It calls boards over the network through the Ultimate's command interface, or by modem.

**Tested on the C64 Ultimate and the Ultimate 64 Elite II.** It's written to run on the first Ultimate 64 (and Elite) and on a stock C64 with an Ultimate II+ too, but those haven't been tried yet. If you try one, please tell me how it went: https://chriskewl.com

## Install
Unzip and copy the **stu** folder to your SD card or USB stick, then run **stu.prg** from that folder. Set up the network in the Ultimate's menu first.

**Coming from v0.4:** the folder and files are now named stu, and boards have their own file. Copy the [board] parts of your old st-ultimate.ini into **boardlist.ini**.

## New in 0.45
- **File transfers**, both ways: Punter, Multi-Punter, Xmodem, Xmodem-CRC, Xmodem-1K, Ymodem, Zmodem and Kermit.
- **Modems:** call a board by modem instead of the network, with the Ultimate's modem emulation, a SwiftLink, a Turbo232 or a WiFi modem on one.
- **Bars for TVs that hide the borders:** the new Status Bar Editor (CONFIG, or CTRL+F3 in a call) puts them at the top and bottom, on the sides, or on the first and last rows. CTRL+F1 turns them off and on.
- **More board types:** C64 boards in 80 columns, VT102 and VT52.
- **Screen saver:** Logo, Rainbow 64 or Clock. It can run during a call too.
- **Notes and hotkeys** for each board.
- **Add-on modules:** ANSI music is now one of these, and isn't in this download.
- **Ports** up to 65535 work, and higher ones are refused.

Full details are in readme.txt inside the zip.
