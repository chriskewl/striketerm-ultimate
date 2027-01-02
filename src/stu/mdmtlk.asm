; StrikeTerm Ultimate - Modem Setup: what talks to the modem and reads what
; it says: part 18 of stu.ovl, at CFMODS (the modules' code there is kept in
; the REU meanwhile)
; by Chris Kewl

; mssay: the text at A/Y to the modem, a moment after each letter; what's
; still coming in from before let go first
mssay   pha
        tya
        pha
        lda #1
        sta msto
-       jsr msline
        bcc -
        pla
        tay
        pla
        sta zs
        sty zs + 1
        ldy #0
-       lda (zs), y
        beq +
        jsr mput
        lda #2
        jsr mswt
        iny
        bne -
+       rts
; mswt: A jiffies
mswt    clc
        adc $a2
-       cmp $a2
        bne -
        rts
; msask: the same, then its answer waited for: OK, ERROR or a second's quiet
msask   jsr mssay
        lda #6
        sta msto
-       jsr msline
        bcs +
        jsr msend
        bcs -
+       rts
; msend: carry clear: lbuf is OK or ERROR
msend   ldx #<mp_ok
        jsr msis
        bcc +
        ldx #<mp_err
        jmp msis
; msis: lbuf starts with the word at X? carry clear: Y past it
msis    stx dp
        lda #>mp_ok
        sta dp + 1
        ldy #$ff
-       iny
        lda (dp), y
        beq +
        cmp lbuf, y
        beq -
        sec
        rts
+       clc
        rts
; msdrain: its lines let go for A times 16 jiffies
msdrain sta mslc
        lda $a2
        sta msl0
-       jsr msbyte
        jsr mstick
        bcs +
        lda mslc
        bne -
+       rts

; msline: the modem's next line in lbuf (not empty; 126 at most). Carry set:
; nothing for msto times 16 jiffies, or a key stopped it (mscan)
msline  ldx #0
        stx msll
msln0   lda msto
        sta mslc
        lda $a2
        sta msl0
msln1   jsr msbyte
        bcs ++
        cmp #13
        beq +
        cmp #10
        beq +
        ldx msll
        cpx #126
        bcs msln0
        sta lbuf, x
        inc msll
        bne msln0
+       ldx msll
        beq msln0
-       lda #0
        sta lbuf, x
        clc
        rts
++      jsr mstick
        bcs +
        lda mslc
        bne msln1
        ldx msll                ; (a line with no end)
        bne -
        sec
+       rts
; mstick: every 16 jiffies: one off mslc, the box's time, its keys. Carry
; set: stopped
mstick  lda $a2
        sec
        sbc msl0
        cmp #16
        bcc ++
        lda $a2
        sta msl0
        dec mslc
        lda msboxed
        beq ++
        lda mstk
        clc
        adc #16
        sta mstk
        cmp #60
        bcc +
        sbc #60
        sta mstk
        inc mssec
        jsr mssecs
+       jsr GETIN
        cmp #$5f
        beq +
        cmp #$03
        beq +
        cmp #$0d
        bne ++
+       inc mscan
        sec
        rts
++      clc
        rts
; msbyte: A = its next byte; carry set: none now
msbyte  ldx mrp
        cpx mwp
        bne +
        sec
        rts
+       jsr mrget
        inc mrp
        pha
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
+       pla
        clc
        rts

; msbox: a box while it works: its title at A (t_mslook's page), its text at
; Y (t_mswait's page; or msssid)
msbox   pha
        sty msx
        lda #0
        sta mscan
        sta mssec
        sta mstk
        jsr gddim
        lda #7
        sta gdr
        lda #10
        sta gdh
        lda #YELLOW
        sta gdk
        sta msboxed
        jsr gdbox
        pla
        sta dp
        lda #>t_mslook
        sta dp + 1
        jsr gdttl
        lda #1
        sta gdn
        lda #0
        sta gdsel
        lda #<t_mscan
        sta gdb
        lda #>t_mscan
        sta gdb + 1
        jsr gdbut
        lda #9
        sta prow
        lda #5
        sta pcolm
        lda #WHITE
        sta pcl
        lda msx
        ldy #>msssid
        cmp #<msssid
        beq +
        ldy #>t_mswait
+       sta dp
        sty dp + 1
        jsr prints
; mssecs: the bar (30: a second each; full: all light) and the seconds
mssecs  lda #10
        sta prow
        lda #5
        sta pcolm
        lda #LGREEN
        sta pcl
        ldx mssec
        inx
        cpx #30
        bcc +
        ldx #30
+       stx msx
        lda #$a0
        jsr fillrow
        lda #30
        sec
        sbc msx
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
        lda #<t_msecs
        ldy #>t_msecs
        sta dp
        sty dp + 1
        jsr prints
        lda mssec
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        lda #14
        sta pcolm
        lda #<numtxt
        ldy #>numtxt
        sta dp
        sty dp + 1
        jmp prints

; msread: what the modem has: its name and version, address, network, speed
; and flow control
msread  lda mtset               ; (Test Modem's: its box after)
        lsr
        bcs *+5
        jmp mtres
msread0 lda #0
        sta msboxed
        sta mskind
        sta mscan
        lda #$ff
        sta mspick
        ldx #6                  ; "Unknown"
-       lda t_msunk, x
        sta msver, x
        dex
        bpl -
msread1 lda #0
        sta msipa
        sta msssid
        lda #<t_msi
        ldy #>t_msi
        jsr mssay
        lda #6
        sta msto
msr1    jsr msline
        bcs msr2
        jsr msend
        bcc msr2
        ldx #<mp_wi             ; a WiModem: "WiModem - (C)2015-2026 ..."
        jsr msis
        bcs +
        lda #1
        ldx #<mp_wi
        jsr msname
+       ldx #<mp_c6             ; a Zimodem: "C64Net WiFi Firmware v3.7.1"
        jsr msis
        bcc +
        ldx #<mp_z2
        jsr msis
        bcs ++
+       lda #2
        ldx #<mp_zi
        jsr msname
        ldy #$ff                ; (its version: after the last " v")
-       iny
        lda lbuf, y
        beq ++
        cmp #' '
        bne -
        lda lbuf + 1, y
        cmp #'v'
        bne -
        iny
        iny
        jsr msvers
++      ldx #<mp_fw
        jsr msis
        bcs +
        iny                     ; (its v)
        jsr msvers
+       ldx #<mp_ss
        jsr msis
        bcs +
        jsr msgssid
+       ldx #<mp_ip
        jsr msis
        bcs +
        jsr msgip
+       ldx #<mp_bd
        jsr msis
        bcs msr1
        jsr msgspd
        jmp msr1
msr2    lda mskind
        beq msrx
        cmp #2
        beq msrz
        lda #<t_mskq            ; a WiModem's flow control: a line, 0 or 1
        jsr msq1
        bcs msrx
        lda lbuf
msr3    and #1
        sta msflo
msrx    rts
msrz    lda #<t_msi3            ; a Zimodem's: a question each
        jsr msq1
        bcs +
        ldy #0
        jsr msgssid
+       lda #<t_msi2
        jsr msq1
        bcs +
        ldy #0
        jsr msgip
+       lda #<t_msi1            ; "ATB57600E1Q0V1X1F0R1..."
        jsr msq1
        bcs msrx
        ldx #<mp_ab
        jsr msis
        bcs msrx
        jsr msgspd
-       iny
        lda lbuf, y
        beq msrx
        cmp #'F'
        bne -
        lda lbuf + 1, y         ; (0: RTS/CTS)
        cmp #'0'
        beq +
        lda #0
        beq msr3
+       lda #1
        bne msr3
; msq1: the question at A asked: its answer in lbuf (past its own echo; the
; rest let go); carry set: none
msq1    ldy #>t_msi
        jsr mssay
        lda #6
        sta msto
-       jsr msline
        bcs +
        jsr msis1               ; (the echo)
        bcc -
        jsr msend
        lda #0
        rol
        eor #1
        cmp #1                  ; (OK or ERROR: no answer)
+       rts
; msis1: carry clear: lbuf is ATI... or AT&..., the echo
msis1   lda lbuf
        cmp #'A'
        bne +
        lda lbuf + 1
        cmp #'T'
        bne +
        lda lbuf + 2
        cmp #'I'
        beq ++
        cmp #'&'
        beq ++
+       sec
        rts
++      clc
        rts
; msname: kind A, its name (the word at X)
msname  sta mskind
        stx dp
        lda #>mp_ok
        sta dp + 1
        ldy #$ff
-       iny
        lda (dp), y
        sta msver, y
        bne -
        rts
; msvers: its version, at lbuf + Y (to a - or a space), after its name
msvers  lda #' '
        sta msver + 7
        ldx #8
-       lda lbuf, y
        beq +
        cmp #'-'
        beq +
        cmp #' '
        beq +
        sta msver, x
        inx
        iny
        cpx #18
        bne -
+       lda #0
        sta msver, x
        rts
msgssid ldx #0                  ; the network's name, at lbuf + Y
-       lda lbuf, y
        sta msssid, x
        beq +
        iny
        inx
        cpx #32
        bne -
        lda #0
        sta msssid, x
+       rts
msgip   ldx #0                  ; the address
-       lda lbuf, y
        sta msipa, x
        beq +
        iny
        inx
        cpx #15
        bne -
        lda #0
        sta msipa, x
+       rts
msgspd  sty msy                 ; the speed: one of the seven
        ldx #6
-       lda mssplo, x
        sta dp
        lda #>t_mss0
        sta dp + 1
        lda msy
        clc
        adc #<lbuf
        sta zd
        lda #>lbuf
        adc #0
        sta zd + 1
        ldy #$ff
--      iny
        lda (dp), y
        beq +
        cmp (zd), y
        beq --
        dex
        bpl -
        ldy msy
        rts
+       stx msspd
        ldy msy
        rts

; msscan: the networks around: mnn of them, each name once
msscan  lda #0
        sta mnn
        ldx mskind
        lda #<t_msn
        ldy #>t_msn
        dex
        beq +
        lda #<t_mszn
        ldy #>t_mszn
+       jsr mssay
        lda #150                ; (a WiModem's quiet for 23 seconds first)
        sta msto
mssc1   jsr msline
        bcs msscx
        jsr msend
        bcc msscx
        jsr msnet
        bcs mssc1
        lda #8                  ; (they come: 2 seconds' quiet is the end)
        sta msto
        bne mssc1
msscx   lda #0
        sta msboxed
        rts
; msnet: lbuf a network's line? "7 - Name (-75 dBm), WPA2", "Name (-66)*":
; carry clear, and kept
msnet   ldy #0                  ; its last "(-"
        ldx #$ff
-       lda lbuf, y
        beq +
        cmp #'('
        bne ++
        lda lbuf + 1, y
        cmp #'-'
        bne ++
        tya
        tax
++      iny
        bne -
+       cpx #2
        bcc ++
        cpx #$ff
        bne +
++      sec
        rts
+       stx msx
        lda #0
        sta lbuf - 1, x         ; (the space before it: the name's end)
        sta msy
        inx                     ; its strength
        inx
-       lda lbuf, x
        sec
        sbc #'0'
        cmp #10
        bcs +
        pha
        lda msy
        asl
        asl
        adc msy
        asl
        sta msy
        pla
        adc msy
        sta msy
        inx
        bne -
+       ldy #0                  ; a WiModem's: its number first
        sty mnx
        lda mskind
        cmp #1
        bne msnn
-       lda lbuf, y
        sec
        sbc #'0'
        cmp #10
        bcs +
        pha
        lda mnx
        asl
        asl
        adc mnx
        asl
        sta mnx
        pla
        adc mnx
        sta mnx
        iny
        bne -
+       iny                     ; (" - ")
        iny
        iny
msnn    lda lbuf, y             ; (a hidden one has no name)
        beq msnok
        sty mny
        ldx #0                  ; there already?
-       cpx mnn
        beq msnadd
        jsr mnrec
        ldy #0
        ldx mny
--      lda lbuf, x
        cmp (zs), y
        bne +
        inx
        iny
        cmp #0
        bne --
        ldx mnj                 ; yes: the stronger one's kept
        lda msy
        cmp mnsig, x
        bcs msnok
        bcc msnset
+       ldx mnj
        inx
        bne -
msnadd  cpx #8                  ; full: in the weakest's place
        bcc ++
        ldx #7
        ldy #6
-       lda mnsig, x
        cmp mnsig, y
        bcs +
        tya
        tax
+       dey
        bpl -
        lda msy
        cmp mnsig, x
        bcs msnok
        dec mnn
++      inc mnn
msnset  lda msy
        sta mnsig, x
        lda mnx
        sta mnidx, x
        jsr mnrec
        ldy #0
        ldx mny
-       lda lbuf, x
        sta (zs), y
        beq msnok
        inx
        iny
        cpy #32
        bne -
        lda #0
        sta (zs), y
msnok   clc
        rts
; mnrec: zs = network X's name; X in mnj
mnrec   stx mnj
        lda #<mnames
        sta zs
        lda #>mnames
        sta zs + 1
        cpx #0
        beq +
-       lda zs
        clc
        adc #33
        sta zs
        bcc ++
        inc zs + 1
++      dex
        bne -
+       ldx mnj
        rts

; msrows: their rows for the box, the strongest first, "Type a Name" last
msrows  lda #$ff
        sta mncur
        lda #0
        sta mnrw
msrw1   lda mnrw
        asl                     ; the row's text: 27 each
        tay
        ldx mnrw
        lda mnrlo, x
        sta mnptr, y
        sta zd
        lda mnrhi, x
        sta mnptr + 1, y
        sta zd + 1
        cpx mnn
        bne *+5
        jmp msrwt
        ldy #$ff                ; the strongest that's left
        sty msy
        ldx #0
-       lda mnsig, x
        cmp msy
        bcs +
        sta msy
        txa
        tay
+       inx
        cpx mnn
        bne -
        tya
        ldx mnrw
        sta mnord, x
        tax
        lda #$ff
        sta mnsig, x
        jsr mnrec
        ldy #$ff                ; (the one it's on now)
-       iny
        lda (zs), y
        cmp msssid0, y
        bne +
        cmp #0
        bne -
        lda mnrw
        sta mncur
+       ldy #0                  ; 19 of its name, how strong
-       lda (zs), y
        beq +
        sta (zd), y
        iny
        cpy #19
        bne -
+       lda #' '
-       sta (zd), y
        iny
        cpy #26
        bne -
        lda #0
        sta (zd), y
        ldx #0
        lda msy
        cmp #61
        bcc +
        ldx #6
        cmp #71
        bcc +
        ldx #12
        cmp #81
        bcc +
        ldx #18
+       ldy #20
-       lda mswrd, x
        sta (zd), y
        inx
        iny
        cpy #26
        bne -
        inc mnrw
        jmp msrw1
msrwt   ldy #$ff
-       iny
        lda t_msother, y
        sta (zd), y
        bne -
        rts
t_msunk !raw "Unknown"
msll    !byte 0
mnx     !byte 0
mny     !byte 0
mnj     !byte 0
mnrw     !byte 0
mnrlo   !byte <mnrow, <(mnrow + 27), <(mnrow + 54), <(mnrow + 81), <(mnrow + 108), <(mnrow + 135), <(mnrow + 162), <(mnrow + 189), <(mnrow + 216)
mnrhi   !byte >mnrow, >(mnrow + 27), >(mnrow + 54), >(mnrow + 81), >(mnrow + 108), >(mnrow + 135), >(mnrow + 162), >(mnrow + 189), >(mnrow + 216)
mnames  = *                     ; (8 networks' names, 33 each, over
; what's from here on: loaded again with Modem Setup's words each time)
!source "mdmres.asm"
        !if * > CFMODS + $800 { !error "Test Modem's boxes are over their room ", * - CFMODS - $800 }
mnrow   = mnames + 8 * 33       ; (the box's rows)
mstlkend = mnrow + 8 * 27 + 12
        !if mstlkend > CFMODS + $800 { !error "Modem Setup's networks are over their room" }
