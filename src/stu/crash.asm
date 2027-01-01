; StrikeTerm Ultimate - the crash screen (GUI Standard, Crash screen)
; by Chris Kewl - https://chriskewl.com
;
; stu.ovl's last two parts, one piece: brkh (stu.asm) brings it from the REU
; to OVL when the CPU meets a BRK, which no part of StrikeTerm has: something
; went wrong. Assembled on its own (tools/build.sh), with the program's
; labels as m_...: it trusts nothing that was in memory. Its own screen at
; $0400 in the C64's own font, its own keys, its own command interface code.
;
; The report: VERSION-BUILD-SCREEN-PC-AXY-SP-P, in a QR code made here
; (version 3, 29 x 29, level L, mask 0) and in words beside it.
; The screens: the standard's BT CF HP AB SV, and StrikeTerm's own:
;   BL board list    EB board editor  QK Quick         DL dialing
;   TM terminal      SB scrollback    SS session       FL files
;   FP file picker   XF transfer      MS modem setup   BE status bar editor
; (and ZZ, a test: @ on the board list of a test build, list.asm)

        !cpu 6502
!source "hw.asm"
!source "macros.asm"
!source "date.asm"
!source "crsyms.asm"            ; (the program's labels, as m_...: tools/crsyms.sh)

OVL     = $8600
SCR     = $0400
COL     = $d800
Q       = $a000                 ; the QR code: 29 rows, 32 bytes each: bit 0
                                ; dark, bit 1 a part that's always there
N       = 29
DATA    = 55
ECC     = 15
CW      = Q + $400              ; its 70 bytes
REP     = CW + 80               ; the report, as text
AGAIN   = $07f0                 ; "CR": a crash while leaving a crash
PALSAVE = $9b80                 ; (palette.asm)
CYAN    = 3
YELLOW  = 7
ORANGE  = 8
LRED    = 10
LGREY   = 15
WHITE   = 1

qp      = $57                   ; (BASIC's, free here)
i       = $59
j       = $5a
r       = $5b
c       = $5c
t       = $5d
fr      = $5e
fc      = $5f
curb    = $60
nb      = $61
cwi     = $62
rad     = $63
tab     = $64
k       = $65
up      = $66
tp      = $67                   ; (2)
wp      = $69                   ; (2)
cl      = $6b                   ; (2)
rv      = $6d
lo      = $6e
hi      = $6f

        * = OVL
        jmp crash
        !word m_end             ; (the build it belongs to)

crash   sei
        cld
        lda #$36                ; the KERNAL and the chips; RAM at $a000
        sta $01
        tsx
; the registers, on the stack: Y X A P PC. With the KERNAL out they came by
; irqfe (bars.asm): its own frame first, then A P PC
        lda $0105, x
        cmp #<m_irqfb
        bne +
        lda $0106, x
        cmp #>m_irqfb
        bne +
        lda #6
        !byte $2c
+       lda #0
        sta t
        inx
        lda $0100, x
        sta ry
        inx
        lda $0100, x
        sta rx
        ldy t
        beq +
        inx                     ; (irqfe's A, P, PC)
        inx
        inx
        inx
+       inx
        lda $0100, x
        sta ra
        inx
        lda $0100, x
        sta rp
        inx
        lda $0100, x            ; (the BRK's own place: 2 before)
        sec
        sbc #2
        sta rpc
        inx
        lda $0100, x
        sbc #0
        sta rpc + 1
        stx rsp                 ; SP before it
        ldx #$ff
        txs

        lda #0                  ; everything still and dark
        sta $d011
        sta $d01a
        sta $d015
        sta $d020
        sta $d021
        ldx #$18
-       sta $d400, x
        dex
        bpl -
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda $0318               ; (the modem's NMI: again before hanging up)
        sta oldnmi
        lda $0319
        sta oldnmi + 1
        lda #<nmi
        sta $0318
        lda #>nmi
        sta $0319
        lda #<cirq              ; the clock ($a1, $a2), and nothing else
        sta $0314
        lda #>cirq
        sta $0315
        lda #250                ; (once a frame: CIA 1's timer may be what a
        sta $d012               ; UP9600 sends with, so it's left alone)
        lda #1
        sta $d019
        sta $d01a
        lda #$ff                ; the keyboard's ports
        sta $dc02
        lda #0
        sta $dc03

        jsr where               ; (what StrikeTerm was at)
        lda #32
        ldx #0
-       sta SCR, x
        sta SCR + $100, x
        sta SCR + $200, x
        sta SCR + $2e8, x
        inx
        bne -
        lda $dd02               ; the C64's own font, small letters
        ora #$03
        sta $dd02
        lda $dd00
        ora #$03
        sta $dd00
        lda #$17
        sta $d018
        lda #$c8
        sta $d016
        cli
        lda m_palok             ; an ANSI board's colors: the C64's again
        cmp #1
        bne +
        lda m_palnow
        cmp #1
        bne +
        ldx #4
        lda #$52
        jsr cmd3
        ldy #0
-       sty t
        lda PALSAVE, y
        jsr addch
        ldy t
        iny
        cpy #48
        bne -
        jsr udo
        lda #0
        sta m_palnow
+
        jsr report
        jsr qr
        jsr draw
        lda #0
        sta sel
        jsr buttons
        lda #$1b
        sta $d011

; the two buttons: cursor and RETURN, or a joystick; RESTORE does nothing
keys    jsr released
-       jsr frame
        jsr key
        beq -
        cmp #2
        beq press
        lda sel
        eor #1
        sta sel
        jsr buttons
        jmp keys
press   lda sel
        bne quit

        ldx #<t_start           ; Restart: hang up, then the loader again
        ldy #>t_start
        jsr say
        jsr leave
        bcs reset
        jmp reload
t_start !byte 22, 6, CYAN | $80
        !raw " Starting... ", 0
        !byte $ff

quit    jsr leave
reset   sei
        lda #0
        sta $d01a
        lda #$37
        sta $01
        jmp $fce2

; ------------------------------------------------------------------ leaving
; leave: the call hung up, by the program's own code (it knows the modem). If
; that crashes too, the second time around it isn't tried. Then the speed
; the computer had
leave   lda AGAIN
        cmp #'C'
        bne +
        lda AGAIN + 1
        cmp #'R'
        beq lv2
+       lda #'C'
        sta AGAIN
        lda #'R'
        sta AGAIN + 1
        lda oldnmi
        sta $0318
        lda oldnmi + 1
        sta $0319
        lda $dd0d
        lda UCMD                ; (a command the crash left half sent: this
        cmp #$c9                ; one, IDENTIFY, ends it and gets its bytes)
        bne ++
        lda #$01
        jsr dos
        jsr udo
++      lda m_online
        beq +
        jsr m_hangup
+       jsr m_moff
lv2     lda #<nmi
        sta $0318
        lda #>nmi
        sta $0319
        lda m_oldturbo
        cmp #$ff
        beq +
        sta $d031
+       clc
        rts

; reload: the loader (stu.prg) from StrikeTerm's folder to $0801 and started,
; the C64 as after a reset; if it can't be read, a reset
reload  lda UCMD                ; (no command interface)
        cmp #$c9
        bne reset
        jsr fclose              ; (one it had open: first, as a download in
        lda #12                 ; StrikeTerm's folder can keep it from being
        sta tries               ; read for a while. So up to 12 tries)
rl1     jsr rlopen
        bcc rl2
        ldx #60                 ; (a second, about)
-       jsr frame
        dex
        bne -
        dec tries
        bne rl1
        jmp reset
rl2     lda #<$07ff             ; (its load address first)
        sta dp
        lda #>$07ff
        sta dp + 1
        jmp rlread
tries   !byte 0
; rlopen: stu.prg open, to read; carry set if not
rlopen  lda #<m_inidir
        ldx #>m_inidir
        sta zs
        stx zs + 1
        jsr cdstr
        bcs +
        lda #<s_prg
        sta zs
        lda #>s_prg
        sta zs + 1
        lda #$02                ; OPEN_FILE, to read
        jsr dos
        lda #$01
        jsr addch
        jsr addstr
        jmp dosok
+       rts
rlread
-       lda #$04                ; READ_DATA, 256
        jsr dos
        lda #0
        jsr addch
        lda #1
        jsr addch
        jsr udodp
        lda cnt
        ora cnt + 1
        beq +
        lda dp + 1              ; (never as far as this code)
        cmp #$40
        bcc -
+       jsr fclose
        lda $0801               ; (it's there?)
        cmp #$0b
        bne rl9
        lda $0805
        cmp #$9e
        bne rl9
        sei
        lda #$37
        sta $01
        lda #0
        sta $d01a
        ldx #$ff
        txs
        jsr $fda3               ; as a reset does it
        lda #0                  ; ($fd50 without its look at the memory)
        tay
-       sta $0002, y
        sta $0200, y
        sta $0300, y
        iny
        bne -
        lda #$3c
        sta $b2
        lda #$03
        sta $b3
        lda #$a0
        sta $0284
        lda #$08
        sta $0282
        lda #$04
        sta $0288
        jsr $fd15
        jsr $ff5b
        cli
        jmp $080d
rl9     jmp reset
s_prg   !raw "stu.prg", 0

nmi     pha
        lda $dd0d
        pla
        rti

cirq    lda $d019
        and #1
        beq +                   ; (a false one: stu.asm's irq)
        sta $d019
        inc $a2
        bne +
        inc $a1
+       jmp $ea81

; ------------------------------------------------------------------ keys
; key: 1 the other button, 2 press, 0 nothing (Z)
key     sei
        lda #$ff
        sta $dc00
        lda $dc00               ; a joystick, in either port
        and $dc01
        tax
        and #$10
        beq key2
        txa
        and #$0c
        cmp #$0c
        bne key1
        lda #$fe                ; CRSR and RETURN
        sta $dc00
        lda $dc01
        tax
        and #$02
        beq key2
        txa
        and #$04
        beq key1
        lda #0
        beq +
key2    lda #2
        !byte $2c
key1    lda #1
+       ldx #$ff
        stx $dc00
        cli
        tax
        rts
released
        lda #4                  ; let go for 4 frames
        sta t
-       jsr frame
        jsr key
        bne released
        dec t
        bne -
        rts
frame   bit $d011
        bpl frame
-       bit $d011
        bmi -
        rts

; ------------------------------------------------------------------ where it was
; where: X = the screen's number (scrs), from what the program keeps
where
        !ifdef TESTKEY {        ; (@ on the board list: its cmp #'@' and X)
        lda m_ovcur
        cmp #13 + 3
        bne +
        lda ra
        cmp #'@'
        bne +
        lda rx
        cmp #$ff
        bne +
        ldx #ZZ
        bne whset
+
        }
        ldx #SV
        lda m_svon
        bne whset
        lda m_x2off             ; Files, or a transfer
        beq whovl
        ldx #FL
        lda $8000               ; (the Files page's first byte: xpage.asm)
        cmp #$ad
        beq whset
        ldx #FP
        lda $8006               ; (the list of files: "FP", xpick.asm)
        cmp #'F'
        bne +
        lda $8007
        cmp #'P'
        beq whset
+
        ldx #XF
        bne whset
whovl   ldx m_ovcur             ; what's at OVL
        cpx #ovscre - ovscr
        bcs whterm
        lda ovscr, x
        tax
        bne whset
whterm  ldx #SB
        lda m_sbon
        bne whset
        ldx #TM
whset   stx scrn
        rts
scrn    !byte 0
BT = 1
CF = 2
HP = 3
AB = 4
SV = 5
BL = 6
EB = 7
QK = 8
DL = 9
TM = 10
SB = 11
SS = 12
FL = 13
FP = 14
XF = 15
MS = 16
BE = 17
ZZ = 18
; by ovcur (a part's number + 3)
ovscr   !byte 0, 0, 0
        !byte CF, 0, CF, EB, QK, 0, 0, 0, BE, CF ; parts 0-9
        !byte DL, SS, DL, BL, CF, MS, MS, MS, MS, SS ; 10-19
        !byte EB, HP, AB, 0, 0, CF ; 20-25 (start-up's look at the settings too)
ovscre
codes   !raw "??BTCFHPABSVBLEBQKDLTMSBSSFLFPXFMSBEZZ"
names   !raw 0, "Startup", 0, "Config", 0, "Help", 0, "About", 0
        !raw "Screensaver", 0, "Board List", 0, "Board Editor", 0
        !raw "Quick", 0, "Dialing", 0, "Terminal", 0, "Scrollback", 0
        !raw "Session", 0, "Files", 0, "File Picker", 0, "Transfer", 0
        !raw "Modem Setup", 0, "Bar Editor", 0, "Test", 0

; ------------------------------------------------------------------ the report
report  ldx #0
-       lda t_ver, x
        beq +
        sta REP, x
        inx
        bne -
+       jsr dash
        lda bldno
        jsr hex
        jsr dash
        lda scrn
        asl
        tay
        lda codes, y
        jsr rput
        lda codes + 1, y
        jsr rput
        jsr dash
        lda rpc + 1
        jsr hex
        lda rpc
        jsr hex
        jsr dash
        lda ra
        jsr hex
        lda rx
        jsr hex
        lda ry
        jsr hex
        jsr dash
        lda rsp
        jsr hex
        jsr dash
        lda rp
        jsr hex
        stx replen
        lda #0
rput    sta REP, x
        inx
        rts
dash    lda #'-'
        bne rput
hex     pha
        lsr
        lsr
        lsr
        lsr
        jsr +
        pla
        and #$0f
+       cmp #10
        bcc +
        adc #6
+       adc #'0'
        bne rput
t_ver   +vernum
        !byte 0
bldno   +buildbyte
rpc     !word 0
ra      !byte 0
rx      !byte 0
ry      !byte 0
rp      !byte 0
rsp     !byte 0
replen  !byte 0
oldnmi  !word 0
sel     !byte 0

; ------------------------------------------------------------------ the QR code
; qrow: qp = row A of it
qrow    pha
        lsr
        lsr
        lsr
        ora #>Q
        sta qp + 1
        pla
        asl
        asl
        asl
        asl
        asl
        sta qp
        rts

; bitsa: A's low Y bits, the highest first, to CW
bitsa   sty t
        ldx t
        sec
        pha
        lda #8
        sbc t
        tay
        pla
-       dey
        bmi bits1
        asl
        jmp -
bits1   asl
        jsr addbit
        dex
        bne bits1
        rts
addbit  pha
        rol curb
        inc nb
        lda nb
        cmp #8
        bne +
        lda #0
        sta nb
        ldy cwi
        lda curb
        sta CW, y
        inc cwi
+       pla
        rts

; alnum: letter A's number in the QR code's letters and digits
alnum   cmp #'A'
        bcs +
        cmp #'0'
        bcs ++
        cmp #'-'                ; - 41, . 42
        beq +++
        lda #42
        rts
+++     lda #41
        rts
++      sbc #'0'
        rts
+       sbc #'A' - 10
        rts

qr      lda #0
        tax
-       sta Q, x
        sta Q + $100, x
        sta Q + $200, x
        sta Q + $300, x
        sta CW, x
        inx
        cpx #80
        bne ++
        ldx #80                 ; (CW's 80: not the report after it)
        bne qclr
++      bne -
qclr    sta Q, x
        sta Q + $100, x
        sta Q + $200, x
        sta Q + $300, x
        inx
        bne qclr
        sta nb
        sta cwi
        lda #4                  ; the link, as it is
        tay
        jsr bitsa
        lda #linke - link
        ldy #8
        jsr bitsa
        ldx #0
-       stx i
        lda link, x
        ldy #8
        jsr bitsa
        ldx i
        inx
        cpx #linke - link
        bne -
        lda #2                  ; the report, in letters and digits
        ldy #4
        jsr bitsa
        lda #0                  ; (9 bits: its length)
        ldy #1
        jsr bitsa
        lda replen
        ldy #8
        jsr bitsa
        ldx #0
qpair   stx i
        inx
        cpx replen
        bcs qlast
        lda REP - 1, x          ; two: the first * 45 + the second, 11 bits
        jsr alnum
        sta lo
        lda #0
        sta hi
        sta j
        ldy #45
-       lda j
        clc
        adc lo
        sta j
        bcc +
        inc hi
+       dey
        bne -
        lda REP, x
        jsr alnum
        clc
        adc j
        sta j
        bcc +
        inc hi
+       lda hi
        ldy #3
        jsr bitsa
        lda j
        ldy #8
        jsr bitsa
        ldx i
        inx
        inx
        bne qpair
qlast   ldx i
        cpx replen
        bcs +
        lda REP, x
        jsr alnum
        ldy #6
        jsr bitsa
+       ldx #4                  ; the end: 4 zeros, and to a whole byte
-       lda cwi
        cmp #DATA
        beq qecc
        clc
        jsr addbit
        dex
        bne -
-       lda nb
        beq +
        clc
        jsr addbit
        jmp -
+       ldx cwi
        lda #$ec
-       cpx #DATA
        bcs qecc
        sta CW, x
        eor #$fd
        inx
        bne -

qecc    ldx #ECC - 1            ; the correction bytes
        lda #0
-       sta CW + DATA, x
        dex
        bpl -
        lda #0
        sta i
qe1     ldx i
        lda CW, x
        eor CW + DATA
        sta t
        ldy #0
qe2     lda gen, y              ; gen(y) * t
        sta lo
        lda t
        sta k
        lda #0
        ldx #8
-       asl
        bcc +
        eor #$1d
+       asl k
        bcc +
        eor lo
+       dex
        bne -
        cpy #ECC - 1
        beq +
        eor CW + DATA + 1, y
+       sta CW + DATA, y
        iny
        cpy #ECC
        bne qe2
        inc i
        lda i
        cmp #DATA
        bne qe1

        lda #N - 1              ; the dotted lines
        sta i
-       lda i
        and #1
        eor #3
        sta t
        lda #6
        jsr qrow
        ldy i
        lda t
        sta (qp), y
        tya
        jsr qrow
        ldy #6
        lda t
        sta (qp), y
        dec i
        bpl -
        ldx #3                  ; the corners' squares, and the small one
        ldy #3
        jsr find4
        ldx #3
        ldy #N - 4
        jsr find4
        ldx #N - 4
        ldy #3
        jsr find4
        ldx #22
        ldy #22
        lda #2
        sta rad
        lda #ptab2 - ptab
        jsr finder
        lda #<$77c4             ; what kind it is: level L, mask 0; twice
        sta lo
        lda #>$77c4
        sta hi
        ldx #0
-       stx i
        lsr hi
        ror lo
        lda #1
        rol
        sta t                   ; (2 or 3)
        lda fmr, x
        jsr qrow
        ldy #8
        lda t
        sta (qp), y
        lda #8
        jsr qrow
        ldy fmc, x
        lda t
        sta (qp), y
        inx
        cpx #15
        bne -
        lda #N - 8
        jsr qrow
        ldy #8
        lda #3
        sta (qp), y

        lda #0                  ; the bits: two columns at a time from the
        sta cwi                 ; right, up, then down
        sta nb
        lda #1
        sta up
        lda #N - 1
        sta c
qc1     lda c
        cmp #6
        bne +
        dec c
+       lda #0
        sta i
qc2     lda i
        ldx up
        beq +
        lda #N - 1
        sec
        sbc i
+       sta r
        jsr qrow
        ldy c
        jsr qbit
        dey
        jsr qbit
        inc i
        lda i
        cmp #N
        bne qc2
        lda up
        eor #1
        sta up
        dec c
        dec c
        bpl qc1                 ; (1, then -1: done)
        rts
; qbit: the next bit at (qp), y, if it's not a fixed part
qbit    lda (qp), y
        and #2
        bne +
        lda nb
        bne ++
        ldx cwi
        lda CW, x
        sta curb
        inc cwi
        lda #8
        sta nb
++      dec nb
        lda #0
        asl curb
        rol
        sta t
        tya                     ; mask 0: turned where row + column is even
        eor r
        and #1
        eor #1
        eor t
        sta (qp), y
+       rts

find4   lda #4
        sta rad
        lda #0
; finder: a square of squares, its middle at row X, column Y; ptab + A: by
; how far out, 3 dark or 2 light; rad: to there
finder  sta tab
        stx fr
        sty fc
        lda #0
        sec
        sbc rad
        sta i
fi1     lda fr
        clc
        adc i
        cmp #N
        bcs fi4
        jsr qrow
        lda #0
        sec
        sbc rad
        sta j
fi2     lda fc
        clc
        adc j
        cmp #N
        bcs fi3
        tay
        lda j
        jsr abs
        sta t
        lda i
        jsr abs
        cmp t
        bcs +
        lda t
+       clc
        adc tab
        tax
        lda ptab, x
        sta (qp), y
fi3     inc j
        lda j
        cmp rad
        beq fi2
        bmi fi2
fi4     inc i
        lda i
        cmp rad
        beq fi1
        bmi fi1
        rts
abs     bpl +
        eor #$ff
        clc
        adc #1
+       rts
ptab    !byte 3, 3, 2, 3, 2
ptab2   !byte 3, 2, 3
gen     !byte $1d, $c4, $6f, $a3, $70, $4a, $0a, $69, $69, $8b, $84, $97, $20, $86, $1a
fmr     !byte 0, 1, 2, 3, 4, 5, 7, 8, N - 7, N - 6, N - 5, N - 4, N - 3, N - 2, N - 1
fmc     !byte N - 1, N - 2, N - 3, N - 4, N - 5, N - 6, N - 7, N - 8, 7, 5, 4, 3, 2, 1, 0
link    !raw "https://s.chriskewl.com/acb4?e="
linke

; ------------------------------------------------------------------ the screen
; say: the list at X/Y: row, column, color (+ $80 reversed), text, 0 ... $ff
say     stx tp
        sty tp + 1
say1    ldy #0
        lda (tp), y
        cmp #$ff
        beq sayx
        pha
        iny
        lda (tp), y
        tax
        iny
        lda (tp), y
        tay
        pla
        jsr at
        lda #3
        jsr tpadd
        jsr puts
        jmp say1
sayx    rts
tpadd   clc
        adc tp
        sta tp
        bcc +
        inc tp + 1
+       rts
; at: row A, column X, color Y (+ $80 reversed): wp, cl
at      sty cl + 1
        sta wp                  ; * 40
        lda #0
        sta wp + 1
        lda wp
        asl
        asl
        adc wp
        asl
        rol wp + 1
        asl
        rol wp + 1
        asl
        rol wp + 1
        sta wp
        txa
        clc
        adc wp
        sta wp
        lda wp + 1
        adc #>SCR
        sta wp + 1
        lda cl + 1
        and #$80
        sta rv
        lda cl + 1
        and #$0f
        sta cl
        rts
; puts: the text at tp, 0 at its end; tp past it
puts    ldy #0
-       lda (tp), y
        beq +
        jsr putc
        inc tp
        bne -
        inc tp + 1
        bne -
+       lda #1
        jmp tpadd
; putc: letter A; putk: screen code A
putc    cmp #'a'
        bcc putk
        sbc #96
putk    ora rv
        sty k
        ldy #0
        sta (wp), y
        lda wp + 1
        pha
        eor #>(SCR xor COL)
        sta wp + 1
        lda cl
        sta (wp), y
        pla
        sta wp + 1
        ldy k
        inc wp
        bne +
        inc wp + 1
+       rts
; putn: Y letters of the report from X
putn    lda REP, x
        jsr putc
        inx
        dey
        bne putn
        rts

draw    ldx #38                 ; the frame
-       lda #$40
        sta SCR, x
        sta SCR + 960, x
        lda #LRED
        sta COL, x
        sta COL + 960, x
        dex
        bne -
        lda #1
        sta r
-       lda r
        ldx #0
        ldy #LRED
        jsr at
        lda #$5d
        jsr putk
        lda r
        ldx #39
        ldy #LRED
        jsr at
        lda #$5d
        jsr putk
        inc r
        lda r
        cmp #24
        bne -
        lda #$70
        sta SCR
        lda #$6e
        sta SCR + 39
        lda #$6d
        sta SCR + 960
        lda #$7d
        sta SCR + 999
        lda #LRED
        sta COL
        sta COL + 39
        sta COL + 960
        sta COL + 999

        lda #0                  ; the QR code: 17 x 17 cells of 2 x 2
        sta r
dq1     lda r
        clc
        adc #3
        ldx #2
        ldy #WHITE
        jsr at
        lda #0
        sta c
dq2     lda #0
        sta t
        ldx #3                  ; (lower right first)
dq3     lda r
        asl
        sta i
        lda c
        asl
        sta j
        cpx #2
        bcc +
        inc i
+       txa
        and #1
        beq +
        inc j
+       jsr lit
        rol t
        dex
        bpl dq3
        ldy t
        lda quart, y
        jsr putk
        inc c
        lda c
        cmp #17
        bne dq2
        inc r
        lda r
        cmp #17
        bne dq1

        ldx #<t_words
        ldy #>t_words
        jsr say
        lda #14                 ; the details
        ldx #28
        ldy #LRED
        jsr at
        ldx #0
-       lda t_ver, x
        beq +
        jsr putc
        inx
        bne -
+       stx c                   ; (then the report's own letters)
        lda #15
        ldx #26
        ldy #2
        jsr det
        inc c                   ; (the screen's code: after its name)
        inc c
        inc c
        lda #16
        ldx #23
        ldy #4
        jsr det
        lda #17
        ldx #22
        ldy #2
        jsr det
        dec c
        lda #17
        ldx #27
        ldy #2
        jsr det
        dec c
        lda #17
        ldx #32
        ldy #2
        jsr det
        lda #16
        ldx #31
        ldy #2
        jsr det
        lda #16
        ldx #36
        ldy #2
        jsr det
        lda #18                 ; the screen
        ldx #20
        ldy #ORANGE
        jsr at
        lda #<names
        sta tp
        lda #>names
        sta tp + 1
        ldx scrn
-       beq +
        ldy #0
--      lda (tp), y
        php
        inc tp
        bne *+4
        inc tp + 1
        plp
        bne --
        dex
        jmp -
+       jsr puts
        lda #LRED
        sta cl
        lda #' '
        jsr putc
        lda #'('
        jsr putc
        lda scrn
        asl
        tay
        lda codes, y
        jsr putc
        iny
        lda codes, y
        jsr putc
        lda #')'
        jmp putc
; det: Y letters of the report, after the - at c, at row A, column X
det     sty i
        ldy #LRED
        jsr at
        ldx c
        inx
        ldy i
        jsr putn
        stx c
        rts

; lit: carry set where square row i, column j is white: all but the dark ones,
; a border of 2 around them; black past it
lit     lda i
        cmp #N + 4
        bcs lit0
        lda j
        cmp #N + 4
        bcs lit0
        lda i
        sec
        sbc #2
        cmp #N
        bcs lit1
        pha
        lda j
        sec
        sbc #2
        tay
        cmp #N
        pla
        bcs lit1
        jsr qrow
        lda (qp), y
        eor #1
        lsr
        rts
lit0    clc
        rts
lit1    sec
        rts
; by its squares: 1 upper left, 2 upper right, 4 lower left, 8 lower right
quart   !byte $20, $7e, $7c, $e2, $7b, $61, $ff, $ec
        !byte $6c, $7f, $e1, $fb, $62, $fc, $fe, $a0

buttons lda #LGREY | $80
        sta tb1 + 2
        sta tb2 + 2
        ldx #tb1 + 2 - tb1
        lda sel
        beq +
        ldx #tb2 + 2 - tb1
+       lda #CYAN | $80
        sta tb1, x
        ldx #<tb1
        ldy #>tb1
        jmp say
tb1     !byte 22, 6, 0
        !raw "   Restart   ", 0
tb2     !byte 22, 21, 0
        !raw "    Quit     ", 0
        !byte $ff

t_words !byte 0, 3, LRED | $80
        !raw " StrikeTerm Ultimate Crash Report ", 0
        !byte 4, 20, YELLOW
        !raw "Scan QR code to", 0
        !byte 5, 20, YELLOW
        !raw "report crash.", 0
        !byte 7, 20, LGREY
        !raw "Can't scan?", 0
        !byte 8, 20, LGREY
        !raw "Type details at:", 0
        !byte 10, 20, CYAN
        !raw "s.chriskewl.com", 0
        !byte 11, 20, CYAN
        !raw "/acb4", 0
        !byte 14, 20, ORANGE
        !raw "Version", 0
        !byte 15, 20, ORANGE
        !raw "Build", 0
        !byte 16, 20, ORANGE
        !raw "PC      SP    P", 0
        !byte 17, 20, ORANGE
        !raw "A    X    Y", 0
        !byte $ff

!source "uci.asm"
!source "dosfn.asm"

crend
        !if crend > $9800 { !error "the crash screen is over its two parts" }
        !fill $9800 - crend, 0
