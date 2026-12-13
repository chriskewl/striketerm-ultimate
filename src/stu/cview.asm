; StrikeTerm Ultimate - the C64U view: the status bar painted into the
; bottom border, one pixel at a time, by the turbo CPU
; by Chris Kewl
;
; Found with src/test/bordertest.asm on a C64U: at 64 MHz with badline
; timing off, a border color write every 8 cycles is one pixel; synced to
; the raster every line (to within 6 cycles), the picture is steady; the
; frame's left edge is 728 cycles after the raster line starts (the test's
; code); its last 8 lines are raster lines 271-278. The turbo takes a few
; frames to come on after $d031 is set, so nothing is painted until it has.
;
; The drawing: CDRAW, made at start-up, is 384 of LDA CPIX + p * 8, X /
; STA $D020 (8 cycles a pixel); X is the pixel row. CPIX holds each pixel's
; color, 8 rows a pixel column (3K), made from the status text in
; StrikeTerm's font.

CPIX    = $c400                 ; 384 x 8 colors ($c400-$cfff)
CDRAW   = $8400                 ; 384 x 6 + 1 bytes
CSLED   = $8d10                 ; NOPs, then RTS
CSLEDN  = 440
SBTOP   = 271                   ; the status bar's first raster line
SBOFF   = 735                   ; cycles to pixel 0: the test's 728, plus
                                ; the 7 its code took more to its first
                                ; write than this code does
!if (SBOFF & 1) = 1 {
SLOTC   = 3                     ; odd: BIT $02 in the slot
} else {
SLOTC   = 4                     ; even: NOP NOP
}
sz      = $18                   ; zero page, the interrupt's own
sz2     = $1a

; cvinit: the C64U view if the turbo is there and comes on: the drawing
; code, the sled, a RESTORE that does nothing while the KERNAL is switched
; out; cview = 1
cvinit  lda #0
        sta cview
        sta cvready
        !ifndef CVTEST {
        lda ok_turbo
        bne +
        rts
+
        }
+       lda #<CDRAW             ; CDRAW: LDA CPIX + p * 8, X / STA $D020
        sta sz
        lda #>CDRAW
        sta sz + 1
        lda #<CPIX
        sta sz2
        lda #>CPIX
        sta sz2 + 1
        ldx #0                  ; 384 = 256 + 128
        ldy #0
-       jsr cvpix
        inx
        bne -
-       jsr cvpix
        inx
        cpx #128
        bne -
        lda #$60                ; RTS
        ldy #0
        sta (sz), y
        lda #<CSLED             ; the sled
        sta sz
        lda #>CSLED
        sta sz + 1
        ldx #>(CSLEDN + 255)
        ldy #0
        lda #$ea
-       sta (sz), y
        iny
        bne -
        inc sz + 1
        dex
        bne -
        lda #$60
        sta CSLED + CSLEDN
        lda #<cvnmi             ; RESTORE while the KERNAL is out: nothing
        sta $fffa
        lda #>cvnmi
        sta $fffb
        lda #1
        sta sdirty
        sta cvready             ; drawn once the turbo is seen running
        lda #1
        sta cvcount
        !ifdef CVTEST {
        sta cview
        }
        rts
cvnmi   rti

; cvcheck (the raster interrupt, line 251, standard view): every half
; second, is the turbo running? (it comes on a while after it's set, not
; always soon: so it's watched, not waited for). Then the C64U view
cvcheck lda cvready
        beq +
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
        sta sdirty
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

; cvpix: one pixel's code at sz: LDA sz2, X / STA $D020; sz += 6, sz2 += 8
cvpix   ldy #0
        lda #$bd                ; LDA abs, X
        sta (sz), y
        iny
        lda sz2
        sta (sz), y
        iny
        lda sz2 + 1
        sta (sz), y
        iny
        lda #$8d                ; STA $d020
        sta (sz), y
        iny
        lda #$20
        sta (sz), y
        iny
        lda #$d0
        sta (sz), y
        lda sz
        clc
        adc #6
        sta sz
        bcc +
        inc sz + 1
+       lda sz2
        clc
        adc #8
        sta sz2
        bcc +
        inc sz2 + 1
+       rts

tw      !byte 0
twx     !byte 0                 ; turns of the loop in a line, last try
tl0     !byte 0

; ------------------------------------------------------------------ the bar
; sbar (the raster interrupt, line 251): the status text rebuilt if it
; changed, the seconds counted, then the 8 lines painted; border black
sbar    jsr stick
        lda sdirty
        beq +
        jsr sbuild
+       lda #<SBTOP
        sta nextl
        lda #>SBTOP
        sta nextl + 1
        lda #0
        sta srow
-       jsr cvsync              ; the line, then the offset
        ldx srow                ; (2 cycles: in SBOFF)
        jsr CDRAW
        inc srow
        lda srow
        cmp #8
        bne -
        lda #BLACK
        sta $d020
        rts
srow    !byte 0

; cvsync: wait for raster line nextl (to within 6 cycles), then SBOFF
cvsync  lda nextl               ; coarse: the line before
        sec
        sbc #1
        sta tl
        lda nextl + 1
        sbc #0
        sta th
-       lda $d011
        asl
        lda #0
        rol
        cmp th
        bne -
        lda $d012
        cmp tl
        bne -
        lda tl                  ; fine: every exit the same time
cvf     cmp $d012
        bne c0
        cmp $d012
        bne c1
        cmp $d012
        bne c2
        cmp $d012
        bne c3
        cmp $d012
        bne c4
        cmp $d012
        bne c5
        cmp $d012
        bne c6
        cmp $d012
        beq cvf
        jmp cx
c0      jmp cx
c1      jmp cx
c2      jmp cx
c3      jmp cx
c4      jmp cx
c5      jmp cx
c6      jmp cx
cx      inc nextl
        bne +
        inc nextl + 1
+
cvslot                          ; the offset: the slot, then into the sled
        !if SLOTC = 3 {
        bit $02
        } else {
        nop
        nop
        }
        jmp (cvsled)
cvsled  !word CSLED + CSLEDN - (SBOFF - SLOTC) / 2
nextl   !word 0
tl      !byte 0
th      !byte 0

; stick: once a frame: the time online counted while online (frames ->
; seconds -> minutes -> hours), the bar redrawn each new second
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

; sbuild: the status text (48 columns) and its colors, into CPIX
;   a call open: " Online   Cottonwood BBS            00:12:34 "  (green)
;                " Offline  Cottonwood BBS            00:12:34 "  (red)
;   none:        " StrikeTerm Ultimate v0.2       by Chris Kewl" (grey)
sbuild  lda #0
        sta sdirty
        ldx #47                 ; spaces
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
        lda #1
        jsr sput
        ldx #<t_sbby
        ldy #>t_sbby
        lda #34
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
++      lda #1
        jsr sput
        ldx #<bname
        ldy #>bname
        lda #10
        jsr sput
        lda shr                 ; hh:mm:ss at 38
        ldx #38
        jsr stwo
        lda #':'
        sta stxt + 40
        lda smin
        ldx #41
        jsr stwo
        lda #':'
        sta stxt + 43
        lda ssec
        ldx #44
        jsr stwo
; sdraw: stxt in StrikeTerm's font -> CPIX (read with the KERNAL out: the
; font is in the RAM under it)
sdraw   lda $01
        pha
        lda #$35
        sta $01
        lda #0
        sta scol
--      ldx scol                ; column scol: its glyph
        lda stxt, x
        jsr asc2scr
        sta sz                  ; sz = FONT_UI + code * 8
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
        adc #>FONT_UI
        sta sz + 1
        lda scol                ; sz2 = CPIX + column * 64
        sta sz2
        lda #0
        sta sz2 + 1
        ldx #6
-       asl sz2
        rol sz2 + 1
        dex
        bne -
        lda sz2 + 1
        clc
        adc #>CPIX
        sta sz2 + 1
        lda #0
        sta sr
-       ldy sr                  ; row sr: 8 pixels, one every 8 bytes
        lda (sz), y
        sta sbits
        ldy sr
        ldx #8
---     asl sbits
        lda sbg
        bcc +
        lda sfg
+       sta (sz2), y
        tya
        clc
        adc #8
        tay
        dex
        bne ---
        inc sr
        lda sr
        cmp #8
        bne -
        inc scol
        lda scol
        cmp #48
        bne --
        pla
        sta $01
        rts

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

cview   !byte 0                 ; 1: the C64U view
slast   !byte 0
slast2  !byte 0
sdirty  !byte 0                 ; the text changed: rebuild before drawing
sreset  !byte 0                 ; a new call: the time back to 0
sfr     !byte 0
ssec    !byte 0
smin    !byte 0
shr     !byte 0
sfg     !byte 0
sbg     !byte 0
scol    !byte 0
sr      !byte 0
sbits   !byte 0
stxt    !fill 48, 32

t_sbon  !raw "Online", 0
t_sboff !raw "Offline", 0
t_sbidle !raw "StrikeTerm Ultimate v0.3", 0
t_sbby  !raw "by Chris Kewl", 0
