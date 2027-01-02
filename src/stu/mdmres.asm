; StrikeTerm Ultimate - Test Modem's boxes: what the modem is, what it works
; as, how fast. In part 18 of stu.ovl (mdmtlk.asm), in the room Modem Setup
; has for the networks' names, which a test doesn't need
; by Chris Kewl

mrstr
t_mr1   !raw "SwiftLink $DE00", 0
t_mr2   !raw "SwiftLink $DF80", 0
t_mr3   !raw "UP9600", 0
t_mr4   !raw "Zimodem", 0
t_mr5   !raw "Normal Modem", 0
t_mr5s  !raw "Normal", 0
t_mr48  !raw "4800", 0
t_mryou !raw "Your ", 0
t_mrthi !raw "This modem"
t_mrno  !byte 0
mrstre
        !if >mrstr != >mrstre { !error "mrstr: over a page" }

mtres   pla                     ; (not back to mdmset.asm's page)
        pla
        jsr msread0
        jsr msoff
        ldx #5                  ; what it works as: normal, a UP9600, or a
        ldy UPV + 11            ; Zimodem
        cpy #4
        bcs +
        ldx #3
        lda mskind
        cmp #2
        bne +
        inx
+       stx mris
        lda cfcon               ; what was picked: a SwiftLink answered, so
        cmp #3                  ; that's it; a normal one too
        bcs +
        ldx cfspd               ; (its speed: Config's; Auto is 38400)
        bne +++
        inx
        bne +++
+       ldx mrspt, y
+++     lda mssplo, x
        cpx #7
        bcc +
        lda #<t_mr48
        ldx #>t_mr48
        bne ++
+       ldx #>t_mss0
++      sta mrlo + 6
        stx mrhi + 6
        lda mskind              ; "Your WiModem 7.10", or "This modem"
        beq +
        lda #<t_mryou
        sta mrlo
        lda #<msver
        sta mrlo + 5
        lda #>msver
        sta mrhi + 5
+       lda cfcon
        cmp #3
        bcc mrpass
        cmp mris
        beq mrpass
        cmp #3                  ; (a Zimodem is a UP9600 too)
        bne +
        lda mris
        cmp #4
        beq mrpass
+       ldx #<d_mris
        ldy #>d_mris
        jsr mrbox
        bcs mrback              ; (kept as it was)
        lda mris
        sta cfcon
mrpass  lda cfcon               ; (a Zimodem: as a UP9600)
        cmp #4
        bne +
        lda #3
+       sta mris
        ldx #<d_mrok
        ldy #>d_mrok
        jsr mrbox
mrback  lda #0
        jmp cfmtb

; mrbox: the box at X/Y, its words ($f0 on) put in, asked; A, carry as gdlg's
mrbox   stx zs
        sty zs + 1
        ldx cfcon               ; the one picked, the one it is, and that for
        lda mrnam, x            ; a button
        sta mrlo + 2
        ldx mris
        lda mrnam, x
        sta mrlo + 3
        lda mrnam + 3, x
        sta mrlo + 4
        ldx #0
        ldy #0
-       lda (zs), y
        cmp #$f0
        bcs +
        sta lbuf, x
        inx
mrb1    iny
        bne -
+       cmp #$ff
        beq +
        sty msy
        and #$07
        tay
        lda mrlo, y
        sta dp
        lda mrhi, y
        sta dp + 1
        jsr msapp
        ldy msy
        bne mrb1
+       sta lbuf, x
        lda #<lbuf
        ldy #>lbuf
        jmp gdlg
mris    !byte 0
mrnam   !byte 0, <t_mr1, <t_mr2, <t_mr3, <t_mr4, <t_mr5, <t_mr3, <t_mr4, <t_mr5s
mrspt   !byte 3, 4, 5, 6, 4, 5, 6, 7, 3, 2, 1, 0 ; (UPV + 11's speeds in
                                ; mssplo; 7: 4800)
; $f0 whose, 5 its name (7: or Unknown); 2 picked, 3 what it is, 4 on a
; button; 6 its speed
mrlo    !byte <t_mrthi, 0, 0, 0, 0, <t_mrno, 0, <msver
mrhi    !byte >mrstr, 0, >mrstr, >mrstr, >mrstr, >mrstr, 0, >msver
d_mris  !byte 7, 10, LRED, 1, 1, 2
        !raw "Not a ", $f2, 0, "Use ", $f4, 0, "Keep ", $f2, 0
        !byte 9, 5, WHITE
        !raw $f0, $f5, " isn't a", 0
        !byte 10, 5, WHITE
        !raw $f2, ".", 0
        !byte 12, 5, LGREY
        !raw "It works as a ", $f3, ".", 0
        !byte $ff
d_mrok  !byte 7, 10, LGREEN, 0, 0, 1
        !raw "Passed", 0, "OK", 0
        !byte 9, 5, LGREY
        !raw "Modem", 0
        !byte 9, 16, WHITE
        !raw $f7, 0
        !byte 10, 5, LGREY
        !raw "Works As", 0
        !byte 10, 16, WHITE
        !raw $f3, 0
        !byte 11, 5, LGREY
        !raw "Speed", 0
        !byte 11, 16, WHITE
        !raw $f6, " bps", 0
        !byte $ff
