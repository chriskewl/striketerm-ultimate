; StrikeTerm Ultimate - a board's notes and hotkeys: shown on the Session
; page (sesspage), the hotkeys sent from there (1-4). They're read from
; the called board's record (bsidx) when they're wanted. Part of the high
; code ($c600-).
; by Chris Kewl

BXNOTE  = RECBUF + R_NOTE       ; (recptr brings the record here)
BXKEYS  = RECBUF + R_KEY1

; bxtake (selboard): the called board, for its notes and hotkeys
bxtake  lda sel
        jsr bmap
        !byte $2c
; bxclr: none (Quick Connect's boards have no record)
bxclr   lda #$ff
        sta bsidx
        rts
bsidx   !byte $ff

; bxget: carry clear with the session's record in RECBUF
bxget   lda bsidx
        cmp #$ff
        beq +
        cmp nboards
        bcs +
        jsr recptr
        clc
        rts
+       sec
        rts

; hotkey (the Session page's keys): A '1'-'4' sends that hotkey's text and
; RETURN to the board (PETSCII to C64 boards); carry clear when it did
hotkey  sec
        sbc #'1'
        cmp #4
        bcs hknot
        asl
        asl
        asl
        asl
        sta hkx
        lda online
        beq hknot
        jsr bxget
        bcs hknot
        ldx hkx
        lda BXKEYS, x
        beq hknot               ; (an empty one)
        ldy #0
-       lda BXKEYS, x
        beq +
        jsr hkpet
        sta TXB, y
        inx
        iny
        bne -
+       lda #$0d
        sta TXB, y
        iny
        sty txn
        jsr netsendb
        clc
        rts
hknot   sec
        rts
hkx     !byte 0

; hkpet: the text's letter A as the board wants it: C64 boards PETSCII
; (a-z $41-$5a, A-Z $c1-$da), ANSI boards ASCII as it is. X, Y kept
hkpet   pha
        lda btype
        beq +
        pla
        rts
+       pla
        cmp #'a'
        bcc +
        cmp #'z' + 1
        bcs +
        and #$df
        rts
+       cmp #'A'
        bcc +++
        cmp #'Z' + 1
        bcs +++
        ora #$80
+++     rts

