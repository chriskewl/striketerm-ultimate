; StrikeTerm Ultimate - the PC's colors for ANSI boards (Ultimate 64 family
; and the C64U: the command interface's palette commands)
; by Chris Kewl
;
; At start-up the palette in use is read (GET_PALETTE) and kept. While an
; ANSI screen shows, the VIC's 16 colors become the PC's (SET_PALETTE): each
; C64 color number gets the ANSI color of the same meaning (red stays red,
; so StrikeTerm's own colors read as before), and the C64's brown (9) and
; mid grey (12), which ANSI doesn't otherwise use, carry bright magenta and
; bright cyan. So every ANSI color is its own, as on a PC. Leaving the ANSI
; screen (menus, C64 boards) and quitting put the kept palette back. The
; change is never saved to flash. Machines without it answer "unknown
; command": then nothing changes, and ANSI's colors map as before.

PALSAVE = $9b80                 ; the palette that was in use (48 bytes)

; palinit (start-up, once): the palette in use kept, if there is one
palinit lda ok_uci
        beq +
        lda palok
        bne +
        ldx #4
        lda #$51                ; GET_PALETTE
        jsr cmd3
        jsr udo
        jsr statcode
        bne +
        lda cnt
        cmp #48
        bne +
        ldx #47
-       lda RXBUF, x
        sta PALSAVE, x
        dex
        bpl -
        inc palok
+       rts

; palmap (capply): ANSI's colors to the C64's numbers: with the PC's
; palette, bright magenta and bright cyan get numbers of their own (9, 12)
palmap  lda palok
        beq +
        lda cfpal
        bne +
        lda #$90
        ldx #9
        ldy #$c0
        sta ansihi + 13
        stx ansilo + 13
        sty ansihi + 14
        lda #12
        sta ansilo + 14
        rts
+       lda #$40                ; the C64's own: purple and cyan
        ldx #4
        ldy #$30
        sta ansihi + 13
        stx ansilo + 13
        sty ansihi + 14
        lda #3
        sta ansilo + 14
        rts

; palansi: the PC's colors (an ANSI screen); palc64: the kept palette back
palansi lda cfpal               ; (CONFIG: the C64's colors)
        bne palc64
        lda #<palpc
        ldy #>palpc
        ldx #1
        bne palset
palc64  lda #<PALSAVE
        ldy #>PALSAVE
        ldx #0
palset  cpx palnow              ; (already so: nothing sent)
        beq +
        stx palnow
        sta zs
        sty zs + 1
        lda palok
        beq +
        ldx #4
        lda #$52                ; SET_PALETTE: 16 x R G B
        jsr cmd3
        ldy #0
-       sty paly
        lda (zs), y
        jsr addch
        ldy paly
        iny
        cpy #48
        bne -
        jsr udo
+       rts

palok   !byte 0                 ; 1: the palette commands work here
palnow  !byte 0                 ; 1: the PC's colors are on
paly    !byte 0
; the PC's 16 colors, by C64 color number
palpc   !byte 0, 0, 0           ; 0 black
        !byte 255, 255, 255     ; 1 white (ANSI bright white)
        !byte 170, 0, 0         ; 2 red
        !byte 0, 170, 170       ; 3 cyan
        !byte 170, 0, 170       ; 4 purple (ANSI magenta)
        !byte 0, 170, 0         ; 5 green
        !byte 0, 0, 170         ; 6 blue
        !byte 255, 255, 85      ; 7 yellow (ANSI bright yellow)
        !byte 170, 85, 0        ; 8 orange (ANSI brown)
        !byte 255, 85, 255      ; 9 brown: ANSI bright magenta
        !byte 255, 85, 85       ; 10 light red
        !byte 85, 85, 85        ; 11 dark grey
        !byte 85, 255, 255      ; 12 mid grey: ANSI bright cyan
        !byte 85, 255, 85       ; 13 light green
        !byte 85, 85, 255       ; 14 light blue
        !byte 170, 170, 170     ; 15 light grey (ANSI white)
