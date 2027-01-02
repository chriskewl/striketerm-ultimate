; made by tools/cfgtab.py: change it there
cgrow    !byte 0, 12, 19, 24, 29, 34, 38, 44, 50, 55, 62
cgnlo    !byte <t_cw0, <t_cw1, <t_cw2, <t_cw3, <t_cw4, <t_cw5, <t_cw6, <t_cw7, <t_cw8, <t_cw9, <t_cw10
cgnhi    !byte >t_cw0, >t_cw1, >t_cw2, >t_cw3, >t_cw4, >t_cw5, >t_cw6, >t_cw7, >t_cw8, >t_cw9, >t_cw10
cfrow    !byte 2, 3, 4, 5, 6, 7, 8, 10, 14, 15, 16, 17, 21, 22, 26, 27, 31, 32, 36, 40, 41, 42, 46, 47, 48, 52, 53, 57, 58, 60, 60
cfgrp    !byte 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6, 6, 6, 7, 7, 7, 8, 8, 9, 9, 9, 9
ckind    !byte $00, $00, $10, $11, $11, $10, $1c, $1d, $00, $04, $02, $00, $20, $40, $00, $02, $00, $00, $02, $00, $00, $01, $80, $03, $81, $00, $00, $00, $01, $05, $05
cfcount  !byte 6, 7, 2, 2, 2, 2, 2, 2, 3, 5, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 6, 2, 2, 2, 2, 2, 2, 2
cnamelo  !byte <t_cw11, <t_cw12, <t_cw13, <t_cw14, <t_cw15, <t_cw16, <t_cw17, <t_cw18, <t_cw19, <t_cw20, <t_cw21, <t_cw22, <t_cw23, <t_cw24, <t_cw25, <t_cw26, <t_cw27, <t_cw28, <t_cw29, <t_cw30, <t_cw31, <t_cw32, <t_cw33, <t_cw34, <t_cw35, <t_cw36, <t_cw37, <t_cw38, <t_cw39, <t_cw40, <t_cw41
cnamehi  !byte >t_cw11, >t_cw12, >t_cw13, >t_cw14, >t_cw15, >t_cw16, >t_cw17, >t_cw18, >t_cw19, >t_cw20, >t_cw21, >t_cw22, >t_cw23, >t_cw24, >t_cw25, >t_cw26, >t_cw27, >t_cw28, >t_cw29, >t_cw30, >t_cw31, >t_cw32, >t_cw33, >t_cw34, >t_cw35, >t_cw36, >t_cw37, >t_cw38, >t_cw39, >t_cw40, >t_cw41
coptlo   !byte <co_con, <co_baud, <co_flow, <0, <0, <co_stin, <0, <0, <co_cur, <co_bar, <0, <co_f80, <co_view, <co_pal, <co_aft, <0, <co_list, <co_cols, <0, <co_hpos, <co_hsty, <0, <co_sav, <co_del, <0, <co_tim, <co_dat, <co_sto, <0, <0, <0
copthi   !byte >co_con, >co_baud, >co_flow, >0, >0, >co_stin, >0, >0, >co_cur, >co_bar, >0, >co_f80, >co_view, >co_pal, >co_aft, >0, >co_list, >co_cols, >0, >co_hpos, >co_hsty, >0, >co_sav, >co_del, >0, >co_tim, >co_dat, >co_sto, >0, >0, >0
co_con   !word t_cw42, t_cw43, t_cw44, t_cw45, t_cw46, t_cw47
co_baud  !word t_cw48, t_cw49, t_cw50, t_cw51, t_cw52, t_cw53, t_cw54
co_flow  !word t_cw55, t_cw56
co_cur   !word t_cw57, t_cw58, t_cw59
co_view  !word t_cw2, t_cw60
co_pal   !word t_cw61, t_cw62
co_aft   !word t_cw63, t_cw64
co_list  !word t_cw65, t_cw5
co_cols  !word t_cw66, t_cw67
co_hpos  !word t_cw68, t_cw69
co_hsty  !word t_cw70, t_cw71
co_sav   !word t_cw72, t_cw73, t_cw8
co_tim   !word t_cw74, t_cw75
co_dat   !word t_cw76, t_cw77
co_bar   !word t_cw78, t_cw79, t_cw80, t_cw81, t_cw57
co_stin  !word t_cw4, t_cw1
co_f80   !word t_cw82, t_cw83
co_sto   !word t_cw84, t_cw85
co_del   !word t_cw57, t_cw86, t_cw87, t_cw88, t_cw89, t_cw90
co_bnet  !word t_cautof, t_cw49, t_cw50, t_cw51, t_cw52, t_cw53, t_cw54
k_ckeys  !raw 129, "1Save", 0, 203, "3Undo", 0, 149, "5Back", 0, 159, "7Help", 0, 0
k_cundo  !raw 139, "3Undo", 0, 0
t_cfgt   !raw "Config", 0
t_cgrp   !raw "Group "
t_cgrpn  !raw "1/11", 0
t_cgrpx  !raw "Group 1"
t_cgrpy  !raw "0/11", 0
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
t_ch4    !raw "If the modem can't call.", 0
t_ch5    !raw "The modem's own settings.", 0
t_ch6    !raw "RETURN checks your modem.", 0
t_ch7    !raw "The cursor on a board's screen.", 0
t_ch22   !raw "Also during a call.", 0
t_ch8    !raw "Where the bars go.", 0
t_cw0    !raw "Connection", 0
t_cw1    !raw "Terminal", 0
t_cw2    !raw "Ultimate", 0
t_cw3    !raw "Transfers", 0
t_cw4    !raw "Board List", 0
t_cw5    !raw "Favorites", 0
t_cw6    !raw "Look", 0
t_cw7    !raw "Screensaver", 0
t_cw8    !raw "Clock", 0
t_cw9    !raw "Saving", 0
t_cw10   !raw "Modules", 0
t_cw11   !raw "Connect With", 0
t_cw12   !raw "Baud Rate", 0
t_cw13   !raw "Flow Control", 0
t_cw14   !raw "Show NO CARRIER", 0
t_cw15   !raw "Network Fallback", 0
t_cw16   !raw "Start In", 0
t_cw17   !raw "Modem Setup", 0
t_cw18   !raw "Test Modem", 0
t_cw19   !raw "Cursor", 0
t_cw20   !raw "Status Bar", 0
t_cw21   !raw "Bars at Start", 0
t_cw22   !raw "80 Column Font", 0
t_cw23   !raw "View", 0
t_cw24   !raw "ANSI Colors", 0
t_cw25   !raw "When Done", 0
t_cw26   !raw "Auto-Start", 0
t_cw27   !raw "Start List", 0
t_cw28   !raw "List Columns", 0
t_cw29   !raw "Ask to Remove", 0
t_cw30   !raw "Hint Position", 0
t_cw31   !raw "Hint Style", 0
t_cw32   !raw "CPU and REU", 0
t_cw33   !raw "Style", 0
t_cw34   !raw "Delay", 0
t_cw35   !raw "In Terminal", 0
t_cw36   !raw "Time Style", 0
t_cw37   !raw "Date Style", 0
t_cw38   !raw "Save To", 0
t_cw39   !raw "Ask If Newer", 0
t_cw40   !raw "Load Backup", 0
t_cw41   !raw "Save Backup", 0
t_cw42   !raw "Network", 0
t_cw43   !raw "SwiftLink $DE00", 0
t_cw44   !raw "SwiftLink $DF80", 0
t_cw45   !raw "UP9600", 0
t_cw46   !raw "Zimodem", 0
t_cw47   !raw "Normal Modem", 0
t_cw48   !raw "Auto", 0
t_cw49   !raw "38400", 0
t_cw50   !raw "19200", 0
t_cw51   !raw "9600", 0
t_cw52   !raw "2400", 0
t_cw53   !raw "1200", 0
t_cw54   !raw "300", 0
t_cw55   !raw "RTS/CTS", 0
t_cw56   !raw "None", 0
t_cw57   !raw "Off", 0
t_cw58   !raw "Steady", 0
t_cw59   !raw "Blinking", 0
t_cw60   !raw "Standard", 0
t_cw61   !raw "PC Colors", 0
t_cw62   !raw "C64 Colors", 0
t_cw63   !raw "Back to Board", 0
t_cw64   !raw "Show Results", 0
t_cw65   !raw "All Boards", 0
t_cw66   !raw "1 Column", 0
t_cw67   !raw "2 Columns", 0
t_cw68   !raw "Centered", 0
t_cw69   !raw "Left", 0
t_cw70   !raw "Plain", 0
t_cw71   !raw "Inverted", 0
t_cw72   !raw "Logo", 0
t_cw73   !raw "Rainbow 64", 0
t_cw74   !raw "12 Hour", 0
t_cw75   !raw "24 Hour", 0
t_cw76   !raw "12-16-1978", 0
t_cw77   !raw "1978-12-16", 0
t_cw78   !raw "Top and Bottom", 0
t_cw79   !raw "Sides, Across", 0
t_cw80   !raw "Sides, Up/Down", 0
t_cw81   !raw "First/Last Row", 0
t_cw82   !raw "StrikeTerm", 0
t_cw83   !raw "CCGMS", 0
t_cw84   !raw "Flash Only", 0
t_cw85   !raw "Flash+Disk", 0
t_cw86   !raw "1 Min", 0
t_cw87   !raw "2 Min", 0
t_cw88   !raw "5 Min", 0
t_cw89   !raw "10 Min", 0
t_cw90   !raw "30 Min", 0
        !if * != $7f00 { !error "cfgtab.asm isn't where cfgsyms.asm says" }
