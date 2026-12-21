; StrikeTerm Ultimate - VT102 (the board type for UNIX servers): what a DEC
; VT102 adds to the ANSI terminal (ansi.asm): scroll regions, lines and
; characters put in and taken out, the cursor keys' two modes, DEL for
; the DEL key, ESC D / E / M / 7 / 8 / c, the terminal's answer to ESC[c,
; and DEC's line drawing (ESC ( 0). Run under the KERNAL (VTKEEP, copied
; there at start-up): vtcall switches the KERNAL out, no interrupts, and
; back; each entry is 3 bytes on from the last (VT_*).
; by Chris Kewl

        jmp vtesc               ; VT_ESC: ESC and the byte A after it
        jmp vtcsi               ; VT_CSI: ESC [ ... A (carry set: done)
        jmp vtlf                ; VT_LF: a line feed (and the wrap's)
        jmp vtkey               ; VT_KEY: key A (carry set: sent)
        jmp vtgfx               ; VT_GFX: character A in DEC's line drawing
        jmp vtreset             ; VT_RESET: a new session
        jmp vakey               ; VT_AKEY: an ANSI board's key (ansi.asm's
                                ; akey: here for the room)
        jmp vpet                ; VT_PET: byte A from a C64 80 board
        jmp svpclk              ; VT_CLK: the Clock saver's box (svclock.asm,
                                ; here for the room)

; ------------------------------------------------------------------ the state
vtop    !byte 0                 ; the scroll region: rows vtop-vbot
vbot    !byte 24
vckm    !byte 0                 ; 1: the cursor keys send ESC O x
vtn     !byte 0
vtr     !byte 0
vtd     !byte 0
vts     !byte 0
vtc     !byte 0
vtbuf   !fill 8, 0

vtreset lda #1                  ; (C64 80: lowercase, as C64 boards
        sta c8case               ; start)
        lda #0
        sta c8esc
        sta vtop
        sta vckm
        sta vgfx
        lda #24
        sta vbot
        lda #<vtrti             ; (RESTORE while the KERNAL is out: back)
        sta $fffa
        lda #>vtrti
        sta $fffb
        rts
vtrti   rti

; ------------------------------------------------------------------ ESC x
vtesc   cmp #'D'                ; IND: down a line, scrolling in the region
        bne +
        jmp vtlf
+       cmp #'E'                ; NEL: the next line's start
        bne +
        lda #0
        sta acol
        sta awrap
        jmp vtlf
+       cmp #'M'                ; RI: up a line, scrolling down at the top
        bne +
        lda #0
        sta awrap
        lda arow
        cmp vtop
        bne ++
        lda #1
        sta vtn
        lda vtop
        jmp vtdown
++      lda arow
        beq vt9
        dec arow
vt9     rts
+       cmp #'7'                ; DECSC / DECRC: the cursor kept and back
        bne +
        lda acol
        sta asavc
        lda arow
        sta asavr
        rts
+       cmp #'8'
        bne +
        lda asavc
        sta acol
        lda asavr
        sta arow
        lda #0
        sta awrap
        rts
+       cmp #'Z'                ; DECID: as ESC[c
        bne +
        jmp vtda
+       cmp #'c'                ; RIS: everything as new
        bne vt9
        jsr vtreset
        lda #0
        sta acol
        sta arow
        sta awrap
        sta anp
        sta apar
        lda #1
        sta acount
        jsr asgr
        jmp aclear

; ------------------------------------------------------------------ ESC [ x
vtcsi   cmp #'r'                ; DECSTBM: the scroll region (from 1)
        bne +
        lda apar
        beq ++
        sec
        sbc #1
++      sta vtr
        lda apar + 1
        beq ++
        cmp #26
        bcc +++
++      lda #25
+++     sec
        sbc #1
        cmp vtr
        beq vtok                ; (one row, or upside down: not taken)
        bcc vtok
        sta vbot
        lda vtr
        sta vtop
        lda #0                  ; the cursor home
        sta acol
        sta arow
        sta awrap
vtok    sec
        rts
+       cmp #'L'                ; IL: lines put in at the cursor's
        bne +
        jsr vtcnt
        lda arow
        jsr vtinreg
        bcs vtok
        jsr vtdown
        jmp vtcr
+       cmp #'M'                ; DL: lines taken out at the cursor's
        bne +
        jsr vtcnt
        lda arow
        jsr vtinreg
        bcs vtok
        jsr vtup
        jmp vtcr
+       cmp #'S'                ; SU / SD: the region up / down
        bne +
        jsr vtcnt
        lda vtop
        jsr vtup
        sec
        rts
+       cmp #'T'
        bne +
        jsr vtcnt
        lda vtop
        jsr vtdown
        sec
        rts
+       cmp #'@'                ; ICH: spaces put in at the cursor
        bne +
        jsr vtcnt
        jmp vtich
+       cmp #'P'                ; DCH: characters taken out
        bne +
        jsr vtcnt
        jmp vtdch
+       cmp #'X'                ; ECH: characters made spaces
        bne +
        jsr vtcnt
        lda acol
        tax
        clc
        adc vtn
        sec
        sbc #1
        cmp #80
        bcc ++
        lda #79
++      tay
        jsr aerase
        sec
        rts
+       cmp #'c'                ; DA: what the terminal is
        bne +
        jmp vtda
+       cmp #'d'                ; VPA: the row
        bne +
        jsr vtcnt
        sec
        sbc #1
        cmp #25
        bcc ++
        lda #24
++      sta arow
        lda #0
        sta awrap
        sec
        rts
+       cmp #'G'                ; CHA: the column
        beq ++
        cmp #'`'
        bne +
++      jsr vtcnt
        sec
        sbc #1
        cmp #80
        bcc ++
        lda #79
++      sta acol
        lda #0
        sta awrap
        sec
        rts
+       cmp #'E'                ; CNL / CPL: lines down / up, to the start
        bne +
        jsr vtcnt
        clc
        adc arow
        cmp #25
        bcc ++
        lda #24
++      sta arow
        jmp vtcr
+       cmp #'F'
        bne +
        jsr vtcnt
        sta vtn
        lda arow
        sec
        sbc vtn
        bcs ++
        lda #0
++      sta arow
        jmp vtcr
+       cmp #'Z'                ; CBT: back a tab stop
        bne +
        lda acol
        beq ++
        sec
        sbc #1
        and #$f8
        sta acol
++      lda #0
        sta awrap
        sec
        rts
+       cmp #'h'                ; private modes: ?1 the cursor keys (the
        beq +                   ; rest, ?25 and the like, to ansi.asm)
        cmp #'l'
        bne vtno
+       ldx apriv
        beq vtno
        ldx apar
        cpx #1
        bne vtno
        ldx #0
        cmp #'l'
        beq +
        inx
+       stx vckm
        sec
        rts
vtno    cmp #'g'                ; tab stops, lights: nothing to do
        beq vtok2
        cmp #'q'
        beq vtok2
        clc                     ; the rest: ansi.asm's
        rts
vtok2   sec
        rts

; vtcr: the start of the row; done
vtcr    lda #0
        sta acol
        sta awrap
        sec
        rts

; vtcnt: the first number, at least 1, in A and vtn
vtcnt   lda apar
        bne +
        lda #1
+       sta vtn
        rts

; vtinreg: carry clear when row A is in the scroll region
vtinreg cmp vtop
        bcc +
        cmp vbot
        beq ++
        bcs +
++      clc
        rts
+       sec
        rts

; vtda: ESC [ ? 6 c, "a VT102"
vtda    ldx #0
-       lda vtdat, x
        sta TXB, x
        inx
        cpx #5
        bne -
        stx txn
        jsr netsendb
        sec
        rts
vtdat   !byte $1b, '[', '?', '6', 'c'

; ------------------------------------------------------------------ the line feed
vtlf    lda #0
        sta awrap
        lda arow
        cmp vbot
        beq +                   ; the region's last row: it scrolls
        cmp #24
        bcs ++
        inc arow
++      rts
+       lda vtop                ; the whole screen: as ANSI's (scrollback)
        bne +
        lda vbot
        cmp #24
        bne +
        jmp ascroll
+       lda #1
        sta vtn
        lda vtop
        ; (on into vtup)

; ------------------------------------------------------------------ the region
; vtup: rows A to vbot up vtn rows (taken out at A), empty ones at the
; bottom; vtdown: down, empty ones put in at A
vtup    sta vts
        lda vbot
        sec
        sbc vts
        clc
        adc #1
        cmp vtn
        bcs +
        sta vtn                 ; (no more than there are)
+       lda vts
        sta vtd                 ; row vtd from vtd + vtn, to vbot - vtn
-       lda vtd
        clc
        adc vtn
        cmp vbot
        beq +
        bcs ++
+       tax
        ldy vtd
        jsr vtrow
        inc vtd
        bne -
++      ldx vtd                 ; the rest empty
-       cpx vbot
        beq +
        bcs ++
+       stx vtc
        jsr aclrrow
        ldx vtc
        inx
        bne -
++      jmp bgall

vtdown  sta vts
        lda vbot
        sec
        sbc vts
        clc
        adc #1
        cmp vtn
        bcs +
        sta vtn
+       lda vbot                ; row vtd from vtd - vtn, down to vts + vtn
        sta vtd
-       lda vtd
        sec
        sbc vtn
        bcc ++
        cmp vts
        bcc ++
        tax
        ldy vtd
        jsr vtrow
        dec vtd
        jmp -
++      ldx vts                 ; vtn empty ones from vts
        lda vts
        clc
        adc vtn
        sta vtc
-       cpx vtc
        bcs +
        stx vtr
        jsr aclrrow
        ldx vtr
        inx
        bne -
+       jmp bgall

; vtrow: row X's bitmap, colors and papers to row Y
vtrow   lda abrlo, x            ; the bitmap: 320 bytes
        sta zs
        lda abrhi, x
        sta zs + 1
        lda abrlo, y
        sta zd
        lda abrhi, y
        sta zd + 1
        sty vtr
        ldy #0
-       lda (zs), y
        sta (zd), y
        iny
        bne -
        inc zs + 1
        inc zd + 1
        ldy #63
-       lda (zs), y
        sta (zd), y
        dey
        bpl -
        ldy vtr
        lda amrlo, x            ; the colors, then the papers (the same
        sta zs                  ; rows, $1c00 on)
        lda amrhi, x
        sta zs + 1
        lda amrlo, y
        sta zd
        lda amrhi, y
        sta zd + 1
        jsr vt40
        lda zs + 1
        clc
        adc #>(ABG - AMAT)
        sta zs + 1
        lda zd + 1
        clc
        adc #>(ABG - AMAT)
        sta zd + 1
vt40    ldy #39
-       lda (zs), y
        sta (zd), y
        dey
        bpl -
        rts

; ------------------------------------------------------------------ in a row
; vtich: vtn spaces at the cursor, the rest of the row right (the last ones
; gone); vtdch: vtn characters out, the rest left, spaces at the end
vtich   lda #80
        sec
        sbc acol
        cmp vtn
        bcs +
        sta vtn
+       lda acol
        pha
        lda #79                 ; to column 79 from 79 - vtn, down to the
        sta vtd                 ; cursor's + vtn
-       lda vtd
        sec
        sbc vtn
        bcc +
        pla
        pha
        sta vtc
        lda vtd
        sec
        sbc vtn
        cmp vtc
        bcc +
        tax
        ldy vtd
        jsr vtchar
        dec vtd
        jmp -
+       pla
        sta acol
        tax
        clc
        adc vtn
        sec
        sbc #1
        tay
        jsr aerase
        jmp vtdone

vtdch   lda #80
        sec
        sbc acol
        cmp vtn
        bcs +
        sta vtn
+       lda acol
        pha
        sta vtd                 ; to vtd from vtd + vtn, up to 79
-       lda vtd
        clc
        adc vtn
        cmp #80
        bcs +
        tax
        ldy vtd
        jsr vtchar
        inc vtd
        bne -
+       pla
        sta acol
        lda #80                 ; the last vtn: spaces
        sec
        sbc vtn
        tax
        ldy #79
        jsr aerase
vtdone  jsr bgall
        lda arow                ; (its papers' bands drawn again)
        tax
        jsr bgmark
        sec
        rts

; vtchar: column X's character (its 8 pixel rows, its paper) to column Y,
; in the cursor's row; the ink goes with the color cell it lands in
vtchar  stx vts
        sty vtc
        stx acol                ; the source's 8 bytes, as left halves
        jsr abptr
        ldy #7
        lda vts
        lsr
        bcs +
-       lda (ab), y
        and #$f0
        sta vtbuf, y
        dey
        bpl -
        bmi ++
+
-       lda (ab), y
        asl
        asl
        asl
        asl
        sta vtbuf, y
        dey
        bpl -
++      lda vtc                 ; to the destination's half
        sta acol
        jsr abptr
        ldy #7
        lda vtc
        lsr
        bcs +
-       lda (ab), y
        and #$0f
        ora vtbuf, y
        sta (ab), y
        dey
        bpl -
        bmi ++
+
-       lda vtbuf, y
        lsr
        lsr
        lsr
        lsr
        sta vtr
        lda (ab), y
        and #$f0
        ora vtr
        sta (ab), y
        dey
        bpl -
++      ldx vts                 ; its paper: the nibble in ABG
        jsr bggetx
        ldx vtc
        jsr bgsetx
        rts

; ------------------------------------------------------------------ keys
; vtkey: DEL sends DEL (127); the cursor keys ESC [ x, or ESC O x in the
; cursor key mode (?1h); HOME ESC [ H. Carry set: sent
vtkey   cmp #$14
        bne +
        lda #$7f
        sta TXB
        lda #1
        bne vtsend
+       ldx #'A'
        cmp #$91
        beq vtcur
        inx
        cmp #$11
        beq vtcur
        inx
        cmp #$1d
        beq vtcur
        inx
        cmp #$9d
        beq vtcur
        ldx #'H'
        cmp #$13
        beq vtcur
        clc
        rts
vtcur   stx TXB + 2
        lda #$1b
        sta TXB
        lda #'['
        ldx vckm
        beq +
        lda #'O'
+       sta TXB + 1
        lda #3
vtsend  sta txn
        jsr netsendb
        sec
        rts

; ------------------------------------------------------------------ line drawing
; vtgfx: DEC's special graphics ($5f-$7e) as CP437's (ansifont's) characters
vtgfx   cmp #$5f
        bcc +
        cmp #$7f
        bcs +
        tax
        lda vtgmap - $5f, x
+       rts
vtgmap  !byte 32, 4, 177, 32, 32, 32, 32, 248   ; _ ` a b c d e f
        !byte 241, 32, 32, 217, 191, 218, 192, 197 ; g h i j k l m n
        !byte 196, 196, 196, 196, 196, 195, 180, 193 ; o p q r s t u v
        !byte 194, 179, 243, 242, 227, 61, 156, 250 ; w x y z { | } ~

; ------------------------------------------------------------------ ANSI's keys
; vakey: key A to an ANSI or VT102 board, as a PC's (moved here from
; ansi.asm, which calls it through vtcall)
vakey   ldx #0
        stx txn
        ldx vtmode              ; (VT102: DEL, the cursor keys)
        beq +
        jsr vtkey
        bcc +
        rts
+
        tax                     ; CTRL + A-Z: codes 1-26, as a PC's
        lda $028d
        and #$04
        beq +
        txa
        beq +
        cmp #27
        bcs +
        jmp atxsend
+       txa
        cmp #$0d
        bne +
        jmp atxsend
+       cmp #$14
        bne +
        lda #$08
        jmp atxsend
+       cmp #$5f
        bne +
        lda #$1b
        jmp atxsend
+       ldx #'A'
        cmp #$91
        beq akcsi
        inx
        cmp #$11
        beq akcsi
        inx
        cmp #$1d
        beq akcsi
        inx
        cmp #$9d
        beq akcsi
        ldx #'H'
        cmp #$13
        beq akcsi
        cmp #$41                ; letters
        bcc +
        cmp #$5b
        bcs +
        ora #$20
        jmp atxsend
+       cmp #$c1
        bcc +
        cmp #$db
        bcs +
        and #$7f
        jmp atxsend
+       cmp #$20                ; space, digits, punctuation, @ [ ]
        bcc +
        cmp #$41
        bcc atxsend
        cmp #$5b
        beq atxsend
        cmp #$5d
        beq atxsend
        cmp #$5e                ; up arrow: ^
        beq atxsend
        cmp #$5c                ; pound: backslash
        bne +
        lda #$5c                ; backslash
        jmp atxsend
+       !if NOCHECK = 1 {
        cmp #$88                ; (VICE test build: F7 drops the line)
        bne +
        jmp netsend
+       cmp #$86                ; (and F3 prints 40 numbered lines, to
        bne +                   ; scroll)
        jmp ftest
+
        }
        rts
akcsi   stx akx
        lda #$1b
        jsr atx
        lda #'['
        jsr atx
        lda akx
atxsend jsr atx
        jmp netsendb
atx     ldx txn
        sta TXB, x
        inc txn
        rts


; ------------------------------------------------------------------ C64 80
; vpet: byte A from a C64 board in 80 columns (a C128's 80-column screen),
; drawn on the ANSI screen in c64font80.bin (set 0 uppercase/graphics,
; set 1 lowercase, by screen code). The colors are the C128's 80-column
; ones, which are the PC's (ANSI's palette). What boards send today is what
; SyncTERM's C128 mode reads: plain PETSCII, plus tab and bell. A line
; feed is ignored, as on a C64 and in SyncTERM: boards like Synchronet end
; their lines with RETURN and a line feed.
; The C128's underline and flash codes and its ESC codes are left out
; (ESC and the byte after it are dropped, not printed).
vpet    ldx c8esc
        beq +
        dec c8esc                ; the byte after ESC: dropped
        rts
+       cmp #$20
        bcc c8ctl
        cmp #$80
        bcc c8print
        cmp #$a0
        bcc c8ctl
c8print  cmp #$ff                ; (pi: as $de)
        bne +
        lda #$de
+       pha
        lsr
        lsr
        lsr
        lsr
        lsr
        tax
        pla
        clc                     ; PETSCII to screen code
        adc c8off, x
        ldx c8case
        beq +
        ora #$80                ; (set 1)
+       jsr aput
        lda awrap               ; the last column: on to the next line now,
        beq +                   ; as a C64 does
c8next   lda #0
        sta awrap
        sta acol
c8down   lda arow
        cmp #24
        bcc ++
        jmp ascroll
++      inc arow
+       rts
c8off    !byte 0, 0, $c0, $e0, 0, $c0, $80, $80

c8ctl    ldx #15                 ; a color?
-       cmp c8cols, x
        beq c8color
        dex
        bpl -
        ldx #C8N - 1
-       cmp c8codes, x
        beq +
        dex
        bpl -
        rts                     ; anything else: nothing
+       lda c8hi, x
        pha
        lda c8lo, x
        pha
        rts
c8color  lda c8ansi, x
        pha
        and #7
        sta afg
        pla
        lsr
        lsr
        lsr
        sta abold
        jmp asetcol

c8cr     lda #0                  ; RETURN: reverse off too
        sta arev
        jsr asetcol
c8cr2    lda #0                  ; Shift-RETURN
        sta acol
        sta awrap
        jmp c8down
c8up     lda arow
        beq +
        dec arow
+       rts
c8right  inc acol
        lda acol
        cmp #80
        bcs c8next
        rts
c8left   lda acol
        bne ++
        lda arow
        beq +
        dec arow
        lda #80
        sta acol
++      dec acol
+       rts
c8clr    jsr aclear
c8home   lda #0
        sta acol
        sta arow
        sta awrap
        rts
c8rvs    lda #1
        !byte $2c               ; (skips the next 2 bytes)
c8rvoff  lda #0
        sta arev
        jmp asetcol
c8del    lda acol                ; DEL: back one and the rest of the line
        ora arow                ; along (none at the top left)
        beq +
        jsr c8left
        lda #1
        sta vtn
        jmp vtdch
c8ins    lda #1                  ; INST: a space put in
        sta vtn
        jmp vtich
c8low    lda #1
        !byte $2c
c8upc    lda #0
        sta c8case
+       rts
c8tab    lda acol                ; (a C128's tab: the next multiple of 8)
        and #$f8
        clc
        adc #8
        cmp #80
        bcc +
        lda #79
+       sta acol
        rts
c8escape inc c8esc
        rts

; the 16 colors in C64 order, and the ANSI color each is on a C128's
; 80-column screen (bright: +8): orange dark purple, brown dark yellow,
; dark grey dark cyan, grey dark grey
c8cols   !byte 144, 5, 28, 159, 156, 30, 31, 158
        !byte 129, 149, 150, 151, 152, 153, 154, 155
c8ansi   !byte 0, 15, 1, 14, 13, 2, 4, 11
        !byte 5, 3, 9, 6, 8, 10, 12, 7
c8codes  !byte 13, 141, 17, 145, 29, 157, 19, 147, 18, 146, 20, 148
        !byte 14, 142, 9, 27
C8N     = * - c8codes
c8lo     !byte <(c8cr - 1), <(c8cr2 - 1), <(c8down - 1), <(c8up - 1)
        !byte <(c8right - 1), <(c8left - 1), <(c8home - 1), <(c8clr - 1)
        !byte <(c8rvs - 1), <(c8rvoff - 1), <(c8del - 1), <(c8ins - 1)
        !byte <(c8low - 1), <(c8upc - 1), <(c8tab - 1)
        !byte <(c8escape - 1)
c8hi     !byte >(c8cr - 1), >(c8cr2 - 1), >(c8down - 1), >(c8up - 1)
        !byte >(c8right - 1), >(c8left - 1), >(c8home - 1), >(c8clr - 1)
        !byte >(c8rvs - 1), >(c8rvoff - 1), >(c8del - 1), >(c8ins - 1)
        !byte >(c8low - 1), >(c8upc - 1), >(c8tab - 1)
        !byte >(c8escape - 1)
c8case   !byte 1                 ; 0 uppercase/graphics, 1 lowercase
c8esc    !byte 0                 ; 1: the byte after ESC comes next
