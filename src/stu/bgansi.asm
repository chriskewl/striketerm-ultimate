; StrikeTerm Ultimate - ANSI backgrounds: every character its own paper
; by Chris Kewl
;
; In the Ultimate view (the turbo running) 7 multicolor sprites, stretched
; both ways, lie behind ANSI's bitmap: a sprite pixel is 4 x 2 screen
; pixels, one character wide, so a row of 12 gives 12 characters their
; papers. They are used again in 5 bands of 42 lines (lines 51, 93, 135,
; 177, 219); between bands the raster interrupt switches their pointers,
; y and colors (bgirq). Tried on the C64U with src/test/bgtest.asm.
;
; Each band has 3 colors besides black: MC0 and MC1 for the whole band,
; and one of each sprite's own (its 12 characters). bgband picks them from
; the papers on screen (ABG, one nibble a character): the colors found in
; the most stretches become MC0 and MC1, each stretch's commonest other
; color its own. A paper none of them has goes in the color cell, shared
; with the character beside it, as without sprites.
;
; In the Standard view (1 MHz) the sprites can't be switched in time: the
; papers stay in the color cells, as before.

BGSPR   = $8600                 ; 35 sprite blocks (band * 7 + sprite)
BGPTR   = (BGSPR & $3fff) / 64  ; their first pointer (24)
ABG     = $9c00                 ; the papers, 80 x 25 nibbles ($9c00-$9fe7)
BGDELAY = 16                    ; 1 MHz cycles into the switch line (bgtest)
bgm     = $20                   ; (a zero page pointer: BASIC's, BASIC is out)

; bggetx: the paper of column X in row arow (zd: the row)
bggetx  stx bgxx
        ldx arow
        jsr bgrow
        ldx bgxx
        jmp bgget

; bgsetx (acolors): paper A for column X of row arow kept, its bands
; marked
bgsetx  sta bgn
        stx bgxx
        ldx arow
        jsr bgrow
        lda bgxx
        lsr
        tay
        lda bgn
        bcs +
        sta atmp                ; even column: the low nibble
        lda (zd), y
        and #$f0
        ora atmp
        sta (zd), y
        jmp bgmark
+       asl                     ; odd: the high nibble
        asl
        asl
        asl
        sta atmp
        lda (zd), y
        and #$0f
        ora atmp
        sta (zd), y
; bgmark: the bands row X lies in, to be drawn again
bgmark  lda bgb0, x
        tay
        lda #1
        sta bgdirty, y
        lda bgb1, x
        tay
        lda #1
        sta bgdirty, y
        rts

; bgrowp (aclrrow): row X's papers all acolor's
bgrowp  stx bgx
        jsr bgrow
        lda acolor
        and #$0f
        sta atmp
        asl
        asl
        asl
        asl
        ora atmp
        ldy #39
-       sta (zd), y
        dey
        bpl -
        ldx bgx
        jmp bgmark

; bgclr (aclear): every paper acolor's
bgclr   ldx #24
-       jsr bgrowp
        dex
        bpl -
        rts

; bgscroll (ascroll): the papers up a row (the new last row: aclrrow's)
bgscroll
        !for i, 0, 3 {
        ldx #0
-       lda ABG + 40 + i * 240, x
        sta ABG + i * 240, x
        inx
        cpx #240
        bne -
        }
        lda cview               ; (1 MHz: none of them to draw, and the bars'
        bne bgall               ; sprites are as they were)
        rts

; bgall: every band to be drawn again
bgall   inc sdirty              ; (what's at OVL changed: sdraw)
        ldx #4
        lda #1
-       sta bgdirty, x
        dex
        bpl -
        rts

; bgrow: zd = row X's papers
bgrow   lda amrlo, x            ; (the color cells' rows, $8000 + 40 x)
        sta zd
        lda amrhi, x
        clc
        adc #>(ABG - AMAT)
        sta zd + 1
        rts

; bgsync (the terminal, after what came in): the dirty bands drawn again;
; when the view changes, all of them, or the papers back in the color
; cells (the Standard view)
bgsync  lda amode
        beq bgsret
        lda cview
        !ifdef BGTEST { lda #1 } ; (test: as if the turbo ran, in VICE)
        cmp bgwant
        beq ++
        sta bgwant
        cmp #0
        beq bgcells             ; the Standard view now
+       jsr bgall
++      lda bgwant
        beq bgsret
        ldx #0
-       lda bgdirty, x
        beq +
        lda #0
        sta bgdirty, x
        stx bgb
        jsr bgband
        ldx bgb
+       inx
        cpx #5
        bne -
bgsret  rts

; bgcells: each color cell's paper from its characters (the right one's
; when it has one, as acell left it)
bgcells ldx #24
--      stx bgx
        jsr bgrow
        lda amrlo, x
        sta ab
        lda amrhi, x
        sta ab + 1
        ldy #39
-       lda (zd), y
        lsr
        lsr
        lsr
        lsr
        bne +
        lda (zd), y
        and #$0f
+       sta atmp
        lda (ab), y
        and #$f0
        ora atmp
        sta (ab), y
        dey
        bpl -
        ldx bgx
        dex
        bpl --
        rts

; ------------------------------------------------------------------ a band
; bgband: band bgb's colors chosen, its sprite blocks written, and the
; color cells of its rows given the papers the sprites can't show
bgband  ldx bgb
        lda bgr0, x
        sta bgrf
        lda bgr1, x
        sta bgrl
        ; counts: bgh (7 x 16, each sprite's stretch) and bgreg / bgtot
        lda #0
        ldx #127
-       sta bgh, x
        dex
        bpl -
        ldx #15
-       sta bgreg, x
        sta bgtot, x
        dex
        bpl -
        lda bgrf
        sta bgr
--      ldx bgr
        jsr bgrow
        ldx #0                  ; X: column, bgs: sprite, bgk: 0-11
        stx bgs
        stx bgk
        ldx bgcol0
-       jsr bgget
        beq +
        sta atmp                ; (bgh index: sprite * 16 + color)
        lda bgs
        asl
        asl
        asl
        asl
        ora atmp
        tay
        lda bgh, y
        cmp #255
        beq +
        adc #1                  ; (carry clear)
        sta bgh, y
+       inx
        inc bgk
        lda bgk
        cmp #12
        bne +
        lda #0
        sta bgk
        inc bgs
+       cpx #80
        bne -
        inc bgr
        lda bgr
        cmp bgrl
        bcc --
        beq --
        ; in how many stretches each color is, and how often
        ldy #0
--      ldx #1
-       sty atmp                ; (y = sprite * 16; x the color)
        txa
        ora atmp
        tay
        lda bgh, y
        ldy atmp
        cmp #0
        beq +
        inc bgreg, x
        clc
        adc bgtot, x
        bcc ++
        lda #255
++      sta bgtot, x
+       inx
        cpx #16
        bne -
        tya
        clc
        adc #16
        tay
        cpy #7 * 16
        bne --
        ; MC0, MC1: the colors in the most stretches (then the commonest)
        lda #0
        sta bgmc0
        sta bgmc1
        jsr bgbest
        sta bgmc0
        jsr bgbest
        sta bgmc1
        ; each sprite's own: its commonest color that isn't one of them
        ldx #6
--      stx bgs
        txa
        asl
        asl
        asl
        asl
        sta atmp
        lda #0
        sta bgo
        sta bgoc
        ldy #1
-       cpy bgmc0
        beq +
        cpy bgmc1
        beq +
        sty atmp + 1
        tya
        ora atmp
        tax
        lda bgh, x
        ldy atmp + 1
        cmp bgoc
        bcc +
        beq +
        sta bgoc
        sty bgo
+       iny
        cpy #16
        bne -
        ldx bgs
        lda bgo
        sta bgown, x
        dex
        bpl --
        ; the band's colors kept for the interrupt
        ldx bgb
        lda bgmc0
        sta bgpm0, x
        lda bgmc1
        sta bgpm1, x
        lda bg7, x
        tax
        ldy #0
-       lda bgown, y
        sta bgpo, x
        inx
        iny
        cpy #7
        bne -
        jsr bgblocks
        ; the color cells of its rows
        lda bgrf
        sta bgr
-       ldx bgr
        jsr bgfix
        inc bgr
        lda bgr
        cmp bgrl
        bcc -
        beq -
        rts

; bgbest: the color (not black, not MC0 already) in the most stretches,
; ties to the commonest; that color's count cleared. 0: none
bgbest  lda #0
        sta bgo
        sta bgoc
        sta bgoc + 1
        ldx #1
-       cpx bgmc0
        beq +
        lda bgreg, x
        beq +
        cmp bgoc
        bcc +
        bne ++
        lda bgtot, x
        cmp bgoc + 1
        bcc +
        beq +
++      lda bgreg, x
        sta bgoc
        lda bgtot, x
        sta bgoc + 1
        stx bgo
+       inx
        cpx #16
        bne -
        lda bgo
        rts

; bgget: the paper of column X in the row at zd (Y kept)
bgget   sty bgy
        txa
        lsr
        tay
        lda (zd), y
        bcc +
        lsr
        lsr
        lsr
        lsr
+       ldy bgy
        and #$0f                ; (last: the flags are the paper's)
        rts

; bgcode: A's code in band bgb for sprite bgs (0 black or none, 1 MC0,
; 2 the sprite's own, 3 MC1)
bgcode  beq +++
        cmp bgmc0
        bne +
        lda #1
        rts
+       cmp bgmc1
        bne +
        lda #3
        rts
+       ldy bgs
        cmp bgown, y
        bne +
        lda #2
        rts
+       lda #0
+++     rts

; bgblocks: band bgb's 7 sprite blocks: line j (0-20) shows text row
; (42 b + 2 j) / 8, past the last row nothing
bgblocks
        ldx bgb
        lda bgblo, x
        sta ab
        lda bgbhi, x
        sta ab + 1
        lda #0
        sta bgs
--      lda #0                  ; a sprite: its 21 lines
        sta bgj
        lda #$ff
        sta bglr
-       lda bgj                 ; the row: (42 b + 2 j) / 8
        asl
        ldx bgb
        clc
        adc bg42, x
        lsr
        lsr
        lsr
        cmp #25                 ; (past the last row: its colors on, the
        bcc ++                  ; stretch goes off there and they end with
        lda bgj                 ; it; the last line empty)
        cmp #20
        bcs bgzero
        lda #24
++
        cmp bglr
        beq +                   ; (the same row: the same 3 bytes)
        sta bglr
        tax
        jsr bgrow
        jsr bgline
+       ldy bgj                 ; the 3 bytes at line j
        tya
        asl
        adc bgj                 ; (j * 3)
        tay
        lda bgl
        sta (ab), y
        iny
        lda bgl + 1
        sta (ab), y
        iny
        lda bgl + 2
        sta (ab), y
        jmp +
bgzero  ldy bgj
        tya
        asl
        adc bgj
        tay
        lda #0
        sta (ab), y
        iny
        sta (ab), y
        iny
        sta (ab), y
+       inc bgj
        lda bgj
        cmp #21
        bne -
        lda ab                  ; the next sprite's block
        clc
        adc #64
        sta ab
        bcc +
        inc ab + 1
+       inc bgs
        lda bgs
        cmp bgns
        beq *+5
        jmp --
        rts

; bgline: sprite bgs's 12 codes for the row at zd -> bgl (3 bytes)
bgline  lda bgs                 ; first column: sprite * 12
        asl
        adc bgs
        asl
        asl
        adc bgcol0
        tax
        lda #12
        sta bgk
-       cpx #80
        bcs +
        jsr bgget
        jsr bgcode
        jmp ++
+       lda #0
++      asl                     ; two bits into bgl, from the left
        asl
        asl
        asl
        asl
        asl
        asl
        rol bgl + 2
        rol bgl + 1
        rol bgl
        asl
        rol bgl + 2
        rol bgl + 1
        rol bgl
        inx
        dec bgk
        bne -
        rts

; bgfix: row X's color cells: the paper of a character none of its
; bands' sprites can show (else black, the sprites show the rest)
bgfix   stx bgx
        jsr bgrow
        lda amrlo, x
        sta bgm
        lda amrhi, x
        sta bgm + 1
        ldx #0
-       stx bgc
        jsr bgget
        jsr bgneed
        bne +                   ; the left one needs the cell
        ldx bgc
        inx
        jsr bgget
        jsr bgneed
+       sta atmp
        lda bgc
        lsr
        tay
        lda (bgm), y
        and #$f0
        ora atmp
        sta (bgm), y
        ldx bgc
        inx
        inx
        cpx #80
        bne -
        ldx bgx
        rts

; bgneed: A (a paper at column X of row bgx) back if a band of the row
; can't show it with its sprites, else 0
bgneed  beq +
        sta bgn9
        cpx #78                 ; the last color cell's paper would run on
        bcc ++                  ; into an open side border: left black
        lda bmsd
        beq ++
        lda #0
        rts
++      lda bgn9
        sta bgn
        ldy bgx
        lda bgb0, y
        jsr bgin
        bcc ++
        ldy bgx
        lda bgb1, y
        jsr bgin
        bcc ++
        lda #0
+       rts
++      lda bgn
        rts
; bgin: carry set if band A has paper bgn for column X
bgin    tay
        cpx bgcol0              ; (left of the first sprite: never)
        bcc bginr
        lda bgn
        cmp bgpm0, y
        beq ++
        cmp bgpm1, y
        beq ++
        txa                     ; the sprite: column / 12
        stx bgxx
        sec
        sbc bgcol0
        ldx #0
-       cmp #12
        bcc +
        sbc #12
        inx
        bne -
+       txa
        clc
        adc bg7, y
        tay
        ldx bgxx
        lda bgn
        cmp bgpo, y
        beq ++
        clc
bginr   rts
++      sec
        rts

; ------------------------------------------------------------------ the interrupt
; bgtop (line 10): band 0 set up, if the ANSI screen shows in the
; Ultimate view; then the interrupt for band 1 (A: its line, X: its phase)
bgon    lda bgwant              ; (Z clear: the sprites are behind ANSI)
        beq +
        lda vbmm
+       rts

bgtop   lda #1
        sta bgused
        lda #$7f                ; multicolor, wide, tall, behind
        sta $d01c
        sta $d01d
        sta $d017
        sta $d01b
        ldx #13
-       lda bgxy, x             ; x and y (50) of sprites 0-6
        sta $d000, x
        dex
        bpl -
        lda #$60
        sta $d010
        ldx #0
        jsr bgptrs
        ldx #0
        jsr bgcols
        lda #$7f
        sta $d015
        rts

; bgswitch (the interrupt, 2 lines before band X): wait for the band's last
; line but one, past the sprites' fetches (CIA timer B, 1 MHz under the
; turbo too), the pointers and y; then its first line: the colors
bgswitch
        stx bgi
        lda bgline1, x          ; y first: the band before is showing
        sta $d001               ; already, so the sprites start again on
        sta $d003               ; the band's line (y: the line before)
        sta $d005
        sta $d007
        sta $d009
        sta $d00b
        sta $d00d
-       lda $d012               ; (at least that line: if it's already
        cmp bgline1, x          ; gone, not a frame's wait)
        bcc -
        lda cview               ; under the turbo: past the sprites'
        beq ++                  ; fetches first (CIA timer B, 1 MHz)
        lda $dc06
        sta bgt
-       lda bgt
        sec
        sbc $dc06
        cmp #BGDELAY
        bcc -
++      ldx bgi
        jsr bgptrs
        ldx bgi
        lda bgline1, x
        clc
        adc #1
        sta bgt
-       lda $d012
        cmp bgt
        bcc -
        ldx bgi
        jmp bgcols

; bgptrs: band X's pointers, both banks' screens (ANSI's is bank 2's)
bgptrs  lda bg7, x
        clc
        adc #BGPTR
        ldx #0
-       sta $83f8, x
        clc
        adc #1
        inx
        cpx bgns
        bne -
        rts

; bgcols: band X's colors
bgcols  lda bgpm0, x
        sta $d025
        lda bgpm1, x
        sta $d026
        lda bg7, x
        tax
        !for i, 0, 5 {
        lda bgpo + i, x
        sta $d027 + i
        }
        lda bmsd                ; (the seventh: the right side bar's then)
        bne +
        lda bgpo + 6, x
        sta $d02d
+       rts

bgwant  !byte 0                 ; 1: the sprites carry the papers
bgcol0  !byte 0                 ; the first character with a sprite (8:
bgns    !byte 7                 ; 6 of them, with the side bars)
bgn9    !byte 0
bgused  !byte 0                 ; 1: this frame's sprites were the bands
bgdirty !fill 5, 0
bgb     !byte 0
bgr     !byte 0
bgrf    !byte 0
bgrl    !byte 0
bgs     !byte 0
bgk     !byte 0
bgj     !byte 0
bglr    !byte 0
bgx     !byte 0
bgxx    !byte 0
bgy     !byte 0
bgc     !byte 0
bgn     !byte 0
bgo     !byte 0
bgoc    !byte 0, 0
bgi     !byte 0
bgt     !byte 0

bgl     !byte 0, 0, 0
bgmc0   !byte 0
bgmc1   !byte 0
bgown   !fill 7, 0
bgh     !fill 128, 0            ; 7 x 16 counts (8 x 16 room)
bgreg   !fill 16, 0
bgtot   !fill 16, 0
bgpm0   !fill 5, 0              ; each band's MC0, MC1 and 7 own colors
bgpm1   !fill 5, 0
bgpo    !fill 35, 0
bg7     !byte 0, 7, 14, 21, 28  ; band * 7
bg42    !byte 0, 42, 84, 126, 168 ; band * 42 (the row: (bg42 + 2 j) / 8)
bgr0    !byte 0, 5, 10, 15, 21  ; each band's first and last text rows
bgr1    !byte 5, 10, 15, 20, 24
bgb0    !byte 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2  ; a row's bands
        !byte 3, 3, 3, 3, 3, 4, 4, 4, 4
bgb1    !byte 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 3
        !byte 3, 3, 3, 3, 3, 4, 4, 4, 4
bgline1 !byte 50, 92, 134, 176, 218   ; each band's y (its line - 1)
bgblo   !byte <(BGSPR), <(BGSPR + 448), <(BGSPR + 896), <(BGSPR + 1344), <(BGSPR + 1792)
bgbhi   !byte >(BGSPR), >(BGSPR + 448), >(BGSPR + 896), >(BGSPR + 1344), >(BGSPR + 1792)
bgxy    !byte 24, 50, 72, 50, 120, 50, 168, 50, 216, 50, 8, 50, 56, 50
