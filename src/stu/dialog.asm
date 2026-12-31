; StrikeTerm Ultimate - the dialog boxes over the board's screen, and the
; question before a call ends (the boxes themselves: gui.asm)
; by Chris Kewl

; tdlg: a dialog over the board's screen: the screen kept (savet), then
; ANSI: a screen of its own; PETSCII: rows 8-16 cleared, in StrikeTerm's
; font (the board's stays outside them). tdone undoes the split
tdlg    jsr savet
        lda amode
        beq +
        jmp cls
+       lda $d018
        sta splitd
        jsr tdblnk
        lda #1
        sta split
        rts
; tdblnk: rows 8 to 16 blank
tdblnk  lda #8
        sta lrow_
-       lda lrow_
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        inc lrow_
        lda lrow_
        cmp #17
        bne -
        rts
tdone   lda split               ; (the box gone first: it'd show in the
        beq +                   ; board's font)
        jsr tdblnk
        lda #0
        sta split
+       rts

; tback: back to the board's screen as it was
tback   jsr tdone
        jsr restt
        jmp terminal

; thang: C= F7 on the board's screen: hang up, if Yes; then its last
; screen, offline
thang   jsr tdlg
        jsr askup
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
+       jsr askup
        bcs +
        jsr hangup
        clc
+       rts

; askup: "Hang up this call?"; carry clear: yes
askup   lda #<d_hang
        ldy #>d_hang
        jmp gdlg
d_hang  !byte 8, 9, WHITE, 1, 1, 2
        !raw "Hang Up", 0, "Hang Up", 0, "Stay", 0
        !byte 10, 5, WHITE
        !raw "Hang up this call?", 0
        !byte 11, 5, LGREY
        !raw "This ends your ", 2, "call.", 0
        !byte $ff
