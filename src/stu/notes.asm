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

; sessnk (sesspage): the notes (rows 15-17, 36 a line) and the hotkeys
; (18-20, two a row: row 21 is the band's)
sessnk  jsr bxget
        bcs +
        lda BXNOTE
        bne ++
+       +put 15, 2, MGREY, t_snotes
        +put 16, 2, DGREY, t_snone
        jsr bxget
        bcc snkeys
        rts                     ; (no record: no hotkeys either)
++      +put 15, 2, MGREY, t_snotes
        lda BXNOTE + 36         ; (the first line, then the rest)
        pha
        lda #0
        sta BXNOTE + 36
        +put 16, 2, LGREY, BXNOTE
        pla
        sta BXNOTE + 36
        beq snkeys
        +put 17, 2, LGREY, BXNOTE + 36
snkeys  +put 18, 2, MGREY, t_skeys
        +put 18, 13, DGREY, t_skhint
        +fkey 19, 2, t_hk1, BXKEYS, 1
        +fkey 19, 21, t_hk2, BXKEYS + 16, 1
        +fkey 20, 2, t_hk3, BXKEYS + 32, 1
        +fkey 20, 21, t_hk4, BXKEYS + 48, 1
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

t_snotes !raw "Notes", 0
t_snone !raw "None: F2 on the board list adds them.", 0
t_skeys !raw "Hotkeys", 0
t_skhint !raw "1-4 sends one, with RETURN.", 0
t_hk1   !raw "1", 0
t_hk2   !raw "2", 0
t_hk3   !raw "3", 0
t_hk4   !raw "4", 0
