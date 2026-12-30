; StrikeTerm Ultimate - the side bars' drawing: run at BARSU, RAM under the
; I/O chips, all RAM in (sdgo in bars.asm calls it), so it can write the C64
; screen's sprites, which are there too ($d2c0-$d6ff)
; by Chris Kewl
;
; Each side is 9 sprites, one under the other: 189 lines. Read across: short
; words, stacked, 21 pixels wide at most. Turned: a strip 9 wide, the left
; one read from the bottom up, the right one from the top down. The left
; side keeps to its middle 7 sprites (147 lines), so ANSI's bank 2 has room
; for them all: 17, one of them blank and used twice.

L_H     = 0                     ; bor: which side, which way
R_H     = 1
L_V     = 2
R_V     = 3
SDW     = 21                    ; a word's room, across
P_CUT   = 0                     ; bop: cut out (or drawn on nothing)
P_SET   = 1
P_CLR   = 2

; A 0: all of it; 1: the time
        cmp #0
        beq sdall
        jmp sdtime

sdall   jsr sdinit
        jsr mktime
        lda bmsdv
        bne sdv
        jsr lhor
        jmp rhor
sdv     jsr lver
        jmp rver

; bmsdv is worked out in sdinit: 1 turned
bmsdv   !byte 0

; sdinit: the sprites of this screen's bank, empty; the colors none
sdinit  lda #0
        ldx bmode
        cpx #B_SIDEV
        bne +
        lda #1
+       sta bmsdv
        ldx #0                  ; bank 3's, or bank 2's under ANSI
        lda #$c0
        ldy vbmm
        beq +
        ldx #18
        lda #$80
+       sta bankh
        ldy #0
-       lda sptrs, x
        cpy #9
        bcs +
        sta lptr, y
        bcc ++
+       sta rptr - 9, y
++      pha                     ; its address: * 64 in the bank
        lsr
        lsr
        ora bankh
        sta badh, y
        sta sd3 + 1
        pla
        and #3
        lsr
        ror
        ror
        sta badl, y
        sta sd3
        sty sdy1
        ldy #62
        lda #0
--      sta (sd3), y
        dey
        bpl --
        ldy sdy1
        inx
        iny
        cpy #18
        bne -
        ldx #SDCOLS - 1
-       sta lcol, x             ; (A 0)
        sta rcol, x
        dex
        bpl -
        rts
; sorted left, right: the blank one first and last on the left
sptrs   !byte $4b, $4c, $4d, $4e, $4f, $50, $51, $52, $4b
        !byte $53, $54, $55, $56, $57, $58, $59, $5a, $5b
        !byte $ff, 16, 17, 18, 19, 20, 21, 22, $ff
        !byte 23, 30, 37, 44, 51, 58, 59, $fd, $fe

; ------------------------------------------------------------------ pixels
; bpix: the pixel at bu (along the text) and bv (across it), by bop
bpix    lda bhid
        beq *+5
        jmp bpr
        lda bv
        cmp #9
        bcc *+5
        jmp bpr
        ldx bor
        cpx #L_V
        bcs bpv
        lda bu                  ; across: x along, y down from by
        adc bxo, x              ; (carry clear)
        sta bx9
        lda by
        clc
        adc bv
        jmp bpxy
bpv     bne +                   ; turned, left: x 15 on, y up from by
        clc
        adc #15
        sta bx9
        lda by
        sec
        sbc bu
        jmp bpxy
+       sta bx9                 ; right: x 8 back, y down from by
        lda #8
        sec
        sbc bx9
        sta bx9
        lda by
        clc
        adc bu
bpxy    cmp #189
        bcs bpr
        ldx #255
        sec
-       inx                     ; its sprite, and the line in it
        sbc #21
        bcs -
        adc #21
        sta brown
        asl
        adc brown
        sta brown
        lda bor                 ; (the right's: 9 on)
        lsr
        bcc +
        txa
        adc #8                  ; (and the carry)
        tax
+       lda badl, x
        sta sd3
        lda badh, x
        sta sd3 + 1
        lda bx9
        tax
        lsr
        lsr
        lsr
        clc
        adc brown
        tay
        txa
        and #7
        tax
        lda bop
        beq bpcut
        lsr
        bcc bpclr
        lda (sd3), y
        ora cbit, x
        sta (sd3), y
bpr     rts
bpcut   lda (sd3), y
        eor cbit, x
        sta (sd3), y
        rts
bpclr   lda cbit, x
        eor #$ff
        and (sd3), y
        sta (sd3), y
        rts
bxo     !byte 3, 0              ; (the left's words end at the text)

; brect: bu0 to buz (not in it), all 9 across, by A; bu0 kept
brect   sta bop
        lda bu0
        sta bu
-       cmp buz
        bcs +
        lda #8
        sta bv
--      jsr bpix
        dec bv
        bpl --
        inc bu
        lda bu
        bne -
+       lda #P_CUT
        sta bop
        rts

; btext: the text at A/Y from bu0, its top at bv0, up to buz; bu0 after it
btext   sta sz
        sty sz + 1
bt1     ldy #0
        lda (sz), y
        beq btr
        jsr glyph
        ldy #0
        lda (sp2), y
        sta gw
        clc
        adc bu0
        cmp buz
        beq +
        bcs btr
+       lda #8
        sta browx
--      ldy browx
        iny
        lda (sp2), y
        sta bbits
        lda bu0
        sta bu
-       lda bbits
        beq ++
        asl bbits
        bcc +
        lda browx
        clc
        adc bv0
        sta bv
        jsr bpix
+       inc bu
        bne -
++      dec browx
        bpl --
        lda bu0
        sec
        adc gw
        sta bu0
        inc sz
        bne bt1
        inc sz + 1
        bne bt1
btr     rts

; bcolor: color A for this side's lines bya to byz
bcolor  sta bclr
        lda bya
        lsr
        lsr
        tax
        lda byz
        lsr
        lsr
        sta bze
-       lda bor
        lsr
        lda bclr
        bcs +
        sta lcol, x
        bcc ++
+       sta rcol, x
++      cpx bze
        inx
        bcc -
        rts
; bfill: lines with no color of their own: the color above's (the first
; ones: the first's), so nothing changes while the right bar's far edge
; is still being drawn
bfill   ldx #0
-       lda lcol, x
        bne +
        inx
        cpx #SDCOLS
        bne -
+       ldx #0
        tay
-       lda lcol, x
        bne +
        tya
        sta lcol, x
+       tay
        inx
        cpx #SDCOLS
        bne -
        ldx #0
-       lda rcol, x
        bne +
        inx
        cpx #SDCOLS
        bne -
+       ldx #0
        tay
-       lda rcol, x
        bne +
        tya
        sta rcol, x
+       tay
        inx
        cpx #SDCOLS
        bne -
        rts

; ------------------------------------------------------------------ across
; hword: the text at A/Y centered on line by, color X; hpill: cut out of a
; highlight
hpill   stx bcl
        sta bt9
        sty bt9 + 1
        jsr hcol
        lda #0
        sta bu0
        lda #SDW
        sta buz
        lda #P_SET
        jsr brect
        lda #1
        bne hw2
hword   stx bcl
        sta bt9
        sty bt9 + 1
        jsr hcol
        lda #0
hw2     sta bv0
        lda bt9
        ldy bt9 + 1
        jsr swidth              ; (with the last one's gap)
        lda #SDW + 1
        sec
        sbc sw
        bcs +
        lda #0
+       lsr
        sta bu0
        lda #SDW
        sta buz
        lda bt9
        ldy bt9 + 1
        jmp btext
hcol    lda by
        sta bya
        clc
        adc #8
        sta byz
        lda bcl
        jmp bcolor
; hdown: A lines down
hdown   clc
        adc by
        sta by
        rts

lhor    lda #L_H
        sta bor
        jsr nwrap               ; the name's lines: nln
        lda nln                 ; the height: 62 and 10 a line, REC 14 more
        asl
        asl
        adc nln
        asl
        adc #62
        ldx capt
        beq +
        adc #14
+       jsr bcent
        ldx #LGREEN
        lda #<t_bon
        ldy #>t_bon
        jsr onoff
        jsr hpill
        lda #13
        jsr hdown
        lda #0
        sta nli
-       lda nli                 ; the board's name
        cmp nln
        beq +
        tax
        lda nlo, x
        ldy #>nbuf
        ldx #LGREEN
        jsr hword
        lda #10
        jsr hdown
        inc nli
        bne -
+       lda #8
        jsr hdown
        lda sbon                ; looking back: how far, for the time
        beq +
        jsr sbnum
        ldx #YELLOW
        lda #<t_bback
        ldy #>t_bback
        jsr hword
        lda #10
        jsr hdown
        ldx #YELLOW
        lda #<numtxt
        ldy #>numtxt
        jsr hword
        lda #255
        sta tby
        bne ++
+       ldx #LGREY
        lda #<t_btime
        ldy #>t_btime
        jsr hword
        lda #10
        jsr hdown
        lda by
        sta tby
        jsr htime
++      lda #22
        jsr hdown
        jsr imode
        lda itypelo, x
        ldy itypehi, x
        pha
        lda imcol, x
        tax
        pla
        jsr hpill
        lda capt
        beq +
        lda #14
        jsr hdown
        ldx #LRED
        lda #<t_rec
        ldy #>t_rec
        jsr hpill
+       rts

; onoff: online: X (green) and A/Y (On); else red, Off
onoff   pha
        lda online
        bne +
        pla
        ldx #LRED
        lda #<t_boff
        ldy #>t_boff
        rts
+       pla
        rts

; htime: the time, h:mm (or hh:mm)
htime   jsr stcut
        lda #0
        sta stime + 5           ; (the seconds off)
        lda stx9
        ldy #>stime
        ldx #LGREY
        jmp hword
; stcut: stx9 / Y: stime past the first 0 of the hours
stcut   lda #<stime
        ldx stime
        cpx #'0'
        bne +
        lda #<(stime + 1)
+       sta stx9
        rts
stx9    !byte 0

; sdtime: a second later: only the time
sdtime  lda tby
        cmp #255
        bne +
        rts
+       jsr mktime
        lda bmsdv
        bne ++
        lda #L_H
        sta bor
        lda tby
        sta by
        lda #0
        sta bu0
        lda #SDW
        sta buz
        lda #P_CLR
        jsr brect
        jmp htime
++      lda #L_V
        sta bor
        lda tby
        sta by
        lda tbu
        sta bu0
        clc
        adc #34
        sta buz
        lda #P_CLR
        jsr brect
        jmp vtime

; bcent: by so that A lines are centered on the text's 200
bcent   sta bh9
        lda #190
        sec
        sbc bh9
        lsr
        sta by
        rts

; rhor: the keys: a cap, its word under it; one every 48 lines
rhor    lda #R_H
        sta bor
        lda #163
        ldx #rkon - rkeys
        ldy online
        bne +
        lda #115
        ldx #rkoff - rkeys
+       stx rki
        jsr bcent
-       ldx rki
        lda rkeys, x
        bne +
        jmp bfill
+       jsr rkshow
        bcs +
        ldx rki
        lda rkeys, x
        ldy rkeys + 1, x
        ldx #CYAN
        jsr hpill
        lda #11
        jsr hdown
        ldx rki
        lda rkeys + 2, x
        ldy rkeys + 3, x
        ldx #CYAN
        jsr hword
        lda #<-11
        jsr hdown
+       lda #48
        jsr hdown
        lda rki
        clc
        adc #4
        sta rki
        bne -
; rkshow: carry set: not now (looking back, only Scroll shows)
rkshow  lda sbon
        beq +
        ldx rki
        lda rkeys, x
        cmp #<t_kf5
        beq +
        sec
        rts
+       clc
        rts
rkeys
rkon    !word t_kf1, t_kmenu, t_kf3, t_kcapt, t_kf5, t_bscr, t_kf7, t_khang
        !byte 0
rkoff   !word t_kf1, t_kmenu, t_kf5, t_bscr, t_kf8o, t_rwlist
        !byte 0
rki     !byte 0
        !if <t_kf1 = 0 { !error "a key's text at a page's start (rhor's end mark)" }
        !if <t_kf3 = 0 { !error "a key's text at a page's start (rhor's end mark)" }
        !if <t_kf5 = 0 { !error "a key's text at a page's start (rhor's end mark)" }
        !if <t_kf7 = 0 { !error "a key's text at a page's start (rhor's end mark)" }
        !if <t_kf8o = 0 { !error "a key's text at a page's start (rhor's end mark)" }

; nwrap: the board's name in lines of SDW pixels, 5 at most (nln): broken
; at spaces, a longer word with a -
nwrap   lda #0
        sta nln
        sta nsi                 ; (where in the name)
nwl     ldx nsi                 ; a line: spaces before it left out
-       lda bname, x
        bne *+5
        jmp nwend
        cmp #' '
        bne +
        inx
        bne -
+       stx nsi
        stx nst
        lda #0
        sta nw
        sta nsp                 ; (the last space in it)
nwc     lda bname, x            ; one more?
        beq nwput               ; (the name's end: the line as it is)
        cmp #' '
        bne +
        stx nsp
+       stx nsi
        jsr glyph
        ldy #0
        lda (sp2), y
        clc
        adc nw
        cmp #SDW + 1
        bcs nwover
        adc #1
        sta nw
        ldx nsi
        inx
        bne nwc
nwover  ldx nsi                 ; no room: at a space there,
        lda bname, x
        cmp #' '
        beq nwput
        lda nsp                 ; or the last one,
        beq +
        tax
        bne nwput
+       lda nw                  ; or here, with a - (3 wide)
        cmp #SDW - 2
        bcc +
-       dex
        stx nsi
        lda bname, x
        jsr glyph
        ldy #0
        lda (sp2), y
        sec
        adc #0
        sta gt
        lda nw
        sec
        sbc gt
        sta nw
        ldx nsi
        cmp #SDW - 2
        bcs -
+       lda #'-'
        !byte $2c
nwput   lda #0                  ; bname nst to X: line nln
        sta nhy
        stx nsi
        ldy nln
        lda nlo, y
        sta sd3
        lda #>nbuf
        sta sd3 + 1
        ldy #0
        ldx nst
-       cpx nsi
        beq +
        lda bname, x
        sta (sd3), y
        iny
        inx
        bne -
+       lda nhy
        beq +
        sta (sd3), y
        iny
        lda #0
+       sta (sd3), y
        inc nln
        lda nln
        cmp #5
        beq nwend
        jmp nwl
nwend   rts

; ------------------------------------------------------------------ turned
; vadd: w9 = the strip's length so far, and A more
vchipw  jsr swidth              ; a chip: the text's width and 3 more (sw has
        lda sw                  ; the last gap in it), then a gap of 7
        clc
        adc #3 + 7
vadd    clc
        adc w9
        sta w9
        rts

; vchip: the text at A/Y in a chip at bu0, color X; bu0 after it
vchip   stx bcl
        sta bt9
        sty bt9 + 1
        jsr swidth
        lda bu0
        sta buw
        clc
        adc sw
        clc
        adc #3
        sta buz
        lda #P_SET
        jsr brect
        lda bu0
        clc
        adc #2
        sta bu0
        lda #1
        sta bv0
        lda bt9
        ldy bt9 + 1
        jsr btext
        lda buz
        sta bu0
; vcol: buw to bu0's lines in color bcl
vcol    lda bor
        lsr
        bcs +
        lda by                  ; (left: from the bottom up)
        sec
        sbc bu0
        clc
        adc #1
        sta bya
        lda by
        sec
        sbc buw
        sta byz
        jmp ++
+       lda by
        clc
        adc buw
        sta bya
        lda by
        clc
        adc bu0
        sbc #0
        sta byz
++      lda bcl
        jmp bcolor
; vword: the text at A/Y at bu0, color X
vword   stx bcl
        ldx bu0
        stx buw
        ldx #255
        stx buz
        ldx #1
        stx bv0
        jsr btext
        jmp vcol

lver    lda #L_V
        sta bor
        lda #255
        sta tby
        ; what's past the name: REC, the mode, the time
        lda #0
        sta w9
        lda capt
        beq +
        lda #<t_rec
        ldy #>t_rec
        jsr vchipw
+       jsr imode
        lda itypelo, x
        ldy itypehi, x
        jsr vchipw
        lda sbon
        bne +
        jsr stcut
        ldy #>stime
        jsr swidth
        dec sw                  ; (no gap after it)
        lda sw
        jmp ++
+       jsr sbnum
        lda #<t_bbk
        ldy #>t_bbk
        jsr swidth
        lda sw
        jsr vadd
        lda #<numtxt
        ldy #>numtxt
        jsr swidth
        lda sw
++      jsr vadd
        lda #147 - 11           ; the name's room: what's left of 147
        sec
        sbc w9
        sta nw
        ldx #0                  ; as many characters as fit
-       stx nsi
        lda bname, x
        sta nbuf, x
        beq +
        jsr glyph
        ldy #0
        lda nw
        clc
        sbc (sp2), y
        bcc +
        sta nw
        ldx nsi
        inx
        bne -
+       ldx nsi
        lda #0
        sta nbuf, x
        lda #<nbuf
        ldy #>nbuf
        jsr vchipw
        lda w9                  ; centered; u 0 at the bottom
        jsr bcent
        lda by
        clc
        adc w9
        sbc #0
        sta by
        lda #0
        sta bu0
        ldx #LGREEN
        jsr onoff
        lda #<nbuf
        ldy #>nbuf
        jsr vchip
        lda capt
        beq +
        jsr vgap
        ldx #LRED
        lda #<t_rec
        ldy #>t_rec
        jsr vchip
+       jsr vgap
        jsr imode
        lda itypelo, x
        ldy itypehi, x
        pha
        lda imcol, x
        tax
        pla
        jsr vchip
        jsr vgap
        lda sbon
        beq +
        ldx #YELLOW
        lda #<t_bbk
        ldy #>t_bbk
        jsr vword
        ldx #YELLOW
        lda #<numtxt
        ldy #>numtxt
        jmp vword
+       lda by
        sta tby
        lda bu0
        sta tbu
vtime   jsr stcut
        ldy #>stime
        ldx #LGREY
        jmp vword
vgap    lda bu0
        clc
        adc #7
        sta bu0
        rts

rver    lda #R_V
        sta bor
        ldx #rkon - rkeys
        lda online
        bne +
        ldx #rkoff - rkeys
+       stx rki
        stx rkx
        lda #<-4                ; the length: each cap + 3, 2, its word,
        sta w9                  ; 4 between the keys
-       ldx rki
        lda rkeys, x
        beq +
        ldy rkeys + 1, x
        jsr swidth
        lda sw
        clc
        adc #3 + 2 + 4
        jsr vadd
        ldx rki
        lda rkeys + 2, x
        ldy rkeys + 3, x
        jsr swidth
        lda sw
        sec
        sbc #1
        jsr vadd
        jsr rknext
        bne -
+       lda w9
        jsr bcent
        lda #0
        sta bu0
        lda rkx
        sta rki
-       ldx rki
        lda rkeys, x
        bne +
        jmp bfill
+       jsr rkshow              ; (not shown: nothing drawn, but the
        lda #0                  ; others keep their places)
        rol
        sta bhid
        ldx rki
        lda rkeys, x
        ldy rkeys + 1, x
        ldx #CYAN
        jsr vchip
        inc bu0
        inc bu0
        ldx rki
        lda rkeys + 2, x
        ldy rkeys + 3, x
        ldx #CYAN
        jsr vword
        lda bu0
        clc
        adc #3                  ; (btext left a gap of 1)
        sta bu0
        lda #0
        sta bhid
        jsr rknext
        bne -
rknext  lda rki
        clc
        adc #4
        sta rki
        rts

; sbnum: how far back, in numtxt
sbnum   lda sback
        sta num
        lda sback + 1
        sta num + 1
        lda #0
        sta num + 2
        jmp numstr

t_bon   !raw "On", 0
t_boff  !raw "Off", 0
t_btime !raw "Time", 0
t_bback !raw "Back", 0
t_bbk   !raw "BACK ", 0
t_bscr  !raw "Scro||", 0        ; (straight l's: it fits)

bor     !byte 0
bhid    !byte 0                 ; 1: nothing drawn
bop     !byte 0
bu      !byte 0
bv      !byte 0
bu0     !byte 0
buw     !byte 0
buz     !byte 0
bv0     !byte 0
by      !byte 0
bx9     !byte 0
brown   !byte 0
browx    !byte 0
bbits   !byte 0
bcl     !byte 0
bclr    !byte 0
bya     !byte 0
byz     !byte 0
bze     !byte 0
bh9     !byte 0
bt9     !word 0
w9      !byte 0
tby     !byte 255               ; the time's place (255: not shown)
tbu     !byte 0
rkx     !byte 0
bankh   !byte 0
badl    !fill 18, 0
badh    !fill 18, 0
nln     !byte 0
nli     !byte 0
nsi     !byte 0
nst     !byte 0
nsp     !byte 0
nw      !byte 0
nhy     !byte 0
nlo     !for i, 0, 4 { !byte <(nbuf + i * 12) }
        !align 63, 0
nbuf    !fill 64, 0             ; (the name: 5 lines of 12, or all of it)
