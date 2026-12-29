; StrikeTerm Ultimate - PETSCII without the turbo: the board's bytes to the
; screen fast enough for 9600 baud at 1 MHz. In stu.ovl's Help part (its
; free end), brought to OVL by the first bytes a call shows (showrx), when
; OVL isn't ANSI's sprites; ovcur is OVFAST while it's there. Characters,
; colors, reverse and cursor moves are done here; everything else goes the
; long way (telnet: the KERNAL), after which this goes on.
; by Chris Kewl

PTAB    = OVL                   ; a byte: $80 + its screen code; 1-8 a cursor
                                ; move (pfhl), $10 + a color; 0 the long way
GTAB    = OVL + $100            ; its letter for gwatch's names, 0 none
RTAB    = OVL + $200            ; its bits the other way round (UP9600)

        jmp pfinit              ; PFAST
        jmp pfshow              ; + 3
        jmp pfrecv              ; + 6
; pftime (+ 9, ibuild): only the call's time changed: sprites 6 and 7
pftime  lda sbon                ; (looking back: all of it)
        beq +
        jmp iball
+       lda #1
        sta srow0
        jsr sbclr
        jsr mktime
        lda #<stime
        ldy #>stime
        jsr sbright
        lda #IROW * 3
        sta sdy0
        lda #11
        sta sdn
        lda #0
        sta sdx0
        lda #6
        sta ss
        jmp sdlp

; pfinit: the tables, over Help's pages
pfinit  ldy #0
-       tya
        jsr UREV
        sta RTAB, y
        jsr pfclass
        sta PTAB, y
        jsr pfname
        sta GTAB, y
        iny
        bne -
        lda #OVFAST
        sta ovcur
        rts

; pfclass: byte Y's PTAB
pfclass tya
        cmp #'*'                ; (a Zmodem signature's start: watched)
        beq pfcl0
        cmp #$ff                ; (telnet's)
        beq pfcl0
        cmp #$20
        bcc pfclc
        cmp #$60
        bcc +
        cmp #$80
        bcc ++
        cmp #$a0
        bcc pfclc
        ora #$40                ; (bit 7 stays)
        rts
+       and #$3f
++      and #$df
        cpy #$40
        bcs +
        tya                     ; ($20-$3f as they are)
+       ora #$80
        rts
pfclc   ldx #pfcve - pfcv - 1
-       cmp pfcc, x
        beq +
        dex
        bpl -
pfcl0   lda #0
        rts
+       lda pfcv, x
        rts
pfcc    !byte $12, $92, $1d, $0d, $8d, $11, $9d, $91, $13
        !byte $90, $05, $1c, $9f, $9c, $1e, $1f, $9e
        !byte $81, $95, $96, $97, $98, $99, $9a, $9b
pfcv    !byte 1, 2, 3, 4, 4, 5, 6, 7, 8
        !byte $10, $11, $12, $13, $14, $15, $16, $17
        !byte $18, $19, $1a, $1b, $1c, $1d, $1e, $1f
pfcve

; pfname: byte Y as gwatch keeps it, or 0
pfname  tya
        cmp #$c1
        bcc +
        cmp #$db
        bcs pfcl0
        and #$7f
+       ldx #pfnme - pfnm - 1
-       cmp pfnm, x
        beq ++
        dex
        bpl -
        ora #$20
        cmp #$61
        bcc pfcl0
        cmp #$7b
        bcs pfcl0
++
pfnone  rts
pfnm    !raw "0123456789.-!"
pfnme

; pfrecv (mrecv, a UP9600's ring, nothing to filter): to RXBUF
pfrecv  lda mflt
        bne +
        bit mon
        bvc +
        lda dp + 1
        cmp #>RXBUF
        beq ++
+       jmp mrslow
++      ldy #2
        ldx mrp
-       cpx mwp
        beq +
        cpy mpn
        bcs ++
        lda MRING, x
        sty pfry + 1
        tay
        lda RTAB, y
pfry    ldy #0
        sta RXBUF, y
        iny
        inx
        stx mrp
        jmp -
+       jmp mrall
++      jmp mrend

; pfshow (showrx): RXBUF's rxlen bytes
pfshow  lda rxlen
        beq pfnone
        clc
        adc rxcount
        sta rxcount
        bcc +
        inc rxcount + 1
        bne +
        inc rxcount + 2
+       jsr pfsync
        ldx #0
        jmp pfstate             ; (watching something from before?)

pfloop  ldy RXBUF + 2, x
        lda PTAB, y
        bpl pfctl
pfrv    and #$7f                ; ($ff: reversed)
        ldy $d3
        cpy #39
        beq pflast
        sta ($d1), y
pfcol   lda #0
        sta ($f3), y
        inc $d3
pfword  ldy RXBUF + 2, x        ; gwatch's word
        lda GTAB, y
        beq pfwend
        ldy glen
        cpy #24
        bcs +
        sta gbuf, y
        inc glen
pfnext  inx
        cpx rxlen
        bne pfloop
        jmp pfdone
+       lda #$ff
        sta glen
        bne pfnext
pfwend  lda glen
        beq pfnext
        cmp #5
        bcc +
        stx pfx
        jsr gwend
        ldx pfx
        jmp pfnext
+       lda #0
        sta glen
        beq pfnext

pflast  sta ($d1), y            ; the last column: on to the next row
        lda pfcol + 1
        sta ($f3), y
        lda #0
        sta $d3
        lda pfwr                ; (0 -> 1, 1 -> 0, 2 -> 1)
        eor #1
        and #1
        jsr pfdnw
        jmp pfword

pfctl   beq pfslow
        cmp #$10
        bcc +
        and #$0f                ; a color
        sta pfcol + 1
        sta $0286
        bpl pfwend
+       tay
        lda #>(pfwend - 1)      ; (each ends as a word's end)
        pha
        lda #<(pfwend - 1)
        pha
        lda pfhh - 1, y
        pha
        lda pfhl - 1, y
        pha
        rts

pfslow  stx pfx                 ; the long way
        jsr pfdone
        lda RXBUF + 2, x
        jsr telnet
        jsr pfsync
        ldx pfx
        inx
pfstate cpx rxlen
        beq pfdone
        lda zst                 ; (a signature or a telnet command begun,
        ora kst                 ; a transfer starting: until it's over)
        ora mptabs
        ora tstate
        ora xauto
        bne pfslow
        jmp pfloop
; pfdone: a line of two rows as the KERNAL has it: 80 columns, from the
; first row's start
pfdone  lda pfwr
        beq pfr
        lda #79
        sta $d5
        lsr pfwr
        bcc pfr
        lda $d3
        clc
        adc #40
        sta $d3
        ldy $d6
        dey
        lda rowlo, y
        sta $d1
        lda rowhi, y
        sta $d2
pfr     rts
pfx     !byte 0
pfwr    !byte 0                 ; a line of two rows (the one filled): 1 on
                                ; its second, 2 on its first

pfhl    !byte <(pfron - 1), <(pfroff - 1), <(pfright - 1), <(pfcr - 1)
        !byte <(pfcdn - 1), <(pfleft - 1), <(pfup - 1), <(pfhome - 1)
pfhh    !byte >(pfron - 1), >(pfroff - 1), >(pfright - 1), >(pfcr - 1)
        !byte >(pfcdn - 1), >(pfleft - 1), >(pfup - 1), >(pfhome - 1)

pfron   lda #$12
        sta $c7
        lda #$ff
        sta pfrv + 1
        rts
pfcr    lda #0
        sta $d3
        jsr pfroff
; pfdown: a row down, or the screen up; X kept
pfdown  ldy $d6
        cpy #24
        bne +
        jmp pfscrl
+       inc $d6
; pfrow: row $d6: the KERNAL's pointers; X kept
pfrow   ldy $d6
        lda rowlo, y
        sta $d1
        sta $f3
        lda rowhi, y
        sta $d2
        clc
        adc #>(COLRAM - SCREEN)
        sta $f4
        lda $d018               ; (its case, for scrollback)
        sta rowcase, y
        lda #39
        sta $d5
        lda #0
        sta pfwr
        rts
pfroff  lda #0
        sta $c7
        lda #$7f
        sta pfrv + 1
        rts
pfup    lda $d6
        beq pfupr
        dec $d6
        lda pfwr
        and #1
        asl
        pha
        jsr pfrow
        jmp pfwrs
pfcdn   lda pfwr
        lsr
pfdnw   pha
        jsr pfdown
pfwrs   pla
        sta pfwr
pfupr   rts
pfhome  lda #0
        sta $d3
        sta $d6
        beq pfrow
pfright ldy $d3
        cpy #39
        beq pfedge
        inc $d3
        rts
pfleft  ldy $d3
        beq pfedge
        dec $d3
        rts
pfedge  pla                     ; (over a row's end: the KERNAL knows)
        pla
        jmp pfslow

; pfsync: after the KERNAL: its color, reverse and place; X kept. (After
; the last column it stays past it, on the next row already.)
pfsync  lda $d5
        and #$40                ; (79, not 39)
        beq ++
        lda #2
++      sta pfss
        lda $d3
        cmp #40
        bcc +
        sbc #40
        sta $d3
        lsr pfss
+       lda $0286
        and #$0f
        sta pfcol + 1
        lda #$7f
        ldy $c7
        beq +
        lda #$ff
+       sta pfrv + 1
        jsr pfrow
        lda pfss
        sta pfwr
        rts
pfss    !byte 0

; pfscrl: the screen a row up, the top one to scrollback; X kept. By the
; REU (where the saver keeps the screen while it shows), 16 bytes at a
; time: a UP9600's bytes can't wait longer
pfscrl  txa
        pha
        jsr sbrow0
        lda ok_reu
        beq pfnoreu
        lda #$28
        ldy #>SCREEN
        ldx #$90
        jsr pfreu
        lda #0
        ldy #>SCREEN
        ldx #$91
        jsr pfreu
        lda #$28
        ldy #>COLRAM
        ldx #$90
        jsr pfreu
        lda #0
        ldy #>COLRAM
        ldx #$91
        jsr pfreu
        ldy #39
-       lda #$20
        sta SCREEN + 960, y
        lda $0286
        sta COLRAM + 960, y
        dey
        bpl -
pfs9    pla
        tax
        jmp pfrow
pfnoreu jsr $e8ea               ; (the KERNAL's)
        ldx #24
        stx $d6
        jmp pfs9

pfreu   sta REUC64
        sty REUC64 + 1
        ldy #0
        sty REUADR
        sty REUADR + 2
        sty REULEN + 1
        sty REUCTL
        lda #>SVREU
        sta REUADR + 1
        ldy #60
-       lda $d012               ; (not before the VIC's stops: urgo)
        and #6
        cmp #2
        beq -
        lda #16
        sta REULEN
        stx REUCMD
        dey
        bne -
        rts
