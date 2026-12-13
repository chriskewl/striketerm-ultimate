; StrikeTerm Ultimate - the status bar, and watching for the C64U's turbo
; by Chris Kewl
;
; The status bar is at the very bottom of the frame, in the border: the
; bottom border is kept open (24 rows at line 249, 25 again at line 10),
; the bar's color is the border and background from line 269, and its text
; is 8 sprites (6 on the left: the state and the board; 2 on the right: the
; time), in the bar's own proportional font (barfont.asm, 9 rows). The
; video chip draws it: steady, every pixel even, on any C64 (both views).
; The text is drawn into the sprites outside the interrupt: GETIN (which
; every screen calls while it waits for keys) does it when it changed.
;
; (Painting the border pixel by pixel with the turbo CPU, tried in 0.3's
; first builds and src/test/bordertest.asm, gave text whose columns came
; out uneven: the video chip takes memory turns at the same places in every
; line. It stays the plan for ANSI's per-character backgrounds: 4-pixel
; blocks, where a cycle either way doesn't show.)

sz      = $18                   ; zero page: the bar's drawing
sp2     = $1a                   ; (a glyph)
sd3     = $1c                   ; the sprite data being written (bank 3,
sd2     = $1e                   ; bank 2)
SPR3    = $c400                 ; sprite data, VIC bank 3 (menus, C64)
SPR2    = $8400                 ; and bank 2 (ANSI): 8 x 64 bytes each
SPRP    = (SPR3 & $3fff) / 64   ; the sprites' pointer values ($10-$17)
SBROWS  = 9                     ; the bar's text rows
IROW    = 12                    ; the info line: rows 12-20 of the same
                                ; sprites, shown in the top border
SYI     = 23                    ; its sprite y: its rows on lines 36-44;
                                ; rows 0-8 (the bar's) on 24-32, in black
ITOP    = 34                    ; the line its color goes on
IEND    = 46                    ; under it: the sprites done
SBLINE  = 262                   ; the bar's first raster line (after
                                ; ANSI's last background band, 261)
SBEND   = 274                   ; the line under it
STEXT   = 264                   ; its text (9 lines)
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
sbar    lda cfbar               ; CONFIG: no bar (the clock still runs)
        beq +
        lda #0
        sta $d015
        jmp stick
+       lda $d011               ; 24 rows: the bottom border doesn't close
        and #$77
        sta $d011
        jsr bgbar               ; (ANSI's background sprites: done first)
        ldx #14                 ; the bar's y and color (the info line
        lda #SY                 ; moved them to the top)
-       sta $d001, x
        dex
        dex
        bpl -
        lda sfg
        ldx #7
-       sta $d027, x
        dex
        bpl -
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
        lda $d021
        sta sv21
-       lda $d011               ; line 268: past 255, then its low byte
        bpl -
        lda $d012
        cmp #<SBLINE
        bcc -
        lda sbg                 ; (the turbo set but not running yet,
        ldx ok_turbo            ; the first seconds: no band color, it
        beq +                   ; would shimmer at 1 MHz; the text only)
        ldx cview
        bne +
        lda #BLACK
+       sta $d020
        sta $d021
        lda $d011               ; text mode for the open border (a bitmap's
        and #$5f                ; idle color is black); bit 7 clear: read
        sta $d011               ; past line 255 it's the raster's, written
                                ; it would move the next interrupt
-       lda $d012               ; line 274: under the bar, the colors back;
        cmp #<SBEND             ; the sprites black (turning them off
        bcc -                   ; doesn't stop rows already started: the
        lda #BLACK              ; info line's rows 12-20 would show)
        sta $d020
        ldx #7
-       sta $d027, x
        dex
        bpl -
        lda sv21
        sta $d021
-       lda $d012               ; line 286: the sprites done (21 rows from
        cmp #<(STEXT + 22)      ; 264); then up to the top border for the
        bcc -                   ; info line, the next frame's lines 36-44
        ldx #14
-       lda #SYI
        sta $d001, x
        dex
        dex
        bpl -
        rts

; itop: the info line's interrupt (line 34): its color on, then under it
; (line 46) the sprites off, for ANSI's backgrounds or nothing
itop    lda #LGREY               ; (not mid grey: the PC palette makes it cyan)
        ldx #7
-       sta $d027, x
        dex
        bpl -
-       lda $d012
        cmp #IEND
        bcc -
        lda #0
        sta $d015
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
        inc idirty              ; (a new call: its host on the info line)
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
        inc idirty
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

; GETIN: the KERNAL's, after the status bar's text is drawn if it changed
; (every screen waits for keys here, so the bar follows within a moment;
; drawing at 1 MHz takes a few hundredths of a second: not in the
; interrupt)
GETIN   lda idirty
        beq +
        jsr ibuild
+       lda sdirty
        beq +
        jsr sbuild
+       jmp $ffe4

; sbuild: the bar's text and colors; left (136 pixels), right (48, the
; time, flush right)
;   a call open: "Online   Cottonwood BBS"        "00:12:34"  (green)
;                "Offline  Cottonwood BBS"        "00:12:34"  (red)
;   none:        "StrikeTerm Ultimate v0.4"     "Chris Kewl"  (grey)
sbuild  lda #0
        sta sdirty
        tax                     ; the pixels cleared (216: past 127, so
-       sta sbuf, x             ; counted up)
        inx
        cpx #SBROWS * 24 + 1
        bne -
        lda haveterm
        ora online
        bne +
        lda #DGREY
        sta sbg2
        lda #LGREY
        sta sfg
        lda #<t_sbidle
        ldy #>t_sbidle
        jsr sbleft
        lda #<t_sbby
        ldy #>t_sbby
        jsr sbright
        jmp sdraw
+       lda #WHITE
        sta sfg
        lda online
        beq +
        lda #GREEN
        sta sbg2
        lda #<t_sbon
        ldy #>t_sbon
        jmp ++
+       lda #RED
        sta sbg2
        lda #<t_sboff
        ldy #>t_sboff
++      jsr sbleft              ; the state, then the board from 38
        lda #38
        sta sx
        lda #<bname
        ldy #>bname
        jsr sbtext
        lda shr                 ; hh:mm:ss, flush right
        ldx #0
        jsr stwo
        lda #':'
        sta stime + 2
        lda smin
        ldx #3
        jsr stwo
        lda #':'
        sta stime + 5
        lda ssec
        ldx #6
        jsr stwo
        lda #<stime
        ldy #>stime
        jsr sbright
        jmp sdraw

; ibuild: the info line (the top border): the host and port on the
; left; on the right the baud rate when CONFIG slows it, else the type.
; Nothing when there's no call
ibuild  lda #0
        sta idirty
        tax
-       sta sbuf, x
        inx
        cpx #SBROWS * 24 + 1
        bne -
        lda haveterm
        ora online
        beq ++
        ldx #0                  ; "host:port" at IBUF
-       lda bhost, x
        beq +
        sta IBUF, x
        inx
        cpx #63
        bne -
+       lda #':'
        sta IBUF, x
        inx
        stx ix
        lda port
        sta num
        lda port + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr numstr
        ldx ix
        ldy #0
-       lda numtxt, y
        sta IBUF, x
        beq +
        inx
        iny
        bne -
+       lda #<IBUF
        ldy #>IBUF
        jsr sbleft
        ldx cfspd               ; right: the baud rate, or the type
        beq +
        lda cwspdlo, x
        ldy cwspdhi, x
        jsr sbright
        jmp ++
+       ldx btype
        beq +
        lda #1
        clc
        adc bcset
        tax
+       lda itypelo, x
        ldy itypehi, x
        jsr sbright
++      jmp sdrawi
ix      !byte 0
IBUF    = $0334                 ; (the cassette buffer: free)
itypelo !byte <t_ic64, <t_iansi, <t_iutf
itypehi !byte >t_ic64, >t_iansi, >t_iutf
t_ic64  !raw "C64 40", 0
t_iansi !raw "ANSI 80", 0
t_iutf  !raw "UTF-8 80", 0
idirty  !byte 1

; sdraw: sbuf (24 bytes a row, 9 rows) -> both copies of the sprite data
; (sprite s: bytes s * 3 .. s * 3 + 2 of each row): the bar's rows 0-8;
; sdrawi: the info line's, 12-20
sdraw   lda sbg2                ; (the interrupt paints the bar this color)
        sta sbg
        lda #0
        beq +
sdrawi  lda #IROW * 3
+       sta sdy0
        clc
        adc #SBROWS * 3
        sta sdy1
        lda #0
        sta ss
--      lda ss                  ; sprite ss: sd3 / sd2 = its data
        lsr
        lsr
        sta sd3 + 1
        lda ss
        and #3
        asl
        asl
        asl
        asl
        asl
        asl
        sta sd3
        sta sd2
        lda sd3 + 1
        clc
        adc #>SPR3
        sta sd3 + 1
        sec
        sbc #(SPR3 - SPR2) >> 8 ; (bank 2's copy: $4000 lower)
        sta sd2 + 1
        lda ss                  ; its bytes in sbuf: from ss * 3
        asl
        adc ss
        tax
        ldy sdy0
-       lda sbuf, x
        sta (sd3), y
        sta (sd2), y
        iny
        lda sbuf + 1, x
        sta (sd3), y
        sta (sd2), y
        iny
        lda sbuf + 2, x
        sta (sd3), y
        sta (sd2), y
        iny
        txa
        clc
        adc #24
        tax
        cpy sdy1
        bne -
        inc ss
        lda ss
        cmp #8
        bne --
        rts
sdy0    !byte 0
sdy1    !byte 0

; sbleft: the text at A/Y from the left edge (2), up to the 136th pixel
sbleft  ldx #2
        stx sx
; sbtext: the text at A/Y from pixel sx, up to sxmax
sbtext  sta sz
        sty sz + 1
        lda #136
        sta sxmax
-       ldy #0
        lda (sz), y
        beq +
        jsr sbchar
        bcs +                   ; (no room)
        inc sz
        bne -
        inc sz + 1
        bne -
+       rts

; sbright: the text at A/Y flush right (ending at pixel 190)
sbright sta sz
        sty sz + 1
        lda #0                  ; its width: the glyphs and gaps
        sta sx
        ldy #0
-       lda (sz), y
        beq +
        jsr glyph
        ldx #0
        lda (sp2, x)
        sec                     ; + 1 gap
        adc sx
        sta sx
        iny
        bne -
+       lda #191                ; from 191 - width + 1 (the last gap)
        sec
        sbc sx
        clc
        adc #1
        sta sx
        lda #192
        sta sxmax
-       ldy #0
        lda (sz), y
        beq +
        jsr sbchar
        inc sz
        bne -
        inc sz + 1
        bne -
+       rts

; glyph: sp2 = the bar font's glyph for character A (? if none); Y kept
glyph   cmp #32
        bcc +
        cmp #127
        bcc ++
+       lda #'?'
++      sec
        sbc #32
        sta sp2                 ; * 10: * 8 + * 2
        lda #0
        sta sp2 + 1
        asl sp2
        rol sp2 + 1
        lda sp2
        sta gt
        lda sp2 + 1
        sta gt + 1
        asl sp2
        rol sp2 + 1
        asl sp2
        rol sp2 + 1
        lda sp2
        clc
        adc gt
        sta sp2
        lda sp2 + 1
        adc gt + 1
        sta sp2 + 1
        lda sp2
        clc
        adc #<barfont
        sta sp2
        lda sp2 + 1
        adc #>barfont
        sta sp2 + 1
        rts

; sbchar: character A at pixel sx; sx += its width + 1. Carry set if it
; doesn't fit before sxmax (nothing drawn)
sbchar  jsr glyph
        ldy #0
        lda (sp2), y            ; its width
        sta gw
        clc
        adc sx
        cmp sxmax
        bcc +
        beq +
        sec
        rts
+       lda sx                  ; its byte and bit
        lsr
        lsr
        lsr
        sta gb
        lda sx
        and #7
        sta gsh
        lda #0
        sta gr
-       ldy gr                  ; row gr
        iny
        lda (sp2), y
        beq ++                  ; (empty row)
        sta gt
        lda #0
        sta gt + 1
        ldx gsh
        beq +
---     lsr gt
        ror gt + 1
        dex
        bne ---
+       ldx gr                  ; into sbuf: row * 24 + byte
        lda sbrow, x
        clc
        adc gb
        tax
        lda sbuf, x
        ora gt
        sta sbuf, x
        lda sbuf + 1, x
        ora gt + 1
        sta sbuf + 1, x
++      inc gr
        lda gr
        cmp #SBROWS
        bne -
        lda sx                  ; on: width + 1
        sec
        adc gw
        sta sx
        clc
        rts
sbrow   !for r, 0, SBROWS - 1 { !byte r * 24 }

; stwo: A (0-99) as two digits into stime at X
stwo    ldy #$2f
        sec
-       iny
        sbc #10
        bcs -
        adc #$3a
        sta stime + 1, x
        tya
        sta stime, x
        rts

sbuf    !fill SBROWS * 24 + 1, 0
stime   !raw "00:00:00", 0
sx      !byte 0
sxmax   !byte 0
gw      !byte 0
gb      !byte 0
gsh     !byte 0
gr      !byte 0
gt      !word 0
ss      !byte 0
sbg2    !byte DGREY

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

t_sbon  !raw "Online", 0
t_sboff !raw "Offline", 0
t_sbidle !raw "StrikeTerm Ultimate v0.4", 0

!source "barfont.asm"
t_sbby  !raw "Chris Kewl", 0
