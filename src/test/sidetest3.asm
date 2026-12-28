; StrikeTerm Ultimate - side border test 3: side bars with a modem's NMI
; by Chris Kewl
;
; As sidetest.asm, but the program runs on between the lines: a timer
; interrupt a line (CIA 1's timer A, 63 microseconds; NTSC 65), set going on the
; beam once a frame. Main program: a counter; every 50 frames its count goes
; to $c010-$c012.
; F1 horizontal reading, F3 vertical ($c002 LOOK 0 / 1). F5: Border Gap Half,
; F7 Full, SPACE None ($c005 GAP 0 - 2).
; $c000 MODE 1 bars, 0 no bars (to compare), 2 sweep P   $c001 P: when $d016 is written
; (the timer's value: under it) $c003 HALF 1: half a microsecond later
; $c004 1: an NMI every 1.04 ms, as a modem at 9600 baud; $c013: how many
; $c020 / $c021: the timer's least and most, as read in the interrupt
        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start
MODE    = $c000
P       = $c001
LOOK    = $c002
HALF    = $c003
NMION   = $c004
GAP     = $c005                 ; Border Gap: 0 None, 1 Half, 2 Full
NCNT    = $c012 + 1             ; NMIs (16 bits)
OUT     = $c010
VMIN    = $c020
VMAX    = $c021
SLIDE   = $c100
ln      = $f0
c0      = $f1
c1      = $f2
c2      = $f3
fr      = $f4
start   sei
        lda $02a6               ; the KERNAL's: 0 NTSC, 1 PAL
        sta pal
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda #<nmi
        sta $fffa
        lda #>nmi
        sta $fffb
        lda #<1040              ; as 9600 baud's bytes: one every 1.04 ms
        sta $dd04
        lda #>1040
        sta $dd05
        lda #$11
        sta $dd0e
        lda #0
        sta HALF
        sta NMION
        lda #1
        sta GAP
        lda #0
        sta NCNT
        sta NCNT + 1
        lda $dc0d
        lda $dd0d
        lda #$35
        sta $01
        lda #1
        sta MODE
        ldx pal
        lda ptimes, x
        sta P
        lda #0
        sta LOOK
        lda #$ff
        sta VMIN
        lda #0
        sta VMAX
        sta $d021
        sta c0
        sta c1
        sta c2
        sta fr
        sta $3fff
        lda #6
        sta $d020
        ldx #0
-       lda #$ea
        sta SLIDE, x
        inx
        cpx #40
        bne -
        lda #$60
        sta SLIDE + 40
        ldx #0
-       txa
        and #$3f
        sta $0400, x
        sta $0500, x
        sta $0600, x
        sta $06e8, x
        lda #14
        sta $d800, x
        sta $d900, x
        sta $da00, x
        sta $dae8, x
        inx
        bne -
        lda #$1b
        sta $d011
        lda #$14
        sta $d018
        lda #$c8
        sta $d016
        lda $d031
        cmp #$ff
        beq +
        lda #$8f
        sta $d031
+       lda #0
        sta $d017
        sta $d01b
        sta $d01c
        sta $d01d
        ldx pal                 ; (x 21 is its right end)
        lda leftx, x
        sta $d000
        lda #<347
        sta $d004
        lda #$05
        sta $d010
        lda latch, x
        sta $dc04
        sta wrapv
        lda #0
        sta $dc05
        lda #<irq
        sta $fffe
        lda #>irq
        sta $ffff
        lda #30                 ; (well before line 50: the set-up takes a few lines)
        sta $d012
        lda #1
        sta $d01a
        sta $d019
        cli
main    inc c0
        bne main
        inc c1
        bne main
        inc c2
        jmp main

irq     pha
        txa
        pha
        lda $dc0d               ; the timer's? (and on the 1 MHz beat)
        bmi +
        jmp raster
+
        lda $dc04               ; how late it is
        cmp VMIN
        bcs +
        sta VMIN
+       cmp VMAX
        bcc +
        sta VMAX
+
        ldx ln                  ; the next line's data and y
lptr    lda tab + $200, x
        sta $07f8
rptr    lda tab + $300, x
        sta $07fa
        lda tab + $800, x
        sta $d001
        sta $d005
        ldx ln                  ; until the timer says so: read each time, so
-       lda $dc04               ; an NMI in between can't put it off (but for
        cmp #32                 ; the last microsecond)
        bcc -
        cmp ptab, x
        bcs -
        lda HALF                ; half a microsecond more?
        beq now
        jsr SLIDE + 29
now     lda #$c0
        sta $d016
        lda #$c8
        ldx #37                 ; 3 us: past the right bar
-       dex
        bne -
        sta $d016
        ldx ln
        inx
lcol    lda tab, x              ; the next line's colors
        sta $d027
rcol    lda tab + $100, x
        sta $d029
        stx ln
        cpx #201
        bcc +
        lda #0                  ; the last line: the timer off
        sta $dc0e
        sta $d015
        lda #$7f
        sta $dc0d
        lda $dc0d
+       pla
        tax
        pla
        rti

raster  lda $d019               ; (neither: a false one, the CPU back before
        and #1                  ; the 1 MHz chips let go of the line)
        bne +
        jmp rdone
+       sta $d019
        lda $d012               ; come late (an interrupt held up): not this
        cmp #44                 ; frame, or it would wait a whole one for
        bcc +                   ; line 50 and never catch up
        jmp rdone
+       inc fr
        lda fr
        cmp #50
        bne +
        lda #0
        sta fr
        lda c0
        sta OUT
        lda c1
        sta OUT + 1
        lda c2
        sta OUT + 2
        lda #0
        sta c0
        sta c1
        sta c2
+       lda NMION               ; the pretend modem on / off
        cmp nmiwas
        beq +
        sta nmiwas
        cmp #1
        lda #$01
        bcc nmiset
        lda #$81
nmiset  sta $dd0d
+       lda MODE
        bne +
        jmp rdone
+
        tya
        pha
        lda #$fe                ; F1: horizontal reading, F3: vertical
        sta $dc00
        lda $dc01
        ldx #0
        cmp #$ef
        beq look
        inx
        cmp #$df
        beq look
        cmp #$bf                ; F5: Half
        beq gap1
        cmp #$f7                ; F7: Full
        beq gap2
        lda #$7f                ; SPACE: None
        sta $dc00
        lda $dc01
        cmp #$ef
        bne nolook
        ldx #0
        beq gapx
gap2    inx
gap1
gapx    stx GAP
        jmp nolook
look    stx LOOK
nolook  ldx GAP                 ; how far out: 3, 7 or 11
        lda #<344
        clc
        adc gaps, x
        sta $d004               ; (355 at most: bit 8 stays set)
        ldx pal
        lda leftx, x
        ldx GAP
        sec
        sbc gaps, x
        sta $d000
        lda LOOK
        beq +
        lda #4
+       clc
        ldx pal
        adc tabs, x
        sta lcol + 2
        adc #1
        sta rcol + 2
        adc #1
        sta lptr + 2
        sta lp0 + 2
        adc #1
        sta rptr + 2
        sta rp0 + 2
        ldx #0                  ; P a line (mode 2: one more every 8 lines)
        lda P
        sta pp
--      ldy #8
-       lda pp
        sta ptab, x
        inx
        dey
        bne -
        lda MODE
        lsr
        bcs +
        inc pp
+       cpx #208
        bne --
        lda tab + $800
        sta $d001
        sta $d005
lp0     lda tab + $200
        sta $07f8
rp0     lda tab + $300
        sta $07fa
        lda #5
        sta $d015
        lda #1
        sta ln
        lda #50
-       cmp $d012
        bne -
        bit $dc04
        ldx #48                 ; the timer: from 48 us into a line
--      ldy #11
-       dey
        bne -
        dex
        bne --
        lda #$11
        sta $dc0e
        lda $dc0d
        lda #$81
        sta $dc0d
        pla
        tay
rdone   pla
        tax
        pla
        rti
; the pretend modem's NMI: chip reads and writes as modem.asm's
nmi     pha
        lda $dd0d
        lda $dd04               ; (its status)
        lda $dd05               ; (its byte)
        inc NCNT
        bne +
        inc NCNT + 1
+       pla
        rti
nmiwas  !byte 0
pp      !byte 0
pal     !byte 0
ptimes  !byte 60, 58            ; NTSC, PAL (the latch less 4)
gaps    !byte 3, 7, 11
leftx   !byte <511 + 1, <504    ; (512 and 504 x positions a line)
latch   !byte 64, 62            ; a line less 1
wrapv   !byte 62                ; (this machine's latch; the carry's clear)
tabs    !byte >tabn, >tab
        * = $0f00
ptab    !fill 208, 0
        * = $1000
tab     !binary "sidetab.bin"
        * = $2000
        !binary "sidespr.bin"
        !binary "sidesprn.bin"
        * = $4000
tabn    !binary "sidetabn.bin"
