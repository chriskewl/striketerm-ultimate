; StrikeTerm Ultimate - the board editor's words: part 20 of stu.ovl, at
; CFTXT ($7800, what's there kept in the REU meanwhile) while it's open
; by Chris Kewl
k_ed    !raw 1 + $80, "1Save", 0, 11 + $c0, "3Undo", 0, 21 + $80, "2Back", 0, 31 + $80, "7Help", 0, 0
k_edu   !raw 11 + $80, "3Undo", 0, 0
k_edt   !raw 1 + $80, "1Done", 0, 11 + $80, "3Undo", 0, 30 + $80, "_Cancel", 0, 0
d_edis  !byte 8, 9, WHITE, 1, 1, 2
        !raw "Unsaved Changes", 0, "Discard", 0, "Keep Editing", 0
        !byte 10, 5, WHITE
        !raw "Throw away your changes?", 0
        !byte 11, 5, LGREY
        !raw "They haven't been saved.", 0
        !byte $ff
        !if (* & 255) > 180 { !align 255, 0 }
t_newt  !raw "New Board", 0
t_editt !raw "Edit Board: ", 0
t_ftype !raw "Type", 0
t_qtype !raw "What the board speaks.", 0
t_fcols !raw "Columns", 0
t_qcols !raw "How wide its screens are.", 0
        !if >t_newt != >t_qcols { !error "edit: over a page" }
        !if (* & 255) > 190 { !align 255, 0 }
t_needname !raw "It Needs a Name", 0
t_needhost !raw "It Needs an Address", 0
t_porthg !raw "The Port Is Too High", 0
        !if >t_needname != >t_porthg { !error "edit: over a page" }
t_edsav !raw "Saving", 0
t_editg !raw "Editing: ", 0
t_edj   !raw "Just type. Up to ", 0
t_edj2  !raw " characters.", 0
t_c40   !raw "40", 0
t_c80   !raw "80", 0
        !if >t_c40 != >t_c80 { !error "edit: 40 over a page" }
t_boardw !raw "Board "
t_none  !raw 0
t_edelb !raw "   Delete Board  ", 0
t_fname !raw "Name", 0
t_fhost !raw "Address", 0
t_fport !raw "Port", 0
t_ffav  !raw "Favorite", 0
t_fsave !raw "Save To", 0
t_fnote !raw "Notes", 0
t_fk1   !raw "Hotkey 1", 0
t_fk2   !raw "Hotkey 2", 0
t_fk3   !raw "Hotkey 3", 0
t_fk4   !raw "Hotkey 4", 0
t_hlnote !raw "Shown on its Session page.", 0
t_hlkey !raw "Sent with RETURN, in a call.", 0
t_hlname !raw "What the list calls it.", 0
t_hlhost !raw "Like bbs.example.com.", 0
t_hlport !raw "Telnet's is 23. Many use 6400.", 0
t_hltype !raw "C64: PETSCII. ANSI: PC. VT: Unix.", 0
t_hlcols !raw "40, or 80 for C128 boards.", 0
t_hlfav !raw "F4 on the list shows these.", 0
t_hlsave !raw "Where its downloads go.", 0
t_hldel !raw "RETURN takes it off the list.", 0
t_dfdef !raw "downloads/", 0

; ------------------------------------------------------------------ typing
; etype: field efld typed in: A the first letter, or 0: what's there
etype   pha
        lda efld
        jsr efield
        jsr etcopy              ; (elen)
        pla
        beq +
        ldy #0
        sty elen
        jsr etadd
+       ldx #0                  ; "Editing: Address"
        ldy #<t_editg
        lda #>t_editg
        jsr eadd
        ldy efld
        lda enamehi, y
        pha
        lda enamelo, y
        tay
        pla
        jsr eadd
        lda #YELLOW
        ldy #0
        jsr ebart
        ldx #0                  ; "Just type. Up to 63 characters."
        ldy #<t_edj
        lda #>t_edj
        jsr eadd
        ldy efld
        lda emax, y
        tay
        jsr eaddn
        ldy #<t_edj2
        lda #>t_edj2
        jsr eadd
        lda #<tbuf
        ldy #>tbuf
        ldx #22
        jsr hint
        ldx #24
        jsr clrin
        lda #YELLOW
        sta gkcap
        lda #<k_edt
        ldy #>k_edt
        jsr gkeys
        lda #CYAN
        sta gkcap
etdraw  ldx efld
        lda erow, x
        sta prow
        tax
        jsr shbeg
        lda #EVAL - 1
        sta pcolm
        lda #MGREY
        sta pcl
        lda #32
        jsr putc
        lda #$64
        ldx #25
        jsr fillrow
        lda #32
        jsr putc
        lda #EVAL
        sta pcolm
        lda #WHITE
        sta pcl
        lda elen                ; its last 24, and the cursor
        sec
        sbc #24
        bcs +
        lda #0
+       clc
        adc #<etx
        ldy #>etx
        bcc +
        iny
+       jsr eput
        lda #$a0
        jsr putc
        jsr shend
-       jsr GETINT
        beq -
        cmp #$0d                ; RETURN: done, and on to the next
        beq +
        cmp #$85
        bne ++
+       jmp etdone
++
        cmp #$5f
        beq +
        cmp #$03
        bne ++
+       jmp etcan
++
        cmp #$86
        bne +
        jsr etcopy              ; F3: as it was before
        jmp etdraw
+       cmp #$93                ; CLR
        bne +
        lda #0
        sta elen
        sta etx
        beq etdraw2
+       cmp #$14
        bne +
        ldy elen
        beq etdraw2
        dey
        jmp etend
+       jsr eletter
        beq -
        ldy elen
        jsr etadd
etdraw2 jmp etdraw
etend   sty elen
        lda #0
        sta etx, y
        beq etdraw2
etadd   ldx efld
        pha
        tya
        cmp emax, x
        pla
        bcs +
        sta etx, y
        iny
        sty elen
        lda #0
        sta etx, y
+       rts
etcopy  jsr eptr
        ldy #$ff
-       iny
        lda (zd), y
        sta etx, y
        bne -
        sty elen
        rts
etdone  pha
        jsr eptr
        ldy #$ff
-       iny
        lda etx, y
        sta (zd), y
        bne -
        pla
        cmp #$0d
        bne etcan
        ldx efld
        jsr etover
        jmp edown
etcan   jsr etover
        jmp ekeys
etover  lda efld                ; (the page's own bar, hint and keys again)
        jsr efield
        jsr ehint
        jsr ebar
        ldx efld
        rts
; eletter: key A as a character for field efld (0: none); port: digits
eletter ldx efld
        ldy ekind, x
        bne +
        jmp pet2txt
+
        cmp #'0'
        bcc +
        cmp #'9' + 1
        bcc ++
+       lda #0
++      cmp #0
        rts

