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
+       ldx #0                  ; rows 1-23, so the edges can be seen
        jsr bdedge
        ldx #24
        jsr bdedge
        +put 3, 16, WHITE, t_cfdem
        +put 5, 1, LGREY, t_bd1
        +put 17, 5, WHITE, t_bd2
        +put 18, 3, LGREY, t_bd3
        +fkeyw 21, 4, t_crsr, t_bdtry, 1, 5
        +fkeyw 21, 24, t_return, t_bdkeep, 1, 7
        lda #1                  ; (as on the board's screen)
        sta interm
bdshow  lda #0
        sta bdi
-       lda bdi                 ; the five places, this one highlighted
        clc
        adc #8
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
        +put 14, 11, MGREY, t_cfgap
        lda #LGREY
        sta pcl
        lda #22
        sta pcolm
        ldx cfgap
        lda bdglo, x
        sta dp
        lda bdghi, x
        sta dp + 1
        jsr prints
        lda #15                 ; the sides, without the turbo
        sta prow
        lda #1
        sta pcolm
        lda #32
        ldx #38
        jsr fillrow
        ldx cfbar
        beq +
        cpx #B_ROWS
        bcs +
        lda cview
        bne +
        +put 15, 1, YELLOW, t_bdnot
+       lda #1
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
bdgap   stx cfgap
        jmp bdshow
bdset   txa
        pha
        jsr rwhide
        pla
        sta cfbar
        jsr bmcalc              ; (now, or rwsync puts the rows' bars back)
        jmp bdshow
+       cmp #$0d                ; RETURN, F8, <-, RUN/STOP: back, with it
        beq +
        cmp #$8c
        beq +
        cmp #$5f
        beq +
        cmp #$03
        bne bdkey
+       jsr rwhide
        inc cfdirty             ; (CONFIG: Unsaved Changes)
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

; bdedge: row X: a line of blocks, so the screen's edge shows
bdedge  stx prow
        lda #0
        sta pcolm
        lda #DGREY
        sta pcl
        lda #G_CHECK
        ldx #40
        jmp fillrow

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
t_bdtry !raw "Try Another", 0
t_bdkeep !raw "Use It", 0
t_bdnot !raw "The sides need View: Ultimate (turbo).", 0
