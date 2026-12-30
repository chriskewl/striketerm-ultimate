; StrikeTerm Ultimate - the date and time (the Ultimate's real-time
; clock) and the network, for the bar on StrikeTerm's own screens:
; "IP 192.168.1.20" (or "No network" in red) on the left, "Sun 12-13-2026,
; 7:53 PM" on the right. Asked once a second while a screen waits for keys
; (GETIN), not on the board's screen; the bar is drawn again only when
; what it says changes
; by Chris Kewl

; clkpoll: a second since the last time: the clock (and every 5th, the
; network)
clkpoll lda interm
        bne +
        lda $a2
        sec
        sbc clkj
        cmp #60
        bcs ++
+       rts
++      lda $a2
        sta clkj
        !if NOCHECK = 1 {
        lda ok_uci              ; (VICE test build: a pretend clock)
        bne +
        ldx #22
-       lda t_fakeclk, x
        sta RXBUF, x
        dex
        bpl -
        jmp clkparse
+
        }
        lda ok_uci
        bne +
        jmp clknet
+       lda #$26                ; GET_TIME, with the day's name
        jsr dos
        lda #1
        jsr addch
        jsr udo
        jsr statcode
        beq clkparse
+       lda #0
        sta clkok
        jmp clknet

; "SUN 2026/12/13 19:53:22" -> "Sun 12-13-2026, 7:53 PM" in ctxt (Config:
; Date Style, Time Style)
clkparse
        lda RXBUF               ; the day: Sun
        sta ctnew
        lda RXBUF + 1
        ora #$20
        sta ctnew + 1
        lda RXBUF + 2
        ora #$20
        sta ctnew + 2
        lda #' '
        sta ctnew + 3
        ldx #0                  ; the date: 12-30-2026, or 2026-12-30
        lda cfdat
        beq +
        ldx #10
+       ldy #4
-       stx ctmp
        lda clkds, x
        tax
        lda RXBUF, x
        cpx #20                 ; (its -)
        bne +
        lda #'-'
+       sta ctnew, y
        ldx ctmp
        inx
        iny
        cpy #14
        bne -
        lda #','
        sta ctnew, y
        iny
        lda #' '
        sta ctnew, y
        iny
        sty ctmp
        lda cftim               ; 24 hour: as it comes
        beq +
        ldx #0
-       lda RXBUF + 15, x
        sta ctnew, y
        iny
        inx
        cpx #5
        bne -
        beq clkend
+
        ldx #15                 ; the hour, 12 to a half day
        jsr clk2
        ldx #'A'
        cmp #12
        bcc +
        ldx #'P'
        sbc #12
+       stx campm
        cmp #0
        bne +
        lda #12
+       ldy ctmp
        cmp #10
        bcc +
        tax
        lda #'1'
        sta ctnew, y
        iny
        txa
        sbc #10
+       ora #'0'
        sta ctnew, y
        iny
        lda #':'
        sta ctnew, y
        iny
        lda RXBUF + 18          ; the minute
        sta ctnew, y
        iny
        lda RXBUF + 19
        sta ctnew, y
        iny
        lda #' '
        sta ctnew, y
        iny
        lda campm
        sta ctnew, y
        iny
        lda #'M'
        sta ctnew, y
        iny
clkend  lda #0
        sta ctnew, y
        lda #1
        sta clkok
        ldx #0                  ; changed? then the bar again
-       lda ctnew, x
        cmp ctxt, x
        bne +
        cmp #0
        beq clknet
        inx
        bne -
+       ldx #0
-       lda ctnew, x
        sta ctxt, x
        beq +
        inx
        bne -
+       inc sdirty

; clknet: every 5 seconds, the network: up (and its address) or not
clknet  inc clkn
        lda clkn
        cmp #5
        bcc ++
        lda #0
        sta clkn
        lda ok_uci
        beq ++
        jsr netup
        lda #0
        rol                     ; (carry set: no network)
        eor #1
        cmp nnet
        beq +
        sta nnet
        inc sdirty
+       lda myip                ; (a new address too)
        cmp nip
        beq ++
        sta nip
        inc sdirty
++      rts

; clk2: the two digits at RXBUF + X as a number
clk2    lda RXBUF, x
        and #$0f
        sta ctmp2
        asl
        asl
        adc ctmp2
        asl                     ; * 10
        sta ctmp2
        lda RXBUF + 1, x
        and #$0f
        clc
        adc ctmp2
        rts

clkj    !byte 0
clkn    !byte 4                 ; (the network: on the first second)
clkok   !byte 0                 ; 1: ctxt holds the time
nnet    !byte 1                 ; 1: the network is up (as at start-up)
nip     !byte 0
ctmp    !byte 0
ctmp2   !byte 0
campm   !byte 0
ctxt    !fill 26, 0
ctnew   !fill 26, 0
clkds   !byte 9, 10, 20, 12, 13, 20, 4, 5, 6, 7 ; the Ultimate's "WED 2026/12/30 2..."
        !byte 4, 5, 6, 7, 20, 9, 10, 20, 12, 13
        !if NOCHECK = 1 {
t_fakeclk !raw "SUN 2026/12/13 19:53:22"
        }
