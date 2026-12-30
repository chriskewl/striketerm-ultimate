; StrikeTerm Ultimate - the call by a modem on the user port: part 12 of
; stu.ovl. The call (dial.asm, part 10) swaps itself for this and back:
; the modem's found and set up here, dialed there.
; by Chris Kewl

swap    jsr partload            ; (as in dial.asm, at the same place)
        jmp swapgo
swapgo  ldx #2                  ; modem.asm's ACIA places: the user port's
-       lda upslo, x            ; RTS and DTR
        sta zs
        lda upshi, x
        sta zs + 1
        lda upval, x
        ldy #0
        sta (zs), y
        ldy #2
        lda #$01
        sta (zs), y
        iny
        lda #$dd
        sta (zs), y
        dex
        bpl -
        lda #$01                ; (its status, read as it hangs up)
        sta mfs + 1
        lda #$dd
        sta mfs + 2
        lda #11                 ; (the box dial.asm drew)
        sta prow
        lda #5
        sta pcolm
        lda #LGREEN
        sta pcl
        lda #<t_upat2
        sta dp
        lda #>t_upat2
        sta dp + 1
        jsr prints
        lda #13                 ; (RETURN too: Cancel's lit)
        sta upret
        jsr upfind
        lda #0
        rol
        adc upstop              ; (1: no answer; 2: stopped)
        sta UPV + 10
        beq +
        lda #10
        jmp swap
+       lda #<t_upin            ; set up for the call (not saved in it): it's
        ldy #>t_upin            ; to wait for RTS
        jsr upsay
        jsr mquiet
        lda upspd               ; (its speed's place in t_upsp)
        ldx upway
        jsr upkeep
        lda #10
        jmp swap
upslo   !byte <(mnc - 1), <(mrc - 1), <(mfc - 1)
upshi   !byte >(mnc - 1), >(mrc - 1), >(mfc - 1)
upval   !byte $04, $06, $00
t_upin  !raw "AT&K1", 13, 0 ; (alone: a WiModem
                                ; told &K1&D2 says OK and turns &K off; and DTR
                                ; does nothing to one, &D2 or not)
t_upat2 !raw "Finding the modem", 0
dt0     !byte 0
!source "up9600.asm"

