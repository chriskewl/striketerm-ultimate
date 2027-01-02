; StrikeTerm Ultimate - Modem Setup (Config, Connection): part 16 of stu.ovl.
; The modem's own settings: a WiModem's or a Zimodem's WiFi network, speed
; and flow control. The modem's been found by Test Modem's part (mdmtest.asm,
; mtset 1) and is still open (mon). Its words, tables and lists are part 17
; (mdmwrd.asm), at CFTXT in place of Config's
; by Chris Kewl
; mspend: 1 back after a change (its speed's: found again), + 2 to save

MSV     = 16                    ; the values' column

mset_   lda mspend
        bne +
        jsr mswords             ; (fresh lists)
        lda #0
        sta msfld
+
msagain jsr msread
        lda mspend
        and #2
        beq +
        lda #<t_msw             ; kept in the modem
        ldy #>t_msw
        jsr msask
+       jsr mskeep
        jsr mspage
        lda mspend
        beq mskeys
        ldy #<t_msset           ; how it went
        and #2
        beq +
        ldy #<t_mssvd
+       lda #0
        sta mspend
        lda #>t_msset
        ldx #LGREEN
        jsr msmsg

mskeys  jsr GETIN
        beq mskeys
        pha
        lda msmon               ; (a message: till a key)
        beq +
        jsr msbar
+       pla
        ldx msfld
        cmp #$5f
        beq msleave
        cmp #$03
        beq msleave
        cmp #$87
        beq msleave
        cmp #$88
        bne +
        jsr msoff               ; F7: Help
        jsr cfrest
        jmp helpc
+       ldy mskind              ; (unknown: Enter Commands only)
        beq mskact
        cmp #$11
        beq msdown
        cmp #$91
        beq msup
        cmp #$85
        beq mssave
        cmp #$86
        beq msundo
        cmp #$1d
        beq msstep
        cmp #$9d
        beq msstep
mskact  cmp #$0d
        bne *+5
        jmp mspress
        cpx #1                  ; Password: just type
        bne mskeys
        jsr msch
        beq mskeys
        jmp mstype
msdown  inx
        cpx #5
        bcs mskeys
        bcc msgoto
msup    dex
        bmi mskeys
msgoto  jsr msgo1
        jmp mskeys
msleave jsr mschg               ; changed, and not in the modem yet?
        beq msbye
        lda #<d_mslv
        ldy #>d_mslv
        jmp msasks
msbye   jsr msoff
        lda #0
        jmp cfmtb
mssave  jsr mschg
        beq msk0
        lda #<d_mssv
        ldy #>d_mssv
msasks  jsr gdlg
        cmp #2
        bcs +
        eor #1                  ; Save 1, Use Once 0
        asl
        ora #1
        jmp msapply
msk0    jmp mskeys
+       ldy gd                  ; Discard, or Cancel
        cpy #<d_mslv
        beq msbye
        jsr mspage
        jmp mskeys
msundo  cpx #2
        bcs +
        jsr msunet              ; (the network and its password together)
        jmp msredo
+       cpx #4
        bcs msk1
        lda msspd0 - 2, x
        sta msspd - 2, x
msredo  jsr msall
        jmp msnew
msstep  cpx #2                  ; Speed and Flow Control: left and right
        bcc msk1
        cpx #4
        bcs msk1
        sbc #$8d                ; ($1d: + 1; $9d: - 1)
        cmp #$80
        lda msspd - 2, x
        bcs +
        beq msk1
        sbc #0
        cmp mslow, x
        bcc msk1
        bcs msstep1
+       adc #0
        cmp mshigh - 2, x
        bcs msk1
msstep1 sta msspd - 2, x
msnew   lda msfld
        jsr msfield
        jsr msinfo
msk1    jmp mskeys
mspress lda mskind
        beq msenter
        cpx #0
        bne *+5
        jmp mswifi
        cpx #1
        bne +
        lda #0
        jmp mstype
+       cpx #4
        beq msenter
        lda msspd - 2, x        ; a list's box
        pha
        lda mslsp - 2, x
        sta gpo
        lda #>co_msspd
        sta gpo + 1
        lda msqsp - 2, x
        sta gpq
        lda msnsp - 2, x
        sta gpt
        lda #>t_msqs
        sta gpq + 1
        lda #>t_msn2
        sta gpt + 1
        lda mshigh - 2, x
        sta gpn
        pla
        jsr gpick
        ldx msfld
        bcs +
        cmp mslow, x            ; (too fast for this C64: it stays)
        bcc +
        sta msspd - 2, x
+       jsr mspage
        jmp mskeys
; the modem's own commands: a call to "AT"
msenter jsr msoff
        jsr cfrest
        lda cfcon
        sta bmodem
        ldx #0
        stx port
        stx port + 1
        stx bcset
        inx                     ; (ANSI: a modem answers in ASCII)
        stx btype
        dex
        lda #40
        sta bcols
        stx bhost + 2           ; "at"
        lda #$61
        sta bhost
        lda #$74
        sta bhost + 1
        ldx #5
-       lda t_msmod, x
        sta bname, x
        dex
        bpl -
        jsr bxclr
        jmp connect
t_msmod !raw "Modem", 0

; ------------------------------------------------------------------ WiFi
mswifi  lda #<t_mslook          ; the networks looked for
        ldy #<t_mswait
        jsr msbox
        jsr msscan
        lda mscan
        beq *+5
        jmp msback
        jsr msrows
        lda #<t_mswn
        sta gpt
        lda #>t_mswn
        sta gpt + 1
        lda #<t_msqn
        sta gpq
        lda #>t_msqn
        sta gpq + 1
        lda #<mnptr
        sta gpo
        lda #>mnptr
        sta gpo + 1
        ldx mnn
        inx
        stx gpn
        lda mncur
        jsr gpick
        bcs msback
        cmp #$ff
        beq msback
        cmp mnn
        beq mstyped
        tax                     ; one of them
        lda mnord, x
        sta mspick
        tax
        jsr mnrec
        ldy #32
-       lda (zs), y
        sta msssid, y
        dey
        bpl -
        bmi mspwnew
mstyped jsr mspage              ; its name typed
        lda #0
        sta msfld
        jsr msedit
        bcs msback
        ldy #32
-       lda lbuf, y
        sta msssid, y
        dey
        bpl -
        lda #$ff
        sta mspick
mspwnew lda #0                  ; and its password next
        sta mspw
        jsr mspage
        ldx #1
        jsr msgo1
        lda #0
mstype  jsr msedit              ; the password (A: its first letter, or 0)
        bcs msback
        ldy #63
-       lda lbuf, y
        sta mspw, y
        dey
        bpl -
msback  jsr mspage
        jmp mskeys
msgo1   lda msfld
        stx msfld
        jsr msfield
        lda msfld
        jsr msfield
        jmp msinfo

; msedit: field msfld typed (A: a first letter): in lbuf; carry set: canceled
msedit  ldx #0
        stx mslen
        stx msshow
        stx lbuf
        cmp #0
        beq +
        jsr msadd
+       jsr msebar
msed1   jsr msedraw
msed2   lda msshow              ; the last letter: a second
        beq +
        lda $a2
        sec
        sbc mst0
        cmp #60
        bcc +
        lda #0
        sta msshow
        beq msed1
+       jsr GETINT
        beq msed2
        cmp #$5f
        beq msedc
        cmp #$03
        beq msedc
        cmp #$85
        beq msedd
        cmp #$0d
        beq msedd
        cmp #$86                ; F3, CLR: from the start
        beq +
        cmp #$93
        bne ++
+       lda #0
        sta mslen
        beq msedz
++      cmp #$14
        bne +
        lda mslen
        beq msed2
        dec mslen
msedz   lda #0
        sta msshow
        ldx mslen
        sta lbuf, x
        beq msed1
+       jsr msch
        beq msed2
        jsr msadd
        jmp msed1
msedc   sec
        rts
msedd   lda msfld               ; (a network has a name)
        bne +
        lda mslen
        beq msed2
+       clc
        rts
msadd   ldx msfld
        ldy mslen
        pha
        tya
        cmp mslmax, x
        pla
        bcs +
        sta lbuf, y
        iny
        sty mslen
        lda #0
        sta lbuf, y
        lda #1
        sta msshow
        lda $a2
        sta mst0
+       rts
; msedraw: what's typed so far, its end (18), and the cursor
msedraw lda msfld
        clc
        adc #6
        sta prow
        lda #MSV
        sta pcolm
        lda #MGREY
        sta pcl
        lda #32
        jsr putc
        lda #$64
        ldx #19
        jsr fillrow
        lda #32
        ldx #2
        jsr fillrow
        lda #MSV + 1
        sta pcolm
        lda #WHITE
        sta pcl
        lda mslen
        sec
        sbc #18
        bcs +
        lda #0
+       tay
-       cpy mslen
        bcs ++
        lda lbuf, y
        ldx msfld
        beq +
        iny                     ; (the password: *, but the last one)
        cpy mslen
        php
        dey
        plp
        bne +++
        ldx msshow
        bne +
+++     lda #'*'
+       sty msy
        jsr asc2scr
        jsr putc
        ldy msy
        iny
        bne -
++      lda #$a0
        jmp putc
; msch: a key's letter, as ASCII; Z set: none
msch    ldx #9
-       cmp msek, x
        beq ++
        dex
        bpl -
        cmp #$c1
        bcc +
        cmp #$db
        bcs +++
        and #$7f
        rts
+       cmp #$5b
        bcs +++
        cmp #$41
        bcc +
        ora #$20
        rts
+       cmp #$20
        bcs +
+++     lda #0
+       rts
++      lda msea, x
        rts

; ------------------------------------------------------------------ apply
; msapply: the changes to the modem (A: mspend)
msapply sta mspend
        and #2                  ; to save: back to what it has saved first, so
        beq +                   ; it keeps the changes made here and no more
        lda #<t_msz             ; (not what a call has set: ATF0, AT&K1). The
        ldy #>t_msz             ; line and its speed stay as they are
        jsr msask
+       jsr msnchg
        bne *+5
        jmp msflowa
        lda #0                  ; the network
        jsr msjoinw
        bcc msflowa
        lda #<msssid            ; it didn't work
        sta gtsrc
        lda #>msssid
        sta gtsrc + 1
        lda #<d_msno
        sta gd
        ldy #>d_msno
        jsr gdlg
        pha
        lda #<bname
        sta gtsrc
        lda #>bname
        sta gtsrc + 1
        lda #0
        sta mspend
        pla
        bne +
        jmp mspwnew             ; Try Again: the password
+       jsr msunet              ; Cancel: back to what it has saved, and
        lda #1                  ; the network it was on
        jsr msjoinw
        jmp msrefind
msflowa lda msflo
        cmp msflo0
        beq msspda
        ldx mskind
        dex
        beq +
        ora #2
+       tax
        lda msfcl, x
        ldy #>t_msk1
        jsr msask
msspda  ldx msspd
        cpx msspd0
        bne +
        jmp msagain
+       lda cfcon               ; (an ACIA is opened at Config's speed)
        cmp #3
        bcs +
        stx cfspd
+       ldy #0                  ; AT*B9600, or ATB9600
        ldx #0
-       lda t_msb, y
        beq +
        sta lbuf, x
        inx
        iny
        cpy #2
        bne -
        lda mskind
        cmp #1
        beq -
        iny
        bne -
+       ldy msspd
        lda mssplo, y
        sta dp
        lda #>t_mss0
        sta dp + 1
        jsr msapp
        jsr mscr
        lda #<lbuf
        ldy #>lbuf
        jsr mssay
        lda #60
        jsr mswt
msrefind jsr moff
        jmp cfmset1             ; (found again: mdmtest.asm, then here)
msoff   jsr moff
        lda mtonl
        sta online
        rts
; msjoinw: the box, then the join (A 0) or ATZ (1), and up to 40 seconds till
; it's on msssid with an address; carry set: it isn't
msjoinw pha
        ldx #32                 ; (what it should say after)
-       lda msssid, x
        sta mswant, x
        dex
        bpl -
        lda #<t_msjoin
        ldy #<msssid
        jsr msbox
        pla
        bne +
        jsr mscmd               ; (its command, in lbuf)
        lda #<lbuf
        ldy #>lbuf
        bne ++
+       lda #<t_msz
        ldy #>t_msz
++      jsr mssay
-       lda #6
        jsr msdrain             ; (each time a while to get in)
        lda mscan
        bne msnoin
        lda msspd               ; (what it reads takes these two's place)
        pha
        lda msflo
        pha
        jsr msread1
        pla
        sta msflo
        pla
        sta msspd
        ldx #$ff
--      inx
        lda msssid, x
        cmp mswant, x
        bne +
        cmp #0
        bne --
        jsr msip
        clc
        bne msjwx
+       lda mssec
        cmp #40
        bcc -
msnoin  ldx #32
-       lda mswant, x
        sta msssid, x
        dex
        bpl -
        sec
msjwx   rts
; mscmd: lbuf = the command that joins msssid with mspw
mscmd   ldx #0
        lda mskind
        cmp #1
        bne msczi
        ldy mspick
        bmi +
        lda #<t_msns            ; AT*NS7,password
        jsr msappt
        ldy mspick
        lda mnidx, y
        sta num
        stx msy
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        ldx msy
        lda #<numtxt
        ldy #>numtxt
        jsr msappy
        jmp mscpw
+       lda #<t_mssi            ; AT*SSIDname,password
        jsr msappt
        jsr mscna
mscpw   lda mspw
        beq mscr
        lda #','
        sta lbuf, x
        inx
        lda #<mspw
        ldy #>mspw
        jsr msappy
mscr    lda #13
        sta lbuf, x
        lda #0
        sta lbuf + 1, x
        rts
msczi   lda #<t_mszw            ; ATW"name,password"
        jsr msappt
        jsr mscna
        jsr mscpw
        lda #'"'
        sta lbuf, x
        inx
        bne mscr
mscna   lda #<msssid
        ldy #>msssid
        bne msappy
msappt  ldy #>t_msns
msappy  sta dp
        sty dp + 1
msapp   ldy #0                  ; the text at dp on to lbuf + X
-       lda (dp), y
        beq +
        sta lbuf, x
        inx
        iny
        bne -
+       rts
