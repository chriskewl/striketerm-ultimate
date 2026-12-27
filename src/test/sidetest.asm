; StrikeTerm Ultimate - side border test: text in the left and right borders
; by Chris Kewl
;
; The side borders open when $d016 goes to 38 columns in the one microsecond
; between the two right edges (x 335 and 344), on every line. Two sprites, one
; a side, are used ten times down the picture; each line has its own color.
;
; F1 horizontal reading, F3 vertical. PAL only: NTSC's lines are longer.
; Results on C64U-Gold (PAL, 1.2.1, 64 MHz): DBASE 112 opens both borders on
; every line but 51-55; 111 and 113 lose some lines (the window is 1 us, and
; badlines come about half a microsecond off the others).
;
; $c000 MODE   0: sweep (every 4 lines a later moment, from DBASE by half a
;                 microsecond: a screenshot shows which ones open the border)
;              1: every line at DBASE, sprites on
; $c001 DBASE  half microseconds from the line's start
; $c002 LOOK   0: horizontal reading, 1: vertical reading
; $c003        counts frames
        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start
MODE    = $c000
DBASE   = $c001
LOOK    = $c002
SLIDE   = $c100                 ; 32 NOPs and an RTS
start   sei
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        lda #$35
        sta $01
        lda #1
        sta MODE
        lda #0
        sta LOOK
        lda #112                ; 56 us: the C64U in PAL (Dec 27)
        sta DBASE
        lda #6
        sta $d020
        lda #0
        sta $d021
        sta $3fff
        ldx #0
-       lda #$ea
        sta SLIDE, x
        inx
        cpx #40
        bne -
        lda #$60
        sta SLIDE + 40
        ldx #0                  ; the screen: a frame's worth of letters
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
+
frame   lda LOOK                ; horizontal: tables at $1000, vertical $1400
        beq +
        lda #4
+       clc
        adc #>tab
        sta lcol + 2
        adc #1
        sta rcol + 2
        adc #1
        sta lptr + 2
        adc #1
        sta rptr + 2
        lda MODE                ; the delays, one a line
        bne fixed
        sta $d015
        ldx #0
        lda DBASE
        sta t
--      ldy #4
-       lda t
        cmp #119
        bcc +
        lda #118
+       sta delay, x
        inx
        dey
        bne -
        inc t
        cpx #204
        bne --
        jmp go
fixed   ldx #0
        lda DBASE
-       sta delay, x
        inx
        cpx #204
        bne -
        lda #$05                ; the sprites: 0 on the left, x -3 (PAL:
        sta $d015               ; 504 x positions a line), 2 on the right
        lda #0
        sta $d017
        sta $d01b
        sta $d01c
        sta $d01d
        lda #<501
        sta $d000
        lda #<347
        sta $d004
        lda #$05
        sta $d010
go      lda tab + $800          ; (pointers and y for line 0: before it)
        sta $d001
        sta $d005
        lda #0
        sta ln
; line ln (0-200) is raster 50 + ln; every line takes the same path
lloop   lda ln
        tax
        clc
        adc #50
-       cmp $d012
        bne -
        bit $dc04               ; on the 1 MHz beat
lcol    lda tab, x              ; this line's colors, the next line's data
        sta $d027
rcol    lda tab + $100, x
        sta $d029
lptr    lda tab + $200, x
        sta $07f8
rptr    lda tab + $300, x
        sta $07fa
        lda tab + $800, x
        sta $d001
        sta $d005
        lda delay, x            ; half microseconds: whole ones, then 31
        lsr                     ; more cycles
        tax
        bcc half0
        jsr SLIDE + 29
half0
--      ldy #11
-       dey
        bne -
        dex
        bne --
        lda #$c0                ; 38 columns, between the right edges
        sta $d016
        ldy #24                 ; 2 us on: 40 columns again
-       dey
        bne -
        lda #$c8
        sta $d016
        inc ln
        lda ln
        cmp #201
        bne lloop
        lda #0
        sta $d015
        inc $c003
        lda #$fe                ; F1: horizontal reading, F3: vertical
        sta $dc00
        lda $dc01
        ldx #0
        cmp #$ef
        beq look
        inx
        cmp #$df
        bne nolook
look    stx LOOK
nolook
-       lda $d011
        bpl -
        jmp frame
t       !byte 0
ln      !byte 0
        * = $0f00               ; (one page: the same time every line)
delay   !fill 204, 0
        * = $1000
tab     !binary "sidetab.bin"
        * = $2000
        !binary "sidespr.bin"
