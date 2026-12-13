; StrikeTerm Ultimate - the status bar, and watching for the C64U's turbo
; by Chris Kewl
;
; The status bar is at the very bottom of the frame, in the border: the
; bottom border is kept open (24 rows at line 249, 25 again at line 10),
; the bar's color is the border and background from line 269, and its text
; is 8 sprites (6 on the left: the state and the board; 2 on the right: the
; time), in StrikeTerm's 4-pixel ANSI font, 48 characters. The video chip
; draws it: steady, every pixel even, on any C64 (both views).
;
; (Painting the border pixel by pixel with the turbo CPU, tried in 0.3's
; first builds and src/test/bordertest.asm, gave text whose columns came
; out uneven: the video chip takes memory turns at the same places in every
; line. It stays the plan for ANSI's per-character backgrounds: 4-pixel
; blocks, where a cycle either way doesn't show.)

sz      = $18                   ; zero page, the interrupt's own
sz2     = $1a
sd3     = $1c                   ; the sprite data being written (bank 3,
sd2     = $1e                   ; bank 2)
SPR3    = $c400                 ; sprite data, VIC bank 3 (menus, C64)
SPR2    = $8400                 ; and bank 2 (ANSI): 8 x 64 bytes each
SPRP    = (SPR3 & $3fff) / 64   ; the sprites' pointer values ($10-$17)
SBLINE  = 269                   ; the bar's first raster line
SBEND   = 281                   ; the line under it
STEXT   = 271                   ; its text (8 lines)
SY      = STEXT - 256           ; sprite Y (the video chip compares the
                                ; line's low 8 bits: 15 is also 271)

; sbinit: sprite data cleared, the sprites placed and switched on
sbinit  lda #0
        tax
-       sta SPR3, x
        sta SPR3 + $100, x
        sta SPR2, x
        sta SPR2 + $100, x
        inx
        bne -
        sta $ffff               ; the open border's idle byte, both banks:
        sta $bfff               ; nothing (just the background color)
        sta $d017               ; not stretched, not multicolor, in front
        sta $d01d
        sta $d01c
        sta $d01b
        ldx #7
-       txa
        asl
        tay
        lda sbx, x
        sta $d000, y
        lda #SY
        sta $d001, y
        dex
        bpl -
        lda #$c0                ; sprites 6 and 7 past x 255
        sta $d010
        lda #$ff
        sta $d015
        lda #1
        sta sdirty
        rts
; left: 6 sprites from x 32; right: 2 ending at 336 (the open border shows
; sprites between x 24 and 343)
sbx     !byte 32, 56, 80, 104, 128, 152, <288, <312   ; (the last two: 256+)

; sbar (the raster interrupt, line 249): the border opened; the sprite
; pointers (ANSI's screen clears its own); the text rebuilt if it changed;
; from line 269, the bar's color
sbar    lda $d011               ; 24 rows: the bottom border doesn't close
        and #$77
        sta $d011
        lda #$ff                ; the sprites on (off again under the bar,
        sta $d015               ; or they'd show in the open top border)
        ldx #7
-       txa
        clc
        adc #SPRP
        sta $c3f8, x            ; (bank 3's screen, $c000)
        sta $83f8, x            ; (bank 2's, ANSI's colors, $8000)
        dex
        bpl -
        jsr stick
        lda sdirty
        beq +
        jsr sbuild
+       lda $d021
        sta sv21
-       lda $d011               ; line 269: past 255, then its low byte
        bpl -
        lda $d012
        cmp #<SBLINE
        bcc -
        lda sbg
        sta $d020
        sta $d021
        lda $d011               ; text mode for the open border (a bitmap's
        and #$5f                ; idle color is black); bit 7 clear: read
        sta $d011               ; past line 255 it's the raster's, written
                                ; it would move the next interrupt
-       lda $d012               ; line 281: under the bar, the colors back
        cmp #<SBEND             ; and the sprites off (the border stays
        bcc -                   ; open through the top: they'd show there)
        lda #0
        sta $d015
        lda #BLACK
        sta $d020
        lda sv21
        sta $d021
        rts
sv21    !byte 0

; sbtop (line 10): 25 rows again, the bitmap back if ANSI's screen shows,
; the background back
sbtop   lda $d011
        and #$5f
        ora #$08
        ora vbmm
        sta $d011
        rts
vbmm    !byte 0                 ; $20 while ANSI's bitmap is the screen

; ------------------------------------------------------------------ the turbo
; cvinit: watching for the turbo begins if the registers are there (it
; comes on a while after it's set, not always soon: so it's watched, not
; waited for); cview = 1 once it runs (About shows it)
cvinit  lda #0
        sta cview
        sta cvready
        lda ok_turbo
        beq +
        lda #1
        sta cvready
        sta cvcount
+       lda #<cvnmi             ; RESTORE: nothing
        sta $fffa
        lda #>cvnmi
        sta $fffb
        rts
cvnmi   rti

; cvcheck (line 249, until the turbo is seen running): every half second
cvcheck lda cvready
        beq +
        lda cview
        bne +
        dec cvcount
        bne +
        lda #25
        sta cvcount
        jsr cvmeasure
        inc tw
        cpx #40
        bcc +
        lda #1
        sta cview
+       rts

; cvmeasure: X = turns of a 15-cycle loop in one raster line (255: more)
cvmeasure
        lda $d012               ; a new line
-       cmp $d012
        beq -
        lda $d012
        sta tl0
        ldx #0
-       inx
        beq tw255
        lda $d012
        cmp tl0
        beq -
        jmp +
tw255   ldx #255
+       stx twx
        rts
cvready !byte 0
cvcount !byte 1
tw      !byte 0
twx     !byte 0                 ; turns of the loop in a line, last try
tl0     !byte 0

; ------------------------------------------------------------------ the text
; stick: once a frame: the time online counted while online (frames ->
; seconds -> minutes -> hours), the bar redrawn each new second and when
; the call opens or closes
stick   lda sreset              ; a new call: from 0
        beq +
        lda #0
        sta sreset
        sta sfr
        sta ssec
        sta smin
        sta shr
        inc sdirty
+       lda online              ; online / a call open changed: redraw
        cmp slast
        beq +
        sta slast
        inc sdirty
+       lda haveterm
        cmp slast2
        beq +
        sta slast2
        inc sdirty
+       lda online
        bne +
        rts
+       inc sfr
        lda sfr
        ldx $02a6               ; PAL 50 frames a second, NTSC 60
        cmp sfps, x
        bcc ++
        lda #0
        sta sfr
        inc sdirty
        inc ssec
        lda ssec
        cmp #60
        bcc ++
        lda #0
        sta ssec
        inc smin
        lda smin
        cmp #60
        bcc ++
        lda #0
        sta smin
        inc shr
++      rts
sfps    !byte 60, 50

; sbuild: the bar's text (36 on the left, 12 on the right) and colors
;   a call open: "Online   Cottonwood BBS"       "00:12:34"  (green)
;                "Offline  Cottonwood BBS"       "00:12:34"  (red)
;   none:        "StrikeTerm Ultimate v0.3"    "Chris Kewl"  (grey)
sbuild  lda #0
        sta sdirty
        ldx #47
        lda #' '
-       sta stxt, x
        dex
        bpl -
        lda haveterm
        ora online
        bne +
        lda #DGREY
        sta sbg
        lda #LGREY
        sta sfg
        ldx #<t_sbidle
        ldy #>t_sbidle
        lda #0
        jsr sput
        ldx #<t_sbby
        ldy #>t_sbby
        lda #38
        jsr sput
        jmp sdraw
+       lda #WHITE
        sta sfg
        lda online
        beq +
        lda #GREEN
        sta sbg
        ldx #<t_sbon
        ldy #>t_sbon
        jmp ++
+       lda #RED
        sta sbg
        ldx #<t_sboff
        ldy #>t_sboff
++      lda #0
        jsr sput
        ldx #<bname             ; (left half: 36 at most)
        ldy #>bname
        lda #9
        jsr sput
        lda #' '
        sta stxt + 35
        sta stxt + 36
        sta stxt + 37
        sta stxt + 38
        sta stxt + 39
        lda shr                 ; hh:mm:ss at the right
        ldx #40
        jsr stwo
        lda #':'
        sta stxt + 42
        lda smin
        ldx #43
        jsr stwo
        lda #':'
        sta stxt + 45
        lda ssec
        ldx #46
        jsr stwo
; sdraw: stxt in the 4-pixel font -> both copies of the sprite data: sprite
; s shows characters s * 6 .. s * 6 + 5, two to a byte
sdraw   lda sfg                 ; the text's color
        ldx #7
-       sta $d027, x
        dex
        bpl -
        lda #0
        sta scol                ; character pair: 0, 2, ... 46
        sta sbyte               ; its byte in the sprite data
        sta sbyte + 1
--      ldx scol
        lda stxt, x             ; left: the font's high nibbles
        sta sz
        lda #0
        sta sz + 1
        asl sz
        rol sz + 1
        asl sz
        rol sz + 1
        asl sz
        rol sz + 1
        lda sz
        clc
        adc #<ansifl
        sta sz2
        lda sz + 1
        adc #>ansifl
        sta sz2 + 1
        ldx scol
        lda stxt + 1, x         ; right: the low-nibble copy
        sta sz
        lda #0
        sta sz + 1
        asl sz
        rol sz + 1
        asl sz
        rol sz + 1
        asl sz
        rol sz + 1
        lda sz + 1
        clc
        adc #>AFR
        sta sz + 1
        ldy #0                  ; the pair's 8 rows
-       lda (sz2), y
        ora (sz), y
        sta rowv, y
        iny
        cpy #8
        bne -
        lda #<SPR3              ; into both copies at sbyte (16 bits:
        clc                     ; sprite 7 starts at byte 448)
        adc sbyte
        sta sd3
        lda #>SPR3
        adc sbyte + 1
        sta sd3 + 1
        lda #<SPR2
        clc
        adc sbyte
        sta sd2
        lda #>SPR2
        adc sbyte + 1
        sta sd2 + 1
        ldx #0                  ; rows 3 bytes apart
        ldy #0
-       lda rowv, x
        sta (sd3), y
        sta (sd2), y
        iny
        iny
        iny
        inx
        cpx #8
        bne -
        inc sbyte               ; the next byte: 3 to a sprite row, then
        bne +                   ; the next sprite (64 on)
        inc sbyte + 1
+       lda sbyte
        and #63
        cmp #3
        bcc +
        lda sbyte
        clc
        adc #61
        sta sbyte
        bcc +
        inc sbyte + 1
+       lda scol
        clc
        adc #2
        sta scol
        cmp #48
        bcs +
        jmp --
+       rts

; sput: the 0-terminated text at X/Y into stxt from column A (to 47)
sput    stx sz
        sty sz + 1
        tax
        ldy #0
-       lda (sz), y
        beq +
        sta stxt, x
        inx
        iny
        cpx #48
        bne -
+       rts

; stwo: A (0-99) as two digits into stxt at X
stwo    ldy #$2f
        sec
-       iny
        sbc #10
        bcs -
        adc #$3a
        sta stxt + 1, x
        tya
        sta stxt, x
        rts

cview   !byte 0                 ; 1: the C64U's turbo is running
sdirty  !byte 0                 ; the text changed: rebuild
sreset  !byte 0                 ; a new call: the time back to 0
slast   !byte 0
slast2  !byte 0
sfr     !byte 0
ssec    !byte 0
smin    !byte 0
shr     !byte 0
sfg     !byte 0
sbg     !byte 0
scol    !byte 0
sbyte   !word 0
rowv    !fill 8, 0
stxt    !fill 48, 32

t_sbon  !raw "Online", 0
t_sboff !raw "Offline", 0
t_sbidle !raw "StrikeTerm Ultimate v0.3", 0
t_sbby  !raw "Chris Kewl", 0
