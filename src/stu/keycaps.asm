; StrikeTerm Ultimate - key caps from a table
; by Chris Kewl

; keycaps: the key caps in the table at A/Y, 7 bytes each: row, column,
; the word's column after the cap's, the cap's text, the word's text (a
; word each); row 0 ends it. The cap reversed cyan, the word light grey
; (the fkey macro's look, in less room: CONFIG's two pages each have
; their own copy, as .ovl parts are assembled on their own)
keycaps sta zs
        sty zs + 1
kcnext  ldy #0
        lda (zs), y
        beq kcdone
        sta prow
        iny
        lda (zs), y
        sta pcolm
        iny
        clc
        adc (zs), y
        sta kcw
        lda #CYAN
        sta pcl
        lda #$80
        sta prev
        ldy #3
        jsr kctext
        lda #0
        sta prev
        lda kcw
        sta pcolm
        lda #LGREY
        sta pcl
        ldy #5
        jsr kctext
        lda zs
        clc
        adc #7
        sta zs
        bcc kcnext
        inc zs + 1
        bne kcnext
kcdone  rts
kctext  lda (zs), y
        sta dp
        iny
        lda (zs), y
        sta dp + 1
        jmp prints
kcw     !byte 0
