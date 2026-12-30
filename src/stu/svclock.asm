; StrikeTerm Ultimate - the Clock screen saver's box (saver.asm's svpick
; asks for it, through vtcall). Kept with VT102's code, under the KERNAL
; (VTKEEP), for the room.
; by Chris Kewl

; svpclk: the Clock (10 x 2): the time over the date, each centered, from
; the Ultimate's clock (clock.asm's ctxt: "Sun 12-20-2026, 6:12 PM"); no clock:
; the logo
svpclk  lda clkok
        bne +
        jmp svpstu
+       lda #10
        sta svw
        lda #2
        sta svh
        ldx #4                  ; the date (past its day, to the ','): row 1
        lda #','
        ldy #10
        sty svcrow
        ldy #LGREY
        jsr svcen
        inx                     ; (", ")
        inx
        lda #0                  ; the time: row 0, white
        ldy #0
        sty svcrow
        ldy #WHITE
; svcen: ctxt from X to the character A, centered in row svcrow (0 or
; 10) of the 10-wide box, color Y; X after it
svcen   sta svcend
        sty svccl
        stx svcx
        ldy #0                  ; its length
-       lda ctxt, x
        cmp svcend
        beq +
        cmp #0
        beq +
        inx
        iny
        cpy #10
        bne -
+       sty svleft
        lda #10                 ; from (10 - length) / 2
        sec
        sbc svleft
        lsr
        clc
        adc svcrow
        tay
        ldx svcx
-       lda ctxt, x
        cmp svcend
        beq +
        cmp #0
        beq +
        jsr asc2scr
        sta svbc, y
        lda svccl
        sta svbk, y
        inx
        iny
        dec svleft
        bne -
+       rts
svcend  !byte 0
svccl   !byte 0
svcx    !byte 0
svcrow  !byte 0

