; StrikeTerm Ultimate - stu.ovl, the parts file: what the main
; program fetches when it needs it. Each part is assembled on its own, with
; the main program's labels (stusyms.asm, written by tools/build.sh), PART
; saying which: 0 modem drivers, 1 PETSCII at 1 MHz, 2 CONFIG, 3 the edit screen, 4 the writer,
; 5 and 6 the C64 80 and ANSI fonts, 7 and 8 the VT area's code (VT102 and
; VT52, C64 80). Each is OVL's size in the file (the last one shorter);
; start-up keeps them all in the REU
; by Chris Kewl

; The parts (each OVL's size, $900, in the file; start-up keeps them in the
; REU's bank 0 from $8000; saver.asm's SVREU, the screen while the saver
; shows, sits above them, and stu.asm's build checks they stay clear):
;   part  REU    what                          runs or goes to
;   0     $8000  saving.asm's questions; at its end the    OVL
;                user port's drivers
;   1     $8900  PETSCII at 1 MHz (its end)    OVL
;   2     $9200  CONFIG                        OVL
;   3     $9b00  the board editor              OVL
;   4     $a400  the writer, Quick Connect     OVL
;   5     $ad00  C64 80's font                 AFL (afont, straight from the REU)
;   6     $b600  ANSI's font                   AFL
;   7     $bf00  VT102, VT52, ANSI's keys,     VTKEEP ($f800, under the KERNAL)
;                ESC[J/K, the Clock saver
;   8     $c800  C64 80, the Clock saver       VTKEEP
;   9     $d100  CONFIG's modules code          CFMODS ($9000, while CONFIG's open)
;   10    $da00  the call (dial.asm: the         OVL
;                network, the modem)
;   11    $e300  the session page               OVL
; and from here on in a bank of their own (scroll.asm's rph), from its start:
;   12    $0000  the user port's modem          OVL
;   13    $0900  the board list                 OVL
;   15    $1b00  Test Modem                     OVL
;   16    $2400  Modem Setup                    OVL
;   17    $2d00  its words                      CFTXT
;   18    $3600  what talks to the modem        CFMODS (the modules' code
;                kept at $f000 here meanwhile)
;   19    $3f00  Save Whole Call                OVL
;   20    $4800  the board editor's words      CFTXT
;   21    $5100  Help (4 pages)                OVL
;   22    $5a00  About, System Properties      OVL
;   25    $7500  where the settings are kept    OVL
;   23-24 $6300  the crash screen (crash.asm, on   OVL to $97ff
;                its own)
;   14    $1200  Config's words                 CFTXT (the ANSI font's place)
; (part 8 has the Status Bar Editor too, at OVL + $400)
; (a part's first 5 bytes: its entry and PARTID, the build it belongs to)

!source "stusyms.asm"           ; (the main program's labels)
!source "macros.asm"

        * = OVL
        !if PART = 16 {
        jmp mset_               ; (Modem Setup)
        } else {
        !if PART = 19 {
        jmp sespag_             ; (Save Whole Call)
        } else {
        !if PART = 25 {
        jmp sggo_               ; (saving.asm)
        } else {
        !if PART = 22 {
        jmp about_              ; (About)
        } else {
        !if PART = 21 {
        jmp help_               ; (Help)
        } else {
        !if PART >= 17 {       ; (its words, and what talks to the modem)
        rts
        nop
        nop
        } else {
        !if PART = 15 {
        jmp mtest_              ; (Test Modem)
        } else {
        !if PART >= 13 {
        jmp blist_              ; (the board list)
        } else {
        !if PART >= 11 {
        jmp sespag_             ; (the session page)
        } else {
        !if PART = 10 {
        jmp dial                ; (the call: the network or the modem)
        } else {
        !if PART = 9 {
        rts                     ; (CONFIG's modules code: no entry here)
        nop
        nop
        } else {
        !if PART >= 5 {        ; (the fonts: no code, the stamp at OVL + 3)
        rts
        nop
        nop
        } else {
        !if PART = 4 {
        jmp inisave             ; (the writer: OVL saves; OVL + 5 is Quick
        } else {                ; Connect)
        !if PART = 3 {
        jmp edit_               ; (the edit screen: OVL; OVL + 5 deletes
        } else {                ; board A)
        !if PART = 2 {
        jmp cfgpage             ; (CONFIG)
        } else {
        rts                     ; (1: only its end is used)
        nop
        nop
        }
        }
        }
        }
        }
        }
        }
        }
        }
        }
        }
        }
        }
        }
        }
        !word BSTAMP    ; (PARTID: the build this file belongs to)

        !if (PART = 3) or (PART = 20) { ; the board editor and its words, each
        !if PART = 20 {         ; assembled with the other after it
        !pseudopc CFTXT {
!source "edwrd.asm"
edwend
        }
        !fill OVLEND - *, 0
        }
        !pseudopc OVL + 5 {
        sta eidx                ; (OVL + 5: delete board A)
        jmp edelete
!source "edit.asm"
edend
        }
        !if PART = 3 {
        !fill OVLEND - *, 0
        !pseudopc CFTXT {
!source "edwrd.asm"
edwend
        }
        }
        !if edend > OVLEND { !error "the board editor is too big for OVL" }
        !if edwend > CFTXT + $700 { !error "the board editor's words are over their room" }
        } else {
        !if (PART >= 16) and (PART < 19) { ; Modem Setup: three parts that use each
        !if PART = 16 {         ; other's labels, so each is assembled with
        !pseudopc OVL + 5 {     ; the others after it (the script cuts them
!source "mdmset.asm"            ; off)
!source "mdmsub.asm"
msetend
        }
        !fill OVLEND - *, 0
        }
        !if PART != 18 {
        !pseudopc CFTXT {
!source "mdmwrd.asm"
mswrdend
        }
        !if PART = 17 { !fill OVLEND - *, 0 }
        }
        !pseudopc CFMODS {
!source "mdmtlk.asm"
        }
        !if PART = 18 { !fill OVLEND - *, 0 }
        !if PART = 18 {
        !pseudopc CFTXT {
!source "mdmwrd.asm"
mswrdend
        }
        }
        !if PART != 16 {
        !pseudopc OVL + 5 {
!source "mdmset.asm"
!source "mdmsub.asm"
msetend
        }
        }
        !if msetend > OVLEND { !error "Modem Setup is too big for OVL" }
        !if mswrdend > CFTXT + $6c0 { !error "Modem Setup's words are over their room" }
        } else {
        !if PART = 15 {
!source "mdmtest.asm"
        }
        !if PART = 19 {
        jmp bsids               ; (OVL + 5: the start-up screen's SIDs)
!source "bufsave.asm"
!source "sysprop.asm"
        }
        !if PART = 21 {
!source "help.asm"
        }
        !if PART = 22 {
!source "about.asm"
        }
        !if PART = 25 {
!source "saving.asm"
        }
        !if (PART = 15) or (PART = 19) or (PART >= 21) {
        } else {
        !if PART = 14 {
blist_
        !pseudopc CFTXT {
!source "cfgtab.asm"
        !if <co_con > 253 { !error "co_con: inc gpo crosses a page" }
        !if * > CFTXT + $700 { !error "Config's words are over their 7 pages" }
        }
        } else {
        !if PART = 13 {
!source "list.asm"
        } else {
        !if PART = 12 {
sespag_
!source "usrmodem.asm"
        } else {
        !if PART = 11 {
!source "sesspage.asm"
        } else {
        !if PART = 10 {
!source "dial.asm"
!source "favs.asm"
        } else {
        !if PART >= 5 {        ; 5: C64 80's font, 6: ANSI's (afont, at
        !if PART = 5 {         ; OVL + 5, for AFL); 7, 8: the VT area's
        !binary "c64font80.bin" ; code (VTKEEP): VT102 and VT52's, C64 80's
        }
        !if PART = 6 {
        !binary "ansifont.bin"
        }
        !if PART = 7 {
        !pseudopc VTKEEP {
vtimg0
!source "vt102.asm"
vtimg1
        }
        !if vtimg1 - vtimg0 > $7f0 { !error "VT102 and VT52 are too big for the VT area" }
        }
        !if PART = 8 {
        !pseudopc VTKEEP {
vtimg0
!source "vt80.asm"
vtimg1
        }
        !if vtimg1 - vtimg0 > $7f0 { !error "C64 80 is too big for the VT area" }
        !if * > OVL + $400 { !error "C64 80 runs into the Status Bar Editor" }
        !fill OVL + $400 - *, 0
!source "baredit.asm"
        }
        !if PART = 9 {          ; 9: CONFIG's Modules group's code (and
        !pseudopc CFMODS {      ; the module pages' services), at CFMODS
cfmods0
!source "cfgmods.asm"
cfmods1
        }
        !if cfmods1 - cfmods0 > $700 { !error "CONFIG's modules code runs into its buffers ", cfmods1 - cfmods0 - $700 }
        }
        } else {
        !if PART = 4 {
        jmp address_            ; (OVL + 5: Quick Connect)
        jmp goterm              ; (OVL + 8: Start In's Terminal)
!source "ov2.asm"
        } else {
        !if 1 {
        !if PART = 2 {
!source "cfgpage.asm"
        } else {
        !if PART = 0 {
!source "savewrd.asm"
        }
        }
        }                       ; (all but the edit screen)
        }                       ; (all but the writer)
        }                       ; (all but the fonts)
        }                       ; (all but the call)
        }                       ; (all but the session page)
        }                       ; (all but the user port's modem)
        }                       ; (all but the board list)
        }                       ; (all but Config's words)
        }                       ; (all but Test Modem)
        }                       ; (all but the board editor)
        }                       ; (all but Modem Setup)

        !if PART = 0 {          ; (the user port's modem drivers)
        !if * > UPIMG { !error "part 0 runs into the modem drivers (UPIMG)" }
        !fill UPIMG - *, 0
!source "updrv.asm"
        }
        !if PART = 1 {          ; (PETSCII at 1 MHz)
        !if * > PFAST { !error "part 1 runs into PETSCII at 1 MHz (PFAST)" }
        !fill PFAST - *, 0
!source "petfast.asm"
        }
pgend
        !if ((PART < 16) and (PART != 3)) or (PART = 19) or (PART >= 21) {
        !if pgend - OVL > OVLEND - OVL { !error "a part of stu.ovl is too big for OVL" }
        !fill OVLEND - pgend, 0 ; (each OVL's size)
        }
