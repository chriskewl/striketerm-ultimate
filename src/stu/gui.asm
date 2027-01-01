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
        jsr gtext
; hfacts: its two ends: the CPU's speed and the REU's size (Config: CPU and
; REU)
hfacts  lda #0
        sta prow
        sta num + 1
        sta num + 2
        lda #DGREY
        sta pcl
        lda cftop
        bne *+3
        rts
        lda ok_turbo
        beq hf1
        lda cfview
        bne hf1
        lda hfmhz
        bne ++
        sei                     ; 327,680 cycles: 81 lines at 64 MHz, 108 at
-       lda $d012               ; 48
        cmp #16
        bne -
        ldx #0
        ldy #0
-       dex
        bne -
        dey
        bne -
        lda $d012
        cli
        ldy #64
        cmp #16 + 95
        bcc +
        ldy #48
+       tya
        sta hfmhz
        !byte $2c
hf1     lda #1
++      sta num
        jsr hfnum
        ldy #1
        sty pcolm
        lda #<t_mhz
        ldy #>t_mhz
        jsr hfadd
        jsr tbprint
        lda rph                 ; (half its 64K banks)
        ldy #0
        sty num + 1
        cmp #8
        bcs +
        lsr                     ; * 128
        ror num
        sta num + 1
        lda num
        and #$80
        sta num
        lda #<t_kb
        ldy #>t_kb
        bne ++
+       lsr
        lsr
        lsr
        sta num
        lda #<t_mb
        ldy #>t_mb
++      pha
        tya
        pha
        jsr hfnum
        pla
        tay
        pla
        jsr hfadd
        stx plen
        lda #39
        sec
        sbc plen
        sta pcolm
        jmp tbprint
hfr     rts
hfmhz   !byte 0
hfnum   ldx #0                  ; num in digits, to tbuf
        stx gtx
        jsr numstr
        lda #<numtxt
        ldy #>numtxt
        ldx gtx
hfadd   sta dp                  ; the text at A/Y to tbuf from X
        sty dp + 1
        ldy #0
-       lda (dp), y
        sta tbuf, x
        beq +
        inx
        iny
        bne -
+       rts
t_mhz   !raw " MHz", 0
t_kb    !raw "KB", 0
t_mb    !raw "MB", 0
gt_head !byte 0, 8, WHITE
t_name1 !raw "Strike", 0
        !byte 0, 14, LRED
        !raw "Term", 0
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
        adc shcof
        sta zd + 1
        lda #39
        sta bacol
baloop  ldy bacol
        lda (sp), y
        bmi banext              ; (a label)
        ldx #1                  ; X: how far the nearest label is
-       txa
        clc
        adc bacol
        tay
        cpy #40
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
        bpl baloop
        jmp shend
bacols  !byte LGREY, LGREY, MGREY, MGREY, DGREY
bacol   !byte 0
; barbeg: row X: the line, and a square corner at each end: down on the
; title bar (row 1), up on the status bar
barbeg  jsr shbeg
        stx prow
        lda #DGREY
        sta pcl
        lda #0
        sta pcolm
        lda #$70
        dex
        beq +
        lda #$6d
+       pha
        jsr putc
        lda #G_H
        ldx #38
        jsr fillrow
        pla
        eor #$1e                ; ($70 to $6e, $6d to $7d below)
        cmp #$6e
        beq +
        lda #$7d
+       jmp putc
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

; hint: the text at A/Y on row X (blank first), as a hint: centered or
; left, plain or on a strip (Config's Look)
hint    sta dp
        sty dp + 1
        jsr shbeg
        lda #MGREY
        jsr hstrip
        ldy #$ff
-       iny
        lda (dp), y
        bne -
        sty plen
        lda #2
        ldy cfhpos
        bne +
        lda #39
        sec
        sbc plen
        lsr
+       ldy #MGREY
        jsr hprint
        jmp shend
hprint  sta pcolm
        sty pcl
        lda cfhsty
        beq +
        +rev $80
+       jsr prints
        +rev 0
        rts
; hstrip: row X blank, or (inverted) a strip in color A
hstrip  ldy cfhsty
        beq clrin
        sta pcl
        stx prow
        lda #1
        ldx #38
hstr1   sta pcolm
        lda #$a0
        jmp fillrow
; hintnf: row X: the name in tbuf at the left, the fact at zs at the right
; (left out if the name's too long)
hintnf  jsr shbeg
        jsr hinf1
        jmp shend
hinf1   lda #LGREY
        jsr hstrip
        lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        lda #2
        ldy #LGREY
        jsr hprint
        ldx plen
        inx
        inx
        stx gtx                 ; (the name's end)
        lda zs
        sta dp
        lda zs + 1
        sta dp + 1
        ldy #$ff
-       iny
        lda (dp), y
        bne -
        sty plen
        lda #38
        sec
        sbc plen
        tay
        dey
        cpy gtx
        bcs *+3
        rts
        ldx cfhsty
        beq +
        ldx #MGREY              ; (its strip, from a column before it)
        stx pcl
        sta gtx
        sec
        lda plen
        adc #1
        tax
        tya
        jsr hstr1
        lda gtx
+       ldy #MGREY
        jmp hprint
shclr   jsr shbeg               ; (row X blank, out of sight)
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
gkrow   = * + 1                 ; (23, or 24)
        lda #23
        adc #0
        sta prow
gkcap   = * + 1                 ; (its caps: yellow while typing)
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
        cmp #DGREY
        beq +
        lda #WHITE
        sta pcl
+       lda #2
        jsr zsadd
        jsr gdtxt
        jsr prints
        jmp gknext
gkend   rts

; sides: the box's sides, columns 0 and 39: from the title bar's corners down
; to a list (row Y) and its scroll bar, and from its end (row A) down to the
; status bar's, two rows on
; barcfs, barlst: Config's title bar and the board list's, then these
barcfs  jsr bar
        ldy #3                  ; (rows 3-20)
        lda #21
        bne sides
barlst  jsr bar
        ldy #4                  ; (rows 4-19; two columns: 2-19)
        lda cfcols
        beq *+4
        ldy #2
        lda #20
sides   sta gdi
        sty gdw
        ldy #2
-       sty prow
        cpy gdw                 ; (the list: over it)
        bne +
        ldy gdi
        sty prow
+       lda #DGREY
        sta pcl
        lda #0
        jsr +
        lda #39
        jsr +
        ldy prow
        iny
        tya
        clc
        sbc gdi
        cmp #1
        bne -
        rts
+       sta pcolm
        lda #G_V
        jmp putc

; scrlbar: a list's scroll bar, gsbn rows (16, unless set) of column 39 from
; row Y on: X lines in all, the first one showing A; as much of it lit as
; shows. Nothing if they all fit
gsbn     !byte 16
scrlbar cpx gsbn
        beq gkend
        bcc gkend
        sta gsa
        stx gsn
        sty prow
        lda gsbn                 ; its length: rows * rows / lines, rounded
        jsr gsmul
        sta gsl
        lda gsa                 ; where: the first * rows / lines, rounded
        jsr gsmul
        sta gsw
        lda gsa                 ; (at the end: right down)
        clc
        adc gsbn
        cmp gsn
        bcc +
        lda gsbn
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
        cpx gsbn
        bne -
        rts
; gsmul: A * gsbn / lines, to the nearest
gsmul   sta gsw
        lda gsn                 ; (half of them first: rounded)
        lsr
        sta num
        lda #0
        sta num + 1
        ldx gsbn
-       lda num
        clc
        adc gsw
        sta num
        bcc +
        inc num + 1
+       dex
        bne -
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

shbuf    !fill 40, 0             ; (its colors a page on, past the code)
; shbeg: row X is drawn out of sight from here on (it starts as what's
; there), till shend puts it on the screen whole: at 1 MHz a line that's
; blanked, then written, flickers. Both keep A, X and Y
shbeg  jsr shend              ; (one still open)
        pha
        tya
        pha
        stx rbrow
        lda rowlo, x
        sta shl_
        lda rowhi, x
        sta shh_
        jsr rbadr
        ldx #39
rbs1    lda SCREEN, x
        sta shbuf, x
rbc1    lda COLRAM, x
        sta shbuf + $100, x
        dex
        bpl rbs1
        ldx rbrow
        lda #<shbuf
        sta rowlo, x
        lda #>shbuf
        sta rowhi, x
        lda #1
        sta shcof
        pla
        tay
        pla
        rts
shend  pha
        txa
        pha
        ldx rbrow
        bmi rbno
        lda shl_
        sta rowlo, x
        lda shh_
        sta rowhi, x
        ldx #39
-       lda shbuf + $100, x
rbc2    sta COLRAM, x
        lda shbuf, x
rbs2    sta SCREEN, x
        dex
        bpl -
        stx rbrow
        lda #(>COLRAM) - (>SCREEN)
        sta shcof
rbno    pla
        tax
        pla
        rts
; rbadr: the four copies' addresses
rbadr   lda shl_
        sta rbs1 + 1
        sta rbs2 + 1
        sta rbc1 + 1
        sta rbc2 + 1
        lda shh_
        sta rbs1 + 2
        sta rbs2 + 2
        clc
        adc #(>COLRAM) - (>SCREEN)
        sta rbc1 + 2
        sta rbc2 + 2
        rts
rbrow   !byte $ff
shl_     !byte 0
shh_     !byte 0
; shmov: row X on the screen to row Y (columns 0 to 38; both kept)
shmov  lda rowlo, x
        sta rms1 + 1
        sta rms2 + 1
        lda rowhi, x
        sta rms1 + 2
        clc
        adc #(>COLRAM) - (>SCREEN)
        sta rms2 + 2
        lda rowlo, y
        sta rmd1 + 1
        sta rmd2 + 1
        lda rowhi, y
        sta rmd1 + 2
        clc
        adc #(>COLRAM) - (>SCREEN)
        sta rmd2 + 2
        txa
        pha
        ldx #38
rms2    lda COLRAM, x
rmd2    sta COLRAM, x
rms1    lda SCREEN, x
rmd1    sta SCREEN, x
        dex
        bpl rms2
        pla
        tax
        rts
        !if * > shbuf + $100 { !error "gui: shbuf" }
        !fill shbuf + $100 - *, 0
        !fill 40, 0

; gdlg: a dialog box, what it says at A/Y; A = the button pressed (0 is the
; first), and carry clear if it's that one. The screen under it dims; the
; caller draws it again after.
;   0 its top row   1 rows   2 the frame's color   3 the button lit first
;   4 the one <- and RUN/STOP press   5 how many buttons
;   the title, 0; each button's text, 0; its texts, as gtext's
gdlg    sta gd
        sty gd + 1
        jsr gddim
        jsr gdptr               ; (zs)
-       lda (zs), y
        sta gdr, y
        iny
        cpy #6
        bne -
        tya
        jsr zsadd
        jsr gdbox
        jsr gdtxt               ; the title
        jsr gdttl
        jmp gdlg1
gddim   ldx #0                  ; the screen dimmed
        lda #DGREY
-       sta COLRAM, x
        sta COLRAM + $100, x
        sta COLRAM + $200, x
        sta COLRAM + $2e8, x
        inx
        bne -
        rts
gdbox   lda gdr                 ; the frame: 34 wide, from column 3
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
        jmp gdline
gdttl   lda gdr                 ; (the title, at dp)
        sta prow
        lda gdk
        ldy #1
        jmp baritem
gdlg1   lda zs                  ; its texts, past the buttons'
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
        tax
        jsr shbeg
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
        beq *+5
        jmp gdb1
        jmp shend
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

; gpick: a box to pick one of a list: its title at gpt, what it asks at gpq,
; the choices' texts at gpo (their addresses), gpn of them; A the one it is
; now. A = the one picked, or carry set: Cancel. (The caller draws the
; screen again)
gpick   sta gpcur               ; ($ff: none of them)
        cmp #$ff
        bne +
        lda #0
+       sta gpsel
        jsr gddim
        lda gpn
        clc
        adc #8
        sta gdh
        lda #23
        sec
        sbc gdh
        lsr
        sta gdr
        lda #WHITE
        sta gdk
        jsr gdbox
        lda gpt
        sta dp
        lda gpt + 1
        sta dp + 1
        jsr gdttl
        ldx gdr
        inx
        inx
        stx prow
        lda #5
        sta pcolm
        lda #WHITE
        sta pcl
        lda gpq
        sta dp
        lda gpq + 1
        sta dp + 1
        jsr prints
        lda #<t_gpok
        sta gdb
        lda #>t_gpok
        sta gdb + 1
        lda #2
        sta gdn
        lda #<t_gph
        ldy #>t_gph
gphr    = * + 1                 ; (the hint's row: the board list's is 21)
        ldx #22
        jsr hint
gplist  lda #$ff                ; in the list: no button lit
        sta gdsel
gpdraw  jsr gdbut
gprows  jsr gpall
gpkeys  jsr GETIN
        beq gpkeys
        cmp #$5f
        beq gpcan
        cmp #$03
        beq gpcan
        ldx gpsel
        ldy gdsel
        bpl gpbkey
        cmp #$91
        beq gpkup
        cmp #$11
        beq gpkdn
        cmp #$0d
        bne gpkeys
        stx gpcur               ; picked: the ball there, OK lit
gptobut lda #$ff
        sta gpsel
        lda #0
gpbset  sta gdsel
        jmp gpdraw
gpkup    dex
        bmi gpkeys
        stx gpsel
        bpl gprows
gpkdn  inx
        cpx gpn
        beq gptobut
        stx gpsel
        bne gprows
gpbkey  cmp #$91                ; on the buttons
        bne +
        lda gpcur
        sta gpsel
        bpl gplist
+       cmp #$9d
        bne +
        lda #0
        beq gpbset
+       cmp #$1d
        bne +
        lda #1
        bne gpbset
+       cmp #$0d
        bne gpkeys
        tya
        bne gpcan
        lda gpcur
        clc
        rts
gpcan   sec
        rts
gpall   ldx #0                  ; the choices
-       stx gdi
        txa
        sec
        adc gdr
        adc #3
        sta prow
        lda #5
        sta pcolm
        ldx #MGREY
        ldy #0
        lda gdi
        cmp gpsel
        bne +
        ldx #CYAN
        ldy #$80
+       stx pcl
        sty prev
        lda #'('
        ora prev
        jsr putc
        ldx gdi
        lda #32
        cpx gpcur
        bne ++
        lda #$c0                ; (the ball, green; lit: reversed)
        ldy prev
        beq +++
        lda #$5d
        bne +++
++      ldy #0
        beq ++++
+++     ldy prev
        bne ++++
        ldy #LGREEN
        sty pcl
++++    ora prev
        jsr putc
        ldy prev
        bne +
        ldy #MGREY
        sty pcl
+       lda #')'
        ora prev
        jsr putc
        inc pcolm
        ldx #LGREY
        lda prev
        beq +
        ldx #WHITE
+       stx pcl
        +rev 0
        lda gpo
        sta zs
        lda gpo + 1
        sta zs + 1
        lda gdi
        asl
        tay
        lda (zs), y
        sta dp
        iny
        lda (zs), y
        sta dp + 1
        jsr prints
        ldx gdi
        inx
        cpx gpn
        beq *+5
        jmp -
        rts
gpt     !word 0
gpq     !word 0
gpo     !word 0
gpn     !byte 0
gpcur   !byte 0
gpsel   !byte 0
t_gpok  !raw "OK", 0, "Cancel", 0
t_gph   !raw "RETURN Picks One.", 0

!source "cfgini.asm"
