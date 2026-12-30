; StrikeTerm Ultimate - the Status Bar Editor: each place for the bars and
; each Border Gap, as a call shows it, with this TV's bezel around it. From
; CONFIG, or CTRL + F3 on the board's screen (then it shows that call). Only
; the places this machine can do now: the sides need the turbo. RETURN
; or F5 goes back with the choice (saved from CONFIG, or on quitting), F3 undoes it. At OVL + $400,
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
        jsr header              ; (a row down: the first and last are the
        jsr bddown              ; bars' own)
        lda #<t_bdt
        sta dp
        lda #>t_bdt
        sta dp + 1
        ldx #2
        lda #WHITE
        jsr bar
        lda #<gt_bd
        ldy #>gt_bd
        jsr gtext
        lda #<t_bdhint
        ldy #>t_bdhint
        ldx #20
        jsr hint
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
        stx gpcur
        stx gpsel
        lda #2                  ; the five places: gui.asm's, from row 6
        sta gdr
        lda #5
        sta gpn
        lda #<bdnames
        sta gpo
        lda #>bdnames
        sta gpo + 1
        jsr gpall
        ldx #21                 ; the status bar: and 1 MHz
        jsr barbeg
        lda #<t_bdterm
        sta dp
        lda #>t_bdterm
        sta dp + 1
        lda #LBLUE
        ldy #0
        jsr baritem
        lda bdcv
        bne +
        lda #<t_bd1mhz
        sta dp
        lda #>t_bd1mhz
        sta dp + 1
        lda #LBLUE
        ldy #2
        jsr baritem
+       jsr barend
        ldx #28                 ; the sides without the turbo: dark, and why
-       lda #DGREY
        ldy bdcv
        bne +
        sta COLRAM + 7 * 40 + 5, x
        sta COLRAM + 8 * 40 + 5, x
+       dex
        bpl -
        lda #<gt_bdt
        ldy #>gt_bdt
        ldx bdcv
        beq +
        lda #<gt_bdnt
        ldy #>gt_bdnt
+       jsr gtext
        lda #12                 ; the gap: dark where there's none
        sta prow
        ldx #3
        lda #<t_bdgap
        ldy #LGREY
        jsr bdput
        ldx #20
        lda #<t_bdarr
        ldy #MGREY
        jsr bdput
        ldx cfgap
        lda bdglo, x
        ldx #22
        ldy #LGREY
        jsr bdput
        jsr bdchg               ; a * if it isn't as it was
        ldx #32
        bcc +
        ldx #'*'
+       lda #4
        sta prow
        lda #1
        sta pcolm
        lda #YELLOW
        sta pcl
        txa
        jsr putc
        lda #22                 ; the keys, on row 22
        sta gkrow
        lda #<k_bd
        ldy #>k_bd
        jsr gkeys
        jsr bdchg
        lda #<k_bdu
        ldy #>k_bdu
        bcs +
        lda #<k_bdnu
        ldy #>k_bdnu
+       jsr gkeys
        ldx cfbar
        lda #<k_bdg
        ldy #>k_bdg
        cpx #B_ROWS
        bcc +
        lda #<k_bdng
        ldy #>k_bdng
+       jsr gkeys
        lda #2                  ; (its cap's other half; pcl is the word's)
        sta pcolm
        ldx #CYAN
        lda cfbar
        cmp #B_ROWS
        bcc +
        ldx #DGREY
+       stx pcl
        lda #'>' + $80
        jsr putc
        lda #23
        sta gkrow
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
+       cmp #$86                ; F3: as it was
        bne +
        lda bdold + 1
        sta cfgap
        ldx bdold
        jmp bdset
+       ldy #0
        cmp #$88                ; F7: Help, then here again
        bne +
        iny
        bne ++
+       cmp #$0d                ; RETURN, F5, <-, RUN/STOP: back, with this
        beq ++
        cmp #$87
        beq ++
        cmp #$5f
        beq ++
        cmp #$03
        bne bdkeyj
++      sty bdhelp
        jsr rwhide
        jsr bdchg
        bcc bdsame
        ldx cfbar
        cpx #B_OFF              ; Off: C= SHIFT F1 brings these back
        bne +
        lda bdold
        cmp #B_OFF
        beq +
        sta barlast
+       lda #1                  ; (CONFIG: Unsaved Changes)
        sta cfdirty
        bne bdout
bdsame  lda bdold + 2           ; (as it was: shown or not, too)
        sta rwon
bdout   lda #0
        sta interm
        sta rwpend
        jsr bmcalc
        pla
        sta amode
        lda bdreal
        bne +
        sta online              ; (the pretend call)
        sta haveterm
+       lda bdhelp              ; (1: Help)
        rts
bdkeyj  jmp bdkey
; bdchg: carry set if it isn't as it was
bdchg   lda cfbar
        cmp bdold
        bne +
        lda cfgap
        cmp bdold + 1
        bne +
        clc
        rts
+       sec
        rts
; bddown: row 0 to row 1
bddown  ldx #39
-       lda SCREEN, x
        sta SCREEN + 40, x
        lda COLRAM, x
        sta COLRAM + 40, x
        lda #32
        sta SCREEN, x
        dex
        bpl -
        rts
; bdput: the text at A (t_bdgap's page) at column X, color Y, dark where
; there's no gap
bdput   sta dp
        lda #>t_bdgap
        sta dp + 1
        stx pcolm
        sty pcl
        ldx cfbar
        cpx #B_ROWS
        bcc +
        lda #DGREY
        sta pcl
+       jmp prints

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

bdnames !word t_cbtop, t_cbsh, t_cbsv, t_cbrow, t_bdoff
bdglo   !byte <t_bdnone, <t_bdhalf, <t_bdfull
k_bd    !raw 21, "5Back", 0, 31, "7Help", 0, 0
k_bdu   !raw 11, "3Undo", 0, 0
k_bdnu  !raw 11 + $40, "3Undo", 0, 0
k_bdg   !raw 1, "<Gap", 0, 0
k_bdng  !raw 1 + $40, "<Gap", 0, 0
gt_bd   !byte 4, 3, WHITE
        !raw "Where the Bars Go", 0
        !byte 15, 3, WHITE
        !raw "Can you read both bars?", 0
        !byte 16, 3, LGREY
        !raw "If your TV hides part of one, try", 0
        !byte 17, 3, LGREY
        !raw "the next choice or another gap.", 0
        !byte $ff
gt_bdt  !byte 7, 28, DGREY
        !raw "Turbo Only", 0
        !byte 8, 28, DGREY
        !raw "Turbo Only", 0
        !byte $ff
gt_bdnt !byte 7, 28, DGREY
        !raw "          ", 0
        !byte 8, 28, DGREY
        !raw "          ", 0
        !byte $ff
t_bdhint !raw "RETURN or F5 goes back with this.", 0
t_bdt   !raw "Status Bar Editor", 0
t_bdterm !raw "Terminal", 0
t_bd1mhz !raw "1 MHz", 0
t_bdname !raw "The Example BBS", 0
t_bdoff !raw "Off", 0
        !if (* & 255) > 220 { !align 255, 0 }
t_bdgap !raw "Border Gap", 0
t_bdarr !raw "<      >", 0
t_bdnone !raw "None", 0
t_bdhalf !raw "Half", 0
t_bdfull !raw "Full", 0
        !if >t_bdgap != >t_bdfull { !error "baredit: over a page" }
bdold   !byte 0, 0, 0
bdreal  !byte 0
bdsel   !byte 0
bdcv    !byte 0
bdhelp  !byte 0
