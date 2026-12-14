; StrikeTerm Ultimate - dialogs: a box with choices (c64u-2600's way: the
; cursor keys move, RETURN picks, or the choice's letter; RUN/STOP backs
; out), Yes/No before anything that changes the call, and the box over the
; board's screen
; by Chris Kewl

; pick: the choices at ptab (5 bytes each: row, column, letter, text),
; pn of them, psel highlighted first; A = the one picked (pcancel for
; RUN/STOP)
pick    jsr pdraw
-       jsr GETIN
        beq -
        cmp #$1d                ; CRSR right / down: the next
        beq +
        cmp #$11
        bne ++
+       ldx psel
        inx
        cpx pn
        bcc +
        ldx #0
+       stx psel
        jmp pick
++      cmp #$9d                ; CRSR left / up: the one before
        beq +
        cmp #$91
        bne ++
+       ldx psel
        bne +
        ldx pn
+       dex
        stx psel
        jmp pick
++      cmp #$0d                ; RETURN: this one
        bne +
        lda psel
        rts
+       cmp #$03                ; RUN/STOP: backing out
        bne +
        lda pcancel
        rts
+       and #$7f                ; a choice's letter
        sta pkey
        ldx #0
-       ldy #2
        jsr pget
        cmp pkey
        bne +
        txa
        rts
+       inx
        cpx pn
        bne -
        jmp pick + 3
pkey    !byte 0
pn      !byte 0
psel    !byte 0
pcancel !byte 0

; pdraw: each choice, the highlighted one reversed in white
pdraw   ldx #0
-       ldy #0
        jsr pget
        sta prow
        iny
        jsr pget
        sta pcolm
        ldy #3
        jsr pget
        sta dp
        iny
        jsr pget
        sta dp + 1
        lda #LGREY
        ldy #0
        cpx psel
        bne +
        lda #WHITE
        ldy #$80
+       sta pcl
        sty prev
        stx pdx
        jsr prints
        +rev 0
        ldx pdx
        inx
        cpx pn
        bne -
        rts
pdx     !byte 0
; pget: byte Y of choice X (X kept)
pget    sty pgy
        txa
        sta pgx
        asl
        asl
        clc
        adc pgx
        adc pgy
        tay
ptab    = * + 1
        lda $ffff, y
        ldy pgy
        rts
pgx     !byte 0
pgy     !byte 0

; dbox: the dialog's box, rows 9-15, its title (A/Y) on the top line
dbox    sta dt
        sty dt + 1
        lda #9
        sta prow
        lda #3
        sta pcolm
        lda #34
        sta bw
        lda #7
        sta bh
        lda #LGREY
        sta pcl
        jsr box
        lda #10                 ; the inside: blank
        sta lrow
-       lda lrow
        sta prow
        lda #4
        sta pcolm
        lda #32
        ldx #32
        jsr fillrow
        inc lrow
        lda lrow
        cmp #15
        bne -
        lda #9
        sta prow
        lda #5
        sta pcolm
        lda #WHITE
        sta pcl
        lda dt
        sta dp
        lda dt + 1
        sta dp + 1
        +rev $80
        jsr prints
        +rev 0
        rts
dt      !word 0

; ask: "Are you sure?" over this screen: the question at A/Y (row 10),
; Yes / No, No first. Carry clear: Yes
ask     sta dq
        sty dq + 1
        lda #<t_askt
        ldy #>t_askt
        jsr dbox
        lda #10
        sta prow
        lda #6
        sta pcolm
        lda #WHITE
        sta pcl
        lda dq
        sta dp
        lda dq + 1
        sta dp + 1
        jsr prints
        lda #<pyesno
        sta ptab
        lda #>pyesno
        sta ptab + 1
        lda #2
        sta pn
        lda #1                  ; No first, and RUN/STOP's
        sta psel
        sta pcancel
        jsr pick
        cmp #1                  ; (0, Yes: carry clear)
        rts
dq      !word 0
pyesno  !byte 12, 6, 'Y'            ; (one under the other, a row under
        !word t_yes             ; the question)
        !byte 13, 6, 'N'
        !word t_no
t_askt  !raw " Are you sure? ", 0
t_yes   !raw " Yes ", 0
t_no    !raw " No ", 0

; tdlg: a dialog over the board's screen: the screen kept (savet), then
; ANSI: a screen of its own; PETSCII: rows 8-16 cleared, in StrikeTerm's
; font (the board's stays outside them). tdone undoes the split
tdlg    jsr savet
        lda amode
        beq +
        jmp cls
+       lda $d018
        sta splitd
        lda #8
        sta lrow
-       lda lrow
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        inc lrow
        lda lrow
        cmp #17
        bne -
        lda #1
        sta split
        rts
tdone   lda #0
        sta split
        rts

; tback: back to the board's screen as it was
tback   jsr tdone
        jsr restt
        jmp terminal

; thang: C= F7 on the board's screen: hang up, if Yes; then its last
; screen, offline
thang   jsr tdlg
        lda #<t_qhang
        ldy #>t_qhang
        jsr ask
        bcs +
        jsr tdone
        jsr hangup
        jsr restt
        jmp terminal
+       jmp tback

; askhang: before a call starts while one is open: carry clear if it may
; be hung up (it is then)
askhang lda online
        bne +
        clc
        rts
+       lda #<t_qnew
        ldy #>t_qnew
        jsr ask
        bcs +
        jsr hangup
        clc
+       rts

t_qhang !raw "Hang up this call?", 0
t_qnew  !raw "A call is open. Hang it up?", 0
t_qquit !raw "Hang up and quit?", 0
