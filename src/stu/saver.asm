; StrikeTerm Ultimate - the screen saver: Rainbow 64
; by Chris Kewl
;
; Chris Kewl's Rainbow 64 logo (designed for SIDAmp) on black, hopping to
; a new place every few seconds; no bars, no clock. It starts when no key
; has been pressed for CONFIG's Saver Delay, and only with no call open:
; never during a live call (a call open keeps the count at 0, so it starts
; from when the line went). Any key brings the screen back and does
; nothing else.
;
; Every screen waits for keys through GETIN (cview.asm), so the saver is
; started from there. The raster interrupt counts the idle seconds
; (svframe) and, while the saver shows, leaves the bars, the info line,
; ANSI's bands and the font switches alone. The screen and its colors are
; kept in the REU (bank 0, $c000) meanwhile; the bitmap of ANSI's screen
; is never touched (the saver shows on bank 3's text screen).

SVREU   = $c000                 ; the REU, bank 0: the screen, then its colors
SVHOP   = 250                   ; frames between hops (5 s PAL, 4 NTSC)

svon    !byte 0                 ; 1: the saver is showing
svfr    !byte 0                 ; frames into this second
svsec   !word 0                 ; idle seconds (stops at $ffff)
svhop   !byte 0                 ; frames to the next hop (the interrupt)
svseed  !byte $5a
svrow   !byte 0
svcol   !byte 0
svdd    !byte 0                 ; the VIC as it was
svd18   !byte 0
svd21   !byte 0
svbmm   !byte 0
svpal   !byte 0

; svdlo / svdhi: Saver Delay in seconds (1, 2, 5, 10, 30 minutes)
svdlo   !byte <60, <120, <300, <600, <1800
svdhi   !byte >60, >120, >300, >600, >1800

; svframe (the raster interrupt, once a frame)
svframe lda svon
        beq +
        lda svhop
        beq ++
        dec svhop
++      rts
+       inc svfr
        lda svfr
        ldx $02a6               ; (50 frames a second on PAL, 60 NTSC)
        cmp sfps, x
        bcc ++
        lda #0
        sta svfr
        inc svsec
        bne ++
        inc svsec + 1
        bne ++
        lda #$ff
        sta svsec
        sta svsec + 1
++      rts

; svreset: a key, or a call open: the count from 0
svreset lda #0
        sta svfr
        sta svsec
        sta svsec + 1
        rts

; svcheck (GETIN): time for the saver? It runs till a key, and that key
; is eaten (A = 0 back)
svcheck lda online              ; a live call: never, and from 0 after it
        bne svreset
        lda cfsav               ; CONFIG: None
        cmp #3
        beq svnot
        ldx cfdel
        lda svsec + 1
        cmp svdhi, x
        bcc svnot
        bne saver
        lda svsec
        cmp svdlo, x
        bcs saver
svnot   rts

saver   lda zd                  ; (the screen's caller may hold these)
        pha
        lda zd + 1
        pha
        lda zs
        pha
        lda zs + 1
        pha
        lda #1                  ; the interrupt: bars and the rest off
        sta svon
        lda $dd00
        sta svdd
        lda $d018
        sta svd18
        lda $d021
        sta svd21
        lda vbmm
        sta svbmm
        lda palnow
        sta svpal
        lda #$90                ; the screen and its colors into the REU
        jsr svdma
        lda #0                  ; text, bank 3, StrikeTerm's font, black
        sta vbmm
        sta $d015
        sta $d021
        sta $d020
        jsr palc64              ; (the logo in the C64's own colors)
        lda $dd00
        and #$fc
        sta $dd00
        lda $d011
        and #$9f
        sta $d011
        lda #D018_UI
        sta $d018
        ldx #0                  ; a black screen
        lda #32
-       sta $c000, x
        sta $c100, x
        sta $c200, x
        sta $c2e8, x
        inx
        bne -
        lda $a2                 ; (somewhere new each time)
        eor $d012
        sta svseed
        jsr svpick
svnext  lda cfsav               ; (the Clock: the time again each hop)
        cmp #2
        bne +
        jsr clkpoll
        jsr svpick
+       jsr svplace
        lda #SVHOP
        sta svhop
svwait  jsr $ffe4               ; (the keys: the interrupt scans them)
        bne svback
        lda svhop
        bne svwait
        lda #32                 ; the hop: away, then somewhere else
        jsr svdraw
        jmp svnext
svback  lda #$91                ; the screen back as it was
        jsr svdma
        lda svdd
        sta $dd00
        lda svbmm
        sta vbmm
        lda $d011               ; (bit 7: the raster's, left alone)
        and #$9f
        ora svbmm
        sta $d011
        lda svd18
        sta $d018
        lda svd21
        sta $d021
        lda svpal               ; (the PC's colors, if they were on)
        beq +
        jsr palansi
+       lda #0
        sta svon
-       lda $cb                 ; the key that woke it: let go first (held,
        cmp #64                 ; it would repeat into the screen below),
        bne -                   ; then nothing left in the key buffer
        lda #0
        sta $c6
        inc sdirty              ; (the bars drawn again)
        inc idirty
        jsr svreset
        pla
        sta zs + 1
        pla
        sta zs
        pla
        sta zd + 1
        pla
        sta zd
        lda #0                  ; the key: eaten
        rts

; svplace: a random row and column, the logo drawn there
svplace lda #26
        sec
        sbc svh
        sta svm
        jsr svrand
-       cmp svm
        bcc +
        sbc svm
        jmp -
+       sta svrow
        lda #41
        sec
        sbc svw
        sta svm
        jsr svrand
-       cmp svm
        bcc +
        sbc svm
        jmp -
+       sta svcol
        lda #0                  ; (0: the logo; 32: spaces over it)

; svdraw (A = 0: the logo, 32: blank): at svrow, svcol
svdraw  sta svch
        lda svrow               ; zd: the screen, zs: its colors
        asl                     ; (row * 40: row * 8 + row * 32)
        asl
        asl
        sta svt8
        sta zd
        lda #0
        sta zd + 1
        asl zd
        rol zd + 1
        asl zd
        rol zd + 1
        lda zd
        clc
        adc svt8
        bcc +
        inc zd + 1
+       clc
        adc svcol
        sta zd
        sta zs
        lda zd + 1
        adc #$c0
        sta zd + 1
        clc
        adc #$18                ; ($d800 - $c000)
        sta zs + 1
        ldx #0                  ; X: the logo's cell
        lda svh
        sta svleft
--      ldy #0
-       lda svch
        bne +
        lda svbc, x
+       sta (zd), y
        lda svbk, x
        sta (zs), y
        inx
        iny
        cpy svw
        bne -
        lda zd
        clc
        adc #40
        sta zd
        sta zs
        bcc +
        inc zd + 1
        inc zs + 1
+       dec svleft
        bne --
        rts
svch    !byte 0
svt8    !byte 0
svleft  !byte 0
svm     !byte 0

; svpick: the logo CONFIG asks for into svbc / svbk (codes, colors),
; svw x svh: STU Logo (14 x 6: the big STU from the start-up screen,
; StrikeTerm, Ultimate and the version) or Rainbow 64 (12 x 3)
svpick  ldx #SVBN - 1
-       lda #32
        sta svbc, x
        lda #WHITE
        sta svbk, x
        dex
        bpl -
        lda cfsav
        beq svpstu
        cmp #2
        bne +
        jmp svpclk
+       lda #SVW                ; Rainbow 64: its color by column
        sta svw
        lda #SVH
        sta svh
        ldx #0
--      ldy #0
-       lda svcode, x
        sta svbc, x
        lda svcolor, y
        sta svbk, x
        inx
        iny
        cpy #SVW
        bne -
        cpx #SVW * SVH
        bne --
        rts
svpstu  lda #14
        sta svw
        lda #6
        sta svh
        ldx #0                  ; rows 0-3: the big letters, columns 1-12
        ldy #1                  ; (S and T white, U yellow)
--      lda #0
        sta svm
-       lda svstu, x
        sta svbc, y
        lda #WHITE
        pha
        lda svm
        cmp #8
        pla
        bcc +
        lda #YELLOW
+       sta svbk, y
        inx
        iny
        inc svm
        lda svm
        cmp #12
        bne -
        iny                     ; (the row's last column, the next's first)
        iny
        cpx #48
        bne --
        ldy #4 * 14 + 2         ; StrikeTerm, white, row 4
        lda #<t_name1
        ldx #>t_name1
        jsr svtext
        lda #WHITE
        ldx #4 * 14 + 2
        jsr svcolr
        ldy #5 * 14             ; Ultimate (yellow) and the version (grey)
        lda #<t_name2
        ldx #>t_name2
        jsr svtext
        iny
        sty svm
        lda #<t_ver
        ldx #>t_ver
        jsr svtext
        lda #YELLOW
        ldx #5 * 14
-       sta svbk, x
        inx
        cpx svm
        bne -
        lda #LGREY
        ldx svm
-       sta svbk, x
        inx
        cpx #6 * 14
        bne -
        rts
svcolr  ldy #10                 ; (StrikeTerm's 10 cells: color A)
-       sta svbk, x
        inx
        dey
        bne -
        rts

; svpclk: the Clock (10 x 2): the time over the date, each centered, from
; the Ultimate's clock (clock.asm's ctxt: "Sun Dec 20, 6:12 PM"); no clock:
; the logo
svpclk  lda clkok
        bne +
        jmp svpstu
+       lda #10
        sta svw
        lda #2
        sta svh
        ldx #0                  ; the date (to the ','): row 1, light grey
        lda #','
        ldy #10
        sty svcrow
        ldy #LGREY
        jsr svcen
        inx                     ; (", ")
        inx
        lda #0                  ; the time: row 0, white
        ldy #0
        sty svcrow
        ldy #WHITE
; svcen: ctxt from X to the character A, centered in row svcrow (0 or
; 10) of the 10-wide box, color Y; X after it
svcen   sta svcend
        sty svccl
        stx svcx
        ldy #0                  ; its length
-       lda ctxt, x
        cmp svcend
        beq +
        cmp #0
        beq +
        inx
        iny
        cpy #10
        bne -
+       sty svleft
        lda #10                 ; from (10 - length) / 2
        sec
        sbc svleft
        lsr
        clc
        adc svcrow
        tay
        ldx svcx
-       lda ctxt, x
        cmp svcend
        beq +
        cmp #0
        beq +
        jsr asc2scr
        sta svbc, y
        lda svccl
        sta svbk, y
        inx
        iny
        dec svleft
        bne -
+       rts
svcend  !byte 0
svccl   !byte 0
svcx    !byte 0
svcrow  !byte 0

; svtext: the text at A (lo) / X (hi) into svbc from Y on; Y after it
svtext  sta svtp + 1
        stx svtp + 2
        ldx #0
svtp    lda $ffff, x
        beq +
        jsr asc2scr
        sta svbc, y
        inx
        iny
        bne svtp
+       rts

SVBN    = 14 * 6                ; the biggest logo's cells
svw     !byte 0
svh     !byte 0
svbc    !fill SVBN, 32
svbk    !fill SVBN, 1
svstu   !fill 48, 32            ; the big STU (svmake, at start-up)

; svrand: the next pseudo-random byte
svrand  lda svseed
        asl
        bcc +
        eor #$1d
+       sta svseed
        rts

; svdma (A: $90 stash, $91 fetch): $c000-$c3e7 and the color RAM, to or
; from the REU's bank 0
svdma   sta svcmd
        lda #<$c000
        sta REUC64
        lda #>$c000
        sta REUC64 + 1
        lda #>SVREU
        jsr svdma1
        lda #<$d800
        sta REUC64
        lda #>$d800
        sta REUC64 + 1
        lda #>(SVREU + $400)
svdma1  sta REUADR + 1
        lda #<SVREU
        sta REUADR
        lda #0
        sta REUADR + 2
        sta REUCTL
        lda #<1000
        sta REULEN
        lda #>1000
        sta REULEN + 1
        lda svcmd
        sta REUCMD
        rts
svcmd   !byte 0

!source "svlogo.asm"
