; StrikeTerm Ultimate - st-ultimate.ovl, the module file: About (3 pages),
; Help (2 pages) and the CONFIG page. Assembled on their own, with the
; main program's labels (stusyms.asm, written by tools/build.sh): O3SET 0
; About, 1 Help, 2 CONFIG, 3 the edit screen, 4 the writer, 5 and 6 the
; C64 80 and ANSI fonts, 7 and 8 the VT area's code (VT102 and VT52, C64
; 80), each run (or kept) at OVL, each OVL's size in the file
; (the last one shorter); start-up keeps them all in the REU. Each page is a table of objects
; that one small walker draws: add or move things by editing the tables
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
; (a part's first 5 bytes: its entry and OV3ID, the build it belongs to)

!source "stusyms.asm"           ; (the main program's labels)
!source "macros.asm"

        * = OVL
        !if O3SET >= 5 {        ; (the fonts: no code, the stamp at OVL + 3)
        rts
        nop
        nop
        } else {
        !if O3SET = 4 {
        jmp inisave             ; (the writer: OVL saves; OVL + 5 is Quick
        } else {                ; Connect)
        !if O3SET = 3 {
        jmp edit_               ; (the edit screen: OVL; OVL + 5 deletes
        } else {                ; board A)
        !if O3SET = 2 {
        jmp cfgpage             ; (CONFIG)
        } else {
        jmp o3pages
        }
        }
        }
        }
        !word end_of_program    ; (OV3ID: the build this file belongs to)

        !if O3SET >= 5 {        ; 5: C64 80's font, 6: ANSI's (afont, at
        !if O3SET = 5 {         ; OVL + 5, for AFL); 7, 8: the VT area's
        !binary "c64font80.bin" ; code (VTKEEP): VT102 and VT52's, C64 80's
        }
        !if O3SET = 6 {
        !binary "ansifont.bin"
        }
        !if O3SET = 7 {
        !pseudopc VTKEEP {
vtimg0
!source "vt102.asm"
vtimg1
        }
        !if vtimg1 - vtimg0 > $7f0 { !error "VT102 and VT52 are too big for the VT area" }
        }
        !if O3SET = 8 {
        !pseudopc VTKEEP {
vtimg0
!source "vt80.asm"
vtimg1
        }
        !if vtimg1 - vtimg0 > $7f0 { !error "C64 80 is too big for the VT area" }
        }
        } else {
        !if O3SET = 4 {
        jmp address_            ; (OVL + 5: Quick Connect)
!source "ov2.asm"
        } else {
        !if O3SET = 3 {
        sta eidx                ; (OVL + 5: delete board A)
        jmp edelete
!source "edit.asm"
        } else {
        !if O3SET = 2 {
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
; o3pages: set A's first page, then: + / CRSR right or down the next, - /
; CRSR left or up the one before, F8 (or <-) back to the list
o3pages lda #0
        sta o3pg
o3draw  jsr cls
        jsr header
        ldx o3pg
        lda o3tlo, x            ; the title
        sta dp
        lda o3thi, x
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        ldx o3pg                ; its objects
        lda o3ilo, x
        sta zd
        lda o3ihi, x
        sta zd + 1
        jsr o3walk
        lda o3pg                ; "Page n/m", one line above the keys
        sta o3i
        clc
        adc #'1'
        sta o3pgt + 5
        lda #O3PAGES
        sta o3n
        clc
        adc #'0'
        sta o3pgt + 7
        lda #<o3pgt
        sta dp
        lda #>o3pgt
        sta dp + 1
        ldx #23
        lda #LGREY
        jsr bar
        lda #0                  ; the keys: + Next, - Prev, F8 Back
        sta o3kc
        ldx o3i
        inx
        cpx o3n
        beq +
        lda #<t_o3next
        ldy #>t_o3next
        jsr o3word
        lda #<t_o3plus
        ldy #>t_o3plus
        jsr o3key
        lda #14
        sta o3kc
+       lda o3i
        beq +
        lda #<t_o3prev
        ldy #>t_o3prev
        jsr o3word
        lda #<t_o3minus
        ldy #>t_o3minus
        jsr o3key
+       lda #33
        sta o3kc
        lda #<t_backw
        ldy #>t_backw
        jsr o3word
        lda #<t_f8
        ldy #>t_f8
        jsr o3key
o3wait  jsr GETIN
        beq o3wait
        cmp #'+'
        beq o3fwd
        cmp #$1d
        beq o3fwd
        cmp #$11
        beq o3fwd
        cmp #'-'
        beq o3back
        cmp #$9d
        beq o3back
        cmp #$91
        beq o3back
        cmp #$8c                ; F8 (or <-): back to the list
        beq +
        cmp #$5f
        bne o3wait
+       jmp boardlist
o3fwd   ldx o3i
        inx
        cpx o3n
        beq o3wait
        inc o3pg
        jmp o3draw
o3back  lda o3i
        beq o3wait
        dec o3pg
        jmp o3draw

; o3word: the word after the next key, A/Y
o3word  sta o3kw
        sty o3kw + 1
        rts
; o3key: on row 24 at o3kc, the cap at A/Y reversed in cyan, then the word
o3key   sta dp
        sty dp + 1
        lda #24
        sta prow
        lda o3kc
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
        lda o3kw
        sta dp
        lda o3kw + 1
        sta dp + 1
        jmp prints

; ------------------------------------------------------------------ the walker
; o3walk: the objects at zd, to O_END
o3walk  jsr o3nb
        bne +
        rts
+       cmp #O_TEXT
        bne +
        jsr o3rc
        jsr o3nb
        sta pcl
        jsr o3str
        jmp o3walk
+       cmp #O_KEY
        bne +
        jsr o3rc
        lda #CYAN
        sta pcl
        lda #$80
        sta prev
        jsr o3str
        lda #0
        sta prev
        jmp o3walk
+       cmp #O_QR
        bne +
        jsr o3rc
        jsr o3qr
        jmp o3walk
+       cmp #O_BOX
        bne +
        jsr o3rc
        jsr o3nb
        sta bh
        jsr o3nb
        sta bw
        jsr o3nb
        sta pcl
        jsr box
        jmp o3walk
+       cmp #O_CHAR
        bne +
        jsr o3rc
        jsr o3nb
        sta pcl
        jsr o3nb
        jsr putc
        jmp o3walk
+       cmp #O_CALL
        bne +
        jsr o3nb
        sta o3jsr + 1
        jsr o3nb
        sta o3jsr + 2
        lda zd                  ; (zd kept: the routine may use it)
        pha
        lda zd + 1
        pha
o3jsr   jsr $ffff
        pla
        sta zd + 1
        pla
        sta zd
        jmp o3walk
+       jsr o3rc                ; O_PTR
        jsr o3nb
        sta pcl
        jsr o3nb
        sta dp
        jsr o3nb
        sta dp + 1
        jsr prints
        jmp o3walk

; o3nb: the next byte at zd (Z set if 0)
o3nb    ldy #0
        lda (zd), y
        inc zd
        bne +
        inc zd + 1
+       tay
        rts
; o3rc: prow, pcolm from the next two bytes (reversing off)
o3rc    jsr o3nb
        sta prow
        jsr o3nb
        sta pcolm
        lda #0
        sta prev
        rts
; o3str: the text at zd, and zd past it
o3str   lda zd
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

        !if O3SET = 0 {
; o3qr: the QR code's 13 rows of 13 from prow/pcolm, white
o3qr    lda pcolm
        sta o3qc
        lda #0
        sta o3q
        lda #WHITE
        sta pcl
--      lda o3qc
        sta pcolm
        lda #13
        sta o3qn
-       ldx o3q
        lda o3qrd, x
        jsr putc
        inc o3q
        dec o3qn
        bne -
        inc prow
        lda o3q
        cmp #169
        bne --
        rts
        } else {
o3qr    rts
        }

        !if O3SET = 0 {
; ------------------------------------------------------------------ the machine
; o3hw (About, rows 19-20): the Ultimate's name (start-up asked it) and
; the view, a line between them; the network under them
o3hw    lda #19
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

o3pg    !byte 0
o3i     !byte 0
o3n     !byte 0
o3kc    !byte 0
o3kw    !word 0
o3q     !byte 0
o3qn    !byte 0
o3qc    !byte 0
o3pgt   !raw "Page 1/3", 0
t_o3plus !raw "+", 0
t_o3minus !raw "-", 0
t_o3next !raw "Next page", 0
t_o3prev !raw "Prev page", 0

; ------------------------------------------------------------------ the pages
        !if O3SET = 0 {
O3PAGES = 3
o3tlo   !byte <t_o3a1, <t_o3a2, <t_o3a3
o3thi   !byte >t_o3a1, >t_o3a2, >t_o3a3
o3ilo   !byte <o3about1, <o3about2, <o3about3
o3ihi   !byte >o3about1, >o3about2, >o3about3
t_o3a1  !raw "About", 0
t_o3a2  !raw "The StrikeTerm Family", 0
t_o3a3  !raw "Thanks", 0

; About 1: the QR code (chriskewl.com) and, beside it, what this is
o3about1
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
        !word o3hw
        !byte O_END

; About 2: where StrikeTerm comes from, three boxes joined by a line
o3about2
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
o3about3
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
o3qrd
!source "qrcode.asm"
        } else {
O3PAGES = 2
o3tlo   !byte <t_o3h, <t_o3h
o3thi   !byte >t_o3h, >t_o3h
o3ilo   !byte <o3help1, <o3help2
o3ihi   !byte >o3help1, >o3help2
t_o3h   !raw "Help", 0

; Help 1: keys joined in one cap are pressed together (C= F1); keys with
; a gap between them are either one (F1 F7)
o3help1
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
o3help2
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
        !raw "Capture on or off", 0
        !byte O_KEY, 11, 2
        !raw "F5", 0
        !byte O_TEXT, 11, 12, LGREY
        !raw "Save the whole call", 0
        !byte O_KEY, 12, 2
        !raw "F6", 0
        !byte O_TEXT, 12, 12, LGREY
        !raw "Hang up", 0
        !byte O_KEY, 13, 2
        !raw "F8", 0
        !byte O_TEXT, 13, 12, LGREY
        !raw "Board list", 0
        !byte O_TEXT, 15, 1, MGREY
        !raw "Files go in st-ultimate/downloads.", 0
        !byte O_TEXT, 16, 1, MGREY
        !raw "More: chriskewl.com", 0
        !byte O_END

        }

        }                       ; (the pages: About and Help)
        }                       ; (all but the edit screen)
        }                       ; (all but the writer)
        }                       ; (all but the fonts)

o3end
        !if o3end - OVL > OVLEND - OVL { !error "a part of st-ultimate.ovl is too big for OVL" }
        !if O3SET < 8 {         ; (all but the last padded: each OVL's size)
        !fill OVLEND - o3end, 0
        }
