; StrikeTerm Ultimate - a UP9600 modem on the user port: set up by the call
; (dial.asm, part 10 of stu.ovl), which copies the code below that stays for
; the call into free low memory. A byte comes in by CIA 2's serial port:
; FLAG (the start bit's edge) starts timer B, whose pulses on PB7 clock the 8
; bits in, and the port's interrupt says the byte's there. Out by CIA 1's
; (timer A its speed), a start bit, 8 bits and ones in two writes. (The
; screen's own timing uses CIA 1's timer B.) PB1 is RTS, PB2 DTR, PB4 DCD.
; The CPU must get to an interrupt within about 80 microseconds: the REU
; copies during a call go in short pieces (bars.asm's rgop).
; by Chris Kewl

; upset: the code to its place, both CIAs at speed upspd
upset   ldx #upae - upas - 1
-       lda upa, x
        sta UPA, x
        dex
        bpl -
        ldx #upbe - upbs - 1
-       lda upb, x
        sta UPB, x
        dex
        bpl -
        ldx #upce - upcs - 1
-       lda upc, x
        sta UPC, x
        dex
        bpl -
; upgo: at speed upspd (0 9600, 1 2400, 2 1200, 3 300), the ring empty
upgo    sei
        lda #0
        sta mon
        lda #$7f
        sta $dd0d
        lda $dd0d
        ldx upspd
        lda uplins, x
        sta uln + 1
        lda uplin4, x
        sta uly + 1
        txa
        asl
        ldx $02a6
        beq +
        clc
        adc #8                  ; (PAL's)
+       tax
        lda upbit, x            ; timer B: a bit
        sta ubl + 1
        sta zd
        lda upbit + 1, x
        sta ubh + 1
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
        sbc #69
        sta uxl + 1
        sta $dd06
        tya
        sbc #0
        sta uxh + 1
        sta $dd07
        ldx #3                  ; CIA 2's timer A: when the ninth clock
-       asl zd                  ; would come (8 bits after the first)
        rol zd + 1
        dex
        bne -
        lda zd
        clc
        adc uxl + 1
        sta zd
        lda zd + 1
        adc uxh + 1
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
        lda #$06                ; RTS, DTR on
        sta $dd01
        lda #$86
        sta $dd03
        lda #$12
        sta $dd0f
        lda #$51
        sta $dc0e
        lda #$ff                ; the line idle
        sta $dc0c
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
        lda #$4c                ; cvnmi: a jump (moff puts it back)
        sta cvnmi
        lda #<ustart
        sta cvnmi + 1
        lda #>ustart
        sta cvnmi + 2
        lda #$c0                ; ($40: a UP9600)
        sta mon
        lda #$98                ; FLAG and the port's interrupts
        sta $dd0d
        cli
        lda #2
; upwait: A jiffies
upwait  clc
        adc $a2
-       cmp $a2
        bne -
        rts

; upfind: the modem looked for, AT at each speed, the last one that worked
; first; carry set if none answers
upfind  jsr upset
        lda #8
        sta uptry
upf1    lda uptry               ; each speed again, if something's there: a
        cmp #5                  ; call still on from before (STU started
        bcs +                   ; again) hung up first
        lda ufl + 1             ; ($9a or so once a byte's come)
        sec
        beq ++++
        jsr mhang
        jsr upgo
        jsr mquiet
+       jsr upat
        bcc +
        jsr upat
        bcc +
        inc upspd
        ldx upspd
        cpx #4
        bcc ++
        lda #0
        sta upspd
++      jsr upgo
        dec uptry
        bne upf1
        sec
+
++++    rts
uptry   !byte 0
upspd   !byte 0

; upat: AT sent, OK waited for
upat    lda #<t_upat
        ldy #>t_upat
        jsr mputs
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
        jsr mrget
        ldx uplast              ; (as a line of its own: a board's text has
        cmp t_upok, x           ; its books)
        beq +
        ldx #$ff
+       inx
        stx uplast
        cpx #4
        bne upa1
        lda #6                  ; (the line's end after it)
        jsr upwait
        clc
        rts
uplast  !byte 0                 ; how much of it's been seen
t_upok  !raw 10, "OK", 13
t_upat  !byte 13
        !raw "AT", 13, 0

uplins  !byte 30, 116, 232, 228 ; 17 bits and a bit, in raster lines:
uplin4  !byte 1, 1, 1, 4        ; so many times so many
;             9600 2400 1200 300, NTSC then PAL
upbit   !word 105, 425, 851, 3408, 101, 410, 820, 3283
t_upnm  !raw "UP9600 at      baud", 0
t_upsp  !raw "960024001200300 "

; what stays, in three free places: the input buffer, the bytes after the
; KERNAL's screen variables, the cassette buffer's end
upa
        !pseudopc UPA {
upas    jmp uput
        jmp uoff
        jmp udcd
; urgo (+ 9, rgop): not right before one of the VIC's own stops (43
; cycles a text row): with a REU piece on top of it a byte would be late
urgo    lda $d012
        and #7
        beq +
        cmp #4
        bcc urgo
+       rts
; udcd: mst's carrier from PB4: there's one while it isn't what it was
; before the call (udn, dial.asm), whichever way round a modem has it. (It
; can change a while after CONNECT.)
udcd    ldx #0
        lda $dd01
        and #$10
udn     cmp #$ff
        bne +
        ldx #$20
+       stx mst
        rts
; uput: A out; X, Y kept
uput    stx uxs + 1
        jsr UREV                ; (it sends bit 7 first)
        lsr                     ; the start bit, bits 0-6
        tax
        lda #$ff                ; bit 7, ones
        ror
        php
        sei
        stx $dc0c
        nop
        nop
        nop
        nop
        nop
        sta $dc0c
        plp
        sty uly2 + 1
uly     ldy #1
uln     ldx #0                  ; gone in 17 bits: so many lines
--      lda $d012
-       cmp $d012
        beq -
        dex
        bne --
        dey
        bne uln
uly2    ldy #0
uxs     ldx #0
        rts
        !if * > $0259 { !error "UP9600: part A too long" }
upae
        }
upb
        !pseudopc UPB {
; the NMI: cvnmi jumps to ustart or uin, whichever's next. A start bit:
; the clock on
upbs
ustart  pha
        lda $01
        pha
        lda #$35                ; (the I/O chips in, whatever was mapped)
        sta $01
        lda #$13
        sta $dd0f
        lda #$19
        sta $dd0e
ubl     lda #0
        sta $dd06
ubh     lda #0
        sta $dd07
        lda #<uin
        sta cvnmi + 1
        lda #$10                ; (the bits' own edges: not now)
        sta $dd0d
        lda $dd0d
        pla
        sta $01
        pla
        rti
; a byte's in: the clock stopped, at once (a bit's time for that)
uin     pha
        lda $01
        pha
        lda #$35
        sta $01
        lda #$12
        sta $dd0f
        lda $dd0d
        sta ufl + 1
        jmp UPC
; uoff: both CIAs let go
uoff    lda #$7f
        sta $dd0d
        lda $dd0d
        lda #0
        sta $dd0f
        sta $dc0e
        rts
        !if * > $0300 { !error "UP9600: part B too long" }
upbe
        }
upc
        !pseudopc UPC {
upcs    pla                     ; (X on the stack too, as cvnmi has it)
        sta u01 + 1
        txa
        pha
u01     lda #0
        pha
        lda #$08
        sta $dd0e
uxl     lda #0
        sta $dd06
uxh     lda #0
        sta $dd07
        lda $dd0c               ; the byte
        pha
ufl     lda #0                  ; late (a ninth clock may have gone), or
        and #$09                ; early (RESTORE)
        cmp #$08
        beq +
        jsr UALIGN
+       lda #<ustart            ; start bits again: the next byte's can cut
        sta cvnmi + 1           ; in from here on
        lda #$98
        sta $dd0d
        pla
        jmp mnr                 ; into the ring
        !if * > $0400 { !error "UP9600: part C too long" }
upce
        }
