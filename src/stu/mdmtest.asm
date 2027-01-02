; StrikeTerm Ultimate - Test Modem (Config, Connection): part 15 of stu.ovl.
; The modem picked looked for: its port, its wiring, an answer, what it is.
; Once it answers, on to Modem Setup's parts, which read what it is: the
; page (mtset 1, mdmset.asm) or the test's box (mtset 2, mdmtlk.asm).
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
        lda mtset               ; (Modem Setup goes on with it open; so does
        bne +                   ; a test, 2: what it is, and the box that
        lda #2                  ; says so, are in mdmtlk.asm)
        sta mtset
+       jmp msgo

; mtnm: dp = the name of the type picked
mtnm    lda cfcon
        asl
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
; mtask: the box at A/Y put together (a 1 in it: the title), then asked. A,
; carry as gdlg's
mtask   sta zs
        sty zs + 1
        ldx #0
        ldy #0
mta0    lda (zs), y
        cpy #6                  ; (its six numbers, as they are)
        bcc +
        cmp #$ff
        beq mtaend
        cmp #1                  ; (rows and colors are never 1)
        beq mtsub
+       sta mtd, x
        inx
mtnext  iny
        bne mta0
mtsub   sty mty
        ldy #0
-       lda mtb, y
        beq +
        sta mtd, x
        inx
        iny
        bne -
+       ldy mty
        bne mtnext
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

mts     !byte 0
mtx     !byte 0
mty     !byte 0
dt0     !byte 0
t_mttst !raw "Testing: ", 0
t_mtcan !raw "Cancel", 0
t_mts0  !raw "Opening the port", 0
t_mts1  !raw "Looking at the wiring", 0
t_mts2  !raw "Waiting for an answer", 0
t_mts3  !raw "Asking what it is", 0
t_mtst  !raw "Step "
t_mtsn  !raw "1 of 4", 0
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
