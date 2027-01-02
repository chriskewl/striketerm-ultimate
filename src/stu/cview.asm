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

SPR3    = $c400                 ; sprite data, VIC bank 3 (menus, C64)
SPR2    = $8400                 ; and bank 2 (ANSI): 8 x 64 bytes each
SPRP    = (SPR3 & $3fff) / 64   ; the sprites' pointer values ($10-$17)
SPB3    = $d400                 ; without the turbo the bar's own (sdraw.asm)
SPB2    = $8600
SPB3P   = (SPB3 & $3fff) / 64
SPB2P   = (SPB2 & $3fff) / 64
SBROWS  = 9                     ; the font's rows
SBR     = 11                    ; sbuf's rows (the info line's 11; the
                                ; bar's 10: highlights 0-8, text 1-9)
IROW    = 10                    ; the info line: rows 10-20 of the same
                                ; sprites (highlights 10-20, text 12-20),
                                ; shown in the top border
SYI     = 16                    ; its sprite y: on the C64U its rows on
                                ; lines 28-38, 12 above the picture (as
                                ; the bar's band is 12 under it); the
                                ; bar's rows 0-8 above, in black
ITOP    = 27                    ; the line its colors go on (row 9, empty)
IEND    = 40                    ; under it: the sprites done
SBLINE  = 264                   ; the bar: 9 lines, its sprites' rows 0-8
SBEND   = 273                   ; (after ANSI's last background band, 260),
                                ; the line under it (PAL; NTSC: 261 to 6,
                                ; its frame's last 9 lines, under 7: sbntsc)
SY      = SBLINE - 1 - 256      ; sprite Y (a sprite shows from the line
                                ; after its Y; row 0, a highlight's top, one
                                ; line above the text) (the video chip
                                ; compares the line's low 8 bits)
NTSCUP  = 12                    ; NTSC: the info line this many lines lower:
                                ; its text on lines 42-50, under the NTSC
                                ; VIC-II's vertical blanking (13-40), so
                                ; composite and S-Video show it too (the
                                ; C64U's HDMI shows from line 30)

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
        jsr sbpos
        lda #$ff
        sta $d015
        lda #1
        sta sdirty
        rts
; sbpos: the sprites where the bar has them (bx, bxh), at its y
sbpos   ldx #7
-       txa
        asl
        tay
        lda sbnow, x
        sta $d000, y
sbsy    lda #SY
        sta $d001, y
        lda sbnow + 9, x
        sta $d027, x
        dex
        bpl -
        lda sbnow + 8
        sta $d010
        rts
; sbnow: the places and colors showing (bx, bxh, sbcol: the next ones, theirs
; once their text is drawn: sdraw)
sbnow   !fill 17, 0
sbhid   !byte $ff               ; the bar's sprites: 0 while they change places
; left: 6 sprites from x 32; right: 2 ending at 336 (the open border shows
; sprites between x 24 and 343)
sbx     !byte 32, 56, 80, 104, 128, 152, <288, <312   ; (the last two: 256+)
; where each bar's sprites are and their colors (set by sbuild / ibuild)
bx      !byte 32, 56, 80, 104, 128, 152, <288, <312
bxh     !byte $c0
sbcol    !fill 8, LGREY
tx      !byte 32, 56, 80, 104, 216, 248, <288, <312
txh     !byte $c0
tcol    !fill 8, LGREY

; sbar (the raster interrupt, line 249; 240 after ANSI's backgrounds): the
; border opened; the sprite pointers (ANSI's screen clears its own); the
; text rebuilt if it changed; at the band's line, the bar's color
sbar    lda bmode               ; no bar there (the clock still runs)
        beq +
        lda #0
        sta sbset
        sta $d015
        sta bgused
        jmp stick
+       lda bgused              ; ANSI's backgrounds: their stretch down off
        beq +                   ; as line 242 starts (its last row is one
        lda #242                ; color a character), so they end with the
        ldx #0                  ; text, at 250. Near cycle 15 of a line it
        jsr wl9                 ; would go wrong, 243 is too late
        lda #0
        sta $d017
        lda #249
        ldx #0
        jsr wl9
+       lda $d011               ; 24 rows: the bottom border doesn't close
        and #$77
        sta $d011
        lda sbset               ; (set up ahead: 1 MHz)
        bne sbs1
        lda bgused              ; (ANSI's background sprites: done first)
        beq +
        lda #0
        sta bgused
        lda #251
        ldx #0
        jsr wl9
+       jsr sbsetup
sbs1    lda #0
        sta sbset
        jmp sbgo
; sbpre (the raster interrupt, the info line done): without the turbo the
; bar's set-up takes 10 lines, too long at the picture's end; its sprites
; are idle until then, so it's done here
sbpre   lda cview
        ora bmode
        bne sbpr
        inc sbset
sbsetup lda #0                  ; (always: ANSI's backgrounds may have been
        sta $d01c               ; on under other bars the frame before)
        sta $d01d
        sta $d017
        sta $d01b
        jsr sbpos               ; the bar's places, y and colors (the info
        lda sbhid               ; line moved them to the top): the sprites on
        sta $d015
        ldx #7
        lda sbsep               ; its own sprites, or the info line's
        beq sbptr
        lda #SPB3P - SPRP
        ldy #SPB2P - SPRP
        bne sbptr2
sbpr    rts
; sbptr: the pointers: the sprites both bars share; sbptr2: from there on
; (A bank 3's, Y bank 2's)
sbptr   ldx #7
        lda #0
        tay
sbptr2  sta sbpt3 + 1
        sty sbpt2 + 1
-       txa
        clc
        adc #SPRP
        tay
        clc
sbpt3   adc #0
        sta $c3f8, x            ; (bank 3's screen, $c000)
        lda x2off               ; (not during a transfer: its code is there)
        bne sbp2
        tya
        clc
sbpt2   adc #0
        sta $83f8, x            ; (bank 2's, ANSI's colors, $8000)
sbp2    dex
        bpl -
        rts
sbsep   !byte 0                 ; 1 or 2: the bar's sprites are its own
sbset   !byte 0                 ; 1: set up ahead
sbgo    lda $d021
        sta sv21
        lda sbl1                ; the band's first line
        ldx sbl1h
        jsr wl9
        lda sbg                 ; (without the turbo no band color, it can't
        ldx cview               ; be timed and shimmers: the text only, as
        bne +                   ; in a call)
        lda #BLACK
+       sta $d020
        sta $d021
        sta sband
        lda $d011               ; text mode for the open border (a bitmap's
        and #$5f                ; idle color is black); bit 7 clear: read
        sta uopn                ; (mnout's too, from here on)
        sta $d011               ; past line 255 it's the raster's, written
                                ; it would move the next interrupt
        lda sbl1h               ; (past 255, where the band ends, first)
        bne +
-       lda $d011
        bpl -
+       jsr stick               ; (now: at 1 MHz it'd be late before None,
                                ; and past NTSC's last line before that)
        lda $02a6               ; NTSC: the band runs on past the frame's
        bne +                   ; end
-       lda $d011
        bmi -
+
-       lda $d012               ; under the band: the colors back, the
sbl2    cmp #<SBEND             ; sprites black (the rows under: the info
        bcc -                   ; line's, unseen)
        lda #BLACK
        sta $d020
        ldx sbsep               ; (its own have nothing there: the info
        beq +                   ; line's colors now, no line to meet later)
        ldx #7
-       lda tcol, x
        sta $d027, x
        dex
        bpl -
        bmi ++
+       !for i, 0, 7 {
        sta $d027 + i
        }
++
        lda sv21
        sta $d021
        lda $02a6               ; NTSC: past its last shown line already
        beq +
-       lda $d012               ; PAL: the sprites done
sbl3    cmp #<(SBLINE + 21)
        bcc -
+       ldx #7                  ; then up to the top border for the info
-       txa                     ; line, the next frame's
        asl
        tay
        lda tx, x
        sta $d000, y
sbsyi   lda #SYI
        sta $d001, y
        dex
        bpl -
        lda txh
        sta $d010
        lda sbsep
        beq +
        jmp sbptr
+       rts
sbl1    !byte <SBLINE
sbl1h   !byte 1

; itop: the info line's interrupt: its color on, then under it the sprites
; off, for ANSI's backgrounds or nothing
itop    lda sbsep
        bne itop2
-       lda $d012               ; (called a few lines early: the colors
sbit    cmp #ITOP               ; go on at the start of its first line)
        bcc -
        !for i, 0, 7 {
        lda tcol + i
        sta $d027 + i
        }
itop2   lda $d012
sbie    cmp #IEND
        bcc itop2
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
        ldx bmode               ; uopn: what opens the bottom border, if
        bne +                   ; there's a bar in it; else as it is
        ldx svon
        bne +
        and #$f7
+       sta uopn
        rts
uopn    !byte $1b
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
        lda #$4c                ; an interrupt with the KERNAL out: irqfe
        sta irqj                ; (bars.asm), by a jump in zero page, as the
        lda #<irqfe             ; vector's high byte is the open border's
        sta irqj + 1            ; idle byte: 0, or it shows as lines
        lda #>irqfe
        sta irqj + 2
        lda #irqj
        sta $fffe
        lda #0
        sta $ffff
        rts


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
        inc sdirty              ; (the bar's sprites: sdraw)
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
        inc idirty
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
        inc tickf               ; (the time: on the side bars, the rows,
        ldx bmode               ; or the info line)
        bne +++
        lda idirty              ; ($80: only the time)
        ora #$80
        sta idirty
+++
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
GETINT  lda #1                  ; GETIN for a text box: the up arrow types there
        !byte $2c
GETIN   lda #0
        sta gitx
        jsr clkpoll             ; (the clock and the network: clock.asm)
        jsr bmcalc              ; (the bars that can be shown now)
        lda bmode
        beq gibar
        lda bmsd
        beq +                   ; (the rows: rwsync draws them)
        jsr sdgo
        jmp +
gibar   lda idirty
        beq *+5
        jsr ibuild
        lda sdirty
        beq +
        jsr sbuild
+       jsr svcheck             ; (the screen saver: saver.asm)
        jsr $ffe4
        beq +
        pha                     ; a key: idle from 0 again
        jsr svreset
        pla
        tax
        eor #$5e                ; the up arrow: the screen saver now, on any
        ora interm              ; screen but the board's own (it types there)
gitx    = * + 1
        ora #0
        bne ++
        jsr saver
        ldx #0
++      txa
+       rts

; sbuild: the bar's text and colors; left (136 pixels), right (48, the
; time, flush right)
;   a call open: "Online   Cottonwood BBS"        "00:12:34"  (green)
;                "Offline  Cottonwood BBS"        "00:12:34"  (red)
;   none:        "StrikeTerm Ultimate v0.4"     "Chris Kewl"  (grey)
sbuild  lda #0
        sta sdirty
        lda #1                  ; (text on rows 1-9, highlights 0-8)
        sta srow0
        lda #9
        sta chiph
        jsr sbclr
        lda #DGREY              ; the bar's color: dark grey, but none
        ldx interm              ; on the board's screen (its keys on
        beq +                   ; black, like the info line)
        lda #BLACK
+       sta sbg2
        lda interm              ; (the board's screen showing)
        bne skeys
        ldx #7                  ; StrikeTerm's screens: the network on the
-       lda sbx2, x             ; left (sprites 0-3), the date and time on
        sta bx, x               ; the right (4-7), in grey
        lda #LGREY
        sta sbcol, x
        dex
        bpl -
        lda #$e0
        sta bxh
        lda #2
        sta sx
        lda #96
        sta sxmax
sbnet   lda nnet
        beq +
        lda #<t_sbip            ; "IP: a.b.c.d"
        ldy #>t_sbip
        jsr stxt
        jsr ipstr
        lda #96
        sta sxmax
        lda #<(ipbuf + 9)       ; (past "Network: ")
        ldy #>(ipbuf + 9)
        jsr stxt
        jmp ++
+
sbnoc   lda #LRED               ; "No network", in red (drv.asm: the drive)
        sta sbcol
        sta sbcol + 1
        sta sbcol + 2
        sta sbcol + 3
        lda #<t_sbnonet
        ldy #>t_sbnonet
        jsr stxt
++      lda clkok
        beq +
        lda #<ctxt
        ldy #>ctxt
        jsr sbright
+       jmp sdraw
sbx2    !byte 32, 56, 80, 104, 240, <264, <288, <312
t_sbip  !raw "IP: ", 0
t_sbnonet !raw "No network", 0
skeys   ldx #7                  ; a call: its keys, in cyan
-       lda #CYAN
        sta sbcol, x
        dex
        bpl -
        ldx #<kback             ; looking back: F1 Up, F7 Down, HOME Top,
        ldy #>kback             ; C= F5 Back
        lda sbon
        bne +
        ldx #<konl              ; online: C= F1 Menu, F3 Files, F5 Scroll,
        ldy #>konl              ; F7 End
        lda online
        bne +
        ldx #<kofft              ; offline: C= F1 Menu, C= F5 Scroll, F8
        ldy #>kofft              ; Board list
+       stx kget + 1
        sty kget + 2
        ldy #0                  ; the sprites' places
-       jsr kget
        sta bx, y
        iny
        cpy #9
        bne -
        lda bx + 8
        sta bxh
--      jsr kget             ; then each key: x, its cap, its word
        cmp #$ff
        beq ++
        tax
        iny
        jsr kget
        sta kcap
        iny
        jsr kget
        sta kcap + 1
        iny
        jsr kget
        sta kword
        iny
        jsr kget
        sta kword + 1
        iny
        sty ky
        lda kcap
        ldy kcap + 1
        jsr chip
        lda sx
        clc
        adc #2
        sta sx
        lda #192
        sta sxmax
        lda kword
        ldy kword + 1
        jsr stxt
        ldy ky
        jmp --
++      jmp sdraw
kget    lda $ffff, y            ; (the key table's byte Y)
        rts
kcap    !word 0
kword   !word 0
ky      !byte 0
; sprite places (8, then their bits 8), then x, cap, word for each key
konl    !byte 32, 56, 121, 145, 204, 228, <297, <321, $c0
        !byte 0                 ; (each key in its 2 sprites: the gaps
        !word t_kf1, t_kmenu    ; between them even, 40 pixels from the
        !byte 48                ; band's ends either side, like the info
        !word t_kf3, t_kcapt    ; line)
        !byte 96
        !word t_kf5, t_kscroll
        !byte 144
        !word t_kf7, t_khang
        !byte $ff
kofft   !byte 32, 56, 155, 179, <281, <305, <329, 0, $70
        !byte 0
        !word t_kf1, t_kmenu
        !byte 48
        !word t_kf5, t_kscroll
        !byte 96
        !word t_kf8o, t_klist
        !byte $ff
kback   !byte 32, 56, 121, 145, 204, 228, <291, <315, $c0
        !byte 0                 ; (the same places)
        !word t_kf1o, t_bup
        !byte 48
        !word t_kf7o, t_kdown
        !byte 96
        !word t_khome, t_ktop
        !byte 144
        !word t_kf5, t_kback
        !byte $ff

; sbclr: sbuf empty
sbclr   lda #0
        tax
-       sta sbuf, x
        sta sbuf + SBR * 24 - 256, x
        inx
        bne -
        rts

; stxt: the text at A/Y from pixel sx, up to sxmax
stxt    sta sz
        sty sz + 1
        jmp sbtl

; swidth: sw = the width of the text at A/Y, with a gap after each glyph
swidth  sta sz
        sty sz + 1
        lda #0
        sta sw
        ldy #0
-       lda (sz), y
        beq +
        jsr glyph
        ldx #0
        lda (sp2, x)
        sec
        adc sw
        sta sw
        iny
        bne -
+       rts
sw      !byte 0

        !if (* & 255) > 190 | (* & 255) = 0 { !align 255, 1 }  ; (none at a page's start: barsu.asm)
t_kf1   !raw "C=F1", 0
t_kf3   !raw "C=F3", 0
t_kf5   !raw "C=F5", 0
t_kf7   !raw "C=F7", 0
t_kf8o  !raw "F8", 0
t_kf1o  !raw "F1", 0
t_kf7o  !raw "F7", 0
t_khome !raw "HOME", 0
t_bup   !raw "Up", 0
t_kdown !raw "Down", 0
t_ktop  !raw "Top", 0
t_kback !raw "Back", 0
t_kmenu !raw "Menu", 0
t_kcapt !raw "Files", 0
t_kscroll !raw "Scroll", 0
t_khang !raw "End", 0
t_klist !raw "Board list", 0

; ibuild: the info line (the top border): the board highlighted (green
; online, red offline), REC while capturing, the mode, the time online.
; Nothing when there's no call
ibuild  ldx idirty
        lda #0
        sta idirty
        cpx #$80
        bne iball
        jsr pfchk
        bne iball
        jmp PFAST + 9
iball
        ldx #1                  ; (as the bar's: 9 rows)
        ldy #9
        stx srow0
        sty chiph
        jsr sbclr
        lda haveterm
        ora online
        bne +
        jmp sdrawi
+       ldx #LGREEN             ; the board: sprites 0-3
        lda online
        bne +
        ldx #LRED
+       stx tcol
        stx tcol + 1
        stx tcol + 2
        stx tcol + 3
        jsr isroom              ; (with its speed after it, if it fits)
        ldx #0
        lda #<bname
        ldy #>bname
        jsr chip
        lda isw
        beq +
        lda cx1                 ; the speed: in sprite 4 too, when it's free
        clc
        adc #4
        sta sx
        lda ism
        sta sxmax
        lda #<ispd
        ldy #>ispd
        jsr stxt
+
        ldx #7                  ; the places: normal, or looking back
        lda sbon
        beq +
        ldx #15
+       ldy #4
-       lda itxs, x
        sta tx, y
        iny
        dex
        cpy #8
        bne -
        lda sbon
        beq +
        lda #$e0
        sta txh
        jmp iscroll
+       lda #$c0
        sta txh
        lda #LRED               ; REC: sprite 4
        sta tcol + 4
        lda capt
        beq isp4
        ldx #99
        lda #<t_rec
        ldy #>t_rec
        jsr chip
        jmp +
isp4    lda #128                ; (not capturing: it follows the name's)
        sta tx + 4
        lda tcol
        sta tcol + 4
+       jsr imode               ; the mode: sprite 5
        lda imcol, x
        sta tcol + 5
        lda imx, x
        sta cxx
        lda itypelo, x
        ldy itypehi, x
        ldx cxx
        jsr chip
        lda #LGREY              ; the time: sprites 6-7, flush right
        sta tcol + 6
        sta tcol + 7
        jsr mktime
        lda #<stime
        ldy #>stime
        jsr sbright
        jmp sdrawi
; isroom: cmax, the name's room, isw the speed's width (0: no room for it),
; ism where it ends: 120 pixels, or 96 with REC or SCROLL there. " bps" goes
; first, then (with no REC) the name's end
isroom  lda #96
        sta cmax
        sta ism
        lda #0
        sta isw
        lda ispd
        beq isr9
        lda capt
        ora sbon
        bne +
        lda #120
        sta ism
+       ldx ispn
        lda #' '
        sta ispd, x
        jsr isfit
        bcc isr9
        ldx ispn
        lda #0
        sta ispd, x
        jsr isfit
        bcc isr9
        lda ism
        cmp #120
        beq +
        lda #0
        sta isw
        rts
+       sec
        sbc #4
        sbc isw
        cmp cmax
        bcs isr9
        sta cmax
isr9    rts
isfit   lda #<ispd              ; carry clear: the name and it fit in ism
        ldy #>ispd
        jsr swidth
        lda sw
        sta isw
        lda #<bname
        ldy #>bname
        jsr swidth
        lda sw
        clc
        adc isw
        bcs +
        adc #6
        bcs +
        cmp ism
+       rts
isw     !byte 0
ism     !byte 0
ispn    !byte 0
ispd    !fill 10, 0
; iscroll: looking back: sprites 4-7 one yellow highlight, flush right,
; "SCROLL: BACK n" (REC, the mode and the time come back with the screen)
iscroll lda #YELLOW
        sta tcol + 4
        sta tcol + 5
        sta tcol + 6
        sta tcol + 7
        lda sback
        sta num
        lda sback + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr numstr
        ldx #12
-       lda t_back2, x
        sta IBUF, x
        dex
        bpl -
        ldx #0
-       lda numtxt, x
        sta IBUF + 13, x
        beq +
        inx
        bne -
+       lda #<IBUF
        ldy #>IBUF
        jsr swidth
        lda #192 - 3            ; flush right: 191 its last column
        sec
        sbc sw
        tax
        lda #<IBUF
        ldy #>IBUF
        jsr chip
        jmp sdrawi
; tx for sprites 4-7, read backwards: normal (216, 248, 288, 312), and
; looking back (240, 264, 288, 312: together, for the one highlight)
itxs    !byte 0, 0, 0, 0, <312, <288, 248, 216
        !byte 0, 0, 0, 0, <312, <288, <264, 240
itypelo !byte <t_ipet, <t_iansi, <t_iutf
itypehi !byte >t_ipet, >t_iansi, >t_iutf
imcol   !byte LBLUE, CYAN, LGREEN
imx     !byte 123, 122, 121     ; (centred in sprite 5, 120-143)
t_ipet  !raw "PET", 0
t_iansi !raw "ANSI", 0
t_iutf  !raw "UTF8", 0
t_rec   !raw "REC", 0
t_back2 !raw "SCROLL: BACK "
IBUF    = $0334                 ; (the cassette buffer: free)
idirty  !byte 1
interm  !byte 0                 ; 1: the board's screen is showing

srlo    !for r, 0, SBR - 1 { !byte <(sbuf + r * 24) }
srhi    !for r, 0, SBR - 1 { !byte >(sbuf + r * 24) }
sdy0    !byte 0
sdy1    !byte 0
sband   !byte 0

; sbleft: the text at A/Y from the left edge (2), up to the 136th pixel
sbleft  ldx #2
        stx sx
; sbtext: the text at A/Y from pixel sx, up to sxmax
sbtext  sta sz
        sty sz + 1
        lda #136
        sta sxmax
sbtl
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
+       lda gr                  ; into sbuf row gr + srow0, its byte
        clc
        adc srow0
        tax
        lda srlo, x
        clc
        adc gb
        sta sd3
        lda srhi, x
        adc #0
        sta sd3 + 1
        ldy #0                  ; (eor: cut out of a highlight, drawn on
        lda (sd3), y            ; anything else)
        eor gt
        sta (sd3), y
        iny
        lda (sd3), y
        eor gt + 1
        sta (sd3), y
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
srow0   !byte 1                 ; text's first sbuf row (bar 1, info 2)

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

sbuf    !fill SBR * 24, 0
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

!source "barfont.asm"
