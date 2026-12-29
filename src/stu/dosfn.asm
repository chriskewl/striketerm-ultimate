; StrikeTerm Ultimate - files through the Ultimate's DOS (the loader and the
; program both have it)
; by Chris Kewl

; ------------------------------------------------------------------ DOS
; dos: start a DOS command A
dos     ldx #1
        jmp cmd3

; addstr: the 0-terminated ASCII text at zs to the command
addstr  ldy #0
-       lda (zs), y
        beq +
        sty dosy
        jsr addch
        ldy dosy
        iny
        bne -
+       rts
dosy    !byte 0

; dosok: send, read the answer to RXBUF; carry clear if the status is 00
dosok   jsr udo
        !ifdef STAMP {          ; (the loader of a test build keeps the
        !ifdef HOMEHINT {       ; answers at $3000, 32 bytes each: the command
        lda CMDBUF + 1          ; and its status)
dlg0    sta $3000
        ldx #0
-       lda STAT, x
dlg1    sta $3001, x
        inx
        cpx #31
        bne -
        lda dlg0 + 1
        clc
        adc #32
        sta dlg0 + 1
        sta dlg1 + 1
        inc dlg1 + 1
        bcc +
        inc dlg0 + 2
        inc dlg1 + 2
        lda dlg0 + 2            ; ($3000-$4fff, round again)
        cmp #$50
        bcc +
        lda #$30
        sta dlg0 + 2
        sta dlg1 + 2
+
        }
        }
        jsr statcode
        cmp #1
        rts

; cdstr: CHANGE_DIR to the text at zs; carry clear if it worked
cdstr   lda #$11
        jsr dos
        jsr addstr
        jmp dosok

; getpath: GET_PATH -> the 0-terminated text at zd (95 at most)
getpath lda #$12
        jsr dos
        jsr udo
        ldy #0
-       cpy cnt
        beq +
        cpy #95
        beq +
        lda RXBUF, y
        sta (zd), y
        iny
        bne -
+       lda #0
        sta (zd), y
        rts

; fclose: CLOSE_FILE
fclose  lda #$03
        jsr dos
        jmp udo

