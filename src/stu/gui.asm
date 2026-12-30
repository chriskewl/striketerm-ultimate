; StrikeTerm Ultimate - what every screen of its own shares, to Chris Kewl's
; GUI Standard (v1.2): texts and keys from a list, the title and status
; bars, the hint line, the dialog boxes
; by Chris Kewl

; gtext: the texts at A/Y: a row, a column, a color (+ $80: reversed), the
; text and a 0, over and over; $ff ends them. In a text 2 stands for the
; call's board and a space (nothing if it's over 10 long: no room in a
; box), 3 for the board (21 of it at most), 4 for the call's time. A, X, Y lost
gtext   sta zs
        sty zs + 1
gtnext  ldy #0
        lda (zs), y
        bmi gtend
        sta prow
        iny
        lda (zs), y
        sta pcolm
        iny
        lda (zs), y
        pha
        and #$80
        sta prev
        pla
        and #$0f
        sta pcl
        ldx #0                  ; to tbuf, the board's name put in
gtch    iny
        lda (zs), y
        cmp #2
        beq gtname
        cmp #3
        beq gtname
        cmp #4
        beq gttime
        sta tbuf, x
        inx
        cmp #0
        bne gtch
        tya                     ; on past it
        sec
        adc zs
        sta zs
        bcc +
        inc zs + 1
+       jsr tbprint
        jmp gtnext
gtname  sty gty
        sta gtm
        stx gtx
        ldy #0
gtsrc   = * + 1                 ; (the board list puts its own here a while)
-       lda bname, y
        beq +
        sta tbuf, x
        inx
        iny
        cpy #21
        bne -
+       lda gtm
        cmp #3
        beq +
        lda #' '
        sta tbuf, x
        inx
        cpy #11
        bcc +
        ldx gtx
+       ldy gty
        bne gtch                ; (always)
gtend   lda #0
        sta prev
        rts
gttime  sty gty
        ldy #0
-       lda stime, y
        sta tbuf, x
        inx
        iny
        cpy #8
        bne -
        ldy gty
        bne gtch                ; (always)
gtx     !byte 0
gty     !byte 0
gtm     !byte 0
tbprint lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        jmp prints
tbuf    !fill 42, 0

; header: the top line
header  lda #<gt_head
        ldy #>gt_head
        jmp gtext
gt_head !byte 0, 8, WHITE
t_name1 !raw "StrikeTerm", 0
        !byte 0, 19, YELLOW
t_name2 !raw "Ultimate", 0
        !byte 0, 28, WHITE
t_ver   !raw "v0.45", 0
        !byte $ff

; bar: row X: a line, with the label at dp centered and reversed in color A
bar     pha
        jsr barbeg
        pla
        ldy #1
        jsr baritem
; barend: the line's colors: lit near its labels
barend  ldx prow
        lda rowlo, x
        sta sp
        sta zd
        lda rowhi, x
        sta sp + 1
        clc
        adc #>(COLRAM - SCREEN)
        sta zd + 1
        lda #38
        sta bacol
baloop  ldy bacol
        lda (sp), y
        bmi banext              ; (a label)
        ldx #1                  ; X: how far the nearest label is
-       txa
        clc
        adc bacol
        tay
        cpy #39
        bcs +
        lda (sp), y
        bmi bahit
+       txa
        eor #$ff
        sec
        adc bacol
        tay
        beq +
        bmi +
        lda (sp), y
        bmi bahit
+       inx
        cpx #5
        bne -
bahit   lda bacols - 1, x
        ldy bacol
        sta (zd), y
banext  dec bacol
        bne baloop
        rts
bacols  !byte LGREY, LGREY, MGREY, MGREY, DGREY
bacol   !byte 0
; barbeg: row X: the line, columns 1 to 38 (0 and 39 blank)
barbeg  stx prow
        lda #DGREY
        sta pcl
        lda #0
        sta pcolm
        lda #32
        jsr putc
        lda #G_H
        ldx #38
        jsr fillrow
        lda #32
        jmp putc
; baritem: the text at dp in the line, reversed in color A: Y 0 at the
; left (from column 3), 1 centered, 2 at the right (to column 37)
baritem sta pcl
        sty bacol
        ldy #$ff
-       iny
        lda (dp), y
        bne -
        sty plen
        lda #3
        ldx bacol
        beq ++
        dex
        beq +
        lda #36                 ; right
        sec
        sbc plen
        bne ++
+       lda #38                 ; centered
        sec
        sbc plen
        lsr
++      sta pcolm
        sta bl0
        lda #$a0
        jsr putc
        +rev $80
        jsr prints
        +rev 0
        lda bl0
        sec
        adc plen
        sta pcolm
        lda #$a0
        jmp putc
bl0     !byte 0

; hint: the text at A/Y centered on row X (blank first), as a hint
hint    sta dp
        sty dp + 1
        jsr clrin
        ldy #$ff
-       iny
        lda (dp), y
        bne -
        sty plen
        lda #39
        sec
        sbc plen
        lsr
        sta pcolm
        lda #MGREY
        sta pcl
        jmp prints
clrin   stx prow                ; row X blank, columns 1 to 38
        lda #1
        sta pcolm
        lda #32
        ldx #38
        jmp fillrow

; gkeys: the key bar's keys at A/Y, each: its column (+ $80: row 24, else
; 23; + $40: dark, nothing for it to do), its cap (1-8: that F-key; else
; the character), its word and a 0; 0 ends them
gkeys   sta zs
        sty zs + 1
gknext  ldy #0
        lda (zs), y
        beq gkend
        asl
        lda #23
        adc #0
        sta prow
        ldx #CYAN
        lda (zs), y
        and #$40
        beq +
        ldx #DGREY
+       stx pcl
        lda (zs), y
        and #$3f
        sta pcolm
        clc
        adc #3
        sta gdw
        iny
        lda (zs), y
        cmp #'9'
        bcs +
        cmp #'1'
        bcc +
        pha
        lda #$80 + 'F'
        jsr putc
        pla
+       jsr asc2scr
        ora #$80
        jsr putc
        lda gdw
        sta pcolm
        lda pcl
        cmp #CYAN
        bne +
        lda #WHITE
        sta pcl
+       lda #2
        jsr zsadd
        jsr gdtxt
        jsr prints
        jmp gknext
gkend   rts

; scrlbar: a list's scroll bar, 16 rows of column 39 from row Y on: X lines
; in all, the first one showing A; as much of it lit as shows. Nothing if
; they all fit
SBN     = 16
scrlbar cpx #SBN + 1
        bcc gkend
        sta gsa
        stx gsn
        sty prow
        lda #<(SBN * SBN)       ; (256) its length: 16 * 16 / lines, rounded
        sta num
        lda #>(SBN * SBN)
        jsr gsdiv
        sta gsl
        lda gsa                 ; where: the first * 16 / lines, rounded
        ldy #0
        sty num + 1
        ldx #4
-       asl
        rol num + 1
        dex
        bne -
        sta num
        lda num + 1
        jsr gsdiv
        sta gsw
        lda gsa                 ; (at the end: right down)
        clc
        adc #SBN
        cmp gsn
        bcc +
        lda #SBN
        sec
        sbc gsl
        sta gsw
+       ldx #0
-       stx gdi
        lda #39
        sta pcolm
        lda #MGREY
        sta pcl
        txa
        sec
        sbc gsw
        bcc +
        cmp gsl
        bcs +
        lda #LGREY
        sta pcl
        lda #$a0
        !byte $2c
+       lda #$66
        jsr putc
        inc prow
        ldx gdi
        inx
        cpx #SBN
        bne -
        rts
; gsdiv: (num, A its high byte) / lines, to the nearest
gsdiv   sta num + 1
        lda gsn
        lsr
        clc
        adc num
        sta num
        bcc +
        inc num + 1
+       ldx #0
-       lda num
        sec
        sbc gsn
        tay
        lda num + 1
        sbc #0
        bcc +
        sta num + 1
        sty num
        inx
        bne -
+       txa
        rts
gsa     !byte 0
gsn     !byte 0
gsl     !byte 0
gsw     !byte 0

; gdlg: a dialog box, what it says at A/Y; A = the button pressed (0 is the
; first), and carry clear if it's that one. The screen under it dims; the
; caller draws it again after.
;   0 its top row   1 rows   2 the frame's color   3 the button lit first
;   4 the one <- and RUN/STOP press   5 how many buttons
;   the title, 0; each button's text, 0; its texts, as gtext's
gdlg    sta gd
        sty gd + 1
        ldx #0                  ; dimmed
        lda #DGREY
-       sta COLRAM, x
        sta COLRAM + $100, x
        sta COLRAM + $200, x
        sta COLRAM + $2e8, x
        inx
        bne -
        jsr gdptr               ; (zs)
-       lda (zs), y
        sta gdr, y
        iny
        cpy #6
        bne -
        tya
        jsr zsadd
        lda gdr                 ; the frame: 34 wide, from column 3
        sta prow
        lda #$70
        ldx #$6e
        jsr gdline
        ldy gdh
        dey
        dey
        sty gdi
-       inc prow
        jsr gdfirst
        lda #G_V
        jsr putc
        lda #LGREY
        sta pcl
        lda #32
        ldx #32
        jsr fillrow
        lda gdk
        sta pcl
        lda #G_V
        jsr putc
        dec gdi
        bne -
        inc prow
        lda #$6d
        ldx #$7d
        jsr gdline
        lda gdr                 ; the title
        sta prow
        jsr gdtxt
        lda gdk
        ldy #1
        jsr baritem
        lda zs                  ; its texts, past the buttons'
        sta gdb
        lda zs + 1
        sta gdb + 1
        lda gdn
        sta gdi
-       jsr gdtxt
        dec gdi
        bne -
        lda zs
        ldy zs + 1
        jsr gtext
gdkeys  jsr gdbut
-       jsr GETIN
        beq -
        ldx gdsel
        cmp #$1d                ; right, down: the next
        beq gdright
        cmp #$11
        beq gdright
        cmp #$9d                ; left, up
        beq gdleft
        cmp #$91
        beq gdleft
        cmp #$0d
        beq gdend
        cmp #$5f                ; <- and RUN/STOP
        beq +
        cmp #$03
        bne -
+       ldx gdcan
gdend   txa
        cmp #1
        rts
gdright inx
        cpx gdn
        bcc +
        ldx #0
        beq +
gdleft  dex
        bpl +
        ldx gdn
        dex
+       stx gdsel
        jmp gdkeys

; gdbut: the buttons, the one lit in cyan
gdbut   lda gdb
        sta zs
        lda gdb + 1
        sta zs + 1
        lda gdr
        clc
        adc gdh
        sec
        sbc #3
        sta prow
        ldx #0
gdb1    stx gdi
        lda #LGREY
        cpx gdsel
        bne +
        lda #CYAN
+       sta pcl
        ldy gdn                 ; its column and width
        lda gdwid - 1, y
        sta gdw
        tya
        asl
        asl
        clc
        adc gdi
        tay
        lda gdcol - 4, y
        sta pcolm
        sta bl0
        lda #$a0
        ldx gdw
        jsr fillrow
        jsr gdtxt               ; its text, centered
        lda gdw
        and #1
        clc
        adc gdw
        sec
        sbc plen
        lsr
        clc
        adc bl0
        sta pcolm
        +rev $80
        jsr prints
        +rev 0
        ldx gdi
        inx
        cpx gdn
        bne gdb1
        rts
gdwid   !byte 14, 13, 9
gdcol   !byte 13, 0, 0, 0
        !byte 6, 21, 0, 0
        !byte 5, 15, 25, 0
; gdline: a row of the frame, corners A and X
gdline  stx gdi
        pha
        jsr gdfirst
        pla
        jsr putc
        lda #G_H
        ldx #32
        jsr fillrow
        lda gdi
        jmp putc
gdfirst lda #3
        sta pcolm
        lda gdk
        sta pcl
        rts
; gdtxt: dp = the text at zs, plen its length, zs past it
gdtxt   lda zs
        sta dp
        lda zs + 1
        sta dp + 1
        ldy #$ff
-       iny
        lda (zs), y
        bne -
        sty plen
        tya
        sec
        bcs +
zsadd   clc
+       adc zs
        sta zs
        bcc +
        inc zs + 1
+       rts
gdptr   lda gd
        sta zs
        lda gd + 1
        sta zs + 1
        ldy #0
        rts
gd      !word 0
gdr     !byte 0                 ; (these six in this order: the box's)
gdh     !byte 0
gdk     !byte 0
gdsel   !byte 0
gdcan   !byte 0
gdn     !byte 0
gdb     !word 0
gdi     !byte 0
gdw     !byte 0
