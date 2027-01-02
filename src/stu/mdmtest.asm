; StrikeTerm Ultimate - Test Modem (Config, Connection): part 15 of stu.ovl.
; The modem picked looked for: its port, its wiring, an answer, what it is.
; Modem Setup starts with it too (mtset 1: on to mdmset.asm then).
; Back to Config after (cfmsg: how it went), whose words (cfgtab.asm) are still
; at CFTXT. Never falls back on the network
; by Chris Kewl
!source "cfgsyms.asm"

mtest_  lda online              ; (a call by the network goes on)
        sta mtonl
        lda #$0d
        sta upret
mtagain lda #0
        sta upstop
        sta mtwho
        jsr gddim
        lda #7                  ; the box
        sta gdr
        lda #10
        sta gdh
        lda #YELLOW
        sta gdk
        jsr gdbox
        jsr mtttl
        lda #<mtb
        sta dp
        lda #>mtb
        sta dp + 1
        jsr gdttl
        lda #1
        sta gdn
        lda #0
        sta gdsel
        lda #<t_mtcan
        sta gdb
        lda #>t_mtcan
        sta gdb + 1
        jsr gdbut
        ldx #0
        jsr mtstep
        ldx cfcon
        cpx #3
        bcs mtuser
        jsr acopen              ; a SwiftLink
        bcs mtnone
        ldx #2
        jsr mtstep
        jsr upat                ; (three tries: it may be waking up)
        bcc mtwhat
        jsr upat
        bcc mtwhat
        jsr upat
        bcc mtwhat
        bcs mtnone
mtuser  ldx #1                  ; the user port's
        jsr mtstep
        ldx #2
        jsr mtstep
        jsr upfind
        bcc mtwkeep
        lda upstop
        beq mtnone
mtstop  jsr mtoff
        lda #4                  ; "Test Canceled"
mtback  jmp cfmtb
mtoff   jsr moff
        lda mtonl
        sta online
        rts
mtnone  jsr mtoff
        lda #<d_mtno            ; no answer
        ldy #>d_mtno
        jsr mtask
        bcs +
        jmp mtagain
+       lda #0
        beq mtback

mtwkeep lda upspd               ; (the next call tries it first)
        ldx upway
        jsr upkeep
mtwhat  ldx #3
        jsr mtstep
        lda mtset               ; (Modem Setup goes on with it open)
        beq +
        jmp msgo
+
        jsr mtati
        jsr mtoff
        ldx #5                  ; what it is: a Zimodem, a UP9600, or normal
        lda upway
        bne +
        ldx #3
        lda mtwho
        beq +
        ldx #4
+       stx mtis
        ldx cfcon               ; what was picked: a SwiftLink answered, so
        cpx #3                  ; that's it; a normal one too
        bcc mtpass
        cpx #5
        beq mtpass
        cpx mtis
        beq mtpass
        cpx #3                  ; (a Zimodem is a UP9600 too)
        bne +
        lda mtis
        cmp #4
        beq mtpass
+       lda #<d_mtis
        ldy #>d_mtis
        jsr mtask
        lda #0                  ; (kept as it was: nothing passed)
        bcs mtbackj
        lda mtis                ; the one it is, then
        sta cfcon
mtpass  ldx #0                  ; "Passed: UP9600"
        jsr mtnm
        ldy #$ff
-       iny
        lda (dp), y
        sta t_cpassn, y
        bne -
        lda #3
mtbackj jmp mtback

; mtnm: dp = the name of the type picked
mtnm    lda cfcon
mtnm1   asl
        tax
        lda co_con, x
        sta dp
        lda co_con + 1, x
        sta dp + 1
        rts
; mtttl: mtb = "Testing: UP9600"
mtttl   lda mtset               ; (Modem Setup's: there already)
        bne ++
        tax
-       lda t_mttst, x
        beq +
        sta mtb, x
        inx
        bne -
+       stx mtx
        jsr mtnm
        ldx mtx
        ldy #0
-       lda (dp), y
        sta mtb, x
        beq ++
        inx
        iny
        bne -
++      rts
; mtask: the box at A/Y put together: 1 the title, 2 the type picked, 3 the
; one it is, for a sentence, 4 and for a button; then asked. A, carry as gdlg's
mtask   sta zs
        sty zs + 1
        ldx #0
        ldy #0
-       lda (zs), y
        cpy #6                  ; (its six numbers, as they are)
        bcc +
        cmp #$ff
        beq mtaend
        cmp #5
        bcs +
        cmp #1                  ; (rows and colors are never 1 to 4)
        bcs mtsub
+       sta mtd, x
mtnext  inx
        iny
        bne -
mtsub   sty mty
        sta zd
        dec zd
        bne +
        lda #<mtb
        ldy #>mtb
        bne mtput
+       stx mtx
        dec zd
        bne +
        jsr mtnm
        jmp mtnamed
+       lda mtis
        jsr mtnm1
        dec zd
        beq mtnamed
        lda mtis                ; (a button: no room for "Normal Modem")
        cmp #5
        bne mtnamed
        ldx mtx
        lda #<t_mtnsh
        ldy #>t_mtnsh
        bne mtput
mtnamed ldx mtx
        lda dp
        ldy dp + 1
mtput   sta dp
        sty dp + 1
        ldy #0
-       lda (dp), y
        beq +
        sta mtd, x
        inx
        iny
        bne -
+       dex
        ldy mty
        jmp mtnext
mtaend  sta mtd, x
        lda #<mtd
        ldy #>mtd
        jmp gdlg

; mtstep: step X: what's being done, the progress bar, "Step 2 of 4"
mtstep  stx mts
        lda #9
        sta prow
        lda #5
        sta pcolm
        lda #WHITE
        sta pcl
        lda #32
        ldx #30
        jsr fillrow
        lda #5
        sta pcolm
        ldx mts
        lda mtslo, x
        sta dp
        lda mtshi, x
        sta dp + 1
        jsr prints
        inc prow
        lda #LGREEN
        sta pcl
        ldx mts
        lda mtfil, x
        pha
        tax
        lda #$a0
        jsr fillrow
        pla
        eor #$ff
        sec
        adc #30
        beq +
        tax
        lda #MGREY
        sta pcl
        lda #$66
        jsr fillrow
+       inc prow
        lda #5
        sta pcolm
        lda #LGREEN
        sta pcl
        lda mts
        clc
        adc #'1'
        sta t_mtsn
        lda #<t_mtst
        sta dp
        lda #>t_mtst
        sta dp + 1
        jsr prints
        lda #15                 ; (each to be seen)
        jsr upwait
        jsr GETIN
        beq +
        cmp #$0d
        beq ++
        cmp #$03
        beq ++
        cmp #$5f
        beq ++
+       rts
++      pla
        pla
        jmp mtstop
mtfil   !byte 7, 15, 22, 30
mtslo   !byte <t_mts0, <t_mts1, <t_mts2, <t_mts3
mtshi   !byte >t_mts0, >t_mts1, >t_mts2, >t_mts3

; mtati: ATI: a Zimodem says so (mtwho 1)
mtati   lda mwp
        sta mrp
        lda #<t_mtati
        ldy #>t_mtati
        jsr upsay
mta1    lda $a2
        sta dt0
-       ldx mrp
        cpx mwp
        bne +
        lda $a2                 ; (half a second quiet: that's all of it)
        sec
        sbc dt0
        cmp #30
        bcc -
        rts
+       jsr mrget
        inc mrp
        sta mtl
        lda mrp                 ; (the ring's empty: the modem can go on)
        cmp mwp
        bne +
        lda mrc + 1
        sta zd
        lda mrc + 2
        sta zd + 1
        ldy #0
        lda mrc - 1
        sta (zd), y
+       ldx #0                  ; its last four letters
-       lda mtw + 1, x
        sta mtw, x
        inx
        cpx #3
        bne -
        lda mtl
        sta mtw + 3
        ldx #7
-       txa
        and #3
        tay
        lda mtw, y
        cmp t_mtzis, x
        bne +
        dex
        tya
        bne -
        inc mtwho
        bne mta1
+       txa
        and #$fc
        beq mta1
        tax
        dex
        bne -
        beq mta1

mtwho   !byte 0
mtis    !byte 0
mts     !byte 0
mtx     !byte 0
mty     !byte 0
mtl     !byte 0
mtw     !fill 4, 0
dt0     !byte 0
t_mtzis !raw "C64NZimo"
t_mtati !raw "ATI", 13, 0
t_mttst !raw "Testing: ", 0
t_mtcan !raw "Cancel", 0
t_mts0  !raw "Opening the port", 0
t_mts1  !raw "Looking at the wiring", 0
t_mts2  !raw "Waiting for an answer", 0
t_mts3  !raw "Asking what it is", 0
t_mtst  !raw "Step "
t_mtsn  !raw "1 of 4", 0
t_mtnsh !raw "Normal", 0
d_mtis  !byte 7, 10, LRED, 1, 1, 2
        !raw 1, 0, "Use ", 4, 0, "Keep ", 2, 0
        !byte 9, 5, WHITE + $10
        !raw "This modem isn't a ", 2, ".", 0
        !byte 11, 5, LGREY
        !raw "It works as a ", 3, ".", 0
        !byte $ff
d_mtno  !byte 7, 11, LRED, 1, 1, 2
        !raw 1, 0, "Try Again", 0, "Cancel", 0
        !byte 9, 5, WHITE + $10
        !raw "The modem doesn't answer.", 0
        !byte 11, 5, LGREY
        !raw "Is it on, and plugged in?", 0
        !byte 12, 5, LGREY
        !raw "Try another Connect With.", 0
        !byte $ff
mtb     = CFTXT + $6c0          ; (30; past Config's words, in the pages
                                ; that are put back)
mtd     !fill 170, 0
!source "aciaopen.asm"
!source "up9600.asm"
