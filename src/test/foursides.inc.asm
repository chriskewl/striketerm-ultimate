; StrikeTerm Ultimate - Border Gap on all four sides: the frame around the
; made code (tools/gen_foursides.py) by Chris Kewl
; F1 None, F3 Half, F5 Full; F7 the side bars on / off
        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start
gapn    !byte 1                 ; $0810: 0-2
sides   !byte 1                 ; $0811
ntsc    !byte 0                 ; $0812
held    !byte 0
start   sei
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        ldx #62                 ; PAL
        ldy #58
        lda $02a6
        bne +
        ldx #64                 ; NTSC
        ldy #60
        inc ntsc
+       stx $dc04
        sty wp1 + 1
        sty wp2 + 1
        lda #0
        sta $dc05
        sta $d01a
        sta $d015
        sta $d020
        sta $d021
        !if ANSI = 0 {
        lda #$33                ; the C64's own mixed-case letters, to $7000
        sta $01
        ldx #0
-       !for i, 0, 7 {
        lda $d800 + i * 256, x
        sta $7000 + i * 256, x
        }
        inx
        bne -
        lda #$35
        sta $01
-       lda $7800, x
        sta $d800, x
        lda $7900, x
        sta $d900, x
        lda $7a00, x
        sta $da00, x
        lda $7ae8, x
        sta $dae8, x
        inx
        bne -
        }
        lda #$35
        sta $01
        lda #<nmi
        sta $fffa
        lda #>nmi
        sta $fffb
        lda #0
        sta $7fff
        lda $dd00
        and #$fc
        ora #2
        sta $dd00
        lda #$0c - ANSI * 4
        sta $d018
        lda #$1b + ANSI * $20
        sta $d011
        lda #$c8
        sta $d016
frame   lda #$8f
        sta $d031
        jsr keys
        lda ntsc                ; which: ntsc * 6 + gap * 2 + sides
        beq +
        lda #6
+       clc
        adc gapn
        adc gapn
        adc sides
        tax
        lda vlo, x
        sta go + 1
        lda vhi, x
        sta go + 2
-       lda $d011
        bmi -
        lda $d012
        cmp #22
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
go      jsr $ffff
        jmp frame
nmi     rti

; wline: this line's border moment (the timer over 32 again, then under P)
wline
-       lda $dc04
        cmp #32
        bcs -
-       lda $dc04
        cmp #32
        bcc -
wp1     cmp #58
        bcs -
        rts
; wside: the same, and the side borders opened
wside
-       lda $dc04
        cmp #32
        bcs -
-       lda $dc04
        cmp #32
        bcc -
wp2     cmp #58
        bcs -
        lda #$c0
        sta $d016
        lda #$c8
        ldx #37
-       dex
        bne -
        sta $d016
        rts
; wmid: past the start of the next line, its first sprites' data read
wmid
-       lda $dc04
        cmp #37
        bcs -
        rts

keys    lda #$fe
        sta $dc00
        lda $dc01
        cmp #$ff
        bne +
        lda #0
        sta held
        rts
+       ldx held
        bne kx
        inc held
        ldx #0
        cmp #$ef                ; F1
        beq kg
        inx
        cmp #$df                ; F3
        beq kg
        inx
        cmp #$bf                ; F5
        beq kg
        cmp #$f7                ; F7
        bne kx
        lda sides
        eor #1
        sta sides
kx      rts
kg      stx gapn
        rts
vlo     !byte <v0_3_0, <v0_3_1, <v0_7_0, <v0_7_1, <v0_11_0, <v0_11_1
        !byte <v1_3_0, <v1_3_1, <v1_7_0, <v1_7_1, <v1_11_0, <v1_11_1
vhi     !byte >v0_3_0, >v0_3_1, >v0_7_0, >v0_7_1, >v0_11_0, >v0_11_1
        !byte >v1_3_0, >v1_3_1, >v1_7_0, >v1_7_1, >v1_11_0, >v1_11_1
