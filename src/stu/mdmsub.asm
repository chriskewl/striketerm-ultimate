; StrikeTerm Ultimate - Modem Setup's page drawn (part 16 with mdmset.asm)
; by Chris Kewl
mspage  jsr cls
        jsr header
        lda #<t_mstit
        ldy #>t_mstit
        sta dp
        sty dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #<g_msunk
        ldy #>g_msunk
        ldx mskind
        beq +
        lda #<g_msknw
        ldy #>g_msknw
+       jsr gtext
        lda #3                  ; which modem, and its address
        ldx #WHITE
        ldy #<msver
        jsr msval
        lda mskind
        beq ++
        lda #4
        ldx #WHITE
        ldy #<msipa
        pha
        jsr msip
        php
        pla
        sta msy
        pla
        lsr msy                 ; (Z)
        lsr msy
        bcc +
        ldx #LRED
        ldy #<t_msnoc
+       jsr msval
++      jsr msall
msinfo  ldx msfld               ; the hint, the status bar, the keys
        lda mskind
        bne +
        ldx #4
+       lda mshnt, x
        ldy #>t_msh0
        ldx #22
        jsr hint
        jsr msbar
        lda #<k_msk
        ldy #>k_msk
        jsr gkeys
        jsr mschg
        beq +
        lda #<k_mssv
        ldy #>k_mssv
        jsr gkeys
        ldx msfld
        jsr msfchx
        beq +
        lda #<k_msun
        ldy #>k_msun
        jmp gkeys
+       rts
; msval: the text at Y (msver's page) on row A, in color X
msval   sta prow
        stx pcl
        sty dp
        lda #>msver
        sta dp + 1
        lda #MSV + 1
        sta pcolm
        jmp prints
msbar   lda #<t_mscon
        ldy #LBLUE
msbar1  sty msy
        sta msx
        lda #0
        sta msmon
        ldx #23
        jsr barbeg
        lda msx
        sta dp
        lda #>t_mscon
        sta dp + 1
        lda msy
        ldy #0
        jsr baritem
        jmp barend
; msmsg: "Saved: WiModem 7.00": the word at A/Y (high, low), color X
msmsg   sty dp
        sta dp + 1
        stx msx
        ldx #0
        jsr msapp
        lda #<msver
        ldy #>msver
        jsr msappy
        lda #0
        sta lbuf, x
        ldx #23
        jsr barbeg
        lda #<lbuf
        sta dp
        lda #>lbuf
        sta dp + 1
        lda msx
        ldy #0
        jsr baritem
        jsr barend
        lda #1
        sta msmon
        rts
; msebar: the status bar and keys while a field's typed
msebar  lda #<t_msed1
        ldx msfld
        beq +
        lda #<t_msed2
+       ldy #YELLOW
        jsr msbar1
        ldx msfld
        lda mshed, x
        ldy #>t_msh0
        ldx #22
        jsr hint
        ldx #24
        jsr clrin
        lda #YELLOW
        sta gkcap
        lda #<k_msed
        ldy #>k_msed
        jsr gkeys
        lda #CYAN
        sta gkcap
        rts

msall   lda #0                  ; every field
-       pha
        jsr msfield
        pla
        clc
        adc #1
        cmp #5
        bne -
        rts
; msfield: field A drawn
msfield sta msf
        tax
        ldy mskind
        bne +
        cpx #4                  ; (unknown: the button only, centered)
        bne msfr
        lda #9
        sta prow
        lda #12
        sta pcolm
        lda #CYAN
        bne msbtn
+       lda msrow, x
        sta prow
        ldy #0
        cpx msfld
        bne +
        ldy #$80
+       sty mssel
        cpx #4
        bne +
        lda #MSV
        sta pcolm
        lda #LGREY
        ldy mssel
        beq msbtn
        lda #CYAN
msbtn   sta pcl
        lda prow
        pha
        +rev $80
        lda #<t_mscmd
        ldy #>t_mscmd
        jsr msput
        +rev 0
        pla
msfr    rts
+       lda #1                  ; its name, and a * if it's changed
        sta pcolm
        lda #YELLOW
        sta pcl
        jsr msfchg
        beq +
        lda #'*'
        !byte $2c
+       lda #32
        jsr putc
        lda #3
        sta pcolm
        lda #LGREY
        ldx mssel
        beq +
        lda #WHITE
+       sta pcl
        ldx msf
        lda msnam, x
        ldy #>t_msn0
        jsr msput
        lda #MSV
        sta pcolm
        ldx msf
        cpx #1
        bne *+5
        jmp mspwf
        lda #MGREY              ; [ its value and an arrow ]
        jsr mscol
        lda #$1b
        ora mssel
        jsr putc
        lda #LGREY
        jsr mscol
        ldx msf
        lda mswid, x
        tax
        lda #32
        ora mssel
        jsr fillrow
        lda #MSV + 1
        sta pcolm
        lda mssel
        sta prev
        ldx msf
        beq msnetf
        lda msspd - 2, x
        cpx #2
        beq +
        clc
        adc #msfln - msspn
+       tay
        lda msspn, y
        ldy #>t_mss0
        jsr msput
        lda #$60
        bne msarr
msnetf  ldx #0                  ; (18 of the network's name)
-       lda msssid, x
        sta lbuf, x
        beq +
        inx
        cpx #18
        bne -
        lda #0
        sta lbuf, x
+       lda #<lbuf
        ldy #>lbuf
        jsr msput
        lda #$5b
msarr   pha
        +rev 0
        ldx msf
        lda mswid, x
        clc
        adc #MSV
        sta pcolm
        lda #DGREY
        jsr mscol
        pla
        ora mssel
        jsr putc
        lda #MGREY
        jsr mscol
        lda #$1d
        ora mssel
        jmp putc
mspwf   lda #LGREY              ; the password: *s, or whose it is
        jsr mscol
        lda #32
        ora mssel
        ldx #22
        jsr fillrow
        lda #MSV + 1
        sta pcolm
        lda mssel
        sta prev
        jsr msnchg
        bne +++
        lda #<t_mspin
        ldy #>t_mspin
        bne +
+++     ldx #0
-       lda mspw, x
        beq ++
        lda #'*'
        sta lbuf, x
        inx
        cpx #18
        bne -
++      lda #0
        sta lbuf, x
        lda #<lbuf
        ldy #>lbuf
+       jsr msput
        +rev 0
        rts
mscol   ldx mssel
        beq +
        lda #CYAN
+       sta pcl
        rts
msput   sta dp
        sty dp + 1
        jmp prints

; mschg: Z clear if anything's changed; msnchg: the network or its password;
; msfchg: field msf (msfchx: X). A, X lost
mschg   jsr msnchg
        bne +
        lda msspd
        eor msspd0
        bne +
        lda msflo
        eor msflo0
+       rts
msfchg  ldx msf
msfchx  cpx #4
        beq msno
        cpx #2
        bcs +
        cpx #1
        beq ++
        jsr mssame
        jmp +++
++      lda mspw
+++     rts
+       lda msspd - 2, x
        eor msspd0 - 2, x
        rts
msno    lda #0
        rts
msnchg  lda mspw
        bne +
mssame  ldx #$ff
-       inx
        lda msssid, x
        eor msssid0, x
        bne +
        lda msssid, x
        bne -
+       rts
mskeep  ldx #32                 ; what it has now
-       lda msssid, x
        sta msssid0, x
        dex
        bpl -
        lda msspd
        sta msspd0
        lda msflo
        sta msflo0
        lda #0
        sta mspw
        ldx #0                  ; (the fastest this C64 can keep up with)
        lda ok_turbo
        beq +
        lda cfcon               ; (an ACIA: 38400)
        cmp #3
        bcs ++
        inx
        bne ++
+       ldx #4                  ; (1 MHz: 2400, or a UP9600's 9600)
        lda cfcon
        cmp #3
        beq +
        cmp #4
        bne ++
+       dex
++      cpx msspd               ; (what it's at works)
        bcc +
        ldx msspd
+       stx mslow + 2
        rts
msunet  ldx #32
-       lda msssid0, x
        sta msssid, x
        dex
        bpl -
        lda #0
        sta mspw
        rts
; msip: Z clear if it has an address
msip    lda msipa               ; (not "0.0.0.0", nor "(IP unset)")
        cmp #'1'
        lda #0
        rol
        rts
