; StrikeTerm Ultimate - a modem on the user port, a UP9600 or a normal one:
; found and set up by the call (dial.asm, part 10 of stu.ovl); what stays
; for the call is updrv.asm's.
; A UP9600: a byte comes in by CIA 2's serial port:
; FLAG (the start bit's edge) starts timer B, whose pulses on PB7 clock the 8
; bits in, and the port's interrupt says the byte's there. Out by CIA 1's
; (timer A its speed), a start bit, 8 bits and ones in two writes. (The
; screen's own timing uses CIA 1's timer B.) The CPU must get to an
; interrupt within about 80 microseconds: the REU copies during a call go in
; short pieces (bars.asm's rgop).
; A normal one: a bit an interrupt, both ways: to 2400 at 1 MHz (4800's too
; much with the bars' sprites on), faster with the turbo.
; Both: PB1 is RTS, PB2 DTR, PB4 DCD.
; by Chris Kewl

; upload: driver X (0 UP9600, 234 normal) from the REU to its places
upload  lda #$7f                ; (the other one quiet)
        sta $dd0d
        lda $dd0d
        lda #>(UPIMG - OVL + $8000)
        sta REUADR + 1
        txa
        clc
        adc #<(UPIMG - OVL)
        sta REUADR
        bcc +
        inc REUADR + 1
+       lda #0
        sta REUADR + 2
        sta REUCTL
        sta REULEN + 1
        ldx #3
-       lda uplolo, x
        sta REUC64
        lda uplohi, x
        sta REUC64 + 1
        lda uplole, x
        sta REULEN
        lda #$91
        sta REUCMD
        dex
        bpl -
        rts
uplolo  !byte <UPD, <UPC, <UPB, <UPA
uplohi  !byte >UPD, >UPC, >UPB, >UPA
uplole  !byte 16, 56, 89, 89

; upgo: upway's driver at speed upspd, the ring empty
upgo    sei
        lda #0
        sta mon
        sta UPV + 8
        sta UPV + 9
        sta UPV + 12
        sta $dd0e
        sta $dd0f
        lda #$7f
        sta $dd0d
        lda $dd0d
        ldx upspd
        lda upway
        beq +
        txa                     ; (a normal one's speeds: after them)
        clc
        adc #4
        tax
+       lda uplins, x           ; (UP9600 only)
        sta UPV + 6
        lda uplin4, x
        sta UPV + 7
        txa
        asl
        ldx $02a6
        beq +
        clc
        adc #24                 ; (PAL's)
+       tax
        lda upbit, x            ; a bit
        sta UPV
        sta $dd06               ; (normal: timer B, out)
        sta zd
        lda upbit + 1, x
        sta UPV + 1
        sta $dd07
        sta zd + 1
        lsr                     ; CIA 1's timer A: twice a bit
        sta $dc05
        tay
        lda zd
        ror
        sta $dc04
        clc                     ; from an interrupt to the first bit: a bit
        adc zd                  ; and a half, less what it takes to get here
        tax
        tya
        adc zd + 1
        tay
        txa
        sec
        ldx upway
        sbc uplat, x
        sta UPV + 2
        tya
        sbc #0
        sta UPV + 3
        lda #$06                ; RTS, DTR on
        sta $dd01
        lda upway
        beq upgo9
        lda #$06
        sta $dd03
        lda $dd00               ; PA2 the line, idle
        ora #$04
        sta $dd00
        lda $dd02
        ora #$04
        sta $dd02
        lda #$10                ; (timer B full, stopped)
        sta $dd0f
        lda #100                ; (timer B this near its end waited for:
        ldx upspd               ; a bit out goes before one in is looked
        cpx #3                  ; at, or it's late; less at 4800)
        bne +
        lda #30
+       ldx cview
        beq +
        lda #3
+       sta UPTHR
        lda #$93                ; FLAG and both timers' interrupts
        bne upgoon
upgo9   lda #$86
        sta $dd03
        lda UPV + 2             ; timer B: the clock
        sta $dd06
        lda UPV + 3
        sta $dd07
        ldx #3                  ; CIA 2's timer A: when the ninth clock
-       asl zd                  ; would come (8 bits after the first)
        rol zd + 1
        dex
        bne -
        lda zd
        clc
        adc UPV + 2
        sta zd
        lda zd + 1
        adc UPV + 3
        sta zd + 1
        lda zd
        clc
        adc #4                  ; (and the bits' own ends)
        sta $dd04
        lda zd + 1
        adc #0
        sta $dd05
        lda $dd02               ; PA2 let go: CIA 1's port has the line
        and #$fb
        sta $dd02
        lda #$12
        sta $dd0f
        lda #$51
        sta $dc0e
        lda #$ff                ; the line idle
        sta $dc0c
        lda #$98                ; FLAG and the port's interrupts
upgoon  pha
        lda #0
        sta mrp
        sta mwp
        sta mcar
        sta mmi
        sta mnh
        lda #$20
        sta mst
        lda #<cvnmi
        sta $0318
        lda #>cvnmi
        sta $0319
        ldx #0                  ; a UP9600: cvnmi a jump (moff puts it
        lda upway               ; back); normal: mns (the driver's off does)
        beq +
        ldx #mns - cvnmi
+       lda #$4c
        sta cvnmi, x
        lda #<UPB
        sta cvnmi + 1, x
        lda #>UPB
        sta cvnmi + 2, x
        lda #$c0                ; ($40: the user port, its bits turned)
        sta mon
        pla
        sta $dd0d
        cli
        lda #2
; upwait: A jiffies
upwait  clc
        adc $a2
-       cmp $a2
        bne -
        rts

; upfind: the modem looked for: a UP9600 if its extra wires are there, then
; the normal way; carry set if none answers
upfind  lda #0
        sta upway
        lda cfcon               ; (Normal Modem picked: that way only)
        cmp #5
        beq +
        jsr upwire
        beq +
        lda UPV + 11            ; (the one picked, or the last call's first)
        ldx cfspd
        beq *+5
        lda upprf, x
        ldx #4
        jsr uplst               ; (modem.asm)
        sta upspd
        lda #4
        jsr upf0
        bcs *+3
        rts
        lda upstop
        beq *+4
        sec
        rts
        jsr moff                ; (its code let go: cvnmi jumps to it)
+       lda #1
        sta upway
        lda #LATN               ; (how long an interrupt takes to look: more
        ldy #3                  ; without the turbo, and it goes no faster
        ldx cview               ; than 2400)
        beq +
        lda #LATT
        ldy #8
+       sta uplat + 1
        tya
        pha
        tax
        lda UPV + 11            ; (the one picked, or the last call's first)
        sec
        sbc #4
        ldy cfspd
        beq *+5
        lda upprn, y
        jsr uplst
        sta upspd
        pla
; upf0: AT at each of A speeds; carry set if none answers
upf0    sta upn
        asl
        sta uptry
        ldx upway
        beq +
        ldx #234
+       jsr upload
        lda #0
        sta UPV + 5             ; (nothing's come yet)
        jsr upgo
upf1    jsr GETIN               ; <- or RUN/STOP (or upret): that's enough
        cmp #$5f
        beq +
        cmp #$03
        beq +
        cmp upret
        bne ++
        tax
        beq ++
+       inc upstop
        sec
        rts
++      lda upn                 ; each speed again, if something's there: a
        cmp uptry               ; call still on from before (STU started
        bcc +                   ; again) hung up first
        lda UPV + 5             ; (a byte's come; or a UP9600, that a
        bne ++                  ; quiet call may be on)
        lda upway
        sec
        bne upfr
++      jsr mhang
        jsr upgo
        jsr mquiet
+       jsr upat
        bcc upfr
        jsr upat
        bcc upfr
        inc upspd
        lda upspd
        cmp upn
        bcc +
        lda #0
        sta upspd
+       jsr upgo
        dec uptry
        bne upf1
        sec
upfr    rts
upstop  !byte 0                 ; 1: stopped by a key
upret   !byte 0                 ; (RETURN too, for a box with Cancel)
uptry   !byte 0
upspd   !byte 0
upn     !byte 0
upway   !byte 0                 ; 0 a UP9600, 1 normal
uplat   !byte 69, 0
upprf   !byte 0, 9, 9, 0, 1, 2, 3 ; Baud Rate's place in a UP9600's speeds,
upprn   !byte 0, 6, 5, 4, 0, 1, 2 ; and in a normal one's
LATN    = 117
LATT    = 11

; upwire: Z clear if PB7 clocks CIA 2's serial port (a UP9600's wires)
upwire  lda #$7f
        sta $dd0d
        lda #0
        sta $dd0e
        sta $dd0f
        lda #$80
        sta $dd01
        sta $dd03
        lda $dd0d
        ldx #8
-       lda #0                  ; (a frame each: by the CPU's time the turbo
        sta $dd01               ; was too quick for the wires, and a UP9600
        lda #1                  ; was taken for a normal modem)
        jsr upwait
        lda #$80
        sta $dd01
        lda #1
        jsr upwait
        dex
        bne -
        lda $dd0d
        and #$08
        rts

; upat: AT sent, OK waited for
upat    lda #<t_upat
        ldy #>t_upat
        jsr upsay
        lda #0
        sta uplast
        lda #50
        clc
        adc $a2
        sta dt0
upa1    ldx mrp
        cpx mwp
        bne +
        lda $a2
        cmp dt0
        bne upa1
        sec
        rts
+       inc mrp
        inc UPV + 5             ; (something's there)
        jsr mrget
        ldx uplast              ; (as a line of its own: a board's text has
        cmp #10                 ; its books; a modem may be set to end its
        bne *+4                 ; lines with CR only)
        lda #13
        cmp t_upok, x
        beq +
        ldx #$ff
        cmp #13
        bne +
        inx
+       inx
        stx uplast
        cpx #4
        bne upa1
        lda #6                  ; (the line's end after it)
        jsr upwait
        clc
        rts
; upsay: the text at A/Y to the modem, a moment after each character for
; its echo (both ways at once is too much for the normal way at 1 MHz)
upsay   sta zs
        sty zs + 1
        ldy #0
-       lda (zs), y
        beq +
        jsr mput
        lda #2
        jsr upwait
        iny
        bne -
+       rts
uplast  !byte 0                 ; how much of it's been seen
t_upok  !raw 13, "OK", 13
t_upat  !byte 13
        !raw "AT", 13, 0

; 9600 2400 1200 300, then the normal way's: 2400 1200 300 4800, and with
; the turbo 9600 19200 38400 57600
uplins  !byte 30, 116, 232, 228 ; 17 bits and a bit, in raster lines:
uplin4  !byte 1, 1, 1, 4        ; so many times so many
upbit   !word 105, 425, 851, 3408, 425, 851, 3408, 212, 105, 52, 26, 17
        !word 101, 410, 820, 3283, 410, 820, 3283, 204, 102, 50, 25, 16
