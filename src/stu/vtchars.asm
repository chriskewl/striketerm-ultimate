; StrikeTerm Ultimate - characters put in and taken out of a row, for
; VT102 (vt102.asm) and C64 80 (vt80.asm), each in its own image
; by Chris Kewl

vtn     !byte 0
vtr     !byte 0
vtd     !byte 0
vts     !byte 0
vtc     !byte 0
vtbuf   !fill 8, 0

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
