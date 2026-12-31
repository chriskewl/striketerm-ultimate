; StrikeTerm Ultimate - Config's Load Backup: part 0 of stu.ovl, at OVL. The
; settings from the backup in STU's folder, over the ones at work, and to
; Flash; asked first. Config after it, saying how it went (its words at
; t_cpassn: cfmsg 5 green, 6 red). Read through RXBUF, not FILEBUF: that's
; ANSI's picture, a call's may be there
; by Chris Kewl
!source "cfgsyms.asm"
rstset_ lda #<d_rst
        ldy #>d_rst
        jsr gdlg
        lda #0
        bcc +
        jmp rsout               ; (Cancel)
+
        jsr cdhome
        bcs rsnone
        jsr iniopen             ; (stu.ini, here)
        bcs rsnone
        ldx #0
        stx cfnew
        stx lpos
        dex
        stx cur
        ldx #CFN                ; from the defaults on (as STU came: an old
-       lda svdefs, x           ; file doesn't have them all)
        sta cfset, x
        dex
        bpl -
rsread  lda #$04                ; READ_DATA, 200
        jsr dos
        lda #200
        jsr addch
        lda #0
        jsr addch
        jsr udo
        lda cnt
        beq rseof
        sta rsn
        lda #0
        sta rsi
-       ldx rsi
        lda RXBUF, x
        jsr inich
        inc rsi
        lda rsi
        cmp rsn
        bne -
        beq rsread
rseof   lda #$0a                ; the last line
        jsr inich
        jsr fclose
        lda cfnew
        beq +
        ldx #CFN                ; (a newer STU's: as it was)
-       lda cfsnap, x
        sta cfset, x
        dex
        bpl -
        inx
        stx cfnew
        ldx #rs_new - rs_ok
        bne rsred
+       jsr capply
        lda #2                  ; to Flash
        sta wsset
        ldx #rs_ok - rs_ok
        lda #5
        bne rsmsg
rsnone  ldx #rs_no - rs_ok
rsred   lda #6
rsmsg   pha
        ldy #0
-       lda rs_ok, x
        sta t_cpassn, y
        beq +
        inx
        iny
        bne -
+       pla
rsout   sta cfmsg
        lda wsset
        beq +
        jmp rstsav              ; (stu.asm: the writer takes this place)
+       jmp config
rsn     !byte 0
rsi     !byte 0
rs_ok   !raw "Backup Loaded", 0
rs_no   !raw "No Backup Found", 0
rs_new  !raw "Backup Is Newer", 0
d_rst   !byte 7, 11, WHITE, 1, 1, 2
        !raw "Load Backup", 0, "Load", 0, "Cancel", 0
        !byte 9, 5, WHITE
        !raw "Load the backup's settings?", 0
        !byte 11, 5, LGREY
        !raw "They're in STU's folder, and", 0
        !byte 12, 5, LGREY
        !raw "replace the ones on this C64.", 0
        !byte $ff
svdefs  +cfdefs
