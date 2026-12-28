; StrikeTerm Ultimate - Bar Demo (CONFIG): each Bar Position and Border Gap
; as a call shows it, with this TV's bezel around it. At OVL + $400, in
; stu.ovl's part 8
; by Chris Kewl

bdemo   ldx #BDKEEPN - 1        ; an open call's own things kept
-       lda bname, x
        sta bdkn, x
        dex
        bpl -
        lda online
        pha
        lda haveterm
        pha
        lda btype
        pha
        lda amode
        pha
        lda rwon
        pha
        lda capt
        pha
        ldx #3
-       lda sfr, x
        sta bdkt, x
        dex
        bpl -
        lda cfbar               ; (Back: as they were)
        sta bdold
        lda cfgap
        sta bdold + 1
        jsr cls
        lda #0
        sta amode
        sta btype
        sta capt
        sta rwdr
        ldx #1
        stx online
        stx haveterm
        stx rwon
        ldx #0
-       lda t_bdname, x
        sta bname, x
        beq +
        inx
        bne -
+       jsr bdframe
        +put 2, 16, WHITE, t_cfdem
        +put 4, 2, LGREY, t_bd1
        +put 16, 5, WHITE, t_bd2
        +put 17, 2, LGREY, t_bd3
        +fkeyw 22, 2, t_return, t_bdacc, 1, 7
        +fkeyw 22, 24, t_kf8o, t_bdback, 1, 3
        +put 21, 6, LGREY, t_bdsel
        lda #CYAN
        sta pcl
        lda #2
        ldx #$9e                ; (up and down)
        ldy #G_DOWN
        jsr bdcaps
        lda #PURPLE             ; (the rows' own keys: not the buttons'
        sta rwkc                ; color, as they're only a picture here)
        lda #1                  ; (as on the board's screen)
        sta interm
bdshow  lda #0
        sta bdi
-       lda bdi                 ; the five places, this one highlighted
        clc
        adc #7
        sta prow
        lda #11
        sta pcolm
        lda #LGREY
        ldx bdi
        cpx cfbar
        bne +
        lda #$80
        sta prev
        lda #YELLOW
+       sta pcl
        lda bdlo, x
        sta dp
        lda bdhi, x
        sta dp + 1
        jsr prints
        +rev 0
        inc bdi
        lda bdi
        cmp #5
        bne -
        lda #13                 ; the gap: dark where there's none
        sta prow
        lda #LGREY
        jsr bdif
        lda #23
        sta pcolm
        ldx cfgap
        lda bdglo, x
        sta dp
        lda bdghi, x
        sta dp + 1
        jsr prints
        lda #MGREY
        jsr bdif
        lda #11
        sta pcolm
        lda #<t_bdgap
        sta dp
        lda #>t_bdgap
        sta dp + 1
        jsr prints
        lda #21                 ; and its keys
        sta prow
        lda #CYAN
        jsr bdif
        lda #24
        ldx #$9f                ; (left and right)
        ldy #G_RIGHT
        jsr bdcaps
        lda #LGREY
        jsr bdif
        lda #<t_bdgapk
        sta dp
        lda #>t_bdgapk
        sta dp + 1
        jsr prints
        +rev $80                ; what this one is, as CONFIG's tooltips
        lda #19
        sta prow
        lda #2
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$a0
        ldx #36
        jsr fillrow
        lda #3
        sta pcolm
        ldx cfbar
        beq +
        cpx #B_ROWS
        bcs +
        lda cview               ; (the sides, without the turbo)
        bne +
        ldx #5
+       lda bdtlo, x
        sta dp
        lda bdthi, x
        sta dp + 1
        jsr prints
        +rev 0
        lda #1
        sta idirty
bdkey   jsr rwsync
        jsr GETIN
        beq bdkey
        ldx cfbar
        cmp #$11                ; CRSR down / up: the next place
        bne +
        inx
        cpx #5
        bcc bdset
        ldx #0
        beq bdset
+       cmp #$91
        bne +
        dex
        bpl bdset
        ldx #4
        bne bdset
+       ldx cfgap
        cmp #$1d                ; CRSR right / left: the gap
        bne +
        inx
        cpx #3
        bcc bdgap
        ldx #0
        beq bdgap
+       cmp #$9d
        bne +
        dex
        bpl bdgap
        ldx #2
bdgap   lda cfbar               ; (none there)
        cmp #B_ROWS
        bcs bdkey
        stx cfgap
        jmp bdshow
bdset   txa
        pha
        jsr rwhide
        pla
        sta cfbar
        jsr bmcalc              ; (now, or rwsync puts the rows' bars back)
        jmp bdshow
+       cmp #$0d                ; RETURN: this one
        beq ++
        cmp #$8c                ; F8, <-, RUN/STOP: back, nothing changed
        beq +
        cmp #$5f
        beq +
        cmp #$03
        bne bdkey
+       jsr rwhide
        lda bdold
        sta cfbar
        lda bdold + 1
        sta cfgap
++      jsr rwhide
        lda cfbar
        cmp bdold
        bne +
        lda cfgap
        cmp bdold + 1
        beq ++
+       inc cfdirty             ; (CONFIG: Unsaved Changes)
++      lda #CYAN
        sta rwkc
        lda #0
        sta interm
        jsr bmcalc
        pla
        sta capt
        pla
        sta rwon
        pla
        sta amode
        pla
        sta btype
        pla
        sta haveterm
        pla
        sta online
        ldx #BDKEEPN - 1
-       lda bdkn, x
        sta bname, x
        dex
        bpl -
        ldx #3
-       lda bdkt, x
        sta sfr, x
        dex
        bpl -
        rts

; bdframe: a line on the screen's very edge, so where the border starts shows.
; The sides and the top and bottom are PETSCII's; its corners are capitals in
; this set, so they're made here, in four of the font's codes nothing uses
bdframe ldx #7
-       lda bddn, x             ; (and two arrows, reversed: PETSCII has
        sta FONT_UI + G_DOWN * 8, x ; only up and left)
        lda bdrt, x
        sta FONT_UI + G_RIGHT * 8, x
        lda bdc0, x
        sta FONT_UI + G_CORN * 8, x
        lda bdc1, x
        sta FONT_UI + G_CORN * 8 + 8, x
        lda bdc0b, x
        sta FONT_UI + G_CORN * 8 + 16, x
        lda bdc1b, x
        sta FONT_UI + G_CORN * 8 + 24, x
        dex
        bpl -
        ldx #0
        ldy #G_CORN
        lda #$77
        jsr bdedge
        ldx #24
        ldy #G_CORN + 2
        lda #$6f
        jsr bdedge
        ldx #23
-       lda rowlo, x
        sta sp
        lda rowhi, x
        sta sp + 1
        ldy #0
        lda #$74                ; (left)
        sta (sp), y
        ldy #39
        lda #$6a                ; (right)
        jsr bdput
        ldy #0
        jsr bdcol
        dex
        bne -
        rts
; bdedge: row X: A across it, Y and Y + 1 its corners
bdedge  sty bdi
        pha
        lda rowlo, x
        sta sp
        lda rowhi, x
        sta sp + 1
        ldy #39
-       pla
        pha
        jsr bdput
        dey
        bpl -
        pla
        ldy #0
        lda bdi
        sta (sp), y
        ldy #39
        clc
        adc #1
        sta (sp), y
        rts
; bdput: A at sp + Y, in the frame's color (bdcol: only the color)
bdput   sta (sp), y
bdcol   lda sp + 1
        pha
        clc
        adc #>(COLRAM - SCREEN)
        sta sp + 1
        lda #LBLUE
        sta (sp), y
        pla
        sta sp + 1
        rts
G_CORN  = $70
bdc0    !byte $ff, $ff, $c0, $c0, $c0, $c0, $c0, $c0
bdc1    !byte $ff, $ff, $03, $03, $03, $03, $03, $03
bdc0b   !byte $c0, $c0, $c0, $c0, $c0, $c0, $ff, $ff
bdc1b   !byte $03, $03, $03, $03, $03, $03, $ff, $ff

; bdcaps: the arrow caps X and Y (screen codes) at column A, then on to the
; word's; bdif: color A, or dark grey where there's no gap
bdcaps  sta pcolm
        tya
        pha
        txa
        jsr putc
        inc pcolm
        pla
        jsr putc
        inc pcolm
        rts
bdif    ldx cfbar
        cpx #B_ROWS
        bcc +
        lda #DGREY
+       sta pcl
        rts
G_DOWN  = $f8
G_RIGHT = $f9
bddn    !byte $e7, $e7, $e7, $e7, $81, $c3, $e7, $ff
bdrt    !byte $ff, $f7, $f3, $01, $01, $f3, $f7, $ff

BDKEEPN = 32
bdi     !byte 0
bdkn    !fill BDKEEPN, 0
bdkt    !fill 4, 0
bdlo    !byte <t_cbtop, <t_cbsh, <t_cbsv, <t_cbrow, <t_bdoff
bdhi    !byte >t_cbtop, >t_cbsh, >t_cbsv, >t_cbrow, >t_bdoff
bdglo   !byte <t_bdnone, <t_cghalf, <t_bdfull
bdghi   !byte >t_bdnone, >t_cghalf, >t_bdfull
t_bdoff !raw "Off", 0
t_bdnone !raw "None", 0
t_bdfull !raw "Full", 0
t_bdname !raw "The Example BBS", 0
t_bd1   !raw "The bars as a call shows them, with:", 0
t_bd2   !raw "Can you read all of the bars?", 0
t_bd3   !raw "If your TV hides some, try the next.", 0
t_bdsel !raw "Select", 0
t_bdgap !raw "Border Gap:", 0
t_bdgapk !raw "Gap", 0
t_bdacc !raw "Accept", 0
t_bdback !raw "Back", 0
bdold   !byte 0, 0
bdtlo   !byte <t_bdt0, <t_bdt1, <t_bdt2, <t_bdt3, <t_bdt4, <t_bdt5
bdthi   !byte >t_bdt0, >t_bdt1, >t_bdt2, >t_bdt3, >t_bdt4, >t_bdt5
