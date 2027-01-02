; StrikeTerm Ultimate - where the bars go (the Status Bar Editor): the top and bottom borders, the side borders (read across, or
; turned), or the screen's own first and last rows. CTRL + F1 on the board's
; screen shows and hides them, CTRL + F3 opens the editor. For TVs whose bezel hides the top and bottom. docs/BARS.md has
; the timing and how it was measured.
; by Chris Kewl
;
; The side borders are for the board's screen in the Ultimate view: every
; line needs the turbo. StrikeTerm's own screens, and a machine without
; it, keep the bottom bar.

B_TOP   = 0                     ; cfbar's values
B_SIDEH = 1
B_SIDEV = 2
B_ROWS  = 3
B_OFF   = 4

SDY     = 55                    ; the side bars: 9 sprites a side, one
SDLAST  = 246                   ; under the other, lines 56-244
SDCOLS  = 48                    ; their colors: one for each 4 lines

bmode   !byte B_OFF             ; the bars in force (cfbar, where it can be)
bmsd    !byte 0                 ; 1: the side borders'
bmgv    !byte 255               ; the Border Gap in force
barlast !byte B_TOP             ; Off: the ones before it (C= SHIFT F1's)
slon    !byte 0                 ; 1: an interrupt a line (the side borders)
tickf   !byte 0                 ; a second went by (sides, rows)

; bmcalc (GETIN, cls): the bars that can be shown now; what changes when
; they do
bmcalc  lda cfgap
        cmp bmgv
        beq +
        jsr sbgeo
+       ldx cfbar
        lda interm
        beq bmown
        lda rwon                ; the board's screen: none (C= SHIFT F1), or
        bne +                   ; with Off, the last ones there were
        ldx #B_OFF
        bne bmset
+       cpx #B_OFF
        bne +
        ldx barlast
+       lda cview               ; (the sides: only with the turbo)
        bne bmset
        cpx #B_ROWS
        beq bmset
        bne bm0
bmown   cpx #B_OFF              ; StrikeTerm's own screens: the borders'
        beq bmset
bm0     ldx #B_TOP
bmset   cpx bmode
        beq bmsr
        lda bmode               ; (off for a drive, drv.asm: in a transfer
        bpl +                   ; until its end)
        lda x2off
        bne bmsr
+       php
        sei
        stx bmode
        lda #0                  ; ANSI's backgrounds: 7 sprites from the
        sta bgcol0              ; left, or 6 from the ninth character
        sta bmsd
        ldy #7
        cpx #B_SIDEH
        beq +
        cpx #B_SIDEV
        bne ++
+       inc bmsd
        lda #8
        sta bgcol0
        dey
++      sty bgns
        lda #$7f                ; the lines' timer off, and running free
        sta $dc0d               ; (bgswitch reads it)
        lda $dc0d
        lda #$ff
        sta $dc06
        sta $dc07
        lda #$11
        sta $dc0f
        lda #0
        sta slon
        lda #$c8
        sta $d016
        plp
        jsr bgall
        inc sdirty
        inc idirty
        lda bmode               ; the borders' again: drawn now (a transfer's
        bne +                   ; page doesn't wait for keys)
        jsr ibuild
        jmp sbuild
+
bmsr    rts

; sbgeo: the top and bottom bars' places: Border Gap A
sbgeo   sta bmgv
        tax
        php
        sei
        lda sgl1, x
        sta sbl1
        lda sgl1h, x
        sta sbl1h
        lda sgy, x
        sta sbsy + 1
        lda sgl2, x
        ldy $02a6               ; NTSC: 263 lines, not 312: the band's end
        bne +                   ; is past the frame's, 7 lower by its count
        sec
        sbc #7
+       sta sbl2 + 1
        lda sgl3, x
        sta sbl3 + 1
        lda sgyi, x
        sta sbsyi + 1
        lda sgit, x
        sta sbit + 1
        sec
        sbc #5
        sta irqit + 1
        lda sgie, x
        sta sbie + 1
        plp
        inc sdirty
        inc idirty
        rts
;                None Half Full
sgl1    !byte 254, <258, <262   ; the bottom band's first line
sgl1h   !byte 0, 1, 1           ; (past 255)
sgy     !byte 253, 1, 5         ; its sprites' y
sgl2    !byte <263, <267, <271  ; the line under it
sgl3    !byte <286, <282, <283  ; the sprites done, and past the line their
                                ; next y would start them again on (256 on)
sgyi    !byte 28, 24, 20        ; the info line's sprites' y
sgit    !byte 38, 34, 30        ; the line before its first (1 MHz: over
                                ; a line to set 8 colors; that row is empty)
sgie    !byte 49, 45, 41        ; its sprites done

; wl9: wait for line A (128 on; X: 1 past 255). Come late, in the next frame
; already (a long REU copy, at 1 MHz: NTSC's frame ends soon after), it goes
; on at once: a frame's wait would make the next one late too, and so on,
; with no time left for the program
wl9     sta wl9v
        cpx #0
        bne ++
-       lda $d011
        bmi +
        lda $d012
        bpl +
        cmp wl9v
        bcc -
+       rts
++
-       lda $d011
        bmi +
        lda $d012
        bmi -
        rts
+
-       lda $d012
        cmp wl9v
        bcc -
        rts
wl9v    !byte 0

; ------------------------------------------------------------------ the side borders
; slset (the raster interrupt, line 43): the frame's sprites set up, and
; the timer started for an interrupt a line from line 48 on
slset   lda #0
        sta $d015
        sta slk
        sta slbk
        sta slbb
        sta slfi
        lda #SDY
        sta slev
        sta $d00d
        sta $d00f
        lda #255
        sta slbe
        sta slfn
        ldx cfgap               ; right: 344 + the gap; left: its right end
        lda #<344               ; at 24 less the gap (504 or 512 a line)
        clc
        adc slgap, x
        sta $d00c
        lda #<504
        ldy $02a6
        bne +
        lda #<512
+       sec
        sbc slgap, x
        sta $d00e
        jsr bgon
        beq slc64
        ldx #11                 ; ANSI's backgrounds: 6 sprites from the
-       lda slxy, x             ; ninth character on
        sta $d000, x
        dex
        bpl -
        lda #$e0
        sta $d010
        lda #$3f
        sta $d01c
        sta $d01d
        sta $d017
        sta $d01b
        ldx #0
        jsr bgptrs
        ldx #0
        jsr bgcols
        lda #50
        sta slbe
        lda #$ff
        bne slgo
slc64   lda #$c0
        sta $d010
        lda #0
        sta $d01c
        sta $d01d
        sta $d017
        sta $d01b
        lda split               ; the box over the board's screen: its two
        beq +                   ; font switches
        lda #SPLIT1
        sta sbsl
        lda #SPLIT2
        sta sbsl + 1
        lda #D018_UI
        sta sbsd
        lda splitd
        sta $d018
        sta sbsd + 1
        ldx #2
        bne ++
+       ldx sbsn                ; or scrollback's
        beq +++
        lda sbtopd
        sta $d018
++      stx slfc
        ldx sbsl
        dex
        stx slfn
+++     lda #$c0
slgo    sta $d015
        lda lcol
        sta $d02e
        lda rcol
        sta $d02d
        ldx #58                 ; the timer: 63 (NTSC 65) a line, the
        lda #62                 ; border's moment when it's under 58 (60)
        ldy $02a6
        bne +
        ldx #60
        lda #64
+       stx slp + 1
        sta $dc06
        lda #0
        sta $dc07
        lda $d012               ; late: not this frame (or it would never
        cmp #47                 ; catch up)
        bcs +++
-       lda $d012
        cmp #47
        bcc -
        bit $dc06               ; then 48 microseconds in, by the timer
        lda #$11                ; itself (any turbo speed)
        sta $dc0f
        lda $dc06
        sec
SLWAIT  = 41                     ; (measured on the C64U: src/test/calib.asm)
        sbc #SLWAIT
        sta slw
-       lda $dc06
        cmp slw
        bcs -
        lda #$11
        sta $dc0f
        lda $dc0d
        lda #$82                ; (timer B: A clocks a UP9600)
        sta $dc0d
        lda #1
        sta slon
+++     rts
slw     !byte 0
slgap   !byte 3, 7, 11
slxy    !byte 56, 50, 104, 50, 152, 50, 200, 50, 248, 50, 40, 50

; slirq: a line's interrupt: both side borders opened (38 columns in the
; microsecond between the two right edges), then what the next line needs
slirq   lda $dc0d
        bmi *+5
        jmp irqr                ; (not the timer's: the raster's, or none)
-       lda $dc06               ; read each time, so an NMI in between
        cmp #32                 ; can't put it off
        bcc -
slp     cmp #58
        bcs -
        lda #$c0
        sta $d016
        ldx $d012               ; which line it is (one can be missed)
        ldy #22                 ; past the right edge
-       dey
        bne -
        lda #$c8
        sta $d016
        !ifdef SLCOUNT {        ; (a test build: lines missed, $03f0/1, and
        txa                     ; lines done, $03f2-4)
        clc
        sbc sln
        beq +
        cpx #60                 ; (a frame's first ones: not counted)
        bcc +
        clc
        adc $03f0
        sta $03f0
        bcc +
        inc $03f1
+       inc $03f2
        bne +
        inc $03f3
        bne +
        inc $03f4
+
        }
        stx sln
        txa                     ; the next line's colors
        sec
        sbc #SDY
        bcc +
        lsr
        lsr
        tay
        lda lcol, y
        sta $d02e
        lda rcol, y
        sta $d02d
        cpx slev                ; the next sprites down
        bcc +
        ldy slk
        lda lptr, y
        sta $c3ff
        sta $83ff
        lda rptr, y
        sta $c3fe
        sta $83fe
        iny
        sty slk
        lda #255
        ldx #0                  ; (after the last: line 0, border shut)
        cpy #9
        bcs ++
        lda slev
        adc #21
        tax
++      sta slev
        stx $d00d
        stx $d00f
        ldx sln
+       cpx slfn                ; a font switch
        bcc +
        ldy slfi
        lda sbsd, y
        sta $d018
        iny
        sty slfi
        lda #255
        cpy slfc
        bcs ++
        lda sbsl, y
        sbc #0                  ; (carry clear: the line before)
++      sta slfn
+       cpx slbe                ; ANSI's bands
        bcc +
        jsr slband
        ldx sln
+       cpx #SDLAST
        bcc +
        lda #$7f                ; the last: no more this frame (the raster
        sta $dc0d               ; interrupt at 249 goes on)
        lda $dc0d
        lda #0
        sta slon
+       jmp $ea81
; slband: a band's first line: its colors, the next one's y; the line
; before that: the next one's pointers, once this line's are read
slband  ldx slbk
        lda slbb
        bne slbp
        jsr bgcols
        ldx slbk
        cpx #4
        bcs ++
        inx
        stx slbk
        lda bgline1, x
        !for i, 0, 5 {
        sta $d001 + i * 2
        }
        sec
        sbc #1
        sta slbe
        inc slbb
        rts
++      lda #255
        sta slbe
        rts
slbp    lda bgline1, x
        sta slbe
        dec slbb
-       lda $dc06
        cmp #37
        bcs -
        jmp bgptrs
sln     !byte 0
slev    !byte 0                 ; the line the next sprites are set on
slk     !byte 0
slbe    !byte 0                 ; ANSI's next band
slbk    !byte 0
slbb    !byte 0
slfn    !byte 0                 ; the next font switch
slfi    !byte 0
slfc    !byte 0
lptr    !fill 9, 0              ; the sprites' pointers, left and right
rptr    !fill 9, 0
lcol    !fill SDCOLS, 0         ; and colors
rcol    !fill SDCOLS, 0

; irqfe: an interrupt with the KERNAL out (the VT area's code, the bars'
; drawing): as the KERNAL would, and back
irqfe   pha
        lda $01
        sta irq01
        lda #$36
        sta $01
        lda #>irqfb
        pha
        lda #<irqfb
        pha
        php
        pha
        txa
        pha
        tya
        pha
        jmp irq
irqfb   lda irq01
        sta $01
        pla
        rti
irq01   !byte 0

; rgop: a REU command A, its registers set. While the side borders are
; held open it goes in pieces that fit between two lines' moments (the
; CPU stops for a microsecond a byte)
rgop    ldx bmsd
        bne +
        bit mon                 ; (or a UP9600's bytes: shorter still)
        bvs +
        sta REUCMD
        rts
+       sta rgc
        lda REULEN
        sta rgt
        lda REULEN + 1
        sta rgt + 1
rgnext  lda #40
        bit mon
        bvc ++
        jsr UPA + 9
        lda #16
++      ldx rgt + 1
        bne +
        cmp rgt
        bcc +
        lda rgt
+       sta REULEN
        ldx #0
        stx REULEN + 1
        sta rgn
        ldx rgc
-       lda slon
        beq +
        lda $dc06
        cmp #44
        bcc -
+       stx REUCMD
        lda rgt
        sec
        sbc rgn
        sta rgt
        bcs +
        dec rgt + 1
+       ora rgt + 1
        bne rgnext
        rts
rgc     !byte 0
rgn     !byte 0
rgt     !word 0

; sdgo: the side bars drawn (GETIN): all of them when something changed,
; or the time; only while the picture isn't at them, so nothing shows
; half done: it's waited for (13 ms at most, once a second). Looking only
; when it happens to be so left the time stuck for seconds
sdgo    lda sdirty
        ora idirty
        ora tickf
        beq sdgr
-       lda slon
        bne -
        ldx #0
        lda sdirty
        ora idirty
        beq +
        stx sdirty
        stx idirty
        stx tickf
        jmp ++
+       stx tickf
        inx
++      lda $01
        pha
        lda #$34                ; (its code and sprites: RAM under the
        sta $01                 ; I/O chips; interrupts: irqfe)
        txa
        jsr BARSU
        pla
        sta $01
sdgr    rts

; mktime: the call's time in stime, hh:mm:ss
mktime  lda shr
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
        jmp stwo

; imode: X = the board's mode (0 PET, 1 ANSI, 2 UTF8)
imode   ldx btype
        beq +
        lda #1
        clc
        adc bcset
        tax
+       rts

; ------------------------------------------------------------------ the first and last rows
; The rows under the bars are kept in the REU and put back before the
; board prints, so what it sends lands where it should; the bars go back
; on after.
rwon    !byte 0                 ; 1: the bars wanted, any of them (C= SHIFT F1)
rwdr    !byte 0                 ; 1: on the screen
rwheld  !byte 0
rwkc    !byte CYAN              ; the keys' color (the editor: PURPLE)
rwr     !byte 0                 ; row, column, color, 1 reversed
rwx     !byte 0
rwc     !byte 0
rwv     !byte 0
rwy     !byte 0
rwn     !byte 0
rwsav   !fill 3, 0

; rwscan (the interrupt, after the keys): CTRL + F1 to F7, C= SHIFT + F1 or
; F3 on the board's screen, once a press, noted, so a short one counts while the board draws
; (at 1 MHz that takes a while). The KERNAL gives no codes for them, so
; nothing goes to the board
        !ifdef UPTEST {         ; (keys typed by the test: 1 waits a third of
rwscan  lda $a2                 ; a second, 2 the next with C=)
        and #15
        bne upk9
        ldx upkn
        lda upkt, x
        beq upk9
        inc upkn
        cmp #2
        bne +
        lda #2
        sta $028d
        lda upkt + 1, x
        inc upkn
+       cmp #4                  ; (4, matrix code, $028d: a key it has no code for)
        bne +
        lda upkt + 1, x
        sta $cb
        lda upkt + 2, x
        sta $028d
        inc upkn
        inc upkn
        bne upk9
+       cmp #1
        beq upk9
        cmp #250                ; (250: a crash)
        bne *+3
        brk
        sta $0277
        lda #1
        sta $c6
        rts
upk9    jmp rwscan2
upkn    !byte 0
upkt    !source "/tmp/up/keys.asm"
        !byte 0
rwscan2 lda $028d
        } else {
rwscan  lda $028d
        }
        and #$07
        ldx #$10                ; (CTRL: a hotkey, $11 to $14)
        cmp #$04
        beq +
        ldx #0                  ; C= SHIFT: F1 1, F3 2
        cmp #$03
        bne rwk0
+       stx rwtmp
        ldx $cb
        cpx #3                  ; (3 F7, 4 F1, 5 F3, 6 F5)
        bcc rwk0
        cpx #7
        bcs rwk0
        lda rwcode - 3, x
        ora rwtmp
        cmp #3                  ; (C= SHIFT F5, F7: nothing)
        beq rwk0
        cmp #4
        beq rwk0
        ldx rwheld
        bne rwk9
        inc rwheld
        ldx interm
        beq rwk9
        sta rwpend
        cmp #$10                ; (C= SHIFT turned the board's case over on
        bcs rwk9                ; the way: back as it was)
        bit $0291
        bmi rwk9
        lda $d018
        eor #2
        sta $d018
        rts
rwcode  !byte 4, 1, 2, 3
rwtmp   !byte 0
rwk0    lda #0
        sta rwheld
rwk9    rts
rwpend  !byte 0

; rwkey (the terminal): C= SHIFT + F1: the bars off, or on again (wherever
; they are); C= SHIFT + F3: carry set (the editor); CTRL + F1, F3, F5, F7:
; Hotkeys 1 to 4
rwkey   lda rwpend
        beq rwk1
        ldx #0
        stx rwpend
        cmp #2
        beq rwk2                ; (carry set)
        bcc +
        adc #'0' - $11          ; (C set)
        jsr hotkey
        clc
        rts
+       lda rwon
        eor #1
        sta rwon
        bne rwk1
        jsr rwhide
        jsr ashow
rwk1    clc
rwk2    rts

; rwsync (the terminal): the bars on, if they should be, and up to date
rwsync  lda bmode
        cmp #B_ROWS
        bne ++
        lda rwdr
        bne +
        lda smax + 1            ; (no room in the REU: no bars)
        ora smax
        beq ++
        jsr ahide
        lda #$90
        jsr rwreu
        inc rwdr
        jsr rwdraw
        jmp ashow
+       lda sdirty
        ora idirty
        ora tickf
        bne rwdraw
++      rts

; rwhide: the board's rows back
rwhide  lda rwdr
        beq +
        lda #0
        sta rwdr
        lda #$91
        jsr rwreu
        lda amode
        beq +
        ldx #0
        jsr bgmark
        ldx #24
        jmp bgmark
+       rts

; rwreu: rows 0 and 24 to (A = $90) or from ($91) the REU, in two of the
; lines the screen's copy leaves (SBLIVE)
rwreu   sta rwc
        lda #1
        sta rlive
        lda smax
        clc
        adc #30
        sta rl
        lda smax + 1
        adc #0
        sta rl + 1
        ldx #0
        lda rwc
        jsr rrow
        inc rl
        bne +
        inc rl + 1
+       ldx #24
        lda rwc
        jsr rrow
        lda #0
        sta rlive
        rts

; rwcov: carry set if the cursor's row is under a bar
rwcov   lda rwdr
        beq ++
        ldx $d6
        lda amode
        beq +
        ldx arow
+       cpx #0
        beq +
        cpx #24
        bcs +++                 ; (carry set)
++      clc
+++     rts
+       sec
        rts

rwdraw  lda #0
        sta sdirty
        sta idirty
        sta tickf
        lda acol
        sta rwsav
        lda arow
        sta rwsav + 1
        lda acolor
        sta rwsav + 2
        lda #0                  ; row 0: the board, REC, the mode, the time
        ldx #LGREEN
        ldy online
        bne +
        ldx #LRED
+       jsr rwline
        lda #<bname
        ldy #>bname
        ldx #22
        jsr rwtext
        lda #' '
        jsr rwch
        jsr rwspeed
        lda #24
        jsr rwfil
        lda capt
        beq +
        lda #LRED
        sta rwc
        lda #<t_rec
        ldy #>t_rec
        jsr rwtextz
+       lda #28
        ldx amode               ; (the editor, on an ANSI call: a longer
        bne +                   ; word in 40 columns)
        ldx btype
        beq +
        lda #27
+       jsr rwfil
        jsr imode
        lda imcol, x
        sta rwc
        lda itypelo, x
        ldy itypehi, x
        jsr rwtextz
        lda #0
        sta rwv
        lda #32                 ; (flush right: 32, or 72 of 80)
        ldx amode
        beq +
        lda #36
+       jsr rwfil
        lda #LGREY
        sta rwc
        jsr mktime
        lda #<stime
        ldy #>stime
        jsr rwtextz
        lda #24                 ; row 24: the keys
        ldx rwkc
        jsr rwline
        ldx #0
        lda online
        bne +
        ldx #rwoff - rwkeys
+
-       stx rwn
        lda rwkeys, x
        bmi ++
        jsr rwfil
        inc rwv
        ldx rwn
        lda rwkeys + 1, x
        ldy rwkeys + 2, x
        jsr rwtextz
        dec rwv
        ldx rwn
        lda rwkeys + 3, x
        ldy rwkeys + 4, x
        jsr rwtextz
        lda rwn
        clc
        adc #5
        tax
        bne -
++      lda #40
        jsr rwfil
        lda rwsav
        sta acol
        lda rwsav + 1
        sta arow
        lda rwsav + 2
        sta acolor
        rts
rwkeys  !byte 0                 ; (40 columns, all of them)
        !word t_kf1, t_kmenu
        !byte 10
        !word t_kf3, t_kcapt
        !byte 21
        !word t_kf5, t_kscroll
        !byte 33
        !word t_kf7, t_khang
        !byte $ff
rwoff   !byte 0
        !word t_kf1, t_kmenu
        !byte 16
        !word t_kf5, t_kscroll
        !byte 34
        !word t_kf8o, t_rwlist
        !byte $ff
t_rwlist !raw "List", 0

; rwline: a bar on row A in color X, a space first
rwline  sta rwr
        stx rwc
        ldx #0
        stx rwx
        ldx #1
        stx rwv
        cmp #24                 ; (the keys start with a cap)
        bne +
        dec rwv
        rts
+       lda #' '
        jmp rwch
; rwfil: spaces, not reversed, up to column A (twice that in 80 columns)
; (rwspeed: the call's speed after the board's name, if there's room to 24)
rwspeed ldx ispd
        beq ++
        ldx ispn
        lda #' '
        sta ispd, x
        lda rwx
        clc
        adc ispn
        adc #6
        ldy amode
        bne +
        cmp #25
        bcc +
        sbc #4
        cmp #25
        bcs ++
        lda #0
        sta ispd, x
+       lda rwv
        pha
        lda #0
        sta rwv
        lda #' '
        jsr rwch
        lda #<ispd
        ldy #>ispd
        jsr rwtextz
        pla
        sta rwv
++      rts
rwfil   ldx amode
        beq +
        asl
+       sta rwfl + 1
        lda rwv
        pha
        lda #0
        sta rwv
-       lda rwx
rwfl    cmp #0
        bcs +
        lda #' '
        jsr rwch
        jmp -
+       pla
        sta rwv
        rts
; rwtext: the text at A/Y, X characters at most (rwtextz: all of it)
rwtextz ldx #255
rwtext  sta rwt + 1
        sty rwt + 2
        stx rwtm + 1
        ldy #0
rwt     lda $ffff, y
        beq +
        sty rwy
        jsr rwch
        ldy rwy
        iny
rwtm    cpy #255
        bne rwt
+       rts
; rwch: character A (ASCII) at rwx, which moves on
rwch    ldx amode
        beq rwc64
        ldx p80                 ; (C64 80's font: screen codes, its second
        beq +                   ; set)
        cmp #$60
        bcc ++
        and #$1f
++      ora #$80
+       pha
        lda rwr
        sta arow
        lda rwx
        sta acol
        inc rwx
        lda rwc                 ; ink and paper
        ldx rwv
        bne +
        asl
        asl
        asl
        asl
+       sta acolor
        pla
        jmp acell
rwc64   cmp #$41                ; the C64's letters, in the case the screen
        bcc ++                  ; is in
        cmp #$60
        bcc +
        and #$1f
        bne ++
+       sta rwch9
        lda $d018               ; (capitals: 65-90 in the lower case set
        and #2                  ; and StrikeTerm's font, else 1-26)
        ora uifont
        beq +
        lda rwch9
        bne ++
+       lda rwch9
        and #$1f
++      ldx rwv
        beq +
        ora #$80
+       ldx rwr
        ldy rowlo, x
        sty sp
        ldy rowhi, x
        sty sp + 1
        ldy rwx
        sta (sp), y
        lda sp + 1
        clc
        adc #>(COLRAM - SCREEN)
        sta sp + 1
        lda rwc
        sta (sp), y
        inc rwx
        rts
rwch9   !byte 0

; ------------------------------------------------------------------ CONFIG's texts for them (its parts are full), and the editor's
t_cbtop !raw "Top and Bottom", 0
t_cbsh  !raw "Sides, Horizontal", 0
t_cbsv  !raw "Sides, Vertical", 0
t_cbrow !raw "First and Last Row", 0

; the Status Bar Editor (baredit.asm): stu.ovl's part 8, past C64 80's code. barcfg:
; from CONFIG, and back where it was; sbedit: from the board's screen
; (C= SHIFT F3), which is kept meanwhile
barcfg  jsr baredit
        beq +
        lda #4                  ; (Help, then here again)
        jmp helpa
+       jmp config
sbedit  jsr dark                ; black while switching
        jsr savet
sbed1   jsr baredit
        beq +
        lda #5
        jmp helpa
+       lda #$0b
        sta $d011
        jsr restt
        jmp terminal
baredit lda #8
        jsr partload
        bcs +
        jmp BDEMO
+       lda #0
        rts
BDEMO   = OVL + $400
