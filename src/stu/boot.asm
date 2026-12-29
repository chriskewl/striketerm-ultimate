; StrikeTerm Ultimate - the start-up screen: run at BOOTRUN ($b000, the top
; of ANSI's bitmap, not in use yet), copied there by ansiinit; once the
; board list shows it isn't needed again
; by Chris Kewl

; ------------------------------------------------------------------ start-up
; the start-up screen (SIDAmp's way): STU and the version in big letters,
; who and when, then a line for each check and each file, [  OK  ] green,
; [ WARN ] yellow, [  --  ] grey, [FAILED] red. boot1_ the machine (carry
; set: something needed is missing, "Press Any Key to Check Again"),
; boot2_ the folder and the boards, boot3_ stu.ovl, then a second
; (or a key) and the board list
boot1_  jsr cls
        jsr blogo
        lda #5                  ; StrikeTerm Ultimate, by, the date
        sta prow
        lda #10
        sta pcolm
        lda #WHITE
        sta pcl
        lda #<t_name1
        ldy #>t_name1
        jsr bprint
        lda #21
        sta pcolm
        lda #YELLOW
        sta pcl
        lda #<t_name2
        ldy #>t_name2
        jsr bprint
        lda #6
        ldx #LGREY
        jsr bcenter0
        !word t_bby
        lda #7
        ldx #MGREY
        jsr bcenter0
        !word t_date
        lda #9
        sta bootrow
        lda ok_uci              ; the Ultimate, by name
        beq +
        jsr hwident
        ldx #0
        lda #<hwname
        ldy #>hwname
        jsr bline
        ldx #0                  ; the command interface
        lda #<t_bci
        ldy #>t_bci
        jsr bline
        jmp ++
+       ldx #3
        lda #<t_bcioff
        ldy #>t_bcioff
        jsr bline
        lda #<t_bcfg1
        ldy #>t_bcfg1
        jsr bmore
        lda #<t_bcfg2
        ldy #>t_bcfg2
        jsr bmore
        jmp bturbo
++      lda ok_net              ; the network
        beq +
        jsr ipstr
        ldx #0
        lda #<ipbuf
        ldy #>ipbuf
        jsr bline
        jmp bturbo
+       ldx #3
        lda #<t_bnonet
        ldy #>t_bnonet
        jsr bline
        lda #<t_bnet1
        ldy #>t_bnet1
        jsr bmore
        lda #<t_bnet2
        ldy #>t_bnet2
        jsr bmore
bturbo  lda ok_turbo            ; the turbo (C64U, U64)
        beq +
        ldx #0
        lda #<t_bturbo
        ldy #>t_bturbo
        jsr bline
        jmp ++
+       ldx #2
        lda #<t_bnoturbo
        ldy #>t_bnoturbo
        jsr bline
++      lda ok_reu              ; the REU (needed), and its size
        bne +
        ldx #3
        lda #<t_bnoreu
        ldy #>t_bnoreu
        jsr bline
        lda #<t_breu1
        ldy #>t_breu1
        jsr bmore
        lda #<t_bcfg2
        ldy #>t_bcfg2
        jsr bmore
        jmp ++
+       ldx #0
        lda #<t_breu
        ldy #>t_breu
        jsr bline
        lda #0                  ; its 64K banks: rb0 * 2
        sta num + 1
        sta num + 2
        lda rb0
        asl
        sta num
        rol num + 1
        lda num + 1             ; 16 or more: MB (/ 16), else KB (* 64)
        bne +
        lda num
        cmp #16
        bcc +++
+       ldx #4
-       lsr num + 1
        ror num
        dex
        bne -
        lda #<t_bmb
        ldy #>t_bmb
        jmp +
+++     ldx #6
-       asl num
        rol num + 1
        dex
        bne -
        lda #<t_bkb
        ldy #>t_bkb
+       sta bunit
        sty bunit + 1
        lda #14                 ; (on the REU line, after "REU: ")
        sta pcolm
        jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda bunit
        ldy bunit + 1
        jsr bprint
++      lda allok
        bne +
        lda #23
        ldx #YELLOW
        jsr bcenter0
        !word t_bagain
        sec
        rts
+       clc
        rts
bunit   !word 0

; boot2_: StrikeTerm's folder and the boards
boot2_  lda ok_uci
        beq +++
        lda inifile
        bne +
        lda iniwhy              ; the folder isn't there: no line for it
        beq +++
+       ldx #0                  ; "Folder: " and as much of it as fits
        lda #<t_bfolder
        ldy #>t_bfolder
        jsr bline
        lda #17
        sta pcolm
        ldx #0
-       lda inidir, x
        sta bdir, x
        beq +
        inx
        cpx #22
        bne -
        lda #0
        sta bdir, x
+       lda #<bdir
        ldy #>bdir
        jsr bprint
+++     lda nboards             ; the boards: how many, from where
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        ldx #0
-       lda numtxt, x
        sta bdir, x
        beq +
        inx
        bne -
+       lda #<t_bboards         ; (from the file, or built in)
        sta zs
        lda #>t_bboards
        sta zs + 1
        lda inifile
        bne +
        lda #<t_bbuilt
        sta zs
        lda #>t_bbuilt
        sta zs + 1
+       ldy #0
-       lda (zs), y
        sta bdir, x
        beq +
        inx
        iny
        bne -
+       lda inifile
        beq +
        ldx #0
        lda #<bdir
        ldy #>bdir
        jmp bline
+       ldx #1                  ; no file: the built-in ones, and why
        lda #<t_bnoini
        ldy #>t_bnoini
        jsr bline
        lda #<bdir
        ldy #>bdir
        jsr bmore
        lda ok_uci
        beq +
        ldx iniwhy
        lda bwhylo, x
        ldy bwhyhi, x
        jmp bmore
+       rts
bdir    !fill 40, 0              ; (the longest: "250 boards (stu.ini)")

; boot3_: stu.ovl (partst: 0 there, 1 not there, 2 another
; version's), then "Starting...", a second or a key
boot3_  ldx partst
        beq +
        dex
        txa
        asl
        tax
        lda bovl, x
        ldy bovl + 1, x
        ldx #3
        jsr bline
        lda #<t_bovl2
        ldy #>t_bovl2
        jsr bmore
        jmp ++
+       lda #<t_bovl
        ldy #>t_bovl
        jsr bline
++      ldx xst                 ; stu.xfr: 0 there, 1 not there,
        bne +                   ; 2 another version's, 3 the REU too small
        lda #<t_bxfr
        ldy #>t_bxfr
        jsr bline
        jmp bxdone
+       lda bxfrlo - 1, x
        pha
        lda bxfrhi - 1, x
        pha
        lda bxfrtag - 1, x
        tax
        pla
        tay
        pla
        jsr bline
        ldx xst
        cpx #2
        bne bxdone
        lda #<t_bxfr2
        ldy #>t_bxfr2
        jsr bmore
bxdone
++      !ifndef UPTEST {
        jsr modpre              ; the modules (modboot.asm)
        }
        lda #23
        ldx #LGREY
        jsr bcenter0
        !word t_bstart
        lda $a2                 ; a second (50 jiffies), or a key
        clc
        adc #50
        sta bwait
-       jsr GETIN
        bne +
        lda $a2
        cmp bwait
        bne -
+       rts
bwait   !byte 0
bovl    !word t_bnoovl, t_bovlv
bxfrlo  !byte <t_bnoxfr, <t_bxfrv, <t_bxfrs
bxfrhi  !byte >t_bnoxfr, >t_bxfrv, >t_bxfrs
bxfrtag !byte 2, 1, 2

; xpre: stu.xfr's parts into the REU's bank 1 (xok), a part at a
; time through $8000; xst says how it went
xpre    lda #1
        sta xst
        lda #0
        sta xok
        lda rb0                 ; 4 banks at least (bank 1: the transfers')
        cmp #2
        bcs +
        lda #3
        sta xst
        rts
+       jsr cdhome
        bcc +
        rts
+       lda #$02                ; OPEN_FILE, to read
        jsr dos
        lda #$01
        jsr addch
        lda #<s_xfr
        sta zs
        lda #>s_xfr
        sta zs + 1
        jsr addstr
        jsr dosok
        bcc +
        rts
+       lda #0
        sta xpn
xpnext  lda #<XPROT             ; 4K at a time through $8000: the core's
        sta dp                  ; two, then a protocol part each
        lda #>XPROT
        sta dp + 1
        lda #$10
        sta xpg
-       lda #$04                ; READ_DATA, 256
        jsr dos
        lda #0
        jsr addch
        lda #1
        jsr addch
        jsr udodp
        lda cnt
        ora cnt + 1
        beq xpshort
        dec xpg
        bne -
        lda xpn                 ; the core: this build's?
        bne +
        lda XPROT + 3
        cmp #<end_of_program
        bne xpother
        lda XPROT + 4
        cmp #>end_of_program
        bne xpother
+       lda xpn                 ; to bank 1: XPARTS + n * 4K
        asl
        asl
        asl
        asl
        clc
        adc #>XPARTS
        tay
        lda #$10
        sta xdlen + 1
        lda #$90
        ldx #>XPROT
        jsr xdmal
        inc xpn
        lda xpn
        cmp #XCHUNKS
        bne xpnext
        lda #1
        sta xok
        lda #0
        sta xst
        beq xpclose
xpother lda #2
        sta xst
xpshort
xpclose jsr fclose
        lda #$ff                ; (OVL no longer holds an overlay)
        sta ovcur
        jsr bgall
xpend   rts
xpn     !byte 0
xpg     !byte 0
xst     !byte 0                 ; stu.xfr: 0 in, 1 not there, 2
                                ; another version's, 3 the REU too small

; bline: on row bootrow, [tag X] (0 OK, 1 WARN, 2 --, 3 FAILED), then the
; text at A/Y; bootrow + 1
bline   stx btagn
        jsr bsroom
        pha
        tya
        pha
        lda bootrow
        sta prow
        lda #0
        sta pcolm
        lda #WHITE
        sta pcl
        lda #'['
        jsr bch
        ldx btagn               ; (putc changed X)
        lda btagc, x
        sta pcl
        txa
        asl
        tax
        lda btag, x
        ldy btag + 1, x
        jsr bprint
        lda #7
        sta pcolm
        lda #WHITE
        sta pcl
        lda #']'
        jsr bch
        lda #9
        sta pcolm
        lda btagn               ; (a -- line: light grey)
        cmp #2
        bne +
        lda #LGREY
        sta pcl
+       pla
        tay
        pla
        jsr bprint
        inc bootrow
        rts
; bmore: a line more under the text (light grey)
bmore   jsr bsroom
        pha
        lda bootrow
        sta prow
        lda #9
        sta pcolm
        lda #LGREY
        sta pcl
        pla
        jsr bprint
        inc bootrow
        rts
; bsroom: room for a line: past BLAST, the lines (rows 9 to BLAST) move up
; one and the last row is blank again, as a Linux boot does (the logo and
; "Starting..." stay). A and Y kept
BLAST   = 21
bsroom  ldx bootrow
        cpx #BLAST + 1
        bcc ++
        pha
        ldx #0                  ; (the top half first: the bottom half's
-       lda SCREEN + 10 * 40, x ; moves land where it reads)
        sta SCREEN + 9 * 40, x
        lda COLRAM + 10 * 40, x
        sta COLRAM + 9 * 40, x
        inx
        cpx #(BLAST - 9) * 40 / 2
        bne -
        ldx #0
-       lda SCREEN + 10 * 40 + 240, x
        sta SCREEN + 9 * 40 + 240, x
        lda COLRAM + 10 * 40 + 240, x
        sta COLRAM + 9 * 40 + 240, x
        inx
        cpx #(BLAST - 9) * 40 / 2
        bne -
        ldx #39
        lda #' '
-       sta SCREEN + BLAST * 40, x
        dex
        bpl -
        dec bootrow
        pla
++      rts
; bch: the ASCII character A at prow/pcolm
bch     jsr asc2scr
        jmp putc
; bprint: the text at A/Y at prow/pcolm, color pcl
bprint  sta dp
        sty dp + 1
        lda #0
        sta prev
        jmp prints
; bcenter0: row A, color X, the text whose address follows the jsr,
; centered
bcenter0
        sta prow
        stx pcl
        pla                     ; (the address after the jsr)
        sta zs
        pla
        sta zs + 1
        ldy #1
        lda (zs), y
        sta dp
        iny
        lda (zs), y
        sta dp + 1
        lda zs                  ; back past the address
        clc
        adc #2
        tax
        lda zs + 1
        adc #0
        pha
        txa
        pha
        ldy #0
-       lda (dp), y
        beq +
        iny
        bne -
+       sty pcolm
        lda #40
        sec
        sbc pcolm
        lsr
        sta pcolm
        lda #0
        sta prev
        jmp prints
btagn   !byte 0
btag    !word t_tok, t_twarn, t_tno, t_tfail
btagc   !byte GREEN, YELLOW, DGREY, RED

; ------------------------------------------------------------------ the logo
; blogo: "STU" and the version (t_ver, "v0.4") in big letters, rows 1-4,
; centered: each letter of StrikeTerm's font twice the size, its 8x8
; pixels as 4x4 cells of quarter blocks (a dot takes 2 columns, tucked
; in between its neighbors)
blogo   ldx #0                  ; the version's width
        ldy #0
-       lda t_ver, y
        beq ++
        cmp #'.'
        bne +
        dex
        dex
+       inx
        inx
        inx
        inx
        iny
        bne -
++      txa                     ; STU 12, a gap of 2, the version
        clc
        adc #14
        sta bw
        lda #40
        sec
        sbc bw
        lsr
        sta blx
        sta bstu
        lda #'S'
        ldx #WHITE
        jsr bigch
        lda #'T'
        ldx #WHITE
        jsr bigch
        lda #'U'
        ldx #YELLOW
        jsr bigch
        inc blx
        inc blx
        ldy #0
-       sty biy
        lda t_ver, y
        beq ++
        cmp #'.'
        bne +
        dec blx                  ; the dot: a column back, 2 on
        ldx #LGREY
        jsr bigch
        dec blx
        jmp +++
+       ldx #LGREY
        jsr bigch
+++     ldy biy
        iny
        bne -
++
bsvcp   ldy #0                  ; the saver's copy of the big STU (svstu)
        ldx bstu
-       lda SCREEN + 40, x
        sta svstu, y
        lda SCREEN + 80, x
        sta svstu + 12, y
        lda SCREEN + 120, x
        sta svstu + 24, y
        lda SCREEN + 160, x
        sta svstu + 36, y
        inx
        iny
        cpy #12
        bne -
        rts
bstu    !byte 0
biy     !byte 0
blx      !byte 0

; bigch: the ASCII character A in big letters at column blx (rows 1-4),
; color X; blx + 4
bigch   stx pcl
        jsr asc2scr             ; its glyph in StrikeTerm's font (under the
        sta dp                  ; KERNAL ROM: read with it out)
        lda #0
        sta dp + 1
        ldx #3
-       asl dp
        rol dp + 1
        dex
        bne -
        lda dp + 1
        clc
        adc #>FONT_UI
        sta dp + 1
        sei
        lda #$35
        sta $01
        ldy #7
-       lda (dp), y
        sta bglyph, y
        dey
        bpl -
        lda #$36
        sta $01
        cli
        lda #1
        sta prow
        ldy #0                  ; two pixel rows a cell row
--      sty blgy
        lda blx
        sta pcolm
        lda bglyph, y
        sta br0
        lda bglyph + 1, y
        sta br1
        lda #4
        sta bcx
-       lda #0                  ; the cell: top left, top right, bottom
        asl br0                 ; left, bottom right
        rol
        asl br0
        rol
        asl br1
        rol
        asl br1
        rol
        tax
        lda bquad, x
        cmp #$20
        beq +
        jsr putc
        jmp ++
+       inc pcolm
++      dec bcx
        bne -
        inc prow
        ldy blgy
        iny
        iny
        cpy #8
        bne --
        lda blx
        clc
        adc #4
        sta blx
        rts
bglyph  !fill 8, 0
blgy     !byte 0
br0     !byte 0
br1     !byte 0
bcx     !byte 0
; the quarter blocks: index TL TR BL BR (8 4 2 1), StrikeTerm's font
bquad   !byte $20, $6c, $7b, $62, $7c, $e1, $ff, $fe
        !byte $7e, $7f, $61, $fc, $e2, $fb, $ec, $a0

; hwident: the Ultimate's name (CONTROL GET_HWINFO 0, firmware 3.15 on),
; or a name from what was found: hwname, ASCII, 0-terminated
hwident ldx #4
        lda #$28                ; GET_HWINFO
        jsr cmd3
        lda #0
        jsr addch
        jsr udo
        jsr statcode
        bne hwguess
        ldx cnt                 ; the answer: cnt bytes in RXBUF
        beq hwguess
        cpx #23
        bcc +
        ldx #23
+       lda #0
        sta hwname, x
-       dex
        bmi +
        lda RXBUF, x
        cmp #$20                ; (control characters: spaces)
        bcs ++
        lda #$20
++      sta hwname, x
        jmp -
+       rts
hwguess ldy #0                  ; older firmware: turbo means a U64 or C64U
        lda ok_turbo
        beq +
        ldy #t_hwu64 - t_hwcart
+       ldx #0
-       lda t_hwcart, y
        sta hwname, x
        beq +
        iny
        inx
        bne -
+       rts
t_hwcart !raw "Ultimate cartridge", 0
t_hwu64 !raw "Ultimate 64 or C64U", 0


; its texts
t_bby   !raw "by Chris Kewl", 0
!source "date.asm"              ; (t_date: written by tools/build.sh)
t_tok   !raw "  OK  ", 0
t_twarn !raw " WARN ", 0
t_tno   !raw "  --  ", 0
t_tfail !raw "FAILED", 0
t_bci   !raw "Command interface", 0
t_bcioff !raw "Command interface: off", 0
t_bcfg1 !raw "Turn it on in the Ultimate", 0
t_bcfg2 !raw "menu (F2), then press a key.", 0
t_bnonet !raw "Network: not connected", 0
t_bnet1 !raw "Set it up in the Ultimate menu", 0
t_bnet2 !raw "(F2), then press a key.", 0
t_bturbo !raw "Turbo registers", 0
t_bnoturbo !raw "No turbo: Standard view", 0
t_breu  !raw "REU: ", 0
t_bmb   !raw " MB", 0
t_bkb   !raw " KB", 0
t_bnoreu !raw "No REU", 0
t_breu1 !raw "Turn it on in the Ultimate", 0
t_bagain !raw "Press Any Key to Check Again", 0
t_bfolder !raw "Folder: ", 0
t_bboards !raw " boards (boardlist.ini)", 0
t_bbuilt !raw " built-in boards", 0
t_bnoini !raw "No boardlist.ini, so:", 0
t_bovl  !raw "Help, About (stu.ovl)", 0
t_bnoovl !raw "No stu.ovl:", 0
t_bovlv !raw "stu.ovl: other version,", 0
t_bovl2 !raw "no Help or About", 0
t_bxfr  !raw "Transfers (stu.xfr)", 0
t_bnoxfr !raw "No transfers (stu.xfr)", 0
t_bxfrv !raw "stu.xfr: other version,", 0
t_bxfr2 !raw "no transfers", 0
t_bxfrs !raw "No transfers (the REU's too small)", 0
s_xfr   !raw "stu.xfr", 0
t_bstart !raw "Starting...", 0
bwhylo  !byte <t_why0, <t_why1, <t_why2
bwhyhi  !byte >t_why0, >t_why1, >t_why2
t_why0  !raw "(its folder wasn't found)", 0
t_why1  !raw "(the file isn't there)", 0
t_why2  !raw "(it has no [board] in it)", 0
!source "modboot.asm"

; fonts (start-up only, so here)
fonts   lda #$31                ; character ROM at $d000 (I/O off; BASIC
                                ; out too: this runs at BOOTRUN, $b000)
        sta $01
        ldx #0
-       !for i, 0, 15 {
        lda $d000 + i * 256, x
        sta FONT_UP + i * 256, x
        }
        inx
        bne -
-       !for i, 0, 7 {
        lda $d800 + i * 256, x
        sta FONT_UI + i * 256, x
        }
        inx
        bne -
        ldy #0                  ; patches: from the uppercase set
-       lda patch_src, y
        beq +
        jsr patchone
        iny
        bne -
+       lda #$36                ; (BASIC stays out)
        sta $01
        rts

; cfflow, cfnoc (config.asm's reading of stu.ini, only at start-up,
; out of room there):
; flowcontrol= rtscts / none, nocarrier= hide / show
cfflow  lda #'n'
        ldx #cfmflow - cfcur
        bne +
cfnoc   lda #'s'
        ldx #cfmnoc - cfcur
+       ldy #0
        cmp cval1
        bne +
        iny
+       tya
        sta cfcur, x
        rts
; cfbars: bargap= none / half / full, barstart= show / hide: by the value
cfbars  ldy #0
        lda cval1
        cmp #'n'
        beq ++
        iny
        iny
        cmp #'f'
        beq ++
        dey
        cmp #'h'
        bne +
        lda cval2
        cmp #'a'
        bne +++
++      sty cfgap
        rts
+       dey
+++     sty cfbst
        rts
