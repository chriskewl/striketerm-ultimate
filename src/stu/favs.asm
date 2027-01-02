; StrikeTerm Ultimate - the board list's * (in the call's part of stu.ovl, part
; 10, where there's room; at OVL + 11): a favorite, or not any more (asked
; first, if CONFIG says), and saved. To the GUI Standard: Saving: Favorites,
; then Favorited: or Removed: and the board's name (list.asm)
; by Chris Kewl

favask  lda sel
        jsr bmap
        sta lmsgb
        jsr recptr
        ldy #R_FAV
        lda (dp), y
        beq +
        lda cfaskr
        bne +
        lda dp                  ; (its name in the box: 3)
        sta gtsrc
        lda dp + 1
        sta gtsrc + 1
        lda #<d_unfav
        ldy #>d_unfav
        jsr gdlg
        lda #<bname
        sta gtsrc
        lda #>bname
        sta gtsrc + 1
        bcs favno
+       lda lmsgb
        jsr recptr
        ldx #1
        ldy #R_FAV
        lda (dp), y
        beq +
        inx
+       stx lmsg
        eor #1
        sta (dp), y
        jsr recput
        ldx #22
        jsr barbeg
        lda #<t_fvsav
        sta dp
        lda #>t_fvsav
        sta dp + 1
        lda #YELLOW
        ldy #0
        jsr baritem
        jsr barend
        jmp blsave
favno   jmp boardlist
t_fvsav !raw "Saving: Favorites", 0
d_unfav !byte 7, 10, WHITE, 1, 1, 2
        !raw "Remove Favorite", 0, "Remove", 0, "Keep", 0
        !byte 9, 5, WHITE, 3, 0
        !byte 11, 5, LGREY
        !raw "Are you sure you wish to", 0
        !byte 12, 5, LGREY
        !raw "remove this from Favorites?", 0
        !byte $ff
