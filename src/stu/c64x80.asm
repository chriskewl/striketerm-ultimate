; StrikeTerm Ultimate - C64 80: a C64 board in 80 columns (vt80.asm's image)
; by Chris Kewl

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
