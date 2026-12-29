# The Zimodem: its two setups

Chris's Zimodem (C64Net WiFi Firmware v3.7.1, built Jan 23 2023) sits on the
stock C64 with the Ultimate II+ (192.168.0.182). It's kept saved for Turbo56K.
**Never AT&W on it**: the 9600 setup is only for the moment, and pulling its
power brings the saved one back.

| | Turbo56K (saved) | UP9600, for StrikeTerm Ultimate |
|---|---|---|
| Speed | `ATB57600` | `ATB9600` |
| Flow control | `ATF4` (none) | `ATF0` (RTS/CTS; STU sends this itself) |

Everything else is the same in both.

- To 9600: `ATF0`, then `ATB9600`
- Back to 57600: `ATF4`, then `ATB57600`, or take its power away

The command that changes the speed is typed at the old speed; what comes after
it is at the new one. A stock C64 can't read 57600 in STU (STU with the turbo
can, the normal way), so there `tools/modemtest/zimode.py 9600` or `57600`
does it, over the network, with raw.prg. Tried both ways Dec 29, 2026.

## All its settings (ATI5), at 9600

    ATB9600E1Q0V1X1F0R1&D&MS0=0S2=43S3=13S4=10S5=8S40=127S41=1S43=0S44=0
    S45=0S46=0S47=2S48=0S49=5S50=0S51=4S52=0S53=14S54=0S55=12S56=0S57=13
    S60=0S62=1&P0&O0

Turbo56K has B57600 and F4 there. F4 was read with ATI1 before anything but the speed
was changed; the S registers were read later (S46 and S47 had been tried and
put back to 0 and 2, S47 on the word of the firmware's default).

`AT&K1` answers OK and changes nothing on this firmware.
