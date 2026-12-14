; StrikeTerm Ultimate - scrollback (C= F5): the lines that scroll off the
; top, and the screen before each clear, kept in the REU, 512 bytes a line
; (ANSI: its bitmap row, colors and papers; PETSCII: its characters and
; colors). Looking back, the screen stays still and the board waits: its
; bytes aren't read until you're back, so nothing is missed
; by Chris Kewl

REUCMD  = $df01                 ; REU: command
REUC64  = $df02                 ; C64 address (2)
REUADR  = $df04                 ; REU address (3)
REULEN  = $df07                 ; length (2)
REUCTL  = $df0a                 ; address control
SBLIVE  = 32                    ; the top 32 lines: the screen, while looking

; sbreset: a new call, no lines kept yet (and the REU's size, once)
sbreset lda #0
        sta shead
        sta shead + 1
        sta scount
        sta scount + 1
        lda ok_reu
        beq +
        lda smax + 1
        bne +
        jmp reusize
+       rts

; reusize: smax = the lines the REU holds (128 a 64K bank), less SBLIVE.
; Each bank's first byte is written its number from the top down, then
; read from the bottom up: the first that isn't its own is past the end
reusize ldx #0
        stx rbx
-       lda rbanks, x           ; (128, 64 ... 1, 0)
        sta rtag
        sta REUADR + 2
        lda #<rtag
        ldy #>rtag
        ldx #1
        jsr rlen
        lda #$90                ; stash
        jsr rgo0
        inc rbx
        ldx rbx
        cpx #9
        bne -
        ldx #7
-       stx rbx
        lda rbanks, x           ; 0, 1, 2 ... 128
        sta REUADR + 2
        lda #<rtag
        ldy #>rtag
        ldx #1
        jsr rlen
        lda #$91                ; fetch
        jsr rgo0
        ldx rbx
        lda rtag
        cmp rbanks, x
        bne +
        dex
        bpl -
        lda #$80                ; all there: 256 banks, 32768 lines
        sta smax + 1
        lda #0
        sta smax
        beq ++
+       lda rbanks, x           ; the first not there: that many banks,
        ldx #0                  ; * 128 lines
        stx smax
        lsr
        ror smax
        sta smax + 1
++
        lda smax
        sec
        sbc #SBLIVE
        sta smax
        bcs +
        dec smax + 1
+       rts
rbanks  !byte 128, 64, 32, 16, 8, 4, 2, 1, 0
rbx     !byte 0
rtag    !byte 0

; rlen: C64 address A/Y, length X (less than 256)
rlen    sta REUC64
        sty REUC64 + 1
        stx REULEN
        lda #0
        sta REULEN + 1
        rts
; rgo0: command A at the REU address's start of bank
rgo0    ldx #0
        stx REUADR
        stx REUADR + 1
        stx REUCTL
        sta REUCMD
        rts

; rrec: the REU address of line X/Y (lo/hi) + offset A (under 512)
rrec    sta roff
        txa
        asl
        sta REUADR + 1
        tya
        rol
        sta REUADR + 2
        lda roff
        sta REUADR
        lda REUADR + 1
        clc
        adc rofh
        sta REUADR + 1
        lda #0
        sta REUCTL
        rts
roff    !byte 0
rofh    !byte 0

; rrow: row X's parts to (stash, A = $90) or from (fetch, $91) line rl
rrow    sta rcmd
        stx rr
        lda amode
        beq rrpet
        ldx rr                  ; ANSI: the bitmap row, 320 bytes
        lda abrlo, x
        ldy abrhi, x
        jsr rlen320
        lda #0
        tay
        jsr rpart
        ldx rr                  ; its colors, 40
        lda amrlo, x
        ldy amrhi, x
        ldx #40
        jsr rlen
        lda #$40                ; (offset 320)
        ldy #1
        jsr rpart
        ldx rr                  ; its papers, 40
        lda rowlo, x
        pha
        lda rowhi, x
        sec
        sbc #>(SCREEN - ABG)
        tay
        pla
        ldx #40
        jsr rlen
        lda #$68                ; (offset 360)
        ldy #1
        jmp rpart
rrpet   ldx rr                  ; PETSCII: the characters, 40
        lda rowlo, x
        ldy rowhi, x
        ldx #40
        jsr rlen
        lda #0
        tay
        jsr rpart
        ldx rr                  ; the colors, 40
        lda rowlo, x
        pha
        lda rowhi, x
        clc
        adc #>(COLRAM - SCREEN)
        tay
        pla
        ldx #40
        jsr rlen
        lda #40
        ldy #0
; rpart: offset A + 256 * Y in line rl, then the command
rpart   sty rofh
        ldx rl
        ldy rl + 1
        jsr rrec
        lda rcmd
        sta REUCMD
        rts
rlen320 jsr rlen
        lda #<320
        sta REULEN
        lda #>320
        sta REULEN + 1
        rts
rcmd    !byte 0
rr      !byte 0
rl      !word 0

; sbkeep: row X goes into the scrollback as its newest line
sbkeep  lda smax + 1
        beq +++                 ; (no REU)
        lda sbon
        bne +++                 ; (not while looking back)
        lda shead
        sta rl
        lda shead + 1
        sta rl + 1
        lda #$90
        jsr rrow
        inc shead               ; the next, round at smax
        bne +
        inc shead + 1
+       lda shead
        cmp smax
        lda shead + 1
        sbc smax + 1
        bcc +
        lda #0
        sta shead
        sta shead + 1
+       lda scount              ; one more, up to smax
        cmp smax
        lda scount + 1
        sbc smax + 1
        bcs +++
        inc scount
        bne +++
        inc scount + 1
+++     rts

; sbrow0: the top row is about to scroll away (ascroll, or the KERNAL's)
sbrow0  ldx #0
        jmp sbkeep

; sbsnap: the screen is about to be cleared: its rows to the last one
; with something on it
sbsnap  lda smax + 1
        beq +++
        lda zs                  ; (zs kept: a caller may be reading
        pha                     ; through it)
        lda zs + 1
        pha
        jsr sbsnap2
        pla
        sta zs + 1
        pla
        sta zs
+++     rts
sbsnap2 ldx #24
-       stx rr2
        jsr rempty
        bne +
        ldx rr2
        dex
        bpl -
        rts                     ; (all empty)
+       ldx #0
-       stx rr3
        jsr sbkeep
        ldx rr3
        cpx rr2
        beq +++
        inx
        bne -
+++     rts
rr2     !byte 0
rr3     !byte 0

; rempty: Z set if row X is empty (ANSI: no pixels, no paper; PETSCII:
; spaces)
rempty  lda amode
        beq ++
        lda abrlo, x            ; ANSI: 320 bytes of bitmap
        sta zs
        lda abrhi, x
        sta zs + 1
        ldy #0
-       lda (zs), y
        bne +
        iny
        bne -
        inc zs + 1
        ldy #63
-       lda (zs), y
        bne +
        dey
        bpl -
        lda rowlo, x            ; and 40 of papers
        sta zs
        lda rowhi, x
        sec
        sbc #>(SCREEN - ABG)
        sta zs + 1
        ldy #39
-       lda (zs), y
        bne +
        dey
        bpl -
        lda #0                  ; (empty: Z set)
+       rts
++      lda rowlo, x            ; PETSCII: spaces
        sta zs
        lda rowhi, x
        sta zs + 1
        ldy #39
-       lda (zs), y
        cmp #$20
        bne +
        dey
        bpl -
        lda #0
+       rts

; sbpet: a byte to the KERNAL (PETSCII): keep what it would scroll away
; or clear. A, X kept
sbpet   pha
        cmp #$93                ; CLR
        bne +
        jsr sbsnap
        jmp sbpret
+       ldx $d6                 ; on the last row:
        cpx #24
        bne sbpret
        cmp #$0d                ; RETURN, shifted, CRSR down: a scroll
        beq ++
        cmp #$8d
        beq ++
        cmp #$11
        beq ++
        cmp #$20                ; a character in the last column: also
        bcc sbpret
        cmp #$80
        bcc +
        cmp #$a0
        bcc sbpret
+       lda $d3
        cmp #39
        bne sbpret
++      jsr sbrow0
sbpret  pla
        rts

; ------------------------------------------------------------------ looking back
; scrollb: C= F5. The screen to the REU's top lines; then CRSR up/down a
; line, F1/F7 a page, HOME the oldest; RUN/STOP, RETURN or C= F5 back
scrollb lda scount
        ora scount + 1
        bne +
        jmp tloop               ; (nothing kept yet)
+       jsr ahide
        lda #$90                ; the screen as it is, lines smax on
        jsr sblive
        lda #1
        sta sbon
        inc sdirty              ; (the bar: only Scroll lit)
        lda scount              ; at the bottom: the screen itself
        sta stop
        lda scount + 1
        sta stop + 1
        inc idirty
sbredraw
        jsr sbdraw
sbwait  jsr bgsync
        jsr GETIN
        beq sbwait
        cmp #$91                ; CRSR up: a line back
        bne +
        jsr sbup
        jmp sbredraw
+       cmp #$11                ; CRSR down: a line on
        bne +
        jsr sbdown
        jmp sbredraw
+       cmp #$85                ; F1: a page back
        bne +
        ldx #24
-       stx sbn
        jsr sbup
        ldx sbn
        dex
        bne -
        jmp sbredraw
+       cmp #$88                ; F7: a page on
        bne +
        ldx #24
-       stx sbn
        jsr sbdown
        ldx sbn
        dex
        bne -
        jmp sbredraw
+       cmp #$13                ; HOME: the oldest
        bne +
        lda #0
        sta stop
        sta stop + 1
        jmp sbredraw
+       cmp #$03                ; RUN/STOP, RETURN, C= F5: back
        beq +
        cmp #$0d
        beq +
        cmp #$8b
        beq +
        jmp sbwait
+       lda #$91                ; the screen back as it was
        jsr sblive
        lda #0
        sta sbon
        inc idirty
        inc sdirty
        jsr bgall
        jsr ashow
        jmp tloop
sbn     !byte 0

sbup    lda stop
        ora stop + 1
        beq +
        lda stop
        bne ++
        dec stop + 1
++      dec stop
+       rts
sbdown  lda stop
        cmp scount
        lda stop + 1
        sbc scount + 1
        bcs +
        inc stop
        bne +
        inc stop + 1
+       rts

; sblive: the screen's 25 rows to (A = $90) or from ($91) lines smax on
sblive  sta sbcmd
        ldx #0
-       stx rr3
        txa
        clc
        adc smax
        sta rl
        lda smax + 1
        adc #0
        sta rl + 1
        lda sbcmd
        jsr rrow
        ldx rr3
        inx
        cpx #25
        bne -
        rts
sbcmd   !byte 0

; sbdraw: rows 0-24 from line stop on: the kept lines (oldest first),
; then the screen's own
sbdraw  ldx #0
--      stx rr3
        txa                     ; v = stop + row
        clc
        adc stop
        sta rv
        lda stop + 1
        adc #0
        sta rv + 1
        lda rv                  ; past the kept ones: the screen's row
        sec
        sbc scount
        tax
        lda rv + 1
        sbc scount + 1
        bcc +
        txa
        clc
        adc smax
        sta rl
        lda smax + 1
        adc #0
        sta rl + 1
        jmp ++
+       lda shead               ; kept line: shead - scount + v, round smax
        sec
        sbc scount
        sta rl
        lda shead + 1
        sbc scount + 1
        sta rl + 1
        lda rl
        clc
        adc rv
        sta rl
        lda rl + 1
        adc rv + 1
        sta rl + 1
        bit rl + 1              ; (below 0: + smax)
        bpl +
        lda rl
        clc
        adc smax
        sta rl
        lda rl + 1
        adc smax + 1
        sta rl + 1
        jmp ++
+       lda rl                  ; (smax and past: - smax)
        cmp smax
        lda rl + 1
        sbc smax + 1
        bcc ++
        lda rl
        sbc smax
        sta rl
        lda rl + 1
        sbc smax + 1
        sta rl + 1
++      ldx rr3
        lda #$91
        jsr rrow
        ldx rr3
        inx
        cpx #25
        beq +
        jmp --
+       jsr bgall               ; (ANSI's papers drawn again)
        lda scount              ; how far back, on the info line
        sec
        sbc stop
        sta sback
        lda scount + 1
        sbc stop + 1
        sta sback + 1
        inc idirty
        rts
rv      !word 0

shead   !word 0                 ; the next line to write
scount  !word 0                 ; lines kept
smax    !word 0                 ; lines the REU holds (0: no REU)
stop    !word 0                 ; looking back: the top row's line
sback   !word 0                 ; how far back that is
sbon    !byte 0                 ; 1: looking back
