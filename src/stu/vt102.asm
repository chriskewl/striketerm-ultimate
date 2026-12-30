; StrikeTerm Ultimate - VT102 (the board type for UNIX servers): what a DEC
; VT102 adds to the ANSI terminal (ansi.asm): scroll regions, lines and
; characters put in and taken out, the cursor keys' two modes, DEL for
; the DEL key, ESC D / E / M / 7 / 8 / c, the terminal's answer to ESC[c,
; and DEC's line drawing (ESC ( 0); and VT52. Run under the KERNAL
; (VTKEEP): stu.ovl's part 7, loaded there for every board but
; C64 80 ones (part 8, vt80.asm: the same entries). vtcall switches the
; KERNAL out, no interrupts, and back; each entry is 3 bytes on from the
; last (VT_*).
; by Chris Kewl

        jmp vtesc               ; VT_ESC: ESC and the byte A after it
        jmp vtcsi               ; VT_CSI: ESC [ ... A (carry set: done)
        jmp vtlf                ; VT_LF: a line feed (and the wrap's)
        jmp vtkey               ; VT_KEY: key A (carry set: sent)
        jmp vtgfx               ; VT_GFX: character A in DEC's line drawing
        jmp vtreset             ; VT_RESET: a new session
        jmp vakey               ; VT_AKEY: an ANSI board's key (ansi.asm's
                                ; akey: here for the room)
        rts                     ; VT_PET: (vt80.asm's)
        nop
        nop
        jmp svpclk              ; VT_CLK: the Clock saver's box (svclock.asm,
                                ; here for the room)
        jmp v52y                ; VT_Y: VT52's ESC Y row / column byte A
        jmp aed                 ; VT_AED: ESC[J (ansi.asm's: here for the
        jmp ael                 ; VT_AEL: ESC[K   room)

; ------------------------------------------------------------------ the state
vtop    !byte 0                 ; the scroll region: rows vtop-vbot
v52     !byte 0                 ; 1: a VT52 board
vbot    !byte 24
vckm    !byte 0                 ; 1: the cursor keys send ESC O x

vtreset lda #0
        sta vtop
        sta vckm
        sta vgfx
        sta vyp
        lda btype               ; (type 3: VT52)
        cmp #3
        lda #0
        rol
        sta v52
        lda #24
        sta vbot
        lda #<cvnmi             ; (RESTORE while the KERNAL is out: back)
        sta $fffa
        lda #>cvnmi
        sta $fffb
        rts


; ------------------------------------------------------------------ ESC x
vtesc   ldx v52                 ; (VT52: its own ESC letters)
        beq +
        jmp v52esc
+       cmp #'D'                ; IND: down a line, scrolling in the region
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
vtri    lda #0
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
        bne *+5
        jmp vtcur
        inx
        cmp #$11
        bne *+5
        jmp vtcur
        inx
        cmp #$1d
        bne *+5
        jmp vtcur
        inx
        cmp #$9d
        bne *+5
        jmp vtcur
        ldx #'H'
        cmp #$13
        bne *+5
        jmp vtcur
        clc
        rts
vtcur   lda #$1b
        sta TXB
        lda v52                 ; VT52: ESC and the letter
        beq +
        stx TXB + 1
        lda #2
        bne vtsend
+       stx TXB + 2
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
        lda v52
        bne ++
        lda vtgmap - $5f, x
+       rts
++      lda v52gmap - $5f, x
        rts
; VT52's graphics (ESC F): a solid block, fractions (as 1 / 3 / 5 / 7),
; degree, plus-minus, arrows, ellipsis, divide, scan lines 1-8 (as
; lines), subscripts 0-9 (as digits), paragraph
v52gmap !byte 32, 32, 219, '1', '3', '5', '7', 248     ; _ ` a b c d e f
        !byte 241, 26, 250, 246, 25, 223, 223, 196      ; g h i j k l m n
        !byte 196, 196, 196, 220, 95, '0', '1', '2'     ; o p q r s t u v
        !byte '3', '4', '5', '6', '7', '8', '9', 20     ; w x y z { | } ~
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
        ldx #akasc - akext - 1  ; what goes as something else, or as it is
-       cmp akext, x            ; (13 of them)
        beq akex
        dex
        bpl -
        ldx #'A'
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
akex    lda akasc, x
        jmp atxsend
; RETURN; DEL a backspace; <- ESC; [ ] ^; pound a backslash. And what a C64
; has no key for: SHIFT and pound |, up arrow ~, + {, - }, @ ` (as Kipperterm
; 128 has them) and * _ (Leif's)
akext   !byte $0d, $14, $5f, $5b, $5d, $5e, $5c, $a9, $de, $db, $dd, $ba, $c0
akasc   !byte $0d, $08, $1b, $5b, $5d, $5e, $5c, $7c, $7e, $7b, $7d, $60, $5f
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


; ------------------------------------------------------------------ VT52
; v52esc: ESC and letter A on a VT52 board (DEC's VT52: no ESC [ codes):
; A B C D the cursor up, down, right, left (no scrolling), H home, I up a
; line (scrolling down at the top), J erase to the end of the screen, K
; to the end of the line, Y row column (each + 32: v52y), Z "who are
; you?" (ESC / Z), F G graphics on and off; = > < (the keypad and ANSI
; modes) ignored
v52esc  ldx #0
        stx awrap
        cmp #'A'
        bne +
        lda arow
        beq v52r
        dec arow
v52r    rts
+       cmp #'B'
        bne +
        lda arow
        cmp #24
        bcs v52r
        inc arow
        rts
+       cmp #'C'
        bne +
        lda acol
        cmp #79
        bcs v52r
        inc acol
        rts
+       cmp #'D'
        bne +
        lda acol
        beq v52r
        dec acol
        rts
+       cmp #'H'
        bne +
        stx acol
        stx arow
        rts
+       cmp #'I'
        bne +
        jmp vtri
+       cmp #'J'
        bne +
        stx apar
        jmp aed
+       cmp #'K'
        bne +
        stx apar
        jmp ael
+       cmp #'Y'
        bne +
        lda #2
        sta vyp
        rts
+       cmp #'Z'
        bne +
        lda #$1b
        sta TXB
        lda #'/'
        sta TXB + 1
        lda #'Z'
        sta TXB + 2
        lda #3
        sta txn
        jmp netsendb
+       cmp #'F'
        bne +
        inx
        stx vgfx
        rts
+       cmp #'G'
        beq *+5
        jmp v52r
        stx vgfx
        rts

; v52y: the bytes after ESC Y: the row, then the column (each + 32)
v52y    sec
        sbc #32
        bcs +
        lda #0
+       dec vyp
        beq ++
        cmp #25
        bcc +
        lda #24
+       sta arow
        rts
++      cmp #80
        bcc +
        lda #79
+       sta acol
        rts

!source "vtchars.asm"           ; (characters put in and taken out: vt80.asm's too)
!source "svclock.asm"           ; (the Clock saver's box: VT_CLK)

; ------------------------------------------------------------------ ESC[J, ESC[K
; (ansi.asm's, here for the room: its CSI J and K come through vtcall)
; J: 0 from the cursor to the end, 1 from the start to the cursor, 2 all
; (and home, as ANSI.SYS does)
aed     lda apar
        cmp #2
        bne +
        jsr aclear
        lda #0
        sta acol
        sta arow
        rts
+       cmp #1
        beq +
        ldx acol                ; 0: the rest of this row, and the rows below
        ldy #79
        jsr aerase
        ldx arow
-       inx
        cpx #25
        bcs ++
        stx aedr
        jsr aclrrow
        ldx aedr
        jmp -
+       ldx #0                  ; 1: the rows above, and this row to here
-       cpx arow
        bcs +
        stx aedr
        jsr aclrrow
        ldx aedr
        inx
        jmp -
+       ldx #0
        ldy acol
        jmp aerase
++      rts
aedr    !byte 0                 ; (the row: aclrrow uses atmp)

; K: 0 from the cursor to the end of the row, 1 the start to the cursor,
; 2 the whole row
ael     lda apar
        bne +
        ldx acol
        ldy #79
        jmp aerase
+       cmp #1
        bne +
        ldx #0
        ldy acol
        jmp aerase
+       ldx arow
        jmp aclrrow

; m: colors and attributes
