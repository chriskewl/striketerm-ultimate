; StrikeTerm Ultimate - the bars' text to their sprites (high code: $c600-)
; by Chris Kewl

; sdraw: sbuf (24 bytes a row, 9 rows) -> both copies of the sprite data
; (sprite s: bytes s * 3 .. s * 3 + 2 of each row): the bar's rows 0-8;
; sdrawi: the info line's, 12-20
; The turbo off, the bar has sprites of its own (sbsep), so that nothing
; hangs on a line being met: a UP9600's byte holds everything up for four.
; Bank 3's are under the I/O chips (the side bars', which need the turbo),
; bank 2's where the overlays go, when the terminal has said nothing's there
; (or they stay the info line's). Rows 9-20 of them are cleared, and rows
; 0-9 of the info line's
sdraw   lda sbg2                ; (the interrupt paints the bar this color)
        sta sbg
        ldx #0
        lda cview
        bne sdrset
        lda sdf2                ; (about to go back to it: restt)
        bne sdrs2
        lda interm              ; bank 2 in use (ANSI's screen)?
        beq +
        lda vbmm
        beq +
        lda ovcur
        cmp #$ff
        bne sdrset
sdrs2   ldx #2
        !byte $2c
+       ldx #1
sdrset  stx sdsep
        lda #0                  ; the bar: sprite rows 0-8 from sbuf 0-8
        ldx #23                 ; and row 9 empty (itop; the side bars leave
-       sta sbuf + 9 * 24, x    ; theirs there)
        dex
        bpl -
        ldx #16                 ; other places: none while they're drawn (at
-       lda bx, x               ; 1 MHz it shows)
        cmp sbnow, x
        bne +
        dex
        bpl -
        bmi ++
+       lda cview
        bne ++
        sta sbhid
++      lda #0
        ldx #10
        ldy #0
        jsr sddo
        ldx #16
-       lda bx, x
        sta sbnow, x
        dex
        bpl -
        stx sbhid
        ldx sdsep
        stx sbsep
        ldx #0
        stx sdsep
        rts
sdsep   !byte 0
sdf2    !byte 0
sdrawi  lda #IROW * 3           ; the info line: rows 10-20 from sbuf 0-10
        ldx #11
        ldy #0
sddo    sta sdy0
        stx sdn
        sty sdx0
        lda #0
        sta ss
sdlp    lda $01                 ; (its own sprites: RAM under the I/O chips;
        pha                     ; interrupts: irqfe)
        lda sdsep
        beq sdl2
        lda #$34
        sta $01
sdl2
--      lda ss                  ; sprite ss: sd3 / sd2 = its data
        lsr
        lsr
        sta sd3 + 1
        lda ss
        and #3
        asl
        asl
        asl
        asl
        asl
        asl
        sta sd3
        sta sd2
        lda sd3 + 1
        clc
        adc #>SPR3
        sta sd3 + 1
        sec
        sbc #(SPR3 - SPR2) >> 8 ; (bank 2's copy: $4000 lower; not during
        ldx x2off               ; a transfer, whose code is there: bank 3
        beq +                   ; twice instead)
        lda sd3 + 1
+       sta sd2 + 1
        lda sdsep
        beq sdown
        ldy #IROW * 3 - 1       ; (none of the bar in the info line's)
        lda #0
-       sta (sd3), y
        sta (sd2), y
        dey
        bpl -
        lda sd3 + 1             ; its own
        clc
        adc #>(SPB3 - SPR3)
        sta sd3 + 1
        ldx sdsep
        dex
        beq +
        lda sd2 + 1
        clc
        adc #>(SPB2 - SPR2)
        !byte $2c
+       lda sd3 + 1
        sta sd2 + 1
        ldy #62
        lda #0
-       sta (sd3), y
        sta (sd2), y
        dey
        cpy #IROW * 3 - 1
        bne -
sdown
        lda ss                  ; its bytes in each sbuf row: from ss * 3
        asl
        adc ss
        sta sdb
        lda sdy0
        sta sdy
        ldx sdx0
-       lda srlo, x             ; sbuf row x
        clc
        adc sdb
        sta sz
        lda srhi, x
        adc #0
        sta sz + 1
        stx sdr
        ldy #2
sdcp    lda (sz), y
        sta sd3b, y
        dey
        bpl sdcp
        ldy sdy
        lda sd3b
        sta (sd3), y
        sta (sd2), y
        iny
        lda sd3b + 1
        sta (sd3), y
        sta (sd2), y
        iny
        lda sd3b + 2
        sta (sd3), y
        sta (sd2), y
        iny
        sty sdy
        ldx sdr
        inx
        cpx sdn
        bne -
        inc ss
        lda ss
        cmp #8
        beq +
        jmp --
+       pla
        sta $01
        rts
sdn     !byte 0
sdx0    !byte 0
sdb     !byte 0
sdy     !byte 0
sdr     !byte 0
sd3b    !byte 0, 0, 0

; chip: the text at A/Y highlighted from pixel X: a block (rows 0-8, 2
; pixels either side) with the text cut out of it; sx after it. cmax
; (normally 192) clips it
chip    stx cx
        jsr swidth
        lda cx                  ; the block: cx to cx + sw + 2
        clc
        adc sw
        adc #3
        cmp cmax
        bcc +
        lda cmax
+       sta cx1
        ldx cx
-       txa                     ; pixel x: its byte and bit, all 9 rows
        lsr
        lsr
        lsr
        tay
        txa
        and #7
        sta cb
        stx cxx
        ldx cb
        lda cbit, x
        sta cb
        sty cbyte
        ldx #0
--      lda srlo, x             ; each row of the highlight
        clc
        adc cbyte
        sta sd3
        lda srhi, x
        adc #0
        sta sd3 + 1
        ldy #0
        lda (sd3), y
        ora cb
        sta (sd3), y
        inx
        cpx chiph
        bne --
        ldx cxx
        inx
        cpx cx1
        bne -
        lda cx                  ; the text, cut out
        clc
        adc #2
        sta sx
        lda cx1
        sta sxmax
        lda sz
        ldy sz + 1
        jsr stxt
        lda cx1
        sta sx
        lda #192
        sta cmax
        rts
cx      !byte 0
cx1     !byte 0
cxx     !byte 0
cb      !byte 0
cmax    !byte 192
cbyte   !byte 0
chiph   !byte 9                 ; the highlights' rows (bar 9, info 11)
cbit    !byte $80, $40, $20, $10, $08, $04, $02, $01

