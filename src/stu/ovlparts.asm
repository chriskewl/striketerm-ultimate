; StrikeTerm Ultimate - stu.ovl, the parts file: what the main
; program fetches when it needs it. Each part is assembled on its own, with
; the main program's labels (stusyms.asm, written by tools/build.sh), PART
; saying which: 0 About, 1 Help, 2 CONFIG, 3 the edit screen, 4 the writer,
; 5 and 6 the C64 80 and ANSI fonts, 7 and 8 the VT area's code (VT102 and
; VT52, C64 80). Each is OVL's size in the file (the last one shorter);
; start-up keeps them all in the REU. About and Help's pages are tables of
; objects that one small walker draws: add or move things by editing the tables
; by Chris Kewl

; The parts (each OVL's size, $900, in the file; start-up keeps them in the
; REU's bank 0 from $8000; saver.asm's SVREU, the screen while the saver
; shows, sits above them, and stu.asm's build checks they stay clear):
;   part  REU    what                          runs or goes to
;   0     $8000  About (3 pages)               OVL
;   1     $8900  Help (2 pages)                OVL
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
        jmp pgpages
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
        !word end_of_program    ; (PARTID: the build this file belongs to)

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
!source "bufsave.asm"
        }
        !if (PART = 15) or (PART = 19) {
        } else {
        !if PART = 14 {
blist_
        !pseudopc CFTXT {
!source "cfgtab.asm"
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
        !if cfmods1 - cfmods0 > $700 { !error "CONFIG's modules code runs into its buffers" }
        }
        } else {
        !if PART = 4 {
        jmp address_            ; (OVL + 5: Quick Connect)
!source "ov2.asm"
        } else {
        !if 1 {
        !if PART = 2 {
!source "cfgpage.asm"
        } else {

; the objects: a kind byte, then
O_END   = 0                     ;
O_TEXT  = 1                     ; row, column, color, text, 0
O_KEY   = 2                     ; row, column, text, 0 (a key cap: reversed cyan)
O_QR    = 3                     ; row, column (the QR code, 13 x 13)
O_BOX   = 4                     ; row, column, height, width, color
O_CHAR  = 5                     ; row, column, color, screen code
O_CALL  = 6                     ; address (draws what changes: the machine)
O_PTR   = 7                     ; row, column, color, address of a text

; ------------------------------------------------------------------ pages
; pgpages: set A's first page, then: + / CRSR right or down the next, - /
; CRSR left or up the one before, F8 (or <-) back to the list
pgpages lda #0
        sta pgpg
pgdraw  jsr cls
        jsr header
        ldx pgpg
        lda pgtlo, x            ; the title
        sta dp
        lda pgthi, x
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        ldx pgpg                ; its objects
        lda pgilo, x
        sta zd
        lda pgihi, x
        sta zd + 1
        jsr pgwalk
        lda pgpg                ; "Page n/m", one line above the keys
        sta pgi
        clc
        adc #'1'
        sta pgpgt + 5
        lda #O3PAGES
        sta pgn
        clc
        adc #'0'
        sta pgpgt + 7
        lda #<pgpgt
        sta dp
        lda #>pgpgt
        sta dp + 1
        ldx #23
        lda #LGREY
        jsr bar
        lda #0                  ; the keys: + Next, - Prev, F8 Back
        sta pgkc
        ldx pgi
        inx
        cpx pgn
        beq +
        lda #<t_o3next
        ldy #>t_o3next
        jsr pgword
        lda #<t_o3plus
        ldy #>t_o3plus
        jsr pgkey
        lda #14
        sta pgkc
+       lda pgi
        beq +
        lda #<t_o3prev
        ldy #>t_o3prev
        jsr pgword
        lda #<t_o3minus
        ldy #>t_o3minus
        jsr pgkey
+       lda #33
        sta pgkc
        lda #<t_backw
        ldy #>t_backw
        jsr pgword
        lda #<t_f8
        ldy #>t_f8
        jsr pgkey
pgwait  jsr GETIN
        beq pgwait
        cmp #'+'
        beq pgfwd
        cmp #$1d
        beq pgfwd
        cmp #$11
        beq pgfwd
        cmp #'-'
        beq pgback
        cmp #$9d
        beq pgback
        cmp #$91
        beq pgback
        cmp #$8c                ; F8 (or <-): back to the list
        beq +
        cmp #$5f
        bne pgwait
+       jmp boardlist
pgfwd   ldx pgi
        inx
        cpx pgn
        beq pgwait
        inc pgpg
        jmp pgdraw
pgback  lda pgi
        beq pgwait
        dec pgpg
        jmp pgdraw

; pgword: the word after the next key, A/Y
pgword  sta pgkw
        sty pgkw + 1
        rts
; pgkey: on row 24 at pgkc, the cap at A/Y reversed in cyan, then the word
pgkey   sta dp
        sty dp + 1
        lda #24
        sta prow
        lda pgkc
        sta pcolm
        lda #CYAN
        sta pcl
        lda #$80
        sta prev
        jsr prints
        lda #0
        sta prev
        lda pcolm
        sec                     ; (a space after the cap)
        adc plen
        sta pcolm
        lda #LGREY
        sta pcl
        lda pgkw
        sta dp
        lda pgkw + 1
        sta dp + 1
        jmp prints

; ------------------------------------------------------------------ the walker
; pgwalk: the objects at zd, to O_END
pgwalk  jsr pgnb
        bne +
        rts
+       cmp #O_TEXT
        bne +
        jsr pgrc
        jsr pgnb
        sta pcl
        jsr pgstr
        jmp pgwalk
+       cmp #O_KEY
        bne +
        jsr pgrc
        lda #CYAN
        sta pcl
        lda #$80
        sta prev
        jsr pgstr
        lda #0
        sta prev
        jmp pgwalk
+       cmp #O_QR
        bne +
        jsr pgrc
        jsr fblock
        jsr pgqr
        jmp pgwalk
+       cmp #O_BOX
        bne +
        jsr pgrc
        jsr pgnb
        sta bh
        jsr pgnb
        sta bw
        jsr pgnb
        sta pcl
        jsr box
        jmp pgwalk
+       cmp #O_CHAR
        bne +
        jsr pgrc
        jsr pgnb
        sta pcl
        jsr pgnb
        jsr putc
        jmp pgwalk
+       cmp #O_CALL
        bne +
        jsr pgnb
        sta pgjsr + 1
        jsr pgnb
        sta pgjsr + 2
        lda zd                  ; (zd kept: the routine may use it)
        pha
        lda zd + 1
        pha
pgjsr   jsr $ffff
        pla
        sta zd + 1
        pla
        sta zd
        jmp pgwalk
+       jsr pgrc                ; O_PTR
        jsr pgnb
        sta pcl
        jsr pgnb
        sta dp
        jsr pgnb
        sta dp + 1
        jsr prints
        jmp pgwalk

; pgnb: the next byte at zd (Z set if 0)
pgnb    ldy #0
        lda (zd), y
        inc zd
        bne +
        inc zd + 1
+       tay
        rts
; pgrc: prow, pcolm from the next two bytes (reversing off)
pgrc    jsr pgnb
        sta prow
        jsr pgnb
        sta pcolm
        lda #0
        sta prev
        rts
; pgstr: the text at zd, and zd past it
pgstr   lda zd
        sta dp
        lda zd + 1
        sta dp + 1
        jsr prints
        lda zd
        sec                     ; (its 0 too)
        adc plen
        sta zd
        bcc +
        inc zd + 1
+       rts

        !if PART = 0 {
; pgqr: the QR code's 13 rows of 13 from prow/pcolm, white
pgqr    lda pcolm
        sta pgqc
        lda #0
        sta pgq
        lda #WHITE
        sta pcl
--      lda pgqc
        sta pcolm
        lda #13
        sta pgqn
-       ldx pgq
        lda pgqrd, x
        jsr putc
        inc pgq
        dec pgqn
        bne -
        inc prow
        lda pgq
        cmp #169
        bne --
        rts
        } else {
pgqr    rts
        }

        !if PART = 0 {
; ------------------------------------------------------------------ the machine
; pghw (About, rows 19-20): the Ultimate's name (start-up asked it) and
; the view, a line between them; the network under them
pghw    lda #19
        sta prow
        lda #1
        sta pcolm
        lda #DGREY
        sta pcl
        lda #<hwname
        sta dp
        lda #>hwname
        sta dp + 1
        jsr prints
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #$20                ; " | " (PETSCII's line)
        jsr putc
        lda #G_V
        jsr putc
        lda #$20
        jsr putc
        lda #<t_o3vc
        ldy #>t_o3vc
        ldx cview
        bne +
        lda #<t_o3vs
        ldy #>t_o3vs
+       sta dp
        sty dp + 1
        jsr prints
        jsr ipstr
        lda #20
        sta prow
        lda #1
        sta pcolm
        lda #<ipbuf
        sta dp
        lda #>ipbuf
        sta dp + 1
        jmp prints

t_o3vc  !raw "Ultimate view", 0
t_o3vs  !raw "Standard view", 0
        }

pgpg    !byte 0
pgi     !byte 0
pgn     !byte 0
pgkc    !byte 0
pgkw    !word 0
pgq     !byte 0
pgqn    !byte 0
pgqc    !byte 0
pgpgt   !raw "Page 1/3", 0
t_o3plus !raw "+", 0
t_o3minus !raw "-", 0
t_o3next !raw "Next page", 0
t_o3prev !raw "Prev page", 0

; ------------------------------------------------------------------ the pages
        !if PART = 0 {
O3PAGES = 3
pgtlo   !byte <t_o3a1, <t_o3a2, <t_o3a3
pgthi   !byte >t_o3a1, >t_o3a2, >t_o3a3
pgilo   !byte <pgabout1, <pgabout2, <pgabout3
pgihi   !byte >pgabout1, >pgabout2, >pgabout3
t_o3a1  !raw "About", 0
t_o3a2  !raw "The StrikeTerm Family", 0
t_o3a3  !raw "Thanks", 0

; About 1: the QR code (chriskewl.com) and, beside it, what this is
pgabout1
        !byte O_QR, 3, 0
        !byte O_TEXT, 4, 15, WHITE
        !raw "StrikeTerm", 0
        !byte O_TEXT, 5, 15, YELLOW
        !raw "Ultimate", 0
        !byte O_PTR, 5, 24, LGREY
        !word t_ver
        !byte O_TEXT, 6, 15, LGREY
        !raw "by Chris Kewl", 0
        !byte O_TEXT, 10, 15, LGREY
        !raw "A BBS terminal for all", 0
        !byte O_TEXT, 11, 15, LGREY
        !raw "C64 variants, including", 0
        !byte O_TEXT, 12, 15, LGREY
        !raw "the Ultimates!", 0
        !byte O_TEXT, 15, 15, MGREY
        !raw "Info and updates:", 0
        !byte O_TEXT, 16, 15, CYAN
        !raw "chriskewl.com", 0
        !byte O_TEXT, 19, 1, DGREY
        !raw "Test build", 0
        !byte O_PTR, 18, 12, DGREY
        !word t_ver
        !byte O_CALL
        !word pghw
        !byte O_END

; About 2: where StrikeTerm comes from, three boxes joined by a line
pgabout2
        !byte O_BOX, 3, 0, 5, 40, MGREY
        !byte O_TEXT, 4, 2, WHITE
        !raw "Novaterm", 0
        !byte O_TEXT, 4, 29, MGREY
        !raw "1989-2001", 0
        !byte O_TEXT, 5, 2, LGREY
        !raw "Nick Rossi", 0
        !byte O_TEXT, 5, 12, MGREY
        !raw " (and Errol Smith)", 0
        !byte O_TEXT, 6, 2, DGREY
        !raw "The C64 terminal to beat", 0
        !byte O_CHAR, 8, 20, MGREY, G_V
        !byte O_CHAR, 9, 20, MGREY, G_V
        !byte O_BOX, 10, 0, 5, 40, MGREY
        !byte O_TEXT, 11, 2, WHITE
        !raw "Striketerm 2013 & 2014", 0
        !byte O_TEXT, 11, 29, MGREY
        !raw "2012-2014", 0
        !byte O_TEXT, 12, 2, LGREY
        !raw "Alwyz", 0
        !byte O_TEXT, 13, 2, DGREY
        !raw "A streamlined Novaterm 9.6c", 0
        !byte O_CHAR, 15, 20, MGREY, G_V
        !byte O_CHAR, 16, 20, MGREY, G_V
        !byte O_BOX, 17, 0, 5, 40, LGREY
        !byte O_TEXT, 18, 2, YELLOW
        !raw "StrikeTerm Ultimate", 0
        !byte O_TEXT, 18, 34, MGREY
        !raw "2026", 0
        !byte O_TEXT, 19, 2, YELLOW
        !raw "Chris Kewl", 0
        !byte O_TEXT, 20, 2, LGREY
        !raw "New code for the C64 Ultimate", 0
        !byte O_END

; About 3: thanks, a name in its own color and what they did under it
pgabout3
        !byte O_TEXT, 3, 2, LBLUE
        !raw "Nick Rossi", 0
        !byte O_TEXT, 4, 4, LGREY
        !raw "Novaterm, where it all started,", 0
        !byte O_TEXT, 5, 4, LGREY
        !raw "and for making it free;", 0
        !byte O_TEXT, 6, 4, LGREY
        !raw "software assets used with permission", 0
        !byte O_TEXT, 8, 2, CYAN
        !raw "Errol Smith", 0
        !byte O_TEXT, 9, 4, LGREY
        !raw "Finishing Novaterm 10", 0
        !byte O_TEXT, 11, 2, PURPLE
        !raw "Alwyz", 0
        !byte O_TEXT, 12, 4, LGREY
        !raw "Striketerm 2013 and 2014", 0
        !byte O_TEXT, 14, 2, LGREEN
        !raw "Gideon Zweijtzer", 0
        !byte O_TEXT, 15, 4, LGREY
        !raw "The Ultimate 64, the C64U and", 0
        !byte O_TEXT, 16, 4, LGREY
        !raw "the command interface", 0
        !byte O_TEXT, 18, 2, LRED
        !raw "SIDAmp", 0
        !byte O_TEXT, 19, 4, LGREY
        !raw "The look and feel of the menus", 0
        !byte O_TEXT, 20, 2, WHITE
        !raw "...and you, for calling!", 0
        !byte O_END

; the QR code
pgqrd
!source "qrcode.asm"
        } else {
O3PAGES = 2
pgtlo   !byte <t_o3h, <t_o3h
pgthi   !byte >t_o3h, >t_o3h
pgilo   !byte <pghelp1, <pghelp2
pgihi   !byte >pghelp1, >pghelp2
t_o3h   !raw "Help", 0

; Help 1: keys joined in one cap are pressed together (C= F1); keys with
; a gap between them are either one (F1 F7)
pghelp1
        !byte O_TEXT, 3, 1, WHITE
        !raw "Board list", 0
        !byte O_KEY, 4, 2
        !raw "CRSR", 0
        !byte O_TEXT, 4, 12, LGREY
        !raw "Choose a board", 0
        !byte O_KEY, 5, 2
        !raw "RETURN", 0
        !byte O_TEXT, 5, 12, LGREY
        !raw "Call it (or F1)", 0
        !byte O_KEY, 6, 2
        !raw "F2", 0
        !byte O_TEXT, 6, 12, LGREY
        !raw "Edit it", 0
        !byte O_KEY, 7, 2
        !raw "*", 0
        !byte O_TEXT, 7, 12, LGREY
        !raw "Favorite on or off", 0
        !byte O_KEY, 8, 2
        !raw "F4", 0
        !byte O_TEXT, 8, 12, LGREY
        !raw "Favorites only, or all", 0
        !byte O_KEY, 9, 2
        !raw "DEL", 0
        !byte O_TEXT, 9, 12, LGREY
        !raw "Delete it", 0
        !byte O_TEXT, 11, 1, WHITE
        !raw "On a board", 0
        !byte O_KEY, 12, 2
        !raw "C= F1", 0
        !byte O_TEXT, 12, 12, LGREY
        !raw "Menu: the session page", 0
        !byte O_KEY, 13, 2
        !raw "C= F3", 0
        !byte O_TEXT, 13, 12, LGREY
        !raw "File transfers", 0
        !byte O_KEY, 14, 2
        !raw "C= F5", 0
        !byte O_TEXT, 14, 12, LGREY
        !raw "Scroll back", 0
        !byte O_KEY, 15, 2
        !raw "C= F7", 0
        !byte O_TEXT, 15, 12, LGREY
        !raw "End the call", 0
        !byte O_KEY, 16, 2
        !raw "CTRL A-Z", 0
        !byte O_TEXT, 16, 12, LGREY
        !raw "Control codes (ANSI boards)", 0
        !byte O_KEY, 17, 2
        !raw "1-4", 0
        !byte O_TEXT, 17, 12, LGREY
        !raw "Hotkeys (session page)", 0
        !byte O_TEXT, 19, 1, MGREY
        !raw "F1-F8 alone go to the board.", 0
        !byte O_END

; Help 2
pghelp2
        !byte O_TEXT, 3, 1, WHITE
        !raw "Scrolling back", 0
        !byte O_KEY, 4, 2
        !raw "CRSR", 0
        !byte O_TEXT, 4, 12, LGREY
        !raw "A line", 0
        !byte O_KEY, 5, 2
        !raw "F1", 0
        !byte O_KEY, 5, 5
        !raw "F7", 0
        !byte O_TEXT, 5, 12, LGREY
        !raw "A page", 0
        !byte O_KEY, 6, 2
        !raw "HOME", 0
        !byte O_TEXT, 6, 12, LGREY
        !raw "The oldest", 0
        !byte O_KEY, 7, 2
        !raw "RUN/STOP", 0
        !byte O_TEXT, 7, 12, LGREY
        !raw "Back to the board", 0
        !byte O_TEXT, 9, 1, WHITE
        !raw "Session page", 0
        !byte O_KEY, 10, 2
        !raw "F3", 0
        !byte O_TEXT, 10, 12, LGREY
        !raw "File transfers", 0
        !byte O_KEY, 11, 2
        !raw "F5", 0
        !byte O_TEXT, 11, 12, LGREY
        !raw "Save the whole call", 0
        !byte O_KEY, 12, 2
        !raw "F6", 0
        !byte O_TEXT, 12, 12, LGREY
        !raw "Hang up", 0
        !byte O_KEY, 13, 2
        !raw "F7", 0
        !byte O_TEXT, 13, 12, LGREY
        !raw "Capture on or off", 0
        !byte O_KEY, 14, 2
        !raw "F8", 0
        !byte O_TEXT, 14, 12, LGREY
        !raw "Board list", 0
        !byte O_TEXT, 16, 1, WHITE
        !raw "The bars, in a call", 0
        !byte O_KEY, 17, 2
        !raw "CTRL F1", 0
        !byte O_TEXT, 17, 12, LGREY
        !raw "Show or hide them", 0
        !byte O_KEY, 18, 2
        !raw "CTRL F3", 0
        !byte O_TEXT, 18, 12, LGREY
        !raw "Status Bar Editor", 0
        !byte O_TEXT, 20, 1, MGREY
        !raw "Files go in stu/downloads.", 0
        !byte O_TEXT, 21, 1, MGREY
        !raw "More: chriskewl.com", 0
        !byte O_END

        }

        }                       ; (the pages: About and Help)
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

        !if PART = 0 {          ; (About's: the user port's modem drivers)
        !if * > UPIMG { !error "About runs into the modem drivers (UPIMG)" }
        !fill UPIMG - *, 0
!source "updrv.asm"
        }
        !if PART = 1 {          ; (Help's free end: PETSCII at 1 MHz)
        !if * > PFAST { !error "Help runs into PETSCII at 1 MHz (PFAST)" }
        !fill PFAST - *, 0
!source "petfast.asm"
        }
pgend
        !if ((PART < 16) and (PART != 3)) or (PART = 19) {
        !if pgend - OVL > OVLEND - OVL { !error "a part of stu.ovl is too big for OVL" }
        !fill OVLEND - pgend, 0 ; (each OVL's size)
        }
