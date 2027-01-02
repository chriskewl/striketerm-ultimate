; StrikeTerm Ultimate - the start-up screen: run at BOOTRUN ($b000, the top
; of ANSI's bitmap, not in use yet), copied there by ansiinit; once the
; board list shows it isn't needed again
; by Chris Kewl

; ------------------------------------------------------------------ start-up
; the start-up screen (GUI Standard, The pre-loader): the loader drew it and
; its first lines (loader.asm); the rest go under them. boot0_ takes it over,
; boot2_ the boards, boot3_ the files, the speed, Starting, a second (2 after
; a WARN) and the board list
boot0_  ldx #0                  ; the screen to $c000, still showing at $0400
-       lda $0400, x
        sta SCREEN, x
        lda $0500, x
        sta SCREEN + $100, x
        lda $0600, x
        sta SCREEN + $200, x
        lda $06e8, x
        sta SCREEN + $2e8, x
        inx
        bne -
        lda BHROW
        sta bootrow
        lda BHWARN
        sta bwarn
        lda HAND                ; (without the loader: a blank screen)
        cmp #'S'
        beq +
        lda #6
        sta bootrow
        ldx #0
        stx bwarn
-       lda #32
        sta SCREEN, x
        sta SCREEN + $100, x
        sta SCREEN + $200, x
        sta SCREEN + $2e8, x
        inx
        bne -
+       lda $dd02               ; VIC bank 3, capitals and graphics
        ora #$03
        sta $dd02
-       lda $d011               ; (between two frames)
        bpl -
        lda #D018_TERM
        sta $d018
        lda $dd00
        and #$fc
        sta $dd00
        lda #$c0                ; the KERNAL's screen is at $c000: its line
        sta $0288               ; links (no line joined to the next)
        lda #<SCREEN
        sta dp
        lda #>SCREEN
        sta dp + 1
        ldx #0
-       lda dp + 1
        ora #$80
        sta $d9, x
        lda dp
        clc
        adc #40
        sta dp
        bcc +
        inc dp + 1
+       inx
        cpx #25
        bne -
        lda #1
        sta $cc
        lda #0
        sta $d3
        sta $d6
        ldx #SVSTUW - 1         ; the logo block, for the saver
-       !for i, 0, 4 {
        lda SCREEN + i * 40, x
        sta svbc + i * SVSTUW, x
        lda COLRAM + i * 40, x
        sta svbk + i * SVSTUW, x
        }
        dex
        bmi +
        jmp -
+       rts

; bootset: the settings: /Flash/saves/stu.ini. None there (a new machine, or
; an Ultimate's update erased it): the defaults, and saving.asm asks about
; the folder's (bootsv)
bootset jsr cfdgap
        lda ok_dos
        beq +
        lda #<s_fini
        ldx #>s_fini
        jsr iniread
        lda #0                  ; (1 if it's there)
        rol
        eor #1
        sta bsrc
        lda #<s_ini
        sta inifn
        lda #>s_ini
        sta inifn + 1
+       rts
bsrc    !byte 0
s_fini  !raw "/Flash/saves/stu.ini", 0
; bsets: their line
bsets   lda ok_dos
        beq +
        ldx #1
        lda #<t_bsnew
        ldy #>t_bsnew
        pha
        lda cfnew
        beq ++
        pla
        jmp bline
++      pla
        ldx bsrc
        beq +
        lda ok_uci              ; (a disk drive's: there's one place)
        bne +
        inx
+       lda bslo, x
        ldy bshi, x
        ldx #0
        jmp bline
+       rts
bslo    !byte <t_bs0, <t_bs2, <t_bs3
bshi    !byte >t_bs0, >t_bs2, >t_bs3
t_bs0   !raw "SETTINGS: DEFAULTS", 0
t_bs2   !raw "SETTINGS: /FLASH/SAVES", 0
t_bs3   !raw "SETTINGS: THIS DISK", 0
t_bsnew !raw "NEWER SETTINGS FILE: DEFAULTS", 0

; boot2_: the boards: how many, from where
boot2_
        !ifndef UPTEST {        ; (uptest.sh puts it there)
        lda #$90                ; (the logo block into the REU)
        jsr svstud
        }
        lda nboards
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        lda inifile
        beq +
        ldx #0
        lda #<t_bboards
        ldy #>t_bboards
        jsr bline
        jsr bnum
        lda #<t_bbn
        ldy #>t_bbn
        jsr bprint
        jmp bsovl
+       ldx iniwhy              ; no file: why, and the built-in ones
        lda bwhylo, x
        ldy bwhyhi, x
        ldx #1
        jsr bline
        lda #<t_bbuilt
        ldy #>t_bbuilt
        jsr bmore
bsovl   jsr bsets
blovl   lda #<t_blovl           ; the next: at work
        ldy #>t_blovl
bload   ldx #2
        jsr bline
        dec bootrow             ; (its line is written over when it's in)
        rts
bnum    lda #<numtxt
        ldy #>numtxt
        jmp bprint

; boot3_: stu.ovl (partst: 0 there, 1 not there, 2 another
; version's), then "Starting...", a second or a key
bovlln  ldx partst
        bne ++
        stx $07f0               ; (X 0: no crash yet: AGAIN, crash.asm)
        lda #<brkh              ; the crash screen's there now: a BRK goes to
        sta $0316               ; it (stu.asm), and RESTORE does nothing
        lda #>brkh
        sta $0317
        lda #<cvnmi
        sta $0318
        lda #>cvnmi
        sta $0319
        bne +
++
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
++      lda #<t_blxfr
        ldy #>t_blxfr
        jmp bload

boot3_  ldx xst                 ; stu.xfr: 0 there, 1 not there,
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
        jsr bcpu
        !if NOCHECK = 0 {       ; the parts come back from the REU? If they
        lda #OVLP2 + 1          ; don't, it ends here, with why (no box: the
        jsr partload            ; font's the C64's own)
        bcc +
        ldx #3
        lda partreu             ; (the file's missing, or another version's:
        beq ++                  ; said above)
        lda #<t_bbad
        ldy #>t_bbad
        bne +++
++      lda #<t_bbad2
        ldy #>t_bbad2
+++     jsr bline
        lda #<t_bhalt
        ldy #>t_bhalt
        jsr bmore
        lda #0
        sta $c6
-       jsr GETIN
        beq -
        jmp qgo
+       lda #19                 ; the SIDs, a line each (sysprop.asm)
        jsr partload
        bcs +
        jsr OVL + 5
+
        }
        ldx #0
        lda #<t_bstart
        ldy #>t_bstart
        jsr bline
        lda #60                 ; a second, 2 after a WARN
        ldx bwarn
        beq +
        lda #120
+       clc
        adc $a2
-       cmp $a2
        bne -
        rts
bwarn   !byte 0

; bcpu: "CPU: 64 MHZ", measured: loops of 1280 cycles while the screen's
; beam goes 64 lines down (1 MHz: 3, 48: 145 or so, 64: 185 or so). An
; Ultimate holds its turbo back for its first 2.6 seconds: up to 3.5
; seconds from the start for it to come (the loader set the clock to 0)
bcpu    lda ok_turbo
        beq bcstd
-       jsr bspeed
        cpy #20
        bcs +
        lda $a1
        bne bcstd
        lda $a2
        cmp #210
        bcc -
bcstd   ldx #1
        lda #<t_bcpu1
        ldy #>t_bcpu1
        jmp bline
+       ldx #0
        lda #<t_bcpu64
        cpy #165
        ldy #>t_bcpu64
        bcs +
        lda #<t_bcpu48
        ldy #>t_bcpu48
+       jmp bline
bspeed  sei
        ldy #0
        lda #$40
-       cmp $d012
        bne -
--      ldx #0
-       dex
        bne -
        iny
        lda $d012
        cmp #$80
        bcc --
        cli
        rts
bovl    !word t_bnoovl, t_bovlv
bxfrlo  !byte <t_bnoxfr, <t_bxfrv, <t_bxfrs
bxfrhi  !byte >t_bnoxfr, >t_bxfrv, >t_bxfrs
bxfrtag !byte 1, 1, 1

; partpre: stu.ovl's parts into the REU (partreu), so nothing is read from it
; again; partst says how it went: 0 in, 1 not there, 2 another version's. A
; file can come in short (WORKAROUND W4): read again, 3 times
partpre lda #1
        sta partst
        lda #0
        sta partreu
        !if NOCHECK = 0 {
        !ifdef UPTEST {         ; (its REU has the parts already)
        sta partst
        inc partreu
        rts
        }
        lda #3
        sta ptry
pagain  lda #$ff
        sta ovcur
        lda ok_dos
        beq pnone
        jsr cdhome
        bcs pnone
        lda #<s_ovl
        ldx #>s_ovl
        jsr bopen
        bcs pnone
        lda #0
        sta partw
-       lda #<OVL               ; a part: to OVL
        sta dp
        lda #>OVL
        sta dp + 1
        lda #OVLPG
        jsr brd
        bcs pshort
        lda partw               ; the first: this build's?
        bne ++
        lda PARTID
        cmp #<BSTAMP
        bne pother
        lda PARTID + 1
        cmp #>BSTAMP
        bne pother
++
pagst   lda #$90                ; into the REU, and looked at there: an
        jsr partdma             ; Ultimate II+ turns its REU off for a moment
        lda #$93                ; after a start (WORKAROUND W1, #1329)
        jsr partdma
        lda $df00
        and #$20
        bne pagst
        jsr bspin
        inc partw
        lda partw
        cmp #OVLPARTS
        bne -
        lda #0
        sta partst
        lda #OVLPARTS - 1 + 3   ; (the last part is at OVL now)
        sta ovcur
        inc partreu
pclose  jsr fclose
        jsr bgall
        }
pnone   rts
        !if NOCHECK = 0 {
pother  lda #2                  ; another version's
        sta partst
        bne pclose
pshort  jsr fclose
        dec ptry
        bne pagain
        jmp bgall
ptry    !byte 0
s_ovl   !raw "stu.ovl", 0
; bopen: OPEN_FILE, to read, A/X in this folder: carry set if it isn't there
bopen   sta zs
        stx zs + 1
        lda #$02
        jsr dos
        lda #$01
        jsr addch
        jsr addstr
        jmp dosok
; brd: A pages from the file to (dp); carry set: it ended before
brd     sta brdn
-       lda #$04                ; READ_DATA, 256
        jsr dos
        lda #0
        jsr addch
        lda #1
        jsr addch
        jsr udodp
        lda cnt
        ora cnt + 1
        beq +
        dec brdn
        bne -
        clc
        rts
+       sec
        rts
brdn    !byte 0
        }
partst  !byte 0

; xpre: stu.xfr's parts into the REU's bank 1 (xok), a part at a
; time through $8000; xst says how it went
xpre    lda #1
        sta xst
        lda #0
        sta xok
        lda rph                 ; 4 banks at least (bank 1: the transfers')
        cmp #2
        bcs +
        lda #3
        sta xst
        rts
+       jsr cdhome
        bcc +
        rts
+       lda #3
        sta ptry
xpagain lda #<s_xfr
        ldx #>s_xfr
        jsr bopen
        bcc +
        rts
+       lda #0
        sta xpn
xpnext  jsr bspin
        lda #<XPROT             ; 4K at a time through $8000: the core's
        sta dp                  ; two, then a protocol part each
        lda #>XPROT
        sta dp + 1
        lda #$10
        jsr brd
        bcs xpshort
        lda xpn                 ; the core: this build's?
        bne +
        lda XPROT + 3
        cmp #<BSTAMP
        bne xpother
        lda XPROT + 4
        cmp #>BSTAMP
        bne xpother
+
-       lda xpn                 ; to the REU (xfer.asm says where)
        jsr xpwhere
        lda #$90
        ldx #>XPROT
        jsr xdma6
        lda xpn                 ; (there? as partpre's)
        jsr xpwhere
        lda #$93
        ldx #>XPROT
        jsr xdma6
        lda $df00
        and #$20
        bne -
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
xpshort jsr fclose
        dec ptry
        bne xpagain
        beq xpcl2
xpclose jsr fclose
xpcl2
        lda #$ff                ; (OVL no longer holds an overlay)
        sta ovcur
        jsr bgall
xpend   rts
xpn     !byte 0
xst     !byte 0                 ; stu.xfr: 0 in, 1 not there, 2
                                ; another version's, 3 the REU too small

; bline: on row bootrow, [tag X] (0 OK, 1 WARN, 2 none, 3 FAILED), then
; the text at A/Y; bootrow + 1
bline   sta btx
        sty btx + 1
        stx bsx
        jsr blclr               ; (what was there: gone)
        ldx bsx
        cpx #1
        bne +
        stx bwarn
+       jsr bsroom
        lda t_btagc, x
        pha
        txa
        asl
        asl
        asl
        tax
        lda #0
        sta pcolm
        lda #WHITE
        sta pcl
        lda #'['
        jsr bch
        pla
        sta pcl
-       lda t_btag, x
        jsr bch
        inx
        lda pcolm
        cmp #7
        bne -
        lda #WHITE
        sta pcl
        lda #']'
        jsr bch
        bne blrest
; bmore: a line more under the text (light grey)
bmore   sta btx
        sty btx + 1
        jsr bsroom
        lda #LGREY
        sta pcl
blrest  lda #9
        sta pcolm
        lda btx
        ldy btx + 1
        jsr bprint
        inc bootrow
        rts
; bsroom: prow a row for a line: past BLAST, the lines (rows 6 to BLAST)
; move up one, as a Linux boot does (the logo stays). X kept
BLAST   = 23
bsroom  stx bsx
        lda bootrow
        cmp #BLAST + 1
        bcc ++
        dec bootrow
        lda #6
        sta prow
--      jsr browp
        ldy #40
        ldx #40
-       lda (dp), y             ; (the row under it, a cell at a time)
        sty bch2 + 1
        pha
        tya
        sec
        sbc #40
        tay
        pla
        sta (dp), y
        lda dp + 1
        pha
        eor #>(SCREEN XOR COLRAM)
        sta dp + 1
        tya
        clc
        adc #40
        tay
        lda (dp), y
        pha
        tya
        sec
        sbc #40
        tay
        pla
        sta (dp), y
        pla
        sta dp + 1
bch2    ldy #0
        iny
        dex
        bne -
        inc prow
        lda prow
        cmp #BLAST
        bne --
        jsr browp
        ldy #39
        lda #' '
-       sta (dp), y
        dey
        bpl -
++      lda bootrow
        sta prow
        ldx bsx
        rts
bsx     !byte 0
blclr   lda bootrow
        cmp #BLAST + 1
        bcs +
        sta prow
        jsr browp
        ldy #39
        lda #' '
-       sta (dp), y
        dey
        bpl -
+       rts
; bspin: the step at work, in its brackets: | / - \
bspin   lda bootrow
        sta prow
        jsr browp
        inc bspn
        lda bspn
        and #3
        tax
        lda t_bspin, x
        ldy #4
        sta (dp), y
        rts
bspn    !byte 0
t_bspin !byte $5d, $4e, $40, $4d
; browp: dp = row prow
browp   ldy prow
        lda #<SCREEN
        sta dp
        lda #>SCREEN
        sta dp + 1
-       dey
        bmi +
        lda dp
        clc
        adc #40
        sta dp
        bcc -
        inc dp + 1
        bne -
+       rts
; bprint: the text at A/Y, from pcolm on
bprint  sta bpt + 1
        sty bpt + 2
        ldx #0
bpt     lda $ffff, x
        beq +
        jsr bch
        inx
        bne bpt
+       rts
; bch: the ASCII character A at prow/pcolm, color pcl, as a capital
; (the C64's own font: codes 1-26); X kept
bch     cmp #'_'
        bne +
        lda #$64
        bne ++
+       cmp #$40
        bcc ++
        and #$1f
++      pha
        jsr browp
        ldy pcolm
        pla
        cpy #40
        bcs +
        sta (dp), y
        lda dp + 1
        eor #>(SCREEN XOR COLRAM)
        sta dp + 1
        lda pcl
        sta (dp), y
        inc pcolm
+       rts
btx     !word 0
t_btagc !byte LGREEN, YELLOW, LGREY, RED
t_btag  !raw "  OK    "
        !raw " WARN   "
        !raw "        "
        !raw "FAILED  "

; hwident: the Ultimate's name (CONTROL GET_HWINFO 0, firmware 3.15 on),
; or a name from what was found: hwname, ASCII, 0-terminated
hwident lda ok_uci
        beq hwguess
        ldx #4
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
t_bboards !raw "BOARDLIST.INI: ", 0
t_bbn   !raw " BOARDS", 0
t_bbuilt !raw "THE BUILT-IN BOARDS INSTEAD", 0
t_bovl  !raw "LOADED STU.OVL (HELP, PAGES)", 0
t_blovl !raw "LOADING STU.OVL (HELP, PAGES)", 0
t_blxfr !raw "LOADING STU.XFR (TRANSFERS)", 0
t_bnoovl !raw "STU.OVL NOT FOUND", 0
t_bovlv !raw "STU.OVL IS ANOTHER VERSION'S", 0
t_bovl2 !raw "COPY ALL THE FILES AGAIN", 0
t_bxfr  !raw "LOADED STU.XFR (TRANSFERS)", 0
t_bnoxfr !raw "NO STU.XFR: NO TRANSFERS", 0
t_bxfrv !raw "STU.XFR IS ANOTHER VERSION'S", 0
t_bxfr2 !raw "NO TRANSFERS", 0
t_bxfrs !raw "NO TRANSFERS: REU TOO SMALL", 0
s_xfr   !raw "stu.xfr", 0
t_bcpu1 !raw "CPU: 1 MHZ, STANDARD VIEW", 0
t_bcpu48 !raw "CPU: 48 MHZ", 0
t_bcpu64 !raw "CPU: 64 MHZ", 0
t_bstart !raw "STARTING...", 0
t_bbad  !raw "THE REU ISN'T WORKING", 0
t_bbad2 !raw "CAN'T RUN WITHOUT STU.OVL", 0
t_bhalt !raw "PRESS ANY KEY TO RESET", 0
bwhylo  !byte <t_why0, <t_why1, <t_why2
bwhyhi  !byte >t_why0, >t_why1, >t_why2
t_why0  !raw "STU'S FOLDER NOT FOUND", 0
t_why1  !raw "NO BOARDLIST.INI", 0
t_why2  !raw "NO BOARDS IN BOARDLIST.INI", 0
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
        jsr ckpatch             ; (the shared font's own)
        ldx #7                  ; (a list's ball, and it reversed: where the
-       lda ckball, x           ; lines' reversed ones would be)
        sta FONT_UI + $c0 * 8, x
        eor #$ff
        sta FONT_UI + $dd * 8, x
        dex
        bpl -
        lda #$36                ; (BASIC stays out)
        sta $01
        rts
ckball  !byte $00, $3c, $7e, $7e, $7e, $7e, $3c, $00
