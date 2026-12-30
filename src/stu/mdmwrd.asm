; StrikeTerm Ultimate - Modem Setup's words, tables, lists and what talks to
; the modem: part 17 of stu.ovl, at CFTXT ($6c0 at most: mdmtest.asm's
; title is after it)
; by Chris Kewl

; (what's shown with a page of its own first: one page each)
t_msset !raw "Set: ", 0
t_mssvd !raw "Saved: ", 0
t_mscon !raw "Connection", 0
t_msed1 !raw "Editing: Name", 0
t_msed2 !raw "Editing: Password", 0
t_msh0  !raw "RETURN looks for networks.", 0
t_msh1  !raw "The WiFi password.", 0
t_msh2  !raw "What the modem starts at.", 0
t_msh3  !raw "How it knows when to wait.", 0
t_msh4  !raw "Talk to the modem yourself.", 0
t_msh5  !raw "Capitals count. Up to 32 letters.", 0
t_msh6  !raw "Capitals count. Up to 63 letters.", 0
        !align 255, 0
msver   !fill 24, 0
msipa   !fill 17, 0
t_msnoc !raw "Not connected", 0
        !if >msver != >t_msnoc { !error "msver: over a page" }
t_msn0  !raw "WiFi Network", 0
t_msn1  !raw "Password", 0
t_msn2  !raw "Speed", 0
t_msn3  !raw "Flow Control", 0
t_mss0  !raw "57600", 0
t_mss1  !raw "38400", 0
t_mss2  !raw "19200", 0
t_mss3  !raw "9600", 0
t_mss4  !raw "2400", 0
t_mss5  !raw "1200", 0
t_mss6  !raw "300", 0
t_msf0  !raw "None", 0
t_msf1  !raw "RTS/CTS", 0
t_msk1  !raw "AT&K0", 13, 0
t_msk2  !raw "AT&K1", 13, 0
t_msk3  !raw "ATF4", 13, 0
t_msk4  !raw "ATF0", 13, 0
t_msqs  !raw "Pick the modem's speed.", 0
t_msqf  !raw "Pick the flow control.", 0
t_msns  !raw "AT*NS", 0
t_mssi  !raw "AT*SSID", 0
t_mszw  !raw "ATW", $22, 0
        !if >t_msn0 != >t_msn3 { !error "names: over a page" }
        !if >t_mss0 != >t_msf1 { !error "speeds: over a page" }
        !if >t_msk1 != >t_msk4 { !error "flow: over a page" }
        !if >t_msqs != >t_msqf { !error "asks: over a page" }
        !if >t_msns != >t_mszw { !error "joins: over a page" }
        !if >t_msset != >t_msed2 { !error "messages: over a page" }
        !if >t_msh0 != >t_msh6 { !error "hints: over a page" }
co_msspd !word t_mss0, t_mss1, t_mss2, t_mss3, t_mss4, t_mss5, t_mss6
co_msflo !word t_msf0, t_msf1
msrow   !byte 6, 7, 9, 10, 12
mswid   !byte 20, 0, 14, 14
mshnt   !byte <t_msh0, <t_msh1, <t_msh2, <t_msh3, <t_msh4
mshed   !byte <t_msh5, <t_msh6
msnam   !byte <t_msn0, <t_msn1, <t_msn2, <t_msn3
mslsp   !byte <co_msspd, <co_msflo
msqsp   !byte <t_msqs, <t_msqf
msnsp   !byte <t_msn2, <t_msn3
mshigh  !byte 7, 2
mslow   !byte 0, 0, 0, 0
mslmax  !byte 32, 63
msspn
mssplo  !byte <t_mss0, <t_mss1, <t_mss2, <t_mss3, <t_mss4, <t_mss5, <t_mss6
msfln   !byte <t_msf0, <t_msf1
msfcl   !byte <t_msk1, <t_msk2, <t_msk3, <t_msk4
msek    !byte $5b, $5d, $5e, $5c, $a9, $de, $db, $dd, $ba, $c0
msea    !byte $5b, $5d, $5e, $5c, $7c, $7e, $7b, $7d, $60, $5f
t_msat  !raw "at", 0
t_msb   !raw "AT*B", 0
t_msw   !raw "AT&W", 13, 0
t_msz   !raw "ATZ", 13, 0
t_msi   !raw "ATI", 13, 0
t_msi1  !raw "ATI1", 13, 0
t_msi2  !raw "ATI2", 13, 0
t_msi3  !raw "ATI3", 13, 0
t_mskq  !raw "AT&K?", 13, 0
t_msn   !raw "AT*N", 13, 0
t_mszn  !raw "ATW", 13, 0
t_mstit !raw "Modem Setup", 0
t_mscmd !raw $a0 - $80, "Enter Commands ", 0
t_mspin !raw "(In the modem)", 0
t_mswn  !raw "WiFi Networks", 0
t_msqn  !raw "Pick your network.", 0
t_msother !raw "Type a Name", 0
t_mslook !raw "Looking for Networks", 0
t_msjoin !raw "Joining Network", 0
t_mscan !raw "Cancel", 0
t_mswait !raw "This can take half a minute.", 0
t_msecs !raw "Seconds ", 0
mp_ok   !raw "OK", 0
mp_err  !raw "ERROR", 0
mp_wi   !raw "WiModem", 0
mp_zi   !raw "Zimodem", 0
mp_c6   !raw "C64N", 0
mp_z2   !raw "Zimo", 0
mp_fw   !raw "Firmware:V", 0
mp_ss   !raw "SSID:", 0
mp_ip   !raw "IP:", 0
mp_bd   !raw "Baud:", 0
mp_ab   !raw "ATB", 0
        !if >mp_ok != >mp_ab { !error "what it says: over a page" }
mswrd   !raw "StrongGood  Fair  Weak  "
g_msunk !byte 3, 3, LGREY
        !raw "Modem", 0
        !byte 5, 3, LGREY
        !raw "This modem is unknown to STU.", 0
        !byte 6, 3, LGREY
        !raw "Please refer to the manual to input", 0
        !byte 7, 3, LGREY
        !raw "its commands.", 0
        !byte $ff
g_msknw !byte 3, 3, LGREY
        !raw "Modem", 0
        !byte 4, 3, LGREY
        !raw "Address", 0
        !byte $ff
k_msk   !raw $c1, "1Save", 0, $cb, "3Undo", 0, $95, "5Back", 0, $9f, "7Help", 0, 0
k_mssv  !raw $81, "1Save", 0, 0
k_msun  !raw $8b, "3Undo", 0, 0
k_msed  !raw $81, "1Done", 0, $8b, "3Undo", 0, $9e, $5f, "Cancel", 0, 0
d_mssv  !byte 7, 11, WHITE, 0, 2, 3
        !raw "Save to Modem", 0, "Save", 0, "Use Once", 0, "Cancel", 0
        !byte 9, 5, WHITE
        !raw "Keep these in the modem?", 0
        !byte 11, 5, LGREY
        !raw "Save keeps them when the power", 0
        !byte 12, 5, LGREY
        !raw "goes off. Use Once does not.", 0
        !byte $ff
d_mslv  !byte 7, 11, WHITE, 0, 2, 3
        !raw "Save to Modem", 0, "Save", 0, "Use Once", 0, "Discard", 0
        !byte 9, 5, WHITE
        !raw "Keep these in the modem?", 0
        !byte 11, 5, LGREY
        !raw "Save keeps them when the power", 0
        !byte 12, 5, LGREY
        !raw "goes off. Use Once does not.", 0
        !byte $ff
d_msno  !byte 7, 11, LRED, 0, 1, 2
        !raw "Not Connected", 0, "Try Again", 0, "Cancel", 0
        !byte 9, 5, WHITE
        !raw 3, " didn't", 0
        !byte 10, 5, WHITE
        !raw "let it in.", 0
        !byte 11, 5, LGREY
        !raw "Check the password. Capitals", 0
        !byte 12, 5, LGREY
        !raw "and spaces count.", 0
        !byte $ff

mskind  !byte 0                 ; 0 unknown, 1 a WiModem, 2 a Zimodem
msfld   !byte 0
msspd   !byte 3                 ; (these two, and the two after them, as
msflo   !byte 1                 ; fields 2 and 3)
msspd0  !byte 3
msflo0  !byte 1
msmon   !byte 0
msf     !byte 0
mssel   !byte 0
msx     !byte 0
msy     !byte 0
mslen   !byte 0
msshow  !byte 0
mst0    !byte 0
mspick  !byte $ff
mscan   !byte 0
mssec   !byte 0
mstk    !byte 0
msto    !byte 0
mslc    !byte 0
msl0    !byte 0
msboxed !byte 0
mnn     !byte 0
mncur   !byte 0
mnptr   !fill 18, 0
msssid  !fill 33, 0
msssid0 !fill 33, 0
mswant  !fill 33, 0
mspw    !fill 64, 0
mnidx   !fill 8, 0
mnsig   !fill 8, 0
mnord   !fill 8, 0
