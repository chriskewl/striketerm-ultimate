; the page the lab programs show, so nobody thinks the machine hangs
; (labmsg), and a slow pulse of the border while the screen's off (labbeat,
; from their loops: A, X, Y not kept)
labmsg  ldx #0
-       lda lmtext, x
        beq +
        jsr $ffd2
        inx
        bne -
+       rts
lmtext  !byte 147, 14, 5, 13, 13
        !pet "  StrikeTerm Modem Lab", 13, 13
        !byte 155
        !pet "  Claude is testing the modem.", 13
        !pet "  This C64 isn't hung.", 13, 13
        !byte 151
        !pet "  The screen can go dark for a while;", 13
        !pet "  then the color changes slowly.", 0
labbeat inc lb0
        bne +
        inc lb1
        bne +
        lda $d011
        and #$10
        bne ++
        ldx lb2
        inx
        txa
        and #3
        sta lb2
        tax
        lda lbc, x
        sta $d020
        rts
++      lda #0
        sta $d020
+       rts
lb0     !byte 0
lb1     !byte 0
lb2     !byte 0
lbc     !byte 0, 11, 6, 11
