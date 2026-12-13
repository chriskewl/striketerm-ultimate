; StrikeTerm Ultimate - border test 4: full-frame text, timing planned
; by Chris Kewl
;
; The picture is switched off (the whole frame is border: no badlines, the
; VIC fetches nothing but its refresh), and the turbo CPU changes the border
; color as the beam goes by. Unlike border test 3, the drawing code isn't
; one loop: for each pixel row it is written out by the program, a store
; only where a letter's edge falls, with a planned delay before it. The
; plan's numbers can be changed with keys and the code is written again,
; so you can tune it until the letters come out even.
;
; On screen: a line of 96 characters (StrikeTerm's ANSI font, 4 pixels
; each, 384 across, each pixel row doubled), then three rulers: stripes 1,
; 2 and 4 pixels wide. Even stripes mean even pixels.
;
; The plan: each pixel lasts W turbo cycles (8 at 64 MHz: 64 a microsecond,
; 8 pixels a microsecond); if the VIC holds the CPU up S cycles once every
; microsecond (8 pixels), pixel P of each 8 is given S cycles less, so the
; stall makes it up. O: turbo cycles from the line's start to the first
; pixel. The values are shown at the end of the text line.
;
; Keys: W / SHIFT+W  pixel length +1/8 / -1/8 cycle (4-10)
;       S  the stall (0-15)
;       P  where it falls (0-7)     CRSR right / left  O +1 / -1
;       T  turbo on / off
;       + / -  the start: K +1 / -1 microsecond (8 pixels), after one
;          read of a chip (reads wait for the 1 MHz beat: each line starts
;          on it)
;       F7 diagnostics: the drawing code timed (CIA timer B, microseconds
;          for 64 runs): R1 the 1-pixel ruler's code, NP a row of NOPs,
;          ST 384 stores back to back. F7 again: the plan's numbers
;       RUN/STOP + RESTORE or a reset to leave

        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start

CODE    = $2000                 ; 11 rows of drawing code, $c00 each
SLIDE   = $c000                 ; 254 NOPs, then RTS (the O delay)
TOPL    = 100                   ; the text's first raster line
RUL1    = 132                   ; the rulers' first lines (8 lines each)
RUL2    = 144
RUL4    = 156
ink     = 1                     ; white on blue
paper   = 6

zc      = $f0                   ; code pointer
zt      = $f2                   ; time now (16 bits), of the last store
zl      = $f4
zi      = $f6                   ; pixel 0-383
zr      = $f8                   ; the row 0-10
zcol    = $f9                   ; the color now
zb      = $fa                   ; a font byte
zf      = $fe                   ; the time's fraction (quarters)
pf      = $fc                   ; a font pointer

start   sei
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda #$35
        sta $01
        lda #$0b                ; the picture off: all border, no badlines
        sta $d011
        lda #0
        sta $d015
        sta $d020
        ldx #0                  ; the NOP slide
        lda #$ea
-       sta SLIDE, x
        inx
        cpx #254
        bne -
        lda #$60
        sta SLIDE + 254
        lda $d031               ; the turbo
        cmp #$ff
        beq +
        lda #$8f
        sta $d031
        lda #1
        sta turbo
+       !ifdef DIAGSTART {
        lda #1
        sta diag
        jsr genall
        jsr timing
        }
        jsr genall

; ------------------------------------------------------------------ the frame
frame   ldx #0                  ; the text: rows 0-7, two lines each
-       stx zr
        txa
        asl
        clc
        adc #TOPL
        jsr line
        lda zr
        asl
        clc
        adc #TOPL + 1
        jsr line
        ldx zr
        inx
        cpx #8
        bne -
        ldx #RUL1               ; the rulers
        lda #8
        jsr ruler
        ldx #RUL2
        lda #9
        jsr ruler
        ldx #RUL4
        lda #10
        jsr ruler
        lda #200
-       cmp $d012
        bne -
        jsr keys
        jmp frame

; ruler: row A's code on 8 lines from line X
ruler   sta zr
        stx rl
        lda #8
        sta rn
-       lda rl
        jsr line
        inc rl
        dec rn
        bne -
        rts
rl      !byte 0
rn      !byte 0

; line: on raster line A, after O cycles, row zr's code; the border black
; again after it
line    cmp $d012
        bne line
        bit $dc04               ; one read of a chip: it waits for the
        ldx kvar                ; 1 MHz beat, so each line starts on it;
        beq ++                  ; then K microseconds counted in cycles
--      ldy #11                 ; (reads wait; this loop touches no chip):
-       dey                     ; 11 x 5 + 7 = 62 cycles, a microsecond at
        bne -                   ; the C64U's 62 a microsecond
        dex
        bne --
++      jsr SLIDE               ; (patched: SLIDE + 254 - O/2)
slidejsr = * - 2
        ldx zr
        lda rowhi, x
        sta rowjsr + 1
        ldx #ink
        ldy #paper
        jsr CODE
rowjsr  = * - 2
        lda #0
        sta $d020
        rts

; ------------------------------------------------------------------ the code
; genall: the text line (with the values at its end), then all 11 rows
genall  jsr settext              ; (the values first: they're in the text)
        lda ovar                ; O: into the slide, 2 cycles a NOP
        lsr
        sta wv
        lda #<(SLIDE + 254)
        sec
        sbc wv
        sta slidejsr
        lda #>(SLIDE + 254)
        sbc #0
        sta slidejsr + 1
        lda #0
        sta zr
-       jsr gen
        inc zr
        lda zr
        cmp #11
        bne -
        jsr genblank            ; rows 11 and 12: for the timing
        jmp genst

; gen: row zr's code: for each pixel, a store if its color differs from the
; one before, placed at the pixel's planned time
gen     ldx zr
        lda rowhi, x
        sta zc + 1
        lda #0
        sta zc
        sta zt                  ; time of the last store (it starts at 0
        sta zt + 1              ; with the first pixel's store)
        sta zl                  ; time now
        sta zl + 1
        sta zi
        sta zi + 1
        sta zf
        lda #4                  ; (half a cycle: rounded)
        sta zf
        lda #$ff
        sta zcol
--      jsr pix                 ; A: 0 paper, 1 ink
        cmp zcol
        beq +
        sta zcol
        jsr wait                ; delay from the last store to now
        lda zcol                ; stx $d020 (ink) / sty $d020 (paper)
        beq ++
        lda #$8e
        bne +++
++      lda #$8c
+++     jsr emit
        lda #$20
        jsr emit
        lda #$d0
        jsr emit
        lda zl
        sta zt
        lda zl + 1
        sta zt + 1
+       lda wq                  ; this pixel's length: W (eighths: the
        and #7                  ; fraction carried on), less S at P
        clc
        adc zf
        sta zf
        lda wq
        lsr
        lsr
        lsr
        tax
        lda zf
        cmp #8
        bcc +
        sbc #8
        sta zf
        inx
+       lda zi
        and #7
        cmp pvar
        bne +
        txa
        sec
        sbc svar
        tax
        beq ++                  ; (not below 1 cycle)
        bcs +
++      ldx #1
+       txa
        clc
        adc zl
        sta zl
        bcc +
        inc zl + 1
+       inc zi
        bne +
        inc zi + 1
+       lda zi + 1
        cmp #>384
        bne --
        lda zi
        cmp #<384
        bne --
        jsr wait                ; the last pixel's time, then paper off
        lda #$8c
        jsr emit
        lda #$20
        jsr emit
        lda #$d0
        jsr emit
        lda #$60                ; rts
        jmp emit

; wait: delay from the last store to now: (now - last - 4) cycles (a store
; takes 4): an odd one starts with BIT zp (3), then NOPs (2)
wait    lda zl
        sec
        sbc zt
        sta wv
        lda zl + 1
        sbc zt + 1
        sta wv + 1
        lda wv
        sec
        sbc #4
        sta wv
        bcs +
        dec wv + 1
+       lda wv + 1
        bmi wdone               ; (no time: no delay)
        lda wv
        and #1
        beq +
        lda wv                  ; odd: BIT $ea, 3 of them
        cmp #3
        bcc +                   ; (1 cycle can't be done)
        lda #$24
        jsr emit
        lda #$ea
        jsr emit
        lda wv
        sec
        sbc #3
        sta wv
        bcs +
        dec wv + 1
+       lsr wv + 1              ; NOPs: what's left / 2
        ror wv
-       lda wv
        ora wv + 1
        beq wdone
        lda #$ea
        jsr emit
        lda wv
        bne +
        dec wv + 1
+       dec wv
        jmp -
wdone   rts
wv      !word 0

emit    ldy #0
        sta (zc), y
        inc zc
        bne +
        inc zc + 1
+       rts

; pix: pixel zi of row zr: 1 ink, 0 paper
pix     lda zr
        cmp #11                 ; row 11: blank
        bne +
        lda #0
        rts
+       cmp #8
        bcs prul
        lda zi + 1              ; the character: zi / 4
        lsr
        lda zi
        ror
        lsr
        tax
        lda text, x
        sta zb                  ; its font byte: font + ch * 8 + row
        lda #0
        sta pf + 1
        lda zb
        asl
        rol pf + 1
        asl
        rol pf + 1
        asl
        rol pf + 1
        ora zr
        clc
        adc #<font
        sta pf
        lda pf + 1
        adc #>font
        sta pf + 1
        ldx #0
        lda (pf, x)
        sta zb
        lda zi                  ; bit (zi & 3) from the left of the nibble
        and #3
        tax
        lda zb
-       dex
        bmi +
        asl
        jmp -
+       asl
        lda #0
        rol
        rts
prul    sec                     ; rulers: 1, 2, 4 pixels a stripe
        sbc #8
        tax
        lda zi
-       dex
        bmi +
        lsr
        jmp -
+       and #1
        rts

; genblank: row 11, all paper (a store, NOPs, a store)
genblank
        lda #11
        sta zr
        jmp gen
; genst: row 12, 384 stores back to back
genst   ldx #12
        lda rowhi, x
        sta zc + 1
        lda #0
        sta zc
        lda #<384
        sta zi
        lda #>384
        sta zi + 1
-       lda #$8e
        jsr emit
        lda #$20
        jsr emit
        lda #$d0
        jsr emit
        lda zi
        bne +
        dec zi + 1
+       dec zi
        lda zi
        ora zi + 1
        bne -
        lda #$60
        jmp emit

; timing: rows 8, 11 and 12 run 64 times each against CIA timer B
timing  lda #$ff
        sta $dc06
        sta $dc07
        lda #$11                ; start, continuous, phi2 (1 MHz)
        sta $dc0f
        lda #8
        jsr time64
        stx tr1
        sty tr1 + 1
        lda #11
        jsr time64
        stx tnp
        sty tnp + 1
        lda #12
        jsr time64
        stx tst
        sty tst + 1
        rts
; time64: row A's code 64 times; X/Y: microseconds
time64  tax
        lda rowhi, x
        sta tjsr + 1
        jsr tread
        stx t0
        sty t0 + 1
        lda #64
        sta tn
-       ldx #ink
        ldy #paper
        jsr CODE
tjsr    = * - 2
        dec tn
        bne -
        jsr tread
        lda t0                  ; (counting down: start - end)
        stx t0
        sec
        sbc t0
        tax
        lda t0 + 1
        sty t0 + 1
        sbc t0 + 1
        tay
        rts
tread   ldy $dc07               ; timer B: high, low, high again
        ldx $dc06
        cpy $dc07
        bne tread
        rts
t0      !word 0
tn      !byte 0
tr1     !word 0
tnp     !word 0
tst     !word 0
diag    !byte 0

; ------------------------------------------------------------------ text, keys
; settext: the values into the line's end: W.. S.. P. O...
settext lda diag
        beq +
        jmp setdiag
+       ldx #0
-       lda vplan, x
        sta vpos, x
        inx
        cpx #22
        bne -
        ldx #vpos - text + 1
        lda wq
        lsr
        lsr
        lsr
        jsr dec2
        lda wq
        and #7
        asl
        tax
        lda eig, x
        sta vpos + 4
        lda eig + 1, x
        sta vpos + 5
        ldx #vpos - text + 8
        lda svar
        jsr dec2
        lda pvar
        clc
        adc #'0'
        sta vpos + 12
        ldx #vpos - text + 15
        lda ovar
        jsr dec3
        ldx #vpos - text + 20
        lda kvar
        jmp dec2
eig     !raw "0012253750627587" ; (eighths: .00 .12 .25 ... .87)
vplan   !raw "W00.00 S00 P0 O000 K00"
setdiag ldx #0
-       lda vdiag, x
        sta vpos, x
        inx
        cpx #26
        bne -
        lda tr1
        ldy tr1 + 1
        ldx #vpos - text + 2
        jsr dec5
        lda tnp
        ldy tnp + 1
        ldx #vpos - text + 9
        jsr dec5
        lda tst
        ldy tst + 1
        ldx #vpos - text + 16
        jmp dec5
vdiag   !raw "R1     NP     ST     "
        !raw "     "
; dec5: A/Y (16 bits) as 5 digits at text + X
dec5    sta dv
        sty dv + 1
        ldy #0
--      lda #'0'
        sta text, x
-       lda dv
        sec
        sbc p10lo, y
        pha
        lda dv + 1
        sbc p10hi, y
        bcc +
        sta dv + 1
        pla
        sta dv
        inc text, x
        jmp -
+       pla
        inx
        iny
        cpy #5
        bne --
        rts
dv      !word 0
p10lo   !byte <10000, <1000, <100, <10, <1
p10hi   !byte >10000, >1000, >100, >10, >1
        ldx #vpos - text + 5
        lda svar
        jsr dec2
        lda pvar
        clc
        adc #'0'
        sta vpos + 9
        ldx #vpos - text + 12
        lda ovar
        jmp dec3
dec2    ldy #'0' - 1
-       iny
        sec
        sbc #10
        bcs -
        adc #10 + '0'
        sta text + 1, x
        tya
        sta text, x
        rts
dec3    ldy #'0' - 1
-       iny
        sec
        sbc #100
        bcs -
        adc #100
        pha
        tya
        sta text, x
        pla
        inx
        jmp dec2

keys    lda #$fd                ; row 1: W (bit 1), S (bit 5)
        sta $dc00
        lda $dc01
        sta k1
        lda #$df                ; row 5: P (bit 1), + (bit 0), - (bit 3)
        sta $dc00
        lda $dc01
        sta k5
        lda #$fe                ; row 0: CRSR right (bit 2), F7 (bit 3)
        sta $dc00
        lda $dc01
        sta k0
        lda #$bf                ; row 6: right SHIFT (bit 4)
        sta $dc00
        lda $dc01
        sta k6
        lda #$fb                ; row 2: T (bit 6)
        sta $dc00
        lda $dc01
        sta k2
        lda #$ef                ; row 4: M (bit 4)
        sta $dc00
        lda $dc01
        sta k4
        lda #$ff
        sta $dc00
        lda k1                  ; any key down? (SHIFT isn't one)
        ora #$80
        and k5
        and k0
        and k2
        and k4
        cmp #$ff
        bne +
        lda #0                  ; none: the next press counts
        sta held
        rts
+       lda held                ; held from before: nothing
        beq +
        rts
+       inc held
        lda k1
        and #$02
        bne +
        lda k6                  ; W +1/8, SHIFT+W -1/8 (4-10)
        and #$10
        beq wdn
        lda k1
        and #$80
        beq wdn
        inc wq                  ; (eighths: 4.000 - 10.000)
        lda wq
        cmp #81
        bcc wok
        lda #80
        sta wq
        bne wok
wdn     dec wq
        lda wq
        cmp #32
        bcs wok
        lda #32
        sta wq
wok     jmp kgen
+       lda k1
        and #$20
        bne +
        inc svar                ; S: 0-15
        lda svar
        and #15
        sta svar
        jmp kgen
+       lda k5
        and #$02
        bne +
        inc pvar                ; P: 0-7
        lda pvar
        and #7
        sta pvar
        jmp kgen
+       lda k5
        and #$01
        bne +
        lda kvar                ; + : K + 1 (to 40)
        cmp #40
        bcs ++
        inc kvar
++      jmp kgen
+       lda k5
        and #$08
        bne +
        lda kvar                ; - : K - 1
        beq ++
        dec kvar
++      jmp kgen
+       lda k0                  ; F7: diagnostics on / off (timed now)
        and #$08
        bne +
        lda diag
        eor #1
        sta diag
        beq kgen
        jsr timing
        jmp kgen
+       lda k0
        and #$04
        bne +
        lda k6                  ; CRSR: right O + 2, left (SHIFT) O - 2
        and #$10
        beq ++
        lda k1
        and #$80
        beq ++
        inc ovar
        inc ovar
        jmp kgen
++      dec ovar
        dec ovar
        jmp kgen
+       lda k2
        and #$40
        bne +
        lda turbo               ; T
        beq +
        lda $d031
        eor #$8f
        sta $d031
+       rts
kgen    lda ovar                ; (O: 0-252, even)
        and #$fe
        cmp #253
        bcc +
        lda #0
+       sta ovar
        jmp genall

rowhi   !for r, 0, 12 { !byte >(CODE + r * $c00) }
wq      !byte 63                ; W in eighths of a cycle (7.875: from the
                                ; C64U's ruler, a pixel ahead every 65)
svar    !byte 0
pvar    !byte 0
ovar    !byte 40
held    !byte 0
turbo   !byte 0
k0      !byte 0
k1      !byte 0
k2      !byte 0
k5      !byte 0
k4      !byte 0
kvar    !byte 9             ; K: microseconds to the line's start (more: the line can run into the next one)
k6      !byte 0

; 96 characters (ASCII = CP437 here)
text    !raw "StrikeTerm frame: The quick brown fox jumps over the lazy dog! "
vpos    !raw "W00.00 S00 P0 O000 K00    "
        !fill 96 - (* - text), ' '

font    !binary "../stu/ansifont.bin"
