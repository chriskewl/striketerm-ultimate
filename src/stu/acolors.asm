; StrikeTerm Ultimate - an ANSI character's colors in its color cell
; by Chris Kewl
;
; Two characters share a color cell, and the cell has one ink (the bitmap's
; limit). After acell draws a character (ab: the cell's bitmap), acolors
; decides the cell's ink, trying in turn:
;  - the same ink: no question.
;  - a blank (no pixels): it keeps the ink there.
;  - nothing beside it: no question.
;  - its paper is the ink there: it's drawn inverted (paper as ink, ink as
;    paper), which looks the same, and both share that ink.
;  - the one beside has this ink as its paper: that one is inverted.
;  - the one beside has the same paper: both are inverted, each one's ink
;    its own paper, and the cell's ink that paper.
;  - else the one with more pixels keeps its ink.
; (RetroCampus's keys, a light grey half block, a black letter on light
; grey, a half block: each pair now shares black.) High code, at $c600.

acolors lda acolor
        lsr
        lsr
        lsr
        lsr
        sta acink
        lda acolor
        and #$0f
        sta acpap
        ldx arow                ; the cell's color byte (bgm): the ink there
        lda acol
        lsr
        clc
        adc amrlo, x
        sta bgm
        lda amrhi, x
        adc #0
        sta bgm + 1
        ldy #0
        lda (bgm), y
        lsr
        lsr
        lsr
        lsr
        sta acold
        lda acol                ; the halves: this one's mask, the other's
        lsr
        lda #$f0
        bcc +
        lda #$0f
+       sta acmy
        eor #$ff
        sta acnb
        lda acink               ; the same ink: no question (most of a
        cmp acold               ; board's text: the pixels aren't looked at)
        beq acdonj
        lda acmy                ; a blank: the ink stays
        jsr acany
        bne +
        lda acold
        sta acink
        jmp acdone
+       lda acnb                ; no one beside
        jsr acany
        beq acdonj
        lda acpap               ; its paper is the ink there: inverted
        cmp acold
        bne +
        lda acmy
        jsr acflip
        lda acink
        sta acpap
        lda acold
        sta acink
acdonj  jmp acdone
+       lda acol                ; the one beside: its paper this ink?
        eor #1
        tax
        jsr bggetx
        cmp acink
        bne +
        lda acnb                ; yes: it's inverted, its paper the old ink
        jsr acflip
        lda acol
        eor #1
        tax
        lda acold
        jsr bgsetx
        jmp acdone
+       lda acol                ; the one beside on the same paper: both
        eor #1                  ; inverted, each one's ink its own paper,
        tax                     ; the cell's ink that paper (so neither
        jsr bggetx              ; tints the other)
        cmp acpap
        bne +
        lda acol
        eor #1
        tax
        lda acold
        jsr bgsetx
        lda #$ff
        jsr acflip
        lda acpap
        ldx acink
        stx acpap
        sta acink
        jmp acdone
+       lda #0                  ; else: more pixels keeps its ink
        sta acnew
        sta acnbp
        ldy #7
-       lda (ab), y
        and acmy
        jsr acpop
        clc
        adc acnew
        sta acnew
        lda (ab), y
        and acnb
        jsr acpop
        clc
        adc acnbp
        sta acnbp
        dey
        bpl -
        cmp acnew
        bcc acdone
        beq acdone
        lda acold
        sta acink
acdone  lda acink               ; the cell: ink and (shared) paper
        asl
        asl
        asl
        asl
        ora acpap
        ldy #0
        sta (bgm), y
        lda acpap               ; this character's own paper
        ldx acol
        jmp bgsetx

; acflip: the half (mask A) of the cell's 8 bitmap bytes inverted
acflip  sta acm
        ldy #7
-       lda (ab), y
        eor acm
        sta (ab), y
        dey
        bpl -
        rts

; acany: Z clear if the half (mask A) of the cell has any pixels
acany   sta acm
        ldy #7
-       lda (ab), y
        and acm
        bne +
        dey
        bpl -
        lda #0
+       rts

; acpop: A's set bits counted (Y kept)
acpop   sta acm
        lsr
        lsr
        lsr
        lsr
        tax
        lda pop4, x
        sta acx
        lda acm
        and #$0f
        tax
        lda pop4, x
        clc
        adc acx
        rts

pop4    !byte 0, 1, 1, 2, 1, 2, 2, 3, 1, 2, 2, 3, 2, 3, 3, 4
acink   !byte 0
acpap   !byte 0
acold   !byte 0
acmy    !byte 0
acnb    !byte 0
acnew   !byte 0
acnbp   !byte 0
acm     !byte 0
acx     !byte 0
