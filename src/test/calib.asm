; StrikeTerm Ultimate - the side borders' start, measured: the timer's value
; at line 60 after sidetest3's fixed delay ($c000-$c00f), and after bars.asm's
; way with SLWAIT 20-59 ($c010-$c037). The same value: the right SLWAIT.
; by Chris Kewl
        * = $0801
        !byte $0b,$08,$0a,$00,$9e,$32,$30,$36,$31,$00,$00,$00
        * = $080d
        sei
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda #0
        sta $d015
        lda $d011
        and #$ef
        sta $d011
        lda #$8f
        sta $d031
        lda #62
        ldy $02a6
        bne +
        lda #64
+       sta $dc04
        lda #0
        sta $dc05
        tax
-       sta $c000,x
        inx
        bne -
        ldy #0
        ldx #200                ; 4 s
wt      lda $d012
        cmp #100
        bne wt
-       lda $d012
        cmp #100
        beq -
        dex
        bne wt
old     jsr w47
        bit $dc04
        ldx #48
--      ldy #11
-       dey
        bne -
        dex
        bne --
        lda #$11
        sta $dc0e
        jsr meas
        ldx cnt
        sta $c000,x
        inc cnt
        lda cnt
        cmp #16
        bne old
        ; new, C = 30..61: result at $c010 + (C-30)
new     jsr w47
        bit $dc04
        lda #$11
        sta $dc0e
        lda $dc04
        sec
        sbc c
        sta slw
-       lda $dc04
        cmp slw
        bcs -
        lda #$11
        sta $dc0e
        jsr meas
        ldx c
        sta $c010-20,x
        inc c
        lda c
        cmp #60
        bne new
        inc $c0ff
        jmp *
w47     lda $d011
        bmi w47
-       lda $d012
        cmp #46
        bne -
-       lda $d012
        cmp #47
        bcc -
        rts
meas    lda $d012
        cmp #60
        bcc meas
        bit $dc04
        lda $dc04
        rts
cnt     !byte 0
c       !byte 20
slw     !byte 0
