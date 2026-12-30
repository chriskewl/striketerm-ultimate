; StrikeTerm Ultimate - the user port's modem drivers, what stays in memory
; during a call: kept at the end of stu.ovl's part 0 (About), copied from
; the REU by the call (up9600.asm's upload) into three free places: the
; input buffer (UPA), the bytes after the KERNAL's screen variables (UPB)
; and the cassette buffer's end (UPC). Two of them, the
; UP9600's (234 bytes) and the normal way's (250; a bit at a time). Their numbers are at UPV
; (modem.asm), set by upgo. by Chris Kewl

; ------------------------------------------------------------------ UP9600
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
; before the call (UPV + 4, dial.asm), whichever way round a modem has it. (It
; can change a while after CONNECT.)
udcd    lda $dd01
        and #$10
        eor UPV + 4
        eor #$10
        asl                     ; ($20: none)
        sta mst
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
        ldy UPV + 7
uln     ldx UPV + 6                ; gone in 17 bits: so many lines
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
        !fill $0259 - *, 0
        }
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
        lda UPV
        sta $dd06
        lda UPV + 1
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
        sta UPV + 5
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
        !fill $0300 - *, 0
        }
        !pseudopc UPC {
upcs    pla                     ; (X on the stack too, as cvnmi has it)
        sta u01 + 1
        txa
        pha
u01     lda #0
        pha
        lda #$08
        sta $dd0e
        lda UPV + 2
        sta $dd06
        lda UPV + 3
        sta $dd07
        lda $dd0c               ; the byte
        pha
        lda UPV + 5             ; late (a ninth clock may have gone), or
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
        !fill $0400 - *, 0
        }

; ------------------------------------------------------------------ the normal way
; PA2 out, PB0 (and FLAG) in. A start bit's edge (FLAG) starts timer A, whose
; interrupts look at each bit; timer B's send one each. cvnmi comes here
; from mns (its first lines saved A, X and $01). Everything that has come is
; done before going back, and looked for again after: what comes just as
; $dd0d is read makes no new interrupt.
; UPV + 6, 7: what's to be sent, + 8 how many bits of it, + 9 what's coming
; in (a 1 runs ahead of it; 0: nothing), the first bit at the top, as a
; UP9600's come (mrget turns them), + 12 a whole one's in, + 13 it.
        !pseudopc UPA {
        jmp nput
        jmp noff
        jmp ndcd
        rts                     ; (urgo: there's time enough)
ndcd    lda $dd01
        and #$10
        eor UPV + 4
        eor #$10
        asl                     ; ($20: none)
        sta mst
        rts
; nput: A out, once the last one's gone; X, Y kept
nput    pha
-       lda UPV + 8
        bne -
        pla
        asl                     ; a start bit, the 8, ones
        sta UPV + 6
        lda #$ff
        rol
        sta UPV + 7
        lda #10                 ; (the last, a one, lasts till the next
        sta UPV + 8             ; start bit: the timer's off, no trouble to
                                ; a modem's echo)
        lda #$11
        sta $dd0f
        rts
noff    lda UPV + 8             ; (the last one gone)
        bne noff
        lda #$7f
        sta $dd0d
        lda $dd0d
        lda #0                  ; (timer B: nstop's stopped it)
        sta $dd0e
        lda #$ad                ; (mns: lda again)
        sta mns
        rts
nstop   lda #0                  ; all sent: timer B stopped, and full
        sta UPV + 8
        lda #$10
        sta $dd0f
        rts
        !if * > $0259 { !error "User port, normal: part A too long" }
        !fill $0259 - *, 0
        }
        !pseudopc UPB {
nnmi    lda $dd07               ; timer B about to run out: after that. An
        bne +                   ; old 6526 loses its interrupt when $dd0d is
        lda $dd06               ; read just then
upthr   cmp #14                 ; (UPTHR: upgo sets it)
        bcc nnmi
+       lda $dd0d
        tax
        beq nexit
        lsr                     ; a bit out (ones after it)
        lsr
        bcc +
        ror UPV + 7
        ror UPV + 6
        lda $dd00               ; (its VIC bank bits: the screen's)
        and #$fb
        bcc ++
        ora #$04
++      sta $dd00
        dec UPV + 8
        bmi ++                  ; (one interrupt in another, too much coming
        bne +                   ; in at once: it can get past 0)
++      jsr nstop
+       txa
        lsr
        bcs nbit
        and #$08
        beq nnmi
        lda UPV + 9             ; (a bit's edge, not a start)
        bne nnmi
        jmp nstart
nbit    lda $dd01               ; a bit in
        lsr
        rol UPV + 9
        bcc nnmi
        lda UPV + 9             ; the last
        sta UPV + 13
        lda #0
        sta $dd0e
        jmp nlast
        !if upthr + 1 != UPTHR { !error "UPTHR" }
        !if * > $0300 { !error "User port, normal: part B too long" }
        !fill $0300 - *, 0
        }
        !pseudopc UPC {
; nstart: a byte's coming, noted before its clock starts: held up in between
; (57600), a whole one went by, and UPV + 9 at 1 with no clock and no start
; bits let in was the end of all that came in
nstart  ldx #$10                ; (the bits' own edges: not now)
        stx $dd0d
        lda #1
        sta UPV + 9
        lda UPV + 2             ; to the first bit
        sta $dd04
        lda UPV + 3
        sta $dd05
        inx                     ; ($11)
        stx $dd0e
        lda UPV                 ; then a bit each
        sta $dd04
        lda UPV + 1
        sta $dd05
        bpl nmaskj              ; (always)
; nlast: the next start bit
nlast   inc UPV + 12
        lda #0
        sta UPV + 9
        lda #$90
        sta $dd0d
nmaskj  jmp nnmi
        !if * > $0400 { !error "User port, normal: part C too long" }
        !fill $0400 - *, 0
        }
        !pseudopc UPD {
nexit   lsr UPV + 12
        bcc +
        lda UPV + 13
        jmp mnr
+       jmp mnout
        !if * > $0277 { !error "User port, normal: part D too long" }
        !fill $0277 - *, 0
        }
