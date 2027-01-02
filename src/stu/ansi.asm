; StrikeTerm Ultimate - the ANSI terminal: 80 x 25 in a 320 x 200 bitmap
; (VIC bank 2), 4 x 8 cells, the CP437 font of tools/ansifont.py
; by Chris Kewl
;
; This is the plain 80-column screen (no borders): the full-frame one waits
; for its render test on the C64U. Two characters share one 8 x 8 color
; cell, as on every C64 80-column screen, so a color change can tint the
; character beside it.

AMAT    = $8000                 ; color matrix: ink high nibble, paper low
ABMP    = $a000                 ; bitmap
AFL     = $7800                 ; the font (high nibbles), $7800-$7fff;
                                ; right-hand characters shifted as drawn

; ansiinit (start-up): out of the program's tail (where the boards go next):
; the high code to $c600 first, then what goes under the I/O chips and the
; start-up screen (ANSI's font comes from stu.ovl: afont)
ansiinit
        lda #<hitail
        sta zs
        lda #>hitail
        sta zs + 1
        lda #<HICODE
        sta zd
        lda #>HICODE
        sta zd + 1
        ldx #>(hiend - hitail + 255)
        ldy #0
-       lda (zs), y
        sta (zd), y
        iny
        bne -
        inc zs + 1
        inc zd + 1
        dex
        bne -
        lda #>(hdend - hdtail + 255) ; the side bars' drawing and the
        sta bicnt               ; built-in boards, under the I/O chips;
        lda #<hdtail            ; before the font's copy, which lands on
        ldx #>hdtail            ; part of them
        ldy #>HDKEEP
        jsr bicopyn
        lda #<bitail
        ldx #>bitail
        ldy #>BIKEEP
        jsr bicopy
        lda #BOOTPG             ; the start-up screen (ANSI's bitmap's
        sta bicnt               ; room, until a board's ANSI screen)
        lda #<bttail
        ldx #>bttail
        ldy #>BOOTRUN
        jsr bicopyn
        rts

; bicopy: 3 pages from A/X to page Y, all RAM showing (under I/O and ROM);
; bicopy2: 2 pages
bicopyn pha                     ; bicopyn: bicnt pages
        lda bicnt
        bne +
bicopy2 pha
        lda #2
        bne +
bicopy  pha
        lda #3
+       sta bipg
        pla
        sta zs
        stx zs + 1
        sty zd + 1
        lda #0
        sta zd
        php
        sei
        lda $01
        pha
        lda #$34
        sta $01
        ldx bipg
        ldy #0
-       lda (zs), y
        sta (zd), y
        iny
        bne -
        inc zs + 1
        inc zd + 1
        dex
        bne -
        pla
        sta $01
        plp
        rts
bipg    !byte 3
bicnt   !byte 0

; ascreen: show the ANSI screen
ascreen jsr palansi             ; (the PC's colors, if CONFIG says)
        lda #0
        sta uifont
        sta split
        lda $dd00               ; VIC bank 2
        and #$fc
        ora #$01
        sta $dd00
        lda #$08                ; matrix $8000, bitmap $a000
        sta $d018
        lda #$20                ; (the status bar puts it back each frame)
        sta vbmm
        lda #$3b                ; bitmap mode, screen on (line 247 at 1 MHz
        sta $d011               ; too: the interrupt's was made for the text)
        lda uopn
        ora #$20
        sta uopn
        lda #BLACK
        sta $d020
        rts

; atermfresh: a new ANSI board: white on black, cleared, cursor home
atermfresh
        jsr mstop               ; (a tune from before: stopped)
        lda #1
        sta amode
        sta acurv
        jsr afont               ; (C64 80 or ANSI's font in AFL)
        lda btype               ; VT102 (type 2): UTF-8; its state new
        cmp #2                  ; (and C64 80's)
        lda #0
        rol
        sta vtmode
        ldx #VT_RESET
        jsr vtcall
        lda bcset               ; CP437 or UTF-8
        ora vtmode
        sta ucset
        lda #0
        sta uneed
        sta apend
        sta tsaved
        sta astate
        sta awrap
        sta acur
        sta abg
        sta abold
        sta ablk
        sta arev
        sta acol
        sta arow
        sta asavc
        sta asavr
        lda #7
        sta afg
        jsr asetcol
        jsr aclear
        jsr sbreset             ; (what was in the bitmap isn't the board's)
        jmp abars

; ------------------------------------------------------------------ colors
; asetcol: acolor from the ANSI colors (bold makes the ink bright; reverse
; swaps ink and paper)
asetcol lda afg
        ldx abold
        beq +
        ora #8
+       tax
        lda abg
        ora ablk                ; blink: a bright paper (iCE colors)
        tay
        lda arev
        beq +
        stx atmp                ; swap
        tya
        tax
        ldy atmp
+       lda ansihi, x           ; ink and paper the same C64 color
        lsr                     ; (bright and plain magenta are both
        lsr                     ; purple, both cyans cyan): the ink
        lsr                     ; takes a near shade, so the letters
        lsr                     ; still show
        cmp ansilo, y
        bne +
        lda ansialt, x
        bne ++
+       lda ansihi, x
++      ora ansilo, y
        sta acolor
        rts
; ansialt: the ink for when it would match its paper (0: none needed)
ansialt !byte $00, $00, $00, $00, $00, $a0, $10, $00
        !byte $00, $00, $00, $00, $00, $a0, $10, $00

; ANSI's 16 colors as the C64's: black, red, green, brown (orange), blue,
; magenta (purple), cyan, white (light grey); bright: dark grey, light red,
; light green, yellow, light blue, purple, cyan, white
ansilo  !byte 0, 2, 5, 8, 6, 4, 3, 15, 11, 10, 13, 7, 14, 4, 3, 1
ansihi  !byte $00, $20, $50, $80, $60, $40, $30, $f0
        !byte $b0, $a0, $d0, $70, $e0, $40, $30, $10

; ------------------------------------------------------------------ drawing
; acell: character A at acol / arow, in acolor (the cursor doesn't move)
        !if <AFL { !error "AFL isn't at a page" }
acell   sta achr                ; fp = AFL (at a page) + 8 x A
        tax
        asl
        asl
        asl
        sta fp
        txa
        lsr
        lsr
        lsr
        lsr
        lsr
        ora #>AFL
        sta fp + 1
        jsr abptr
        ldy #7
        lda acol
        lsr
        bcs +
-       lda (ab), y             ; even column: the left half of the byte
        and #$0f
        ora (fp), y
        sta (ab), y
        dey
        bpl -
        bmi ++
+
-       lda (fp), y             ; odd: the right half
        lsr
        lsr
        lsr
        lsr
        eor (ab), y             ; (the left one's kept)
        and #$0f
        eor (ab), y
        sta (ab), y
        dey
        bpl -
++      jmp acolors             ; the color cell (acolors.asm)

; abptr: ab = the bitmap of the cell at acol / arow
abptr   ldx arow                ; (row's start + 4 x (acol without bit 0))
        lda abrhi, x
        sta ab + 1
        lda acol
        and #$fe
        asl
        asl
        bcc +
        inc ab + 1
        clc
+       adc abrlo, x
        sta ab
        bcc +
        inc ab + 1
+       rts

; amptr: ab = the color cell at acol / arow
amptr   lda acol
        lsr
        ldx arow
        clc
        adc amrlo, x
        sta ab
        lda amrhi, x
        adc #0
        sta ab + 1
        rts

; aput: a character at the cursor, which moves on (to the next line after
; the 80th column, when the next one comes)
aput    ldx awrap
        beq +
        pha
        lda #0
        sta acol
        sta awrap
        jsr alf
        pla
+       jsr acell
        inc acol
        lda acol
        cmp #80
        bcc +
        lda #79
        sta acol
        lda #1
        sta awrap
+       rts

; alf: down a line, scrolling at the bottom (VT102: in its scroll region)
alf     ldx vtmode
        beq +
        ldx #VT_LF
        jmp vtcall
+       inc arow
        lda arow
        cmp #25
        bcc +
        lda #24
        sta arow
        jmp ascroll
+       rts

; ascroll: everything up a line, a new empty one at the bottom
ascroll jsr sbrow0              ; (the top row to the scrollback)
        lda cview               ; 7680 bytes. 1 MHz and a network call: by
        ora mon                 ; the REU, a microsecond a byte (a modem's
        bne +                   ; bytes can't wait that long)
        lda #<(ABMP + 320)
        sta REUC64
        lda #>(ABMP + 320)
        sta REUC64 + 1
        lda #$90
        jsr ascreu
        lda #<ABMP
        sta REUC64
        lda #>ABMP
        sta REUC64 + 1
        lda #$91
        jsr ascreu
        jmp ascrol2
+       ldx #0
-       !for i, 0, 47 {         ; (half rows: each is read before it's
        lda ABMP + 320 + i * 160, x ; written over)
        sta ABMP + i * 160, x
        }
        inx
        cpx #160
        beq ascrol2
        jmp -
; ascreu: command A: 7680 bytes at REUC64, the transfers' keep in the REU
ascreu  ldy #0
        sty REUCTL
        sty REULEN
        ldx #30
        stx REULEN + 1
        sty REUADR              ; (XKEEP2: only a transfer uses it)
        ldx #>XKEEP2
        stx REUADR + 1
        ldx #XBANK
        stx REUADR + 2
        sta REUCMD
        rts
ascrol2
        !for i, 0, 3 {          ; colors: 24 rows, 6 at a time (one after
        ldx #0                  ; the other: read before written over)
-       lda AMAT + 40 + i * 240, x
        sta AMAT + i * 240, x
        inx
        cpx #240
        bne -
        }
        jsr bgscroll            ; (the papers too)
        ldx #24
        jmp aclrrow

; aclrrow: row X empty, in acolor's paper
aclrrow lda abrlo, x
        sta zd
        lda abrhi, x
        sta zd + 1
        lda #0
        ldy #0
-       sta (zd), y
        iny
        bne -
        inc zd + 1
        ldy #63
-       sta (zd), y
        dey
        bpl -
        lda amrlo, x
        sta zd
        lda amrhi, x
        sta zd + 1
        lda acolor
        ldy #39
-       sta (zd), y
        dey
        bpl -
        jmp bgrowp              ; (the papers kept: bgansi.asm)

; aclear: the whole screen empty
aclear  jsr sbsnap              ; (the screen to the scrollback)
        lda #0
        tax
-       !for i, 0, 31 {
        sta ABMP + i * 256, x
        }
        inx
        bne -
        lda acolor
-       !for i, 0, 3 {
        sta AMAT + i * 256, x
        }
        inx
        bne -
        inc sdirty              ; (some of the side bars' sprites are past
        jmp bgclr               ; the bitmap: drawn again) (the papers too)

; aerase: columns X to Y (both in) of the cursor's row, spaces
aerase  stx aex
        sty aey
        lda acol
        pha
        lda aex
        sta acol
-       lda #' '
        jsr acell
        lda acol
        cmp aey
        bcs +
        inc acol
        jmp -
+       pla
        sta acol
        rts

; ------------------------------------------------------------------ the cursor
; an underline on the cell's last pixel row, drawn while waiting for the
; board, taken away before anything is drawn
; (the C64 terminal's cursor is the same idea: a steady reversed block,
; not the KERNAL's blinking one)
ashow   lda curon            ; off unless CONFIG turns it on (later)
        beq +
        lda acur
        bne +
        jsr rwcov               ; (its row under a bar: not now)
        bcs +
        lda amode
        beq cshow64
        lda acurv
        beq +
        inc acur
        jmp acxor
+       rts
cshow64 ldy $d3
        cpy #40
        bcs +
        lda ($d1), y
        sta cunder
        eor #$80
        sta ($d1), y
        lda ($f3), y
        sta cundc
        lda $0286
        sta ($f3), y
        inc acur
+       rts
ahide   lda acur
        beq +
        lda #0
        sta acur
        lda amode
        beq chide64
        jmp acxor
+       rts
chide64 ldy $d3
        lda cunder
        sta ($d1), y
        lda cundc
        sta ($f3), y
        rts
curon   !byte 0                 ; the terminal's cursor: 0 off, 1 on
cunder  !byte 0
cundc   !byte 0
acxor   jsr abptr
        lda acol
        lsr
        lda #$f0
        bcc +
        lda #$0f
+       ldy #7
        eor (ab), y
        sta (ab), y
        rts

; ------------------------------------------------------------------ ANSI
; ansiout: a byte from the board. ESC [ params final: the commands of
; ANSI.SYS and ANSI BBSs: cursor moves (A B C D H f s u), erasing (J K),
; colors (m), the cursor's position asked for (6n), the cursor hidden
; and shown (?25l, ?25h). Other bytes below 32 are CP437 characters.
ansiout ldx vyp                 ; (VT52: ESC Y's row and column)
        beq +
        ldx #VT_Y
        jmp vtcall
+       ldx ucset               ; a UTF-8 board: its characters first
        beq aauto
        jmp utf8
; aauto: a CP437 board that sends UTF-8 box lines or blocks after all (E2
; then 94, 95 or 96: "Gamma o" in CP437, which CP437 art doesn't use) is
; read as UTF-8 from there on, for this call
aauto   ldx apend
        bne +
        cmp #$e2
        bne anorm
        ldx astate
        bne anorm
        inc apend               ; held: what comes next decides
        rts
+       ldx #0
        stx apend
        cmp #$94
        bcc ++
        cmp #$97
        bcs ++
        ldx #1                  ; UTF-8
        stx ucset
        ldx #2                  ; E2's bits, and the last byte to come
        stx ucp
        stx uneed
        ldx #0
        stx ucp + 1
        stx ubig
        jmp utf8
++      pha                     ; CP437 after all: the E2, then this byte
        lda #$e2
        jsr anorm
        pla
        jmp ansiout
anorm   ldx astate
        bne aesc
+       cmp #$1b
        bne +
        lda #1
        sta astate
        rts
+       cmp #$20
        bcs ++
        cmp #$0d                ; CR
        bne +
acr     lda #0
        sta acol
        sta awrap
        rts
+       cmp #$0a                ; LF
        bne +
        lda #0
        sta awrap
        jmp alf
+       cmp #$08                ; backspace
        bne +
        lda #0
        sta awrap
        lda acol
        beq ++++
        dec acol
        rts
+       cmp #$09                ; tab: the next multiple of 8
        bne +
        lda acol
        and #$f8
        clc
        adc #8
        cmp #80
        bcc +++
        lda #79
+++     sta acol
        rts
+       tax                     ; NUL: nothing (UNIX sends a row of them
        beq ++++                ; to a VT102 as it clears the screen: time
        cmp #$07                ; for a real one to do it); bell
        beq ++++
        cmp #$0c                ; form feed: a new page
        bne ++
        jsr aclear
        lda #0
        sta arow
        beq acr
++      ldx vgfx                ; (VT102's line drawing)
        beq +
        ldx #VT_GFX
        jsr vtcall
+       jmp aput
++++    rts

aesc    cpx #5                  ; ANSI music: kept till Ctrl-N (music.asm)
        bne +
        jmp mcollect
+       cpx #3                  ; after ESC ( (3) or ESC ) (4): the character
        bcc +                   ; set it names; ESC ( 0, DEC's line drawing,
        ldy #0                  ; on a VT102 board (vt102.asm), B off
        sty astate
        cpx #4
        beq ++
        ldx vtmode
        beq ++
        cmp #'0'
        bne +++
        iny
+++     sty vgfx
++      rts
+       cpx #1
        bne acsi
        ldx #3
        cmp #'('
        beq +
        inx
        cmp #')'
        bne ++
+       stx astate
        rts
++      cmp #'['                ; ESC [ : a command follows
        bne +
        lda #2
        sta astate
        lda #0
        sta anp
        sta aseen
        sta apriv
        ldx #APMAX
-       sta apar, x
        dex
        bpl -
        rts
+       ldx #0                  ; ESC and anything else: ignored (VT102:
        stx astate              ; vt102.asm's ESC D, E, M, 7, 8, Z, c)
        ldx vtmode
        beq +
        ldx #VT_ESC
        jmp vtcall
+
        cmp #$1b
        bne +
        inc astate
+       rts

acsi    cmp #'0'
        bcc +
        cmp #'9' + 1
        bcs +
        sec                     ; a digit
        sbc #'0'
        sta atmp
        lda #1
        sta aseen
        ldx anp
        lda apar, x
        cmp #26
        bcc ++
        lda #255                ; (too big: kept at 255)
        sta apar, x
        rts
++      asl                     ; * 10
        sta atmp + 1
        asl
        asl
        clc
        adc atmp + 1
        adc atmp
        bcc ++
        lda #255
++      sta apar, x
        rts
+       cmp #';'
        bne +
        lda #1
        sta aseen
        lda anp
        cmp #APMAX
        bcs ++
        inc anp
++      rts
+       cmp #'?'                ; private (?25h and the like)
        bne +
        sta apriv
        rts
+       cmp #$1b                ; a new ESC: start again
        bne +
        lda #1
        sta astate
        rts
+       cmp #$40
        bcs +
        rts                     ; other bytes inside: ignored
+       ldx #0                  ; the final byte: the command
        stx astate
        stx awrap
        ldx aseen               ; how many numbers
        beq +
        ldx anp
        inx
+       stx acount
        ldx vtmode              ; (VT102: its commands first)
        beq +
        ldx #VT_CSI
        jsr vtcall
        bcc +
        rts
+       cmp #'m'
        bne +
        jmp asgr
+       cmp #'H'
        beq +
        cmp #'f'
        bne ++
+       jmp acup
++      cmp #'A'
        bne +
        jmp acuu
+       cmp #'B'
        bne +
        jmp acud
+       cmp #'C'
        bne +
        jmp acuf
+       cmp #'D'
        bne +
        jmp acub
+       cmp #'J'
        bne +
        ldx #VT_AED             ; (vt102.asm's: aed)
        jmp vtcall
+       cmp #'K'
        bne +
        ldx #VT_AEL             ; (vt102.asm's: ael)
        jmp vtcall
+       cmp #'s'
        bne +
        lda acol
        sta asavc
        lda arow
        sta asavr
        rts
+       cmp #'u'
        bne +
        lda asavc
        sta acol
        lda asavr
        sta arow
        rts
+       cmp #'n'
        bne +
        jmp adsr
+       cmp #'h'
        beq acurs
        cmp #'l'
        beq acurs
        cmp #'N'                ; ESC[N (BananaCom) and ESC[| (SyncTERM):
        beq +                   ; music. ESC[M too, without a number (with
        cmp #'|'                ; one it is "delete lines", not done here)
        beq +
        cmp #'M'
        bne ++
        ldx acount
        bne ++
+       jmp mstart
++      rts

; ?25h / ?25l: the cursor shown / hidden
acurs   ldx apriv
        beq +
        ldx apar
        cpx #25
        bne +
        ldx #1
        cmp #'h'
        beq ++
        dex
++      stx acurv
+       rts

; p1: the first number, at least 1
p1      lda apar
        bne +
        lda #1
+       rts

acup    lda apar                ; row ; column (from 1)
        beq +
        sec
        sbc #1
+       cmp #25
        bcc +
        lda #24
+       sta arow
        lda apar + 1
        beq +
        sec
        sbc #1
+       cmp #80
        bcc +
        lda #79
+       sta acol
        rts

acuu    jsr p1                  ; up
        sta atmp
        lda arow
        sec
        sbc atmp
        bcs +
        lda #0
+       sta arow
        rts

acud    jsr p1                  ; down
        clc
        adc arow
        bcs +
        cmp #25
        bcc ++
+       lda #24
++      sta arow
        rts

acuf    jsr p1                  ; right
        clc
        adc acol
        bcs +
        cmp #80
        bcc ++
+       lda #79
++      sta acol
        rts

acub    jsr p1                  ; left
        sta atmp
        lda acol
        sec
        sbc atmp
        bcs +
        lda #0
+       sta acol
        rts

asgr    lda acount
        bne +
        lda #1                  ; ESC[m: as ESC[0m
        sta acount
+       ldx #0
asgrn   stx asgi
        lda apar, x
        cmp #38                 ; 38;5;n / 48;5;n: 256 colors, 38;2;r;g;b
        beq +                   ; true color: as the nearest of the 16
        cmp #48
        beq +
        jmp asgr2
+       sta atmp                ; 38 ink / 48 paper
        lda apar + 1, x
        cmp #2
        bne +
        lda apar + 2, x         ; 2;r;g;b: into the 6 x 6 x 6 cube's
        jsr aq6                 ; 16-231 (each part 0-5), then as those
        sta atmp + 1
        asl                     ; r * 36
        asl
        asl
        adc atmp + 1            ; * 9
        asl
        asl                     ; * 36
        sta atmp + 1
        lda apar + 3, x
        jsr aq6
        sta atq
        asl
        adc atq                 ; g * 3
        asl                     ; * 6
        adc atmp + 1
        sta atmp + 1
        lda apar + 4, x
        jsr aq6
        adc atmp + 1
        adc #16
        inx
        inx
        inx
        inx
        jmp asg256
+       cmp #5
        beq +
        jmp asgnext
+       lda apar + 2, x         ; 5;n
        inx
        inx
asg256  stx asgi
        cmp #16                 ; 16-255: the nearest of the 16 (a256)
        bcc +
        tay
        lda a256 - 16, y
+       tay
        ldx atmp
        cpx #48
        beq +
        and #7
        sta afg                 ; ink: 8-15 bright
        tya
        lsr
        lsr
        lsr
        sta abold
        jmp asgnext
+       sta abg
        jmp asgnext
; aq6: a color part 0-255 as the cube's step 0-5 (carry clear after)
aq6     ldy #0
-       cmp aq6t, y
        bcc +
        iny
        cpy #5
        bne -
+       tya
        clc
        rts
aq6t    !byte 48, 115, 155, 195, 235
atq     !byte 0
asgr2   lda apar, x
        bne +
        lda #7                  ; 0: back to white on black
        sta afg
        lda #0
        sta abg
        sta abold
        sta ablk
        sta arev
        jmp asgnext
+       cmp #5                  ; 5, 6 blink: shown as iCE colors do, a
        beq ++                  ; bright paper (how ANSI art uses it)
        cmp #6
        bne +
++      lda #8
        sta ablk
        jmp asgnext
+       cmp #25
        bne +
        lda #0
        sta ablk
        jmp asgnext
+       cmp #100                ; 100-107: bright paper
        bcc +
        cmp #108
        bcs +
        sbc #91                 ; (carry clear: 100 -> 8)
        sta abg
        jmp asgnext
+       cmp #1
        bne +
        sta abold
        jmp asgnext
+       cmp #22
        bne +
        lda #0
        sta abold
        jmp asgnext
+       cmp #7
        bne +
        lda #1
        sta arev
        jmp asgnext
+       cmp #27
        bne +
        lda #0
        sta arev
        jmp asgnext
+       cmp #39
        bne +
        lda #7
        sta afg
        jmp asgnext
+       cmp #49
        bne +
        lda #0
        sta abg
        jmp asgnext
+       cmp #30
        bcc asgnext
        cmp #38
        bcs +
        sbc #29                 ; (carry clear: 30 -> 0)
        sta afg
        jmp asgnext
+       cmp #40
        bcc asgnext
        cmp #48
        bcs +
        sbc #39
        sta abg
        jmp asgnext
+       cmp #90                 ; 90-97: bright ink
        bcc asgnext
        cmp #98
        bcs asgnext
        sbc #89
        sta afg
        lda #1
        sta abold
asgnext ldx asgi
        inx
        cpx acount
        bcs +
        jmp asgrn
+       jmp asetcol

; 6n: the board asks where the cursor is: ESC [ row ; column R
adsr    lda apar
        cmp #6
        bne ++
        lda #$1b
        sta TXB
        lda #'['
        sta TXB + 1
        lda #2
        sta txn
        ldx arow
        inx
        txa
        jsr adec
        lda #';'
        ldx txn
        sta TXB, x
        inc txn
        ldx acol
        inx
        txa
        jsr adec
        lda #'R'
        ldx txn
        sta TXB, x
        inc txn
        jmp netsendb
++      rts

; adec: A (1-99) in decimal to TXB
adec    ldx #0
-       cmp #10
        bcc +
        sbc #10
        inx
        bne -
+       pha
        txa
        beq +
        ora #'0'
        ldx txn
        sta TXB, x
        inc txn
+       pla
        ora #'0'
        ldx txn
        sta TXB, x
        inc txn
        rts

; ------------------------------------------------------------------ UTF-8
; utf8: a byte from a UTF-8 board: 2- and 3-byte characters gathered and
; turned into CP437 (u8lat, u8box, u8more from tools/utf8tab.py); what
; CP437 hasn't got is ?. A finished character is drawn as it is: even one
; that is a CP437 symbol below 32 (a note, an arrow) isn't a control code
utf8    ldx uneed
        bne ucont
        cmp #$80                ; ASCII
        bcc ugo
        cmp #$c0                ; a stray continuation byte
        bcc uqm
        ldx #0
        stx ubig
        stx ucp + 1
        cmp #$e0
        bcs +
        and #$1f                ; 2 bytes
        sta ucp
        lda #1
        sta uneed
        rts
+       cmp #$f0
        bcs +
        and #$0f                ; 3 bytes
        sta ucp
        lda #2
        sta uneed
        rts
+       lda #1                  ; 4 bytes: past what CP437 has
        sta ubig
        lda #3
        sta uneed
        rts
ucont   cmp #$80                ; not a continuation: the character was
        bcc +                   ; cut short; this byte as it is
        cmp #$c0
        bcc ++
+       ldx #0
        stx uneed
ugo     jmp anorm
++      and #$3f
        sta ut
        ldx #6
-       asl ucp
        rol ucp + 1
        dex
        bne -
        lda ucp
        ora ut
        sta ucp
        dec uneed
        beq +
        rts
+       jsr umap
        jmp aput
uqm     lda #'?'
        jmp aput

; umap: the code point ucp -> its CP437 byte in A (? if none)
umap    lda ubig
        bne umq
        lda ucp + 1
        bne +
        lda ucp                 ; U+0080-U+00FF
        cmp #$a0
        bcc umq
        tax
        lda u8lat - $a0, x
        bne umok
        beq umq
+       cmp #$25                ; U+2500-U+259F
        bne +
        lda ucp
        cmp #$a0
        bcs +
        tax
        lda u8box, x
        bne umok
        beq umq
+       lda #<u8more            ; the others: a list
        sta fp
        lda #>u8more
        sta fp + 1
-       ldy #0
        lda (fp), y
        iny
        ora (fp), y
        beq umq                 ; (its end)
        dey
        lda (fp), y
        cmp ucp
        bne +
        iny
        lda (fp), y
        cmp ucp + 1
        bne +
        iny
        lda (fp), y
        rts
+       lda fp
        clc
        adc #3
        sta fp
        bcc -
        inc fp + 1
        bne -
umq     lda #'?'
umok    rts



; ------------------------------------------------------------------ the keyboard
; akey: a key in the ANSI terminal, sent as ASCII: letters typed unshifted
; are lowercase; RETURN is CR (a NUL after it, as telnet has it, was taken
; by some boards as the next line's first key); DEL is backspace;
; the cursor keys and HOME are ANSI's; <- is ESC
akey    tay
        bpl akey9
        cmp #$8d                ; F1 to F8 ($85-$8c), as a PC's (SyncTERM's):
        bcs akey9               ; ESC [ 1 n ~
        sbc #$84
        bcc akey9
        tax
        lda akfn, x
        ldy #0
        ldx vtmode
        beq akcs
        cmp #'5'                ; a VT102's F1 to F4: ESC O P to S (VT52's:
        bcs akcs                ; ESC P to S)
        adc #'P' - '1'
        ldx btype
        cpx #3
        beq +
        pha
        lda #'O'
        jsr aktx
        pla
+       jsr aktx
        bne aksnd
akcs    pha
        lda #'['
        jsr aktx
        lda #'1'
        jsr aktx
        pla
        jsr aktx
        lda #'~'
        jsr aktx
aksnd   lda #$1b
        sta TXB
        iny
        sty txn
        jmp netsendb
akey9   tya
        ldx #VT_AKEY            ; (vt102.asm's vakey: the KERNAL out)
        jmp vtcall
aktx    iny
        sta TXB, y
        rts
akfn    !raw "13582479"         ; (F1 F3 F5 F7 F2 F4 F6 F8: no 16)

; ------------------------------------------------------------------ state
amode   !byte 0                 ; 1: the session's board is ANSI (or C64 80)
p80     !byte 0                 ; 1: a C64 board in 80 columns (vt102.asm)
afcur   !byte 255               ; the font in AFL: 0 ANSI's, 1 C64 80's, and 2 more: CCGMS's

; afont: the font the session needs (p80) into AFL, and the VT area's
; code (VTKEEP) it needs, out of stu.ovl when they aren't there:
; part 5 C64 80's font, 6 ANSI's; part 7 VT102 and VT52's code, 8 C64 80's
; The font files have StrikeTerm's in the high nibbles and CCGMS's in the low
; ones (tools/ccgmsfont.py): 80 Column Font says which AFL gets
afont   lda cf80f
        asl
        ora p80
        cmp afcur
        beq +
        sta afcur
        lda p80
        eor #1
        clc
        adc #5
        ldx #>AFL
        ldy #0                  ; (all 8 pages)
        jsr ovpart
        ldx #>AFL
        stx af1 + 2
        stx af2 + 2
        ldy #0
af1     lda AFL, y
        ldx cf80f
        beq af2 - 2
        asl
        asl
        asl
        asl
        and #$f0
af2     sta AFL, y
        iny
        bne af1
        inc af2 + 2
        inc af1 + 2
        bpl af1                 ; (to $7fff)
+       lda p80
        clc
        adc #7
; vtimg: part A (7 or 8) at VTKEEP, if it isn't there
vtimg   cmp vtpart
        beq ovrts
        sta vtpart
        ldx #>VTKEEP
        ldy #$f0                ; (to $fff0: the vectors stay)
; ovpart: part A of stu.ovl (as start-up kept it in the REU) from
; its 6th byte straight to page X, Y the length's low byte ($800: 0;
; $7f0: $f0). Not through OVL: fetching there redraws ANSI's bands, whose
; sprites are there too. (No REU copy: what's there stays)
ovpart  stx REUC64 + 1
        sty REULEN
        ldx partreu
        beq ovrts
        tax
        lda #8
        cpy #0
        beq +
        lda #7
+       sta REULEN + 1
        lda #0
        sta REUC64
        sta REUADR + 2
        sta REUCTL
        lda #5
        sta REUADR
        lda #$80                ; (part w: $8000 + w * OVL's pages)
-       dex
        bmi +
        clc
        adc #>(OVLEND - OVL)
        bne -
+       sta REUADR + 1
        lda #$91
        sta REUCMD
ovrts   rts
vtpart  !byte $ff               ; the part at VTKEEP ($ff: none yet)
ucset   !byte 0                 ; 1: it sends UTF-8
vtmode  !byte 0                 ; 1: the session's board is VT102 or VT52
vyp     !byte 0                 ; VT52: ESC Y's bytes to come (vt102.asm)
vgfx    !byte 0                 ; 1: DEC's line drawing (ESC ( 0)

; vtcall: VT102's routine X (VT_*, vt102.asm, under the KERNAL) with A;
; A and the carry back. The KERNAL is out meanwhile
VT_ESC  = 0
VT_CSI  = 3
VT_LF   = 6
VT_KEY  = 9
VT_GFX  = 12
VT_RESET = 15
VT_AKEY = 18
VT_PET  = 21
VT_CLK  = 24
VT_Y    = 27
VT_AED  = 30
VT_AEL  = 33
; vtcall: VT area entry X with A, the KERNAL out and back;
; A and carry come back. Called from inside the VT area (a routine there
; calling one here that calls vtcall: the KERNAL already out), it goes
; straight there, so the outer call's way back isn't lost
vtcall  stx vtj + 1
        stx vtjn + 1
        pha
        lda $01
        cmp #$35
        bne +
        pla
vtjn    jmp VTKEEP
+       pla
        php
        sei
        pha
        lda $01
        sta vt01
        lda #$35
        sta $01
        cli                     ; interrupts let in, through irqfe: an
                                ; ESC[K takes 100 lines at 1 MHz, and the
                                ; frame's came so late the picture blinked
        pla
vtj     jsr VTKEEP
        sta vta
        lda #0
        rol
        sta vtcy
        lda vt01
        sta $01
        plp
        lsr vtcy
        lda vta
        rts
vt01    !byte 0
vta     !byte 0
vtcy    !byte 0
apend   !byte 0                 ; an E2 held, to see if UTF-8 follows
uneed   !byte 0                 ; continuation bytes still to come
ubig    !byte 0                 ; a 4-byte character (not in CP437)
ucp     !word 0                 ; the code point so far
ut      !byte 0
astate  !byte 0                 ; 0 text, 1 after ESC, 2 inside ESC [
acol    !byte 0
arow    !byte 0
awrap   !byte 0
afg     !byte 7
abg     !byte 0
abold   !byte 0
ablk    !byte 0                 ; 8 while blinking (iCE: bright paper)
arev    !byte 0
acolor  !byte $f0
amask   !byte 0
achr    !byte 0                 ; (acell: the character being drawn)
acur    !byte 0                 ; the cursor is drawn
acurv   !byte 1                 ; the cursor is wanted
asavc   !byte 0
asavr   !byte 0
anp     !byte 0
aseen   !byte 0
apriv   !byte 0
acount  !byte 0
asgi    !byte 0
aex     !byte 0
aey     !byte 0
atmp    !word 0
akx     !byte 0
APMAX   = 15                    ; numbers in one command: 16 (two true
apar    !fill APMAX + 1, 0      ; colors and more fit)

abrlo   !for r, 0, 24 { !byte <(ABMP + r * 320) }
abrhi   !for r, 0, 24 { !byte >(ABMP + r * 320) }
amrlo   !for r, 0, 24 { !byte <(AMAT + r * 40) }
amrhi   !for r, 0, 24 { !byte >(AMAT + r * 40) }

!if NOCHECK = 1 {
; ftest: (VICE test build) 40 numbered lines, to scroll
ftest
        lda #40
        sta tln
-       lda tln
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        lda #'L'
        jsr ansiout
        lda #'i'
        jsr ansiout
        lda #'n'
        jsr ansiout
        lda #'e'
        jsr ansiout
        lda #' '
        jsr ansiout
        ldx #0
--      lda numtxt, x
        beq ++
        stx tlx
        jsr ansiout
        ldx tlx
        inx
        bne --
++      lda #$0d
        jsr ansiout
        lda #$0a
        jsr ansiout
        dec tln
        bne -
        lda #3                  ; (and 600 bytes to the call's bytes)
        sta tln
-       lda #<fakeans
        ldy #>fakeans
        ldx #200
        jsr rawadd
        dec tln
        bne -
        rts
tln     !byte 0
tlx     !byte 0
}
