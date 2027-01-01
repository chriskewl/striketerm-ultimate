; made by tools/cfgtab.py: change it there
cgrow    !byte 0, 11, 18, 23, 28, 34, 40, 46, 51, 58
cgnlo    !byte <t_cw0, <t_cw1, <t_cw2, <t_cw3, <t_cw4, <t_cw5, <t_cw6, <t_cw7, <t_cw8, <t_cw9
cgnhi    !byte >t_cw0, >t_cw1, >t_cw2, >t_cw3, >t_cw4, >t_cw5, >t_cw6, >t_cw7, >t_cw8, >t_cw9
cfrow    !byte 2, 3, 4, 5, 6, 7, 9, 13, 14, 15, 16, 20, 21, 25, 26, 30, 31, 32, 36, 37, 38, 42, 43, 44, 48, 49, 53, 54, 56, 56
cfgrp    !byte 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 8, 8, 8, 8
ckind    !byte $00, $00, $10, $11, $11, $1c, $1d, $00, $04, $02, $00, $20, $40, $00, $02, $00, $00, $02, $00, $00, $01, $80, $03, $81, $00, $00, $00, $01, $05, $05
cfcount  !byte 6, 7, 2, 2, 2, 2, 2, 3, 5, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 6, 2, 2, 2, 2, 2, 2, 2
cnamelo  !byte <t_cw10, <t_cw11, <t_cw12, <t_cw13, <t_cw14, <t_cw15, <t_cw16, <t_cw17, <t_cw18, <t_cw19, <t_cw20, <t_cw21, <t_cw22, <t_cw23, <t_cw24, <t_cw25, <t_cw26, <t_cw27, <t_cw28, <t_cw29, <t_cw30, <t_cw31, <t_cw32, <t_cw33, <t_cw34, <t_cw35, <t_cw36, <t_cw37, <t_cw38, <t_cw39
cnamehi  !byte >t_cw10, >t_cw11, >t_cw12, >t_cw13, >t_cw14, >t_cw15, >t_cw16, >t_cw17, >t_cw18, >t_cw19, >t_cw20, >t_cw21, >t_cw22, >t_cw23, >t_cw24, >t_cw25, >t_cw26, >t_cw27, >t_cw28, >t_cw29, >t_cw30, >t_cw31, >t_cw32, >t_cw33, >t_cw34, >t_cw35, >t_cw36, >t_cw37, >t_cw38, >t_cw39
coptlo   !byte <co_con, <co_baud, <co_flow, <0, <0, <0, <0, <co_cur, <co_bar, <0, <co_f80, <co_view, <co_pal, <co_aft, <0, <co_list, <co_cols, <0, <co_hpos, <co_hsty, <0, <co_sav, <co_del, <0, <co_tim, <co_dat, <co_sto, <0, <0, <0
copthi   !byte >co_con, >co_baud, >co_flow, >0, >0, >0, >0, >co_cur, >co_bar, >0, >co_f80, >co_view, >co_pal, >co_aft, >0, >co_list, >co_cols, >0, >co_hpos, >co_hsty, >0, >co_sav, >co_del, >0, >co_tim, >co_dat, >co_sto, >0, >0, >0
co_con   !word t_cw40, t_cw41, t_cw42, t_cw43, t_cw44, t_cw45
co_baud  !word t_cw46, t_cw47, t_cw48, t_cw49, t_cw50, t_cw51, t_cw52
co_flow  !word t_cw53, t_cw54
co_cur   !word t_cw55, t_cw56, t_cw57
co_view  !word t_cw2, t_cw58
co_pal   !word t_cw59, t_cw60
co_aft   !word t_cw61, t_cw62
co_list  !word t_cw63, t_cw64
co_cols  !word t_cw65, t_cw66
co_hpos  !word t_cw67, t_cw68
co_hsty  !word t_cw69, t_cw70
co_sav   !word t_cw71, t_cw72, t_cw7
co_tim   !word t_cw73, t_cw74
co_dat   !word t_cw75, t_cw76
co_bar   !word t_cw77, t_cw78, t_cw79, t_cw80, t_cw55
co_f80   !word t_cw81, t_cw82
co_sto   !word t_cw83, t_cw84
co_del   !word t_cw55, t_cw85, t_cw86, t_cw87, t_cw88, t_cw89
co_bnet  !word t_cautof, t_cw47, t_cw48, t_cw49, t_cw50, t_cw51, t_cw52
k_ckeys  !raw 129, "1Save", 0, 203, "3Undo", 0, 149, "5Back", 0, 159, "7Help", 0, 0
k_cundo  !raw 139, "3Undo", 0, 0
t_cfgt   !raw "Config", 0
t_cgrp   !raw "Group "
t_cgrpn  !raw "1/10", 0
t_cgrpx  !raw "Group 10/10", 0
t_cconf  !raw "Configure", 0
t_cautof !raw "Auto (Full Speed)", 0
t_cnomod !raw "None in the modules folder.", 0
t_cqcon  !raw "Pick how STU connects.", 0
t_cqaft  !raw "Pick what comes after.", 0
t_csaved !raw "Saved: Settings", 0
t_cnsave !raw "Settings Not Saved", 0
t_csving !raw "Saving: Settings", 0
t_cput   !raw "Put Back", 0
t_ctcan  !raw "Test Canceled", 0
t_cpass  !raw "Passed: "
t_cpassn !raw 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
t_csvm   !raw 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
cqb      !raw "Pick the ", 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
t_ch2    !raw "The modem waits for STU.", 0
t_ch4    !raw "If the modem can't do the call.", 0
t_ch5    !raw "The modem's own settings.", 0
t_ch6    !raw "RETURN checks your modem.", 0
t_ch7    !raw "The cursor on a board's screen.", 0
t_ch22   !raw "Also during a call.", 0
t_ch8    !raw "Where the bars go, on your screen.", 0
t_cw0    !raw "Connection", 0
t_cw1    !raw "Terminal", 0
t_cw2    !raw "Ultimate", 0
t_cw3    !raw "Transfers", 0
t_cw4    !raw "Board List", 0
t_cw5    !raw "Look", 0
t_cw6    !raw "Screensaver", 0
t_cw7    !raw "Clock", 0
t_cw8    !raw "Saving", 0
t_cw9    !raw "Modules", 0
t_cw10   !raw "Connect With", 0
t_cw11   !raw "Baud Rate", 0
t_cw12   !raw "Flow Control", 0
t_cw13   !raw "Show NO CARRIER", 0
t_cw14   !raw "Network Fallback", 0
t_cw15   !raw "Modem Setup", 0
t_cw16   !raw "Test Modem", 0
t_cw17   !raw "Cursor", 0
t_cw18   !raw "Status Bar", 0
t_cw19   !raw "Bars at Start", 0
t_cw20   !raw "80 Column Font", 0
t_cw21   !raw "View", 0
t_cw22   !raw "ANSI Colors", 0
t_cw23   !raw "When Done", 0
t_cw24   !raw "Auto-Start", 0
t_cw25   !raw "Start List", 0
t_cw26   !raw "List Columns", 0
t_cw27   !raw "Ask to Remove", 0
t_cw28   !raw "Hint Position", 0
t_cw29   !raw "Hint Style", 0
t_cw30   !raw "CPU and REU", 0
t_cw31   !raw "Style", 0
t_cw32   !raw "Delay", 0
t_cw33   !raw "In Terminal", 0
t_cw34   !raw "Time Style", 0
t_cw35   !raw "Date Style", 0
t_cw36   !raw "Save To", 0
t_cw37   !raw "Ask If Newer", 0
t_cw38   !raw "Load Backup", 0
t_cw39   !raw "Save Backup", 0
t_cw40   !raw "Network", 0
t_cw41   !raw "SwiftLink $DE00", 0
t_cw42   !raw "SwiftLink $DF80", 0
t_cw43   !raw "UP9600", 0
t_cw44   !raw "Zimodem", 0
t_cw45   !raw "Normal Modem", 0
t_cw46   !raw "Auto", 0
t_cw47   !raw "38400", 0
t_cw48   !raw "19200", 0
t_cw49   !raw "9600", 0
t_cw50   !raw "2400", 0
t_cw51   !raw "1200", 0
t_cw52   !raw "300", 0
t_cw53   !raw "RTS/CTS", 0
t_cw54   !raw "None", 0
t_cw55   !raw "Off", 0
t_cw56   !raw "Steady", 0
t_cw57   !raw "Blinking", 0
t_cw58   !raw "Standard", 0
t_cw59   !raw "PC Colors", 0
t_cw60   !raw "C64 Colors", 0
t_cw61   !raw "Back to Board", 0
t_cw62   !raw "Show Results", 0
t_cw63   !raw "All Boards", 0
t_cw64   !raw "Favorites", 0
t_cw65   !raw "1 Column", 0
t_cw66   !raw "2 Columns", 0
t_cw67   !raw "Centered", 0
t_cw68   !raw "Left", 0
t_cw69   !raw "Plain", 0
t_cw70   !raw "Inverted", 0
t_cw71   !raw "Logo", 0
t_cw72   !raw "Rainbow 64", 0
t_cw73   !raw "12 Hour", 0
t_cw74   !raw "24 Hour", 0
t_cw75   !raw "12-16-1978", 0
t_cw76   !raw "1978-12-16", 0
t_cw77   !raw "Top and Bottom", 0
t_cw78   !raw "Sides, Across", 0
t_cw79   !raw "Sides, Up/Down", 0
t_cw80   !raw "First/Last Row", 0
t_cw81   !raw "StrikeTerm", 0
t_cw82   !raw "CCGMS", 0
t_cw83   !raw "Flash Only", 0
t_cw84   !raw "Flash+Disk", 0
t_cw85   !raw "1 Min", 0
t_cw86   !raw "2 Min", 0
t_cw87   !raw "5 Min", 0
t_cw88   !raw "10 Min", 0
t_cw89   !raw "30 Min", 0
        !if * != $7eff { !error "cfgtab.asm isn't where cfgsyms.asm says" }
