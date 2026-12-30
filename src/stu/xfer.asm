; StrikeTerm Ultimate - file transfers: the resident part
; by Chris Kewl
;
; The Session page's F3 (xfer): $8000-$97ff, $9c00-$9fff and $a000-$bfff
; kept in the REU's bank 1, the transfer core (stu.xfr's first
; part, kept in bank 1 from $4000 since start-up) run at $a000, everything
; put back after. xpart brings a protocol part to $8000 for the core.

XBANK   = 1                     ; the REU bank: what's kept, and the parts
XKEEP1  = $0000                 ; $8000-$97ff (6K)
XKEEP2  = $1800                 ; $a000-$bfff (8K)
XKEEP3  = $3800                 ; $9c00-$9fff (1K)
XPARTS  = $4000                 ; the core (XCSIZE), then the protocol
XCHUNKS = 8                     ; parts (XPSIZE each): Punter, Xmodem /
                                ; Ymodem, Zmodem, Kermit: 24K, read in 4K
                                ; pieces at start-up; then the Files page and
XPARTS2 = $8000                 ; the list of files, in stu.ovl's bank (rph)

!ifdef UPTEST { XOK0 = 1 } else { XOK0 = 0 }
xok     !byte XOK0                 ; 1: the parts are in the REU (start-up)
xlast   !byte 0                 ; the last direction (bit 7) and protocol
tnseen  !byte 0                 ; 1: this board speaks telnet
x2off   !byte 0                 ; 1: a transfer: the bars' bank 2 copy left alone
xrxn    !byte 0                 ; bytes the core left in RXBUF for the terminal
xterm   !byte 0                 ; what's next: 1 the board's screen (F1 Term, or
                                ; When Done: Back to Board), 2 Help

; xfer: the transfer pages (F3 on the Session page)
xfer    lda xok
        bne +
        rts
+       lda #0
        sta xterm
        sta xrxn
        jsr mstop               ; (ANSI's music: its tune is in $8f00)
        lda #$90                ; keep what's there
        jsr xkeep
        lda #>XCSIZE            ; the core
        sta xdlen + 1
        lda #$91
        ldx #>XCORE
        ldy #>XPARTS
        jsr xdmal
        inc x2off               ; (the status bar: not into $8400)
        lda #$ff                ; (OVL's in what's borrowed: nothing's there,
        sta ovcur               ; petfast.asm's mrecv above all)
        jsr XCORE
        lda #$91                ; all back
        jsr xkeep
        lda #0
        sta x2off
        inc sdirty              ; (the bars: bank 2's copy again)
        inc idirty
        rts

; xkeep: command A ($90 to the REU, $91 back) for the three kept areas
xkeep   sta xcmd
        lda #$18                ; $8000-$97ff
        ldx #>$8000
        ldy #>XKEEP1
        jsr xkeep1
        lda #$20                ; $a000-$bfff
        ldx #>$a000
        ldy #>XKEEP2
        jsr xkeep1
        lda #$04                ; $9c00-$9fff
        ldx #>$9c00
        ldy #>XKEEP3
xkeep1  sta xdlen + 1
        lda xcmd
        jmp xdmal
xcmd    !byte 0

; xpart: part A to $8000: 0 Punter, 1 Xmodem/Ymodem, 2 Zmodem, 3 Kermit, 4
; the Files page, 5 the list of files
xpart   clc
        adc #2                  ; (after the core's two 4K)
        jsr xpwhere
        lda #$91
        ldx #>XPROT
        jmp xdma6
; xpwhere: 4K piece A of stu.xfr: Y its page in the REU, xbk its bank
xpwhere ldx #XBANK
        stx xbk
        cmp #6
        bcc +
        ldx rph
        stx xbk
        sbc #6
        clc
        adc #(>XPARTS2) / 16 - (>XPARTS) / 16
        clc
+       adc #(>XPARTS) / 16
        asl
        asl
        asl
        asl
        tay
        rts
xbk     !byte XBANK

; xdma6: command A, XPSIZE bytes: C64 page X, REU page Y (bank xbk)
xdma6   pha
        lda #>XPSIZE
        sta xdlen + 1
        pla
        jsr xdmal
        ldx #XBANK
        stx xbk
        rts
; xdmal: the same, xdlen + 1 pages
xdmal   stx REUC64 + 1
        sty REUADR + 1
        ldx #0
        stx REUC64
        stx REUADR
        stx REULEN
        stx REUCTL
        ldx xbk
        stx REUADR + 2
        ldx xdlen + 1
        stx REULEN + 1
        sta REUCMD
        rts
xdlen   !byte 0, 0
