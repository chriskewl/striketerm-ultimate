; StrikeTerm Ultimate - the Status Bar Editor: each place for the bars and
; each Border Gap, as a call shows it, with this TV's bezel around it. From
; CONFIG, or CTRL + F3 on the board's screen (then it shows that call). Only
; the places this machine can do now: the sides need the turbo. RETURN
; keeps the choice in use (saved from CONFIG, or on quitting). At OVL + $400,
; in stu.ovl's part 8
; by Chris Kewl

bdemo   lda cfbar               ; (Back: as they were)
        sta bdold
        lda cfgap
        sta bdold + 1
        lda rwon
        sta bdold + 2
        lda haveterm
        ora online
        sta bdreal
        bne ++                  ; (the call that's open)
        sta btype               ; none: one to look at
        tax
-       lda t_bdname, x
        sta bname, x
        beq +
        inx
        bne -
+       inx
        stx sreset
        lda #1
        sta online
        sta haveterm
++      lda amode               ; (ANSI's screen stays in its bank)
        pha
        jsr cls
        lda #0
        sta amode
        sta rwdr
        jsr bdframe
        +put 2, 11, WHITE, t_bdt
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
        inc sdirty
        lda #$1b
        sta $d011
        ldx cfbar
bdnew   stx cfbar               ; place X, its bars on
        lda #0
        cpx #B_OFF
        rol
        eor #1
        sta rwon
        jsr bmcalc              ; (now, or rwsync puts the rows' bars back)
bdshow  lda cview               ; the turbo: the sides or not
        sta bdcv
        ldx cfbar               ; the one shown
        jsr bdcan
        bcc +
        ldx #B_TOP
+       stx bdsel
        lda #0
        sta bdi
-       lda bdi                 ; the five places, this one highlighted
        clc
        adc #7
        sta prow
        lda #11
        sta pcolm
        ldx bdi
        jsr bdcan
        lda #DGREY
        bcs +
        lda #LGREY
        cpx bdsel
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
        ldx bdi                 ; the sides: why they can't be picked
        dex
        cpx #2
        bcs ++
        lda pcolm
        adc plen
        sta pcolm
        ldx #DGREY
        lda bdcv
        beq +
        ldx #BLACK              ; (or nothing)
+       stx pcl
        lda #<t_bdturbo
        sta dp
        lda #>t_bdturbo
        sta dp + 1
        jsr prints
++      inc bdi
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
        ldx bdsel
        lda bdtlo, x
        sta dp
        lda bdthi, x
        sta dp + 1
        jsr prints
        +rev 0
        lda #1
        sta idirty
bdkey   jsr rwsync
        lda cview               ; the turbo came or went
        cmp bdcv
        bne bdshow_
        jsr GETIN
        beq bdkey
        ldx bdsel
        cmp #$11                ; CRSR down / up: the next place
        bne +
-       inx
        cpx #5
        bcc *+4
        ldx #0
        jsr bdcan
        bcs -
        bcc bdset
+       cmp #$91
        bne +
-       dex
        bpl *+4
        ldx #4
        jsr bdcan
        bcs -
        bcc bdset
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
bdshow_ jmp bdshow
bdset   txa
        pha
        jsr rwhide
        pla
        tax
        jmp bdnew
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
        lda bdold + 2
        sta rwon
        jmp bdout
++      jsr rwhide
        lda cfgap
        cmp bdold + 1
        bne +
        ldx cfbar
        cpx bdold
        beq bdout
        cpx #B_OFF              ; Off: CTRL + F1 brings these back
        bne +
        lda bdold
        sta barlast
+       lda #1                  ; (CONFIG: Unsaved Changes)
        sta cfdirty
bdout   lda #CYAN
        sta rwkc
        lda #0
        sta interm
        sta rwpend
        jsr bmcalc
        pla
        sta amode
        lda bdreal
        bne +
        sta online              ; (the pretend call)
        sta haveterm
+       rts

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
; bdcan: carry clear if place X can be had now (X kept)
bdcan   lda cview
        bne +
        cpx #B_SIDEH
        bcc ++
        cpx #B_ROWS             ; (1, 2: carry clear here)
        bcs +
        sec
        rts
+       clc
++      rts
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

bdi     !byte 0
bdlo    !byte <t_cbtop, <t_cbsh, <t_cbsv, <t_cbrow, <t_bdoff
bdhi    !byte >t_cbtop, >t_cbsh, >t_cbsv, >t_cbrow, >t_bdoff
bdglo   !byte <t_bdnone, <t_cghalf, <t_bdfull
bdghi   !byte >t_bdnone, >t_cghalf, >t_bdfull
t_bdt   !raw "Status Bar Editor", 0
t_bdturbo !raw " (Turbo)", 0
t_bdoff !raw "Off", 0
t_bdnone !raw "None", 0
t_bdfull !raw "Full", 0
t_bdname !raw "The Example BBS", 0
t_bdsel !raw "Select", 0
t_bdgap !raw "Border Gap:", 0
t_bdgapk !raw "Gap", 0
t_bdacc !raw "Accept", 0
t_bdback !raw "Back", 0
bdold   !byte 0, 0, 0
bdreal  !byte 0
bdsel   !byte 0
bdcv    !byte 0
bdtlo   !byte <t_bdt0, <t_bdt1, <t_bdt2, <t_bdt3, <t_bdt4
bdthi   !byte >t_bdt0, >t_bdt1, >t_bdt2, >t_bdt3, >t_bdt4
