; StrikeTerm Ultimate v0.45
; by Chris Kewl - https://chriskewl.com
;
; A BBS terminal for the C64 Ultimate. This test build:
;   - checks the machine (Ultimate, turbo registers, REU, command
;     interface, network) and says what is missing
;   - shows the board list (a few boards built in, F5 for any address)
;   - connects through the Ultimate's network target (TCP, no modem)
;   - runs a 40x25 Commodore (PETSCII) terminal, with a status band in
;     the bottom border: green online, red offline
;   - C= F1 switches to the session page and back; the board's screen,
;     colors and case are kept
;   - hangs up, and shows CONNECTION LOST when the board drops the line
;
; Not yet: drawing in the full 384 x 256 frame (text in the borders),
; ANSI, 80 columns, transfers, CONFIG, modules. Menus in this build use
; the normal 40x25 screen with StrikeTerm's mixed-case font.
;
; Memory (VIC bank 3, $C000-$FFFF):
;   $0801-      this program
;   $9000-$97ff the board's screen and colors while another page shows
;   $9800-      buffers (receive, command, status)
;   $C000       the screen (the KERNAL's screen editor uses it: $0288 = $C0)
;   $E000/$E800 the C64's own two character sets, copied from ROM (the
;               board switches between them with CHR$(14) / CHR$(142))
;   $F000       StrikeTerm's font: mixed case plus the menu graphics
;
; Assemble: acme -f cbm -o stu.reu stu.asm (stu.prg is the loader: loader.asm)

        !cpu 6502

        !ifndef NOCHECK { NOCHECK = 0 }   ; 1: skip the machine check (VICE)

!source "hw.asm"                ; (hardware, buffers, zero page: the loader's too)

SCREEN  = $c000
COLRAM  = $d800
FONT_UP = $e000                 ; ROM uppercase/graphics set
FONT_LO = $e800                 ; ROM lowercase/uppercase set
FONT_UI = $f000                 ; StrikeTerm's own font
D018_TERM = $08                 ; screen $c000, font $e000 (+2: $e800)
D018_UI   = $0c                 ; screen $c000, font $f000

!source "../modules/stmapi.asm" ; (the module API: MSLOT, MBUF, STMSET ...)
OVL     = $8600                 ; overlays run here (ANSI's background
UPIMG   = OVL + $718            ; part 0's free end: the user port's modem
                                ; drivers (updrv.asm)
PFAST   = OVL + $580            ; PETSCII at 1 MHz (petfast.asm), ovcur OVFAST
OVFAST  = $fe                   ; while it's there
OVLEND  = $8f00                 ; sprites' room, BGSPR; up to MBUF)
OV1KEEP = $d600                 ; overlay 1 kept under the I/O chips,
OV2KEEP = $f800                 ; 2 under the KERNAL
SAVESCR = $9000
SAVECOL = $9400
CHROUT  = $ffd2

; KERNAL screen editor state kept per session
ZPSAVE_START = $d1              ; $d1-$f4: line pointers, cursor, link table
ZPSAVE_LEN   = $f4 - $d1 + 1

; colors
BLACK = 0
WHITE = 1
RED   = 2
CYAN  = 3
PURPLE= 4
GREEN = 5
YELLOW= 7
LRED  = 10
DGREY = 11
MGREY = 12
LGREEN= 13
LBLUE = 14
LGREY = 15

; zero page: hw.asm has dp, sp, cp, zs, zd
ab      = $14                   ; ANSI: bitmap pointer
fp      = $16                   ; ANSI: font pointer

sz      = $18                   ; zero page: the bar's drawing
sp2     = $1a                   ; (a glyph)
sd3     = $1c                   ; the sprite data being written (bank 3,
sd2     = $1e                   ; bank 2)

; ------------------------------------------------------------------ start
!source "macros.asm"
!source "xdefs.asm"
        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start
        !word end_of_program    ; (the build: the loader checks it, $0810)

start   sei
        cld
        ldx #$ff
        txs
        lda #$36                ; BASIC ROM out: RAM at $a000 (ANSI's
        sta $01                 ; screen is read back there)
        jsr ansiinit            ; ANSI's font, right-hand copy (and the
                                ; start-up code to BOOTRUN: fonts is there)
        jsr fonts               ; fonts -> $e000-$ffff (RAM under ROM)
        jsr boot0_              ; the loader's screen, to $c000 as it is
        ldx #95                 ; StrikeTerm's folder, from the loader
        lda HAND                ; (stu.prg; without it: none)
        cmp #'S'
        beq +
        lda #0
        sta HAND + 1
+       sta HAND
-       lda HAND + 1, x
        sta inidir, x
        dex
        bpl -
        stx HAND                ; ($ff: used)
        lda #BLACK
        sta $d020
        sta $d021
        lda #$80                ; C= SHIFT locked: StrikeTerm owns the case
        sta $0291
        jsr sbinit              ; the status bar's sprites
        jsr irqon
        cli
        lda cfbar               ; (no status bar on the start-up screen:
        sta bootbar             ; its setting kept, for the file to change)
        lda #B_OFF
        sta cfbar
        jsr checks              ; the machine (the loader looked first, and
        lda ok_reu              ; showed it): the REU's size
        beq +
        jsr reusize
+       jsr hwident             ; (its name, for About)
        jsr turboon
        jsr cvinit              ; the C64U view, if the turbo comes on
        jsr palinit             ; (the palette in use kept: palette.asm)
        !ifdef BRKTEST {        ; (test: a BRK keeps the stack at $9c00)
        lda #<brkh
        sta $0316
        lda #>brkh
        sta $0317
        jmp brkgo
brkh    tsx
        stx $9cff
        ldx #0
-       lda $0100, x
        sta $9c00, x
        inx
        bne -
        lda #2
        sta $d020
        jmp *
brkgo
        }
        !ifdef SBTEST {         ; (test: the online bar's text built now)
        lda #1
        sta online
        sta haveterm
        ldx #0
-       lda sbtname, x
        sta bname, x
        beq +
        inx
        bne -
+       jsr sbuild
        lda #$42
        sta $0400
        jmp *
sbtname !raw "Cottonwood BBS", 0
        }
        lda ok_reu              ; with an REU: the boards in it
        beq +
        lda #1
        sta brreu
        lda #MAXBR
        sta maxb
+       lda bootbar             ; (the file may set the status bar)
        sta cfbar
        jsr loadboards
        jsr bootset             ; (the settings in Flash)
        lda cfbar
        sta bootbar
        lda #B_OFF
        sta cfbar
        jsr boot2_              ; the boards
        jsr partpre              ; stu.ovl (into the REU, if any)
        lda #7                  ; (the VT area's code: the clock's there)
        jsr vtimg
        jsr bovlln              ; (its line)
        !ifndef UPTEST {
        jsr xpre                ; stu.xfr (into the REU's bank 1)
        }
        jsr boot3_              ; its line, a second, the board list
        lda bootbar
        sta cfbar
        !ifdef WTEST {
wlog = $06
        lda #0
        sta wlog
        lda #$9c
        sta wlog + 1
        lda #2
        sta cfcur
        lda #1
        sta cfbar
        lda #2                  ; (the writer: overlay 2)
        jsr ovload
        lda #<s_hset
        ldy #>s_hset
        jsr wtext
        jsr cwrite
        lda #11
        sta wsi
        jsr wboard
        lda #0
        tay
        sta (wlog), y
        }
        lda cfsav0              ; (0.45's saver=none)
        bne +
        sta cfdel
+       jsr cfkeepd             ; (what's saved)
        jsr capply              ; the settings from the file at work
        lda cflist              ; (CONFIG: all the boards, or favorites)
        sta favon
        lda #0                  ; (a newer backup to ask about?)
        jsr svgo
        jmp boardlist

; turboon: the C64U at full speed while StrikeTerm runs (the ANSI screen
; scrolls 8K a line; at 1 MHz that is a tenth of a second); the speed it
; had is put back on quitting
turboon lda ok_turbo
        beq +
        lda oldturbo
        cmp #$ff
        bne ++
        lda $d031
        sta oldturbo
++      lda #$8f                ; (badline timing off: the C64U view's
        sta $d031               ; drawing needs it)
+       rts
oldturbo !byte $ff

; loadboards: the boards from stu.ini (the built-in ones
; if there is none, or no command interface)
loadboards
        !ifdef INITEST {        ; (a test build: a settings file parsed
        lda #0                  ; from memory, as if read)
        sta nboards
        sta lpos
        lda #$ff
        sta cur
        lda #<s_bini            ; (boards count only from boardlist.ini)
        sta inifn
        lda #<initest
        sta zs
        lda #>initest
        sta zs + 1
-       ldy #0
        lda (zs), y
        beq +
        jsr inich
        inc zs
        bne -
        inc zs + 1
        bne -
+       lda #$0a
        jsr inich
        lda nboards             ; (as iniload: none -> the built-in ones)
        bne +
        jmp builtin
+       lda #1
        sta inifile
        rts
initest !binary "/tmp/test.ini"
        !byte 0
        }
        lda ok_dos              ; (the start-up screen says how it went)
        bne +
        jmp builtin
+       jmp iniload
bootbar !byte 0
bootrow !byte 0                 ; (the start-up screen's next line)
hwname  !fill 24, 0             ; the Ultimate's name (start-up: hwident)

; ------------------------------------------------------------------ fonts
; copy both ROM character sets, then build StrikeTerm's font: the
; lowercase set (mixed case) with the shared font's own characters.
; Reversed copies in 128-255.
; fonts: in the start-up code (boot.asm, at BOOTRUN: start-up only)

; fcorner, fblock: four characters of StrikeTerm's font: round corners (a
; round box is drawn next) or the ROM's quarter blocks (a QR code). The
; ROM's two sets are in RAM under it ($e000) (pointers: the bars' drawing's)
fcorner ldx #0
        !byte $2c
fblock  ldx #8
        lda $01
        pha
        lda #$34                ; (interrupts: irqfe)
        sta $01
        lda #4
        sta gdi
-       lda fcsrc, x
        sta sp2
        lda fcsrc + 1, x
        sta sp2 + 1
        txa
        and #7
        tay
        lda fcdst, y
        sta sd3
        sta sd2
        lda fcdst + 1, y
        sta sd3 + 1
        ora #4                  ; (reversed: + $400)
        sta sd2 + 1
        ldy #7
--      lda (sp2), y
        sta (sd3), y
        eor #$ff
        sta (sd2), y
        dey
        bpl --
        inx
        inx
        dec gdi
        bne -
        pla
        sta $01
        rts
fcsrc   !word FONT_UP + $55 * 8, FONT_UP + $49 * 8, FONT_UP + $4a * 8, FONT_UP + $4b * 8
        !word FONT_LO + G_TL * 8, FONT_LO + G_TR * 8, FONT_LO + G_BL * 8, FONT_LO + G_BR * 8
fcdst   !word FONT_UI + G_TL * 8, FONT_UI + G_TR * 8, FONT_UI + G_BL * 8, FONT_UI + G_BR * 8

; ckpatch: the shared font's own characters (ck.fnt, Chris Kewl's GUI
; Standard) into StrikeTerm's: right and down arrows, a checkerboard, the heart
ckpatch ldx #0
        stx dp
-       lda ckglyph, x
        beq +
        sta dp
        lda #>(FONT_UI >> 3)    ; dp = FONT_UI + 8 * it
        sta dp + 1
        asl dp
        rol dp + 1
        asl dp
        rol dp + 1
        asl dp
        rol dp + 1
        ldy #0
--      inx
        lda ckglyph, x
        sta (dp), y
        eor #$ff
        pha
        lda dp + 1
        ora #4
        sta dp + 1
        pla
        sta (dp), y
        lda dp + 1
        and #$fb
        sta dp + 1
        iny
        cpy #8
        bne --
        inx
        bne -
+       rts
ckglyph
        !byte $5b, $00, $08, $0c, $7e, $7e, $0c, $08, $00
        !byte $60, $18, $18, $18, $18, $7e, $3c, $18, $00
        !byte $6a, $cc, $cc, $33, $33, $00, $00, $00, $00
        !byte $74, $36, $7f, $7f, $7f, $3e, $1c, $08, $00
        !byte 0

G_TL = $6c                      ; the shared font (ck.fnt), with round corners
G_TR = $7b                      ; where it has media keys (not used here)
G_BL = $7c
G_BR = $7e
G_HEART = $74
G_H  = $40                      ; horizontal line (in both sets)
G_V  = $5d                      ; vertical line
G_CHECK = $66                   ; checkerboard

; ------------------------------------------------------------------ raster band
; the raster interrupt: line 249, the status bar (cview.asm); line 10, keys,
; clock, the border closed again; the lost box's font split
irqon   lda #<irq
        sta $0314
        lda #>irq
        sta $0315
        lda #249
        sta $d012
        lda $d011
        and #$7f
        sta $d011
        lda #0
        sta rphase
        lda #$01
        sta $d01a
        sta $d019
        lda #$7f                ; no timer interrupt: an interrupt waiting
        sta $dc0d               ; holds the C64U's turbo CPU back, and the
        lda $dc0d               ; status bar shook. Keys and clock are done
        rts                     ; by the raster interrupt instead (line 10)

irq     lda slon                ; the side borders: an interrupt a line
        beq irqr
        jmp slirq
irqr    lda $d019
        and #$01
        bne +
        lda $dc0d               ; the KERNAL's timer IRQ (keys, clock)?
        bmi irqcia
        jmp brkchk              ; neither: a false one (at turbo speed the
                                ; CPU is back before the 1 MHz chips let go
                                ; of the IRQ line): straight back out
irqcia  cli                     ; acknowledged and opened up, so the border
        jmp $ea31               ; changes can cut in and stay on their line
+       sta $d019
        ldx rphase
        bne +
        lda cview               ; line 247, 1 MHz: the bottom border opened
        bne +                   ; first of all (docs/BARS.md)
        lda uopn
        sta $d011
+
        cpx #8                  ; 8: line 30 (after the top border)
        bne +
        jmp irq30
+       cpx #9                  ; 9: scrollback's font switches
        bne +
        jmp irqcase
+       cpx #4                  ; 4-7: ANSI's background bands 1-4
        bcc +
        jmp irqband
+       cpx #0
        bne +
        lda svon
        bne irqsv
        jsr sbar                ; line 249: the status bar
irqsv   jsr svframe             ; (the saver's count)
        jsr throt               ; (and the baud rate's allowance,
        jsr mtick               ; and ANSI music)
        jsr cvcheck             ; (the turbo running yet?)
        lda cview               ; (without it, straight on: at 1 MHz the
        beq irqp1               ; top bar's line is near)
        lda #14                 ; (NTSC: the band ends at 8 at the latest)
        ldx #1
        jmp irqnext
+       dex
        bne irqp2               ; (by name: it has + labels of its own)
irqp1   jsr $ffea               ; line 14: the clock (UDTIM)
        jsr sbtop               ; the bottom border closed again
        lda #BLACK              ; (vertical blank): border back
        sta $d020
irqit   lda #ITOP - 6           ; line 21: the info line (sbgeo: its place)
        ldx bmsd
        beq +
        lda #43                 ; (or the side bars' set-up)
+       ldx sbsep               ; (1 MHz: no line to meet, only its end:
        beq +                   ; NTSC's was past already, now and then, and
        lda #46                 ; the frame went without its interrupts)
+       sta $d012
        ldx #1                  ; (lines passed meanwhile: forgotten, or one
        stx $d019               ; late frame makes all the next ones late)
        ldx #8
        stx rphase
        cli                     ; then the keys (SCNKEY: up to 16 lines at
        jsr $ff9f               ; 1 MHz, so the next interrupt can cut in)
        jsr rwscan
        lda uifont              ; in the menus: StrikeTerm's font, whatever
        beq +                   ; a board or C= SHIFT did
        sta $d018
+       jmp $ea81
irq30   lda svon                ; the saver showing: no info line, no
        beq irqtop              ; sprites, StrikeTerm's font all the way
        lda #0
        sta $d015
        lda svfnt
        sta $d018
        jmp irq251
irqtop  lda bmsd
        beq +
        jsr slset
        jmp irq251
+       jsr itop                ; (back at line 46)
        jsr bgon                ; ANSI's background sprites: band 0, and
        beq irqnobg             ; an interrupt for each band after it
        jsr bgtop
        lda #90
        ldx #4
        jmp irqnext
irqnobg lda split
        beq irqsb
        lda splitd              ; the board's font at the top
        sta $d018
        jsr sbpre
        lda #SPLIT1 - 3
        ldx #2
        jmp irqnext
irqp2   dex
        bne +
        ldx #SPLIT1
        jsr splwt
        lda #D018_UI            ; the box rows: StrikeTerm's font
        sta $d018
        lda #SPLIT2 - 3
        ldx #3
        jmp irqnext
+       ldx #SPLIT2
        jsr splwt
        lda splitd              ; below the box: the board's font again
        sta $d018
irq251  lda #249
        ldx cview               ; (1 MHz: over a line to get there, and the
        bne *+4                 ; border's opened by 250, a UP9600's byte in
        lda #247                ; between or not; before 248 it'd close)
        ldx bgused              ; (sooner after ANSI's backgrounds: sbar)
        beq +
        lda #240
+       ldx #0
        jmp irqnext
; scrollback (PETSCII): the top row's case, then a switch at each row
; where the kept lines' case changes (sbcase). At turbo speed the font
; goes in as the row's first line starts, before its characters are read;
; at 1 MHz, at the end of the line before it, after that row's last
irqsb   lda sbsn
        bne +
        jsr sbpre
        jmp irq251
+       lda sbtopd
        sta $d018
        lda #0
        sta sbi
        jsr sbpre
        lda sbsl
        sec
        sbc #4                  ; (1 MHz: here already?)
        cmp $d012
        bcc irqcase
        ldx #9
        jmp irqnext
irqcase lda sbsn               ; (scrollback left meanwhile: nothing)
        bne +
        jmp irq251
+       ldy sbi
        lda cview
        beq +
-       lda $d012               ; turbo: on the row's first line
        cmp sbsl, y
        bcc -
        lda sbsd, y
        sta $d018
        jmp ++
+       ldx sbsl, y             ; 1 MHz: on the line before it, about 50
        dex                     ; cycles in (the write lands in cycles
        txa                     ; 58-67: past the last character's read
-       cmp $d012               ; at 54, before the next row's at 15)
        beq +
        bcs -
+       ldx #9
-       dex
        bne -
        lda sbsd, y
        sta $d018
++      iny
        cpy sbsn
        bcs irq251
        sty sbi
        lda sbsl, y
        sec
        sbc #3
        ldx #9
        jmp irqnext
; splwt: to where row line X's font can change, as irqcase does it: with the
; turbo as the line starts, at 1 MHz at the end of the line before
splwt   lda cview
        beq +
-       cpx $d012
        beq splw9
        bcs -
splw9   rts
+       dex
-       cpx $d012
        beq +
        bcs -
+       ldx #8
-       dex
        bne -
        rts
irqband txa                     ; band 1-4 (phase 4-7)
        sec
        sbc #3
        tax
        jsr bgswitch
        ldx bgi
        cpx #4
        bne *+5
        jmp irq251
        lda bgline1 + 1, x      ; the next band's: 3 lines before it
        sec
        sbc #2
        ldx rphase
        inx
irqnext sta $d012
        stx rphase
        jmp $ea81

; the lost box splits the screen: rows 8-16 use StrikeTerm's font, the
; rest keeps the board's font, so its picture isn't turned into letters.
; rows 8 and 16 are blank, so the switch can't be seen
SPLIT1  = 51 + 8 * 8            ; row 8's first line
SPLIT2  = 51 + 17 * 8           ; row 17's
split   !byte 0
uifont  !byte 0
splitd  !byte D018_TERM
rphase  !byte 0
bandcol !byte BLACK

; ------------------------------------------------------------------ command interface
; (the routines of chriskewl/c64u-2600's loader)
!source "uci.asm"               ; (the command interface: the loader has it too)

; ------------------------------------------------------------------ machine check
checks  lda #0
        sta ok_uci
        sta ok_turbo
        sta ok_reu
        sta ok_net
        lda UCMD                ; command interface: reads $c9
        cmp #$c9
        bne +
        inc ok_uci
        inc ok_dos
+       lda $d031               ; turbo registers: $ff when not there
        cmp #$ff
        beq +
trbo    inc ok_turbo            ; (drv.asm: no)
+       lda #$a5                ; REU: its address register holds a value
        sta $df02
        lda #$5a
        sta $df03
        lda $df02
        cmp #$a5
        bne +
        lda $df03
        cmp #$5a
        bne +
        inc ok_reu
+       lda ok_uci
        beq +
        jsr netup
        bcs +
        inc ok_net
+       rts

; netup: carry clear when an interface has an IP address
netup   ldx #3
        lda #$02                ; GET_INTERFACE_COUNT
        jsr cmd3
        jsr udo
        jsr statcode
        bne nonet
        lda RXBUF
        beq nonet
        sta ifcount
        lda #0
        sta ifn
-       ldx #3
        lda #$05                ; GET_IPADDR
        jsr cmd3
        lda ifn
        jsr addch
        jsr udo
        jsr statcode
        bne +
        lda RXBUF
        ora RXBUF + 1
        ora RXBUF + 2
        ora RXBUF + 3
        beq +
        ldx #3                  ; (kept for About)
nipcopy lda RXBUF, x
        sta myip, x
        dex
        bpl nipcopy
        clc
        rts
+       inc ifn
        lda ifn
        cmp ifcount
        bne -
nonet   sec
        rts

ifcount !byte 0
ifn     !byte 0
myip    !byte 0, 0, 0, 0
ok_uci  !byte 0
ok_dos  !byte 0                 ; 1: files: the Ultimate's, or stu.drv's (drv.asm)
ok_turbo !byte 0
ok_reu  !byte 0
ok_net  !byte 0

; ------------------------------------------------------------------ text output (menus)
; everything StrikeTerm prints is ASCII; asc2scr turns it into
; StrikeTerm's font: a-z lowercase, A-Z capitals
asc2scr cmp #$60
        bcc +
        cmp #$7b
        bcs +
        and #$1f                ; a-z -> 1-26
        rts
+       cmp #$40
        bne +
        lda #0
        rts
+       cmp #$5b
        bne +
        lda #27
        rts
+       cmp #$5d
        bne +
        lda #29
        rts
+       cmp #$5f                ; _ : the C64's back arrow (screen code 31)
        bne +
        lda #31
+       rts

; at: sp = SCREEN + row * 40 + col (prow, pcolm)
at      ldx prow
        lda rowlo, x
        clc
        adc pcolm
        sta sp
        lda rowhi, x
        adc #0
        sta sp + 1
        rts

; prints: the 0-terminated ASCII text at dp, at prow/pcolm, color pcl;
; prev = $80 for reversed
prints  jsr at
        ldy #0
-       lda (dp), y
        beq +
        jsr asc2scr
        ora prev
        sta (sp), y
        lda sp + 1              ; color RAM: same offset, $d8 page
        pha
        clc
        adc shcof
        sta sp + 1
        lda pcl
        sta (sp), y
        pla
        sta sp + 1
        iny
        bne -
+       sty plen
        rts

; putc: screen code A at prow/pcolm, color pcl; pcolm += 1
putc    pha
        jsr at
        pla
        ldy #0
        sta (sp), y
        lda sp + 1
        clc
        adc shcof
        sta sp + 1
        lda pcl
        sta (sp), y
        inc pcolm
        rts
shcof    !byte (>COLRAM) - (>SCREEN) ; (its color's place: shbeg's differs)

; fillrow: X copies of screen code A from prow/pcolm, color pcl
fillrow stx fcount
        sta cp
        jsr at
        ldy #0
        lda cp
-       sta (sp), y
        iny
        cpy fcount
        bne -
        lda sp + 1
        clc
        adc shcof
        sta sp + 1
        lda pcl
-       dey
        sta (sp), y
        bne -
        lda pcolm
        clc
        adc fcount
        sta pcolm
        rts
fcount  !byte 0

prow    !byte 0
pcolm   !byte 0
pcl     !byte 0
prev    !byte 0
plen    !byte 0

; cls: menu screen: all spaces, StrikeTerm's font, black
cls                             ; (blank before the font changes)
        ldx #0
-       lda #32
        sta SCREEN, x
        sta SCREEN + $100, x
        sta SCREEN + $200, x
        sta SCREEN + $2e8, x
        lda #LGREY
        sta COLRAM, x
        sta COLRAM + $100, x
        sta COLRAM + $200, x
        sta COLRAM + $2e8, x
        inx
        bne -
        lda #0                  ; (the bar: StrikeTerm's, not the call's
        sta interm              ; keys)
        jsr bmcalc
        inc sdirty              ; (drawn now: a transfer's page doesn't wait
        lda bmode               ; for keys, and would keep the call's)
        bne +
        jsr sbuild
+       jsr palc64              ; (the C64's colors back)
        lda vbmm                ; (from ANSI's picture: between two frames)
        beq +
        jsr vbwait
+       lda #0
        sta bandcol
        sta vbmm                ; (text mode: the status bar keeps it)
        lda $dd00               ; VIC bank 3, text (from ANSI's bitmap)
        and #$fc
        sta $dd00
        lda $d011
        and #$1f                ; (bit 7 clear: it would move the next interrupt)
        sta $d011
        lda uopn                ; (and line 247's, at 1 MHz)
        and #$df
        sta uopn
        lda #$80                ; C= SHIFT locked in the menus
        sta $0291
        lda #D018_UI
        sta $d018
        sta uifont              ; and set back every frame
        lda #1                  ; no KERNAL cursor in the menus
        sta $cc
        lda #BLACK
        sta $d020
        sta $d021
        rts

; vbwait: till the frame's interrupts are done, above the picture
vbwait  lda $a2
-       cmp $a2
        beq -
        rts
; dark: the screen off while it changes (ANSI's: cls does it, when savet is)
dark    lda amode
        bne +
        lda #$0b
        sta $d011
+       rts

; box: rounded frame, top prow, left pcolm, bw wide, bh high, color pcl
box     jsr fcorner
        lda prow
        sta brow
        lda pcolm
        sta bcol
        lda #G_TL
        jsr putc
        lda #G_H
        ldx bw
        dex
        dex
        jsr fillrow
        lda #G_TR
        jsr putc
        ldx bh
        dex
        dex
        stx bcount
-       inc prow
        lda bcol
        sta pcolm
        lda #G_V
        jsr putc
        lda bcol
        clc
        adc bw
        sec
        sbc #1
        sta pcolm
        lda #G_V
        jsr putc
        dec bcount
        bne -
        inc prow
        lda bcol
        sta pcolm
        lda #G_BL
        jsr putc
        lda #G_H
        ldx bw
        dex
        dex
        jsr fillrow
        lda #G_BR
        jsr putc
        rts
brow    !byte 0
bcol    !byte 0
bw      !byte 0
bh      !byte 0
bcount  !byte 0

; printnum: the 24-bit number num (num+2 high) in decimal at prow/pcolm
printnum
        jsr numstr
        jmp prints

; numstr: the 24-bit number num in decimal -> numtxt (0-terminated); dp
; points to it
numstr  ldx #0
        stx ndig
--      lda #0                  ; num /= 10, remainder in A
        ldy #24
-       asl num
        rol num + 1
        rol num + 2
        rol
        cmp #10
        bcc +
        sbc #10
        inc num
+       dey
        bne -
        clc
        adc #$30
        ldx ndig
        sta numbuf, x
        inc ndig
        lda num
        ora num + 1
        ora num + 2
        bne --
        ldx ndig                ; reversed into digits
        ldy #0
-       dex
        lda numbuf, x
        sta numtxt, y
        iny
        cpx #0
        bne -
        lda #0
        sta numtxt, y
        lda #<numtxt
        sta dp
        lda #>numtxt
        sta dp + 1
        rts
num     !byte 0, 0, 0
ndig    !byte 0
numbuf  !fill 10, 0
numtxt  !fill 10, 0


; ------------------------------------------------------------------ board list
; the list's screen: stu.ovl's part 13 (list.asm); what it hands on here
boardlist
        jsr cfdif               ; (settings not saved?)
        lda #13
        jmp ovpart2
; bldial: the board the cursor's on called (a call open: hung up first, if
; that's all right)
bldial  jsr askhang
        bcs boardlist
        jsr selboard
        jmp connect
; bldel: that board out of the list (the edit screen's part does it)
bldel   lda #3
        jsr partload
        bcs boardlist
        lda sel
        jsr bmap
        jmp OVL + 5
; (the question before it)
d_del   !byte 7, 10, WHITE, 1, 1, 2
        !raw "Delete Board", 0, "Delete", 0, "Keep", 0
        !byte 9, 5, WHITE, 3, 0
        !byte 11, 5, LGREY
        !raw "Are you sure you wish to", 0
        !byte 12, 5, LGREY
        !raw "delete this board?", 0
        !byte $ff

; lkind: zd = the short name of the record's kind (C64, ANSI, UTF8 ...)
lkind   ldy #R_TYPE
        lda (dp), y
        beq ++
        cmp #2                  ; (VT102: 3, VT52: 4)
        bcc +
        adc #0
        bne ++
+       ldy #R_CSET
        lda (dp), y
        clc
        adc #1
++      tax
        lda lklo, x
        sta zd
        lda lkhi, x
        sta zd + 1
        rts
lklo    !byte <t_c64, <t_ansi, <t_utf8s, <t_vt102, <t_vt52
lkhi    !byte >t_c64, >t_ansi, >t_utf8s, >t_vt102, >t_vt52

; typetxt: dp = the name of kind A
typetxt tax
        lda knamlo, x
        sta dp
        lda knamhi, x
        sta dp + 1
        rts
knamlo  !byte <t_c64, <t_ansi, <t_ansiu, <t_vt102, <t_vt52
knamhi  !byte >t_c64, >t_ansi, >t_ansiu, >t_vt102, >t_vt52

; kindline: "C64, 40 columns" / "ANSI UTF-8, 80 columns" for kind A,
; columns X, at prow/pcolm
kindline
        stx kcols
        jsr typetxt
        jsr prints
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #<t_comma
        sta dp
        lda #>t_comma
        sta dp + 1
        jsr prints
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda kcols
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #<t_columns
        sta dp
        lda #>t_columns
        sta dp + 1
        jmp prints
kcols   !byte 0

; tbstart / tbadd / tbbar: a bar label made of pieces: numtxt, then the
; texts at A/Y, shown on row 22
tbstart ldy #0
-       lda numtxt, y
        sta tbuf, y
        beq +
        iny
        bne -
+       sty tblen
        rts
tbadd   sta zs
        sty zs + 1
        ldy #0
        ldx tblen
-       lda (zs), y
        sta tbuf, x
        beq +
        inx
        iny
        bne -
+       stx tblen
        rts
tbbar   lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        ldx #22
        lda #LBLUE
        jmp bar
tblen   !byte 0

; selboard: the chosen board's name, host, port, type and columns to the
; session
selboard
        lda sel
        jsr bmapr
        ldx #0
        jsr cpyname
        lda sel
        jsr bmapr
        lda dp
        clc
        adc #R_HOST
        sta dp
        bcc +
        inc dp + 1
+       jsr cpyhost
        lda sel
        jsr bmapr
        ldy #R_PORT
        lda (dp), y
        sta port
        iny
        lda (dp), y
        sta port + 1
        ldy #R_TYPE
        lda (dp), y
        sta btype
        ldy #R_COLS
        lda (dp), y
        sta bcols
        ldy #R_CSET
        lda (dp), y
        sta bcset
        lda cfcon               ; by modem, or the network (Connect With)
        sta bmodem
        jmp bxtake              ; (its notes and hotkeys: notes.asm)

cpyname ldy #0
-       lda (dp), y
        sta bname, y
        beq +
        iny
        cpy #31
        bne -
        lda #0
        sta bname, y
+       rts

cpyhost ldy #0
-       lda (dp), y
        sta bhost, y
        beq +
        iny
        cpy #63
        bne -
        lda #0
        sta bhost, y
+       rts

tmp     !word 0
lrow_   !byte 0
sel     !byte 0
ltop    !byte 0                 ; (the list's top line)
nboards !byte 0
btype   !byte 0                 ; the session's board: 0 C64, 1 ANSI
bcols   !byte 40
bcset   !byte 0                 ; 0 CP437, 1 UTF-8 (ANSI boards)
port    !word 0
bname   !fill 32, 0
bhost   !fill 64, 0
online  !byte 0
haveterm !byte 0
sock    !byte 0

; ------------------------------------------------------------------ connect
; connect: the call: stu.ovl's part 10 (dial.asm: the network or
; the modem), at OVL
connect lda #10
        jsr partload
        bcs +
        jmp OVL
+       jmp partmiss

; freshterm: a new screen for the session's board: ANSI's or the C64's
freshterm
        lda cfbst               ; (CONFIG's Bars at Start)
        eor #1
        ldx cfbar
        cpx #B_OFF
        bne +
        lda #0
+       sta rwon
        lda #0
        sta rwdr
        ldx #0                  ; (C64 80: a C64 board in 80 columns, on
        lda btype               ; the ANSI screen)
        bne +
        lda bcols
        cmp #80
        bne ++
        inx
+       stx p80
        jmp atermfresh
++      stx p80
        jmp termfresh

; ------------------------------------------------------------------ the terminal
; termfresh: a new board screen, cleared, in lower/upper case (what C64
; boards expect, as with CCGMS and Novaterm; a board can switch with
; CHR$(142) and CHR$(14))
termfresh
        jsr vbwait              ; (blank at once: the KERNAL's clearing shows)
        ldx #0
        lda #32
-       sta SCREEN, x
        sta SCREEN + $100, x
        sta SCREEN + $200, x
        sta SCREEN + $2e8, x
        inx
        bne -
        jsr palc64
        lda #0
        sta amode
        sta vbmm
        lda $dd00               ; VIC bank 3, text
        and #$fc
        sta $dd00
        lda #$1b
        sta $d011
        lda #D018_TERM | 2
        sta $d018
        jsr rowsall
        lda #BLACK
        sta $d020
        sta $d021
        lda #LGREY
        sta $0286
        lda #0                  ; C= SHIFT works in the terminal
        sta $0291
        sta uifont
        sta tsaved
        sta acur
        lda #1                  ; not the KERNAL's blinking cursor:
        sta $cc                 ; StrikeTerm's steady one
        lda #$93
        jsr CHROUT
        jmp ashow

freshgo jsr freshterm           ; (from the call's code at OVL, which the bars'
terminal                        ; sprites are drawn over)
        lda #$ff                ; (OVL is ANSI's sprites now, not a part)
        sta ovcur
        lda #1                  ; (the bar: the call's keys)
        sta interm
        inc sdirty
        lda #GREEN
        ldx online
        bne +
        lda #RED
+       sta bandcol
tloop   jsr ablink              ; (a blinking cursor, if CONFIG says)
        jsr rwsync              ; (the bars on the first and last rows)
        jsr bgsync              ; (ANSI's papers to the sprites)
        lda online
        beq tkey
        lda xrxn                ; (bytes a transfer read past its end)
        beq tnread
        sta rxlen
        lda #0
        sta xrxn
        beq tshow
tnread  jsr netread             ; board -> screen
tshow   lda rxlen
        beq +
        cmp #8                  ; (the saver: idle from 0, as with a key;
        bcc *+5                 ; not for a few bytes: boards send some
        jsr svreset             ; now and then to see if you're there)
        jsr rwhide
        jsr ahide
        jsr showrx
        jsr ashow
+       lda xauto               ; a transfer's signature: Auto-Start
        beq tsnoat
        jmp termxfer
tsnoat  lda online
        bne tkey
        jmp lost                ; the board hung up
tkey    jsr rwkey
        bcc +
        jmp sbedit              ; C= SHIFT + F3: the Status Bar Editor
+
        jsr GETIN
        beq tloop
        tax                     ; C= F1 / F3 / F5 / F7: StrikeTerm's (with
        lda $028d               ; C= held the KERNAL gives the shifted
        and #$02                ; codes, F2 / F4 / F6 / F8; SHIFT's go to
        beq tnocbm              ; the board)
        txa
        cmp #$89                ; C= F1: the session page
        bne +
        jmp session
+       cmp #$8a                ; C= F3: the transfer page
        bne +
        jmp termxfer
+       cmp #$8b                ; C= F5: scrollback
        bne +
        jmp scrollb
+       cmp #$8c                ; C= F7: hang up (Yes / No)
        bne tnocbm
        lda online
        beq +
        jmp thang
+       jmp tloop
tnocbm  txa
        ldx online
        bne ++
        cmp #$8c                ; offline: F8 the board list (the board's
        bne +                   ; screen kept first: F3 Session brings it
        jsr savet               ; back, and scrollback keeps it)
        jmp boardlist
+       jmp tloop               ; other keys go nowhere
++      pha
        jsr ahide
        pla
        ldx amode
        beq +
        ldx p80                 ; (C64 80: PETSCII as it is)
        bne +
        jsr akey                ; ANSI: as ASCII
        jmp tsent
+       jsr netsend
tsent   jsr ashow
        lda online              ; the line went while sending
        bne +
        jmp lost
+       jmp tloop

        !if NOCHECK = 1 {
; fakeconn: (VICE test build) a pretend connection: keys echo locally,
; F7 drops the line
fakeconn
        lda #1
        sta online
        sta haveterm
        sta sreset              ; (the status bar's time from 0)
        jsr sbreset             ; (no scrollback yet)
        lda #0
        sta rxcount
        sta rxcount + 1
        sta rxcount + 2
        sta txcount
        sta txcount + 1
        sta txcount + 2
        lda $a2
        sta tstart
        lda $a1
        sta tstart + 1
        lda $a0
        sta tstart + 2
        jsr freshterm
        lda btype
        bne fakeansi
        jsr ahide
        ldx #0
-       lda fakehello, x
        beq +
        jsr CHROUT
        inx
        bne -
+       jsr ashow
        jmp terminal
fakeansi
        lda #<fakeans           ; through the ANSI decoder, as a board's
        sta zs                  ; bytes would be
        lda #>fakeans
        sta zs + 1
        lda sel                 ; (the UTF-8 page: UTF-8 boards, and any
        bne ++                  ; but the first, to test the CP437 switch)
        lda bcset
        beq +
++      lda #<fakeutf           ; (a UTF-8 board: its own page)
        sta zs
        lda #>fakeutf
        sta zs + 1
+
        jsr ahide
-       ldy #0
        lda (zs), y
        beq +
        jsr ansiout
        inc zs
        bne -
        inc zs + 1
        bne -
+       jsr ashow
        jmp terminal
fakeans !byte $1b
        !raw "[2J", $1b, "[1;33mPretend ANSI board", $1b, "[0m (VICE test build)", $0d, $0a, $0a
        !byte $c9
        !fill 30, $cd
        !byte $bb, $0d, $0a, $ba
        !raw $1b, "[44;37m Box lines, blocks: "
        !byte $b0, $b1, $b2, $db, $dc, $df, $20, $20, $20, $20
        !raw $1b, "[0m"
        !byte $ba, $0d, $0a, $c8
        !fill 30, $cd
        !byte $bc, $0d, $0a, $0a
        !raw $1b, "[31mred ", $1b, "[32mgreen ", $1b, "[33mbrown ", $1b, "[34mblue "
        !raw $1b, "[35mmagenta ", $1b, "[36mcyan ", $1b, "[37mwhite", $0d, $0a
        !raw $1b, "[1;31mred ", $1b, "[32mgreen ", $1b, "[33myellow ", $1b, "[34mblue "
        !raw $1b, "[35mmagenta ", $1b, "[36mcyan ", $1b, "[37mwhite", $1b, "[0m", $0d, $0a, $0a
        !raw "The quick brown fox jumps over the lazy dog. 0123456789 !@#$%^&*()[]{}<>", $0d, $0a
        !raw "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG. gjpqy "
        !byte $84, $81, $94, $8e, $99, $9a, $e1, $0d, $0a, $0a
        !raw $1b, "[12;50H", $1b, "[7m At row 12, column 50 ", $1b, "[0m"
        !raw $1b, "[14;1HKeys echo here (cursor keys too). F7 drops the line. C= F1: session.", $0d, $0a
        !raw $1b, "[16;1H", $1b, "[5;44;37m iCE: blink as a bright blue paper ", $1b, "[0m "
        !raw $1b, "[103;30m 103: bright yellow paper ", $1b, "[0m", $0d, $0a
        !raw "A tune plays (ESC[M ... Ctrl-N)."
        !raw $1b, "[18;1H"
        !raw $1b, "[0m", $1b, "[20;1H", $1b, "[44;37m", "  A blue bar, the whole width (sprites behind it)  "
        !raw $1b, "[K", $1b, "[0m", $1b, "[22;3H"
        !raw $1b, "[0;1;30;45m", $1b, "[0;1;35;45m  apply    ", $1b, "[0m "
        !raw $1b, "[38;2;255;255;0;48;2;0;0;170m true color ", $1b, "[0m "
        !raw $1b, "[1musername", $1b, "[0;1;30m:", $1b, "[0m", $1b, "[23;3H"
        !byte $de
        !raw $1b, "[30;47m1", $1b, "[37;40m"
        !byte $dd
        !raw "Intl ", $de, $1b, "[30;47mA", $1b, "[37;40m", $dd, " Chat", $1b, "[24;3H"
        !raw $1b, "[MFT150L8O3CDEFGAB>C4", $0e
        !raw $1b, "[6n", 0
!source "fakeutf.asm"
fakehello
        !byte $05, $0e, $93
        !pet "Pretend board (VICE test build)", $0d, $0d
        !byte $9e
        !pet "Keys echo here. F7 drops the line.", $0d
        !byte $9a
        !pet "C= F1: the session page.", $0d, $0d
        !byte $1e, $12
        !pet " reversed "
        !byte $92, $8e, $0d
        !pet "upper case set now: "
        !byte $73, $71, $61, $7a, $0d, 0
        }

; netread: up to 240 bytes from the board into RXBUF + 2; rxlen; online = 0
; when the board closed the connection
netread
        !if NOCHECK = 1 {
        lda ok_uci
        bne +
        lda #0
        sta rxlen
        rts
+
        }
        ldy #240                ; CONFIG's baud rate: no more than allowed
        lda cfthr
        beq +
        ldy allow
        bne +
        sty rxlen               ; (none yet)
        rts
+       sty rdmax
        bit mon                 ; a modem call: from the ring
        bpl +
        lda #<RXBUF
        sta dp
        lda #>RXBUF
        sta dp + 1
        lda rdmax
        jsr mrecv
        bcs nrnone
        tax
        bne nrgot
nrnone  lda #0
        sta rxlen
        rts
+       ldx #3
        lda #$10                ; READ_SOCKET
        jsr cmd3
        lda sock
        jsr addch
        lda rdmax
        jsr addch
        lda #0
        jsr addch
        jsr udo
        lda #0
        sta rxlen
        jsr statcode
        cmp #0
        bne +
nrgot   lda RXBUF
        sta rxlen
        jsr capwrite            ; (a capture: the bytes as they came)
        lda #<(RXBUF + 2)       ; (and the call's bytes, always: the
        ldy #>(RXBUF + 2)       ; session page saves them)
        ldx rxlen
        jsr rawadd
        jmp netsub
+       cmp #2                  ; 02,NO DATA
        bne +
        rts
+       lda #0                  ; 01,CONNECTION CLOSED BY HOST (or worse)
        sta online
        rts

; showrx: the received bytes through the telnet filter to the screen
showrx  lda amode               ; PETSCII without the turbo: petfast.asm
        ora cview
        bne ++
        jsr pfchk
        beq +
        lda #1
        jsr partload
        bcs ++
        jsr PFAST
+       jmp PFAST + 3
pfchk   lda ovcur               ; Z: it's there
        cmp #OVFAST
        rts
++      ldx #0
-       stx rxi
        lda RXBUF + 2, x
        jsr telnet
        inc rxcount
        bne +
        inc rxcount + 1
        bne +
        inc rxcount + 2
+       ldx rxi
        inx
        cpx rxlen
        bne -
        rts
rxi     !byte 0
rxlen   !byte 0
rdmax   !byte 0

; telnet: bytes from the board. IAC (255) starts a telnet command: an
; option request gets an answer (StrikeTerm will do nothing, but lets the
; board echo and suppress go-ahead); IAC IAC is a real 255 (PETSCII pi);
; IAC followed by anything else wasn't a command, so both are printed.
telnet  ldx tstate
        bne tstat1
        cmp #$ff
        bne tout1
        inc tstate              ; (1)
        rts
tstat1  cpx #1
        bne tstat2
        ldx #0
        stx tstate
        cmp #$ff                ; IAC IAC: a 255
        beq tout1
        cmp #$fa                ; SB: skip to IAC SE
        bne +
        ldx #3
        bne tstset
+       cmp #$fb                ; WILL / WONT / DO / DONT: the option follows
        bcc +
        sta tverb
        lda #2
        sta tstate
        rts
+       cmp #$f0                ; other telnet commands: ignored
        bcs ++
        pha                     ; not a command: print both
        lda #$ff
        jsr tout
        pla
tout1   jmp tout
++      rts
tstat2  cpx #2
        bne tstat3
        sta topt
        lda #0
        sta tstate
        lda #1                  ; (a negotiation: this board speaks telnet)
        sta tnseen
        lda tverb
        cmp #$fd                ; DO x -> WONT x
        bne +
        lda #$fc
        bne tanswer
+       cmp #$fb                ; WILL x -> DO (echo, SGA) or DONT
        bne ++
        lda topt
        cmp #1
        beq +
        cmp #3
        beq +
        lda #$fe
        bne tanswer
+       lda #$fd
        bne tanswer
++      rts                     ; WONT / DONT: nothing to say
tstat3  cpx #3                  ; inside SB: wait for IAC
        bne tstat4
        cmp #$ff
        bne +
        lda #4
        sta tstate
+       rts
tstat4  ldx #3                  ; IAC SE ends it; anything else: still inside
        cmp #$f0
        bne +
        ldx #0
+
tstset  stx tstate
        rts

tout    jsr mpwatch             ; (a Multi-Punter name line, remembered)
        jsr xwatch              ; (a transfer's signature; a file's name)
        ldx xauto               ; (a transfer starts: the rest not shown)
        beq tout0
        rts
tout0   cmp #0
        beq +
        ldx amode
        beq tout64
        ldx p80
        beq +
        ldx #VT_PET
        jmp vtcall
+       jmp ansiout
tout64  jsr sbpet               ; (what scrolls away: scrollback)
        jsr CHROUT
        lda #0                  ; as C64 terminals do after every byte: no
        sta $d4                 ; quote mode (a " in the art would print the
        sta $d8                 ; cursor moves after it), no inserts left,
        ldx #24                 ; and no 80-column logical lines (a line
-       lda $d9, x              ; filled to its end isn't joined to the next;
        ora #$80                ; an insert can join others)
        sta $d9, x
        dex
        bpl -
+       rts

; tanswer: IAC A topt to the board
tanswer sta TXB + 1
        lda #$ff
        sta TXB
        lda topt
        sta TXB + 2
        lda #3
        sta txn
        jmp netsendb

tstate  !byte 0
tverb   !byte 0
topt    !byte 0

; netsend: the key in A to the board
netsend sta TXB                 ; one byte
        lda #1
        sta txn
; netsendb: txn bytes of TXB to the board
netsendb
        !if NOCHECK = 1 {
        lda ok_uci
        bne +
        ldx #0                  ; VICE test build: the pretend board echoes
-       cpx txn
        beq ++
        stx txi
        lda TXB, x
        cmp #$88                ; F7: pretend the board hung up
        bne +++
        lda #0
        sta online
        rts
+++     jsr tout
        inc txcount
        ldx txi
        inx
        bne -
++      rts
+
        }
        bit mon                 ; a modem call
        bpl +
        lda txn
        ldx #<TXB
        ldy #>TXB
        jmp mputp
+       ldx #3
        lda #$11                ; WRITE_SOCKET
        jsr cmd3
        lda sock
        jsr addch
        ldx #0
-       cpx txn
        beq +
        stx txi
        lda TXB, x
        jsr addch
        inc txcount
        bne ++
        inc txcount + 1
        bne ++
        inc txcount + 2
++      ldx txi
        inx
        bne -
+       jsr udo
        jsr statcode
        beq +
        lda #0                  ; the write failed: the line is gone
        sta online
+       rts
txn     !byte 0
txi     !byte 0

hangup  jsr capoff              ; (a capture ends with the call)
        !if NOCHECK = 1 {
        lda ok_uci
        bne +
        lda #0
        sta online
        rts
+
        }
        bit mon                 ; a modem call
        bpl +
        jmp mhang
+       ldx #3
        lda #$09                ; CLOSE_SOCKET
        jsr cmd3
        lda sock
        jsr addch
        jsr udo
        lda #0
        sta online
        rts

rxcount !byte 0, 0, 0
txcount !byte 0, 0, 0
tstart  !byte 0, 0, 0
tnow    !byte 0, 0, 0

; ------------------------------------------------------------------ keeping the board's screen
; savet: the board's screen, colors, case and cursor to the side
; savet only once: a board screen already saved isn't saved again (from
; the board list, the screen showing is the list, not the board's)
savet   lda tsaved
        beq +
        rts
+       inc tsaved
        jsr rwhide              ; the bars off its rows
        jsr ahide               ; the cursor off the board's screen
        lda amode               ; ANSI: its screen stays in bank 2. A blank
        beq +                   ; one of StrikeTerm's now: a part to OVL is
        jmp cls                 ; over the bottom bar's sprites there (1 MHz)
+
        lda #1                  ; cursor off, and its character put back
        sta $cc
        lda $cf
        beq +
        ldy $d3
        lda $ce
        sta ($d1), y
        lda #0
        sta $cf
+       ldx #0
-       lda SCREEN, x
        sta SAVESCR, x
        lda SCREEN + $100, x
        sta SAVESCR + $100, x
        lda SCREEN + $200, x
        sta SAVESCR + $200, x
        lda SCREEN + $300, x
        sta SAVESCR + $300, x
        lda COLRAM, x
        sta SAVECOL, x
        lda COLRAM + $100, x
        sta SAVECOL + $100, x
        lda COLRAM + $200, x
        sta SAVECOL + $200, x
        lda COLRAM + $300, x
        sta SAVECOL + $300, x
        inx
        bne -
        ldx #ZPSAVE_LEN - 1
-       lda ZPSAVE_START, x
        sta zpsave, x
        dex
        bpl -
        lda $d018
        sta s_d018
        lda $0291
        sta s_shl
        lda $0286
        sta s_col
        lda $c7
        sta s_rvs
        lda $d4
        sta s_quote
        lda $d8
        sta s_ins
        lda $d021
        sta s_bg
        rts

; restt: the board's screen back, exactly as it was (SIDAmp's way: black
; first, then everything, then show it, so no one sees the change)
restt   lda amode
        beq +
; abars: ANSI's screen shown, its bars drawn first
abars   lda #$ff                ; (OVL is its sprites again: drawn first)
        sta ovcur
        sta sdf2
        lda #1
        sta interm
        jsr sbuild
        lda #0
        sta sdf2
        sta tsaved
        jsr vbwait
        jsr ascreen
        jmp ashow
+       lda #$0b                ; screen off while it changes
        sta $d011
        ldx #0
-       lda SAVESCR, x
        sta SCREEN, x
        lda SAVESCR + $100, x
        sta SCREEN + $100, x
        lda SAVESCR + $200, x
        sta SCREEN + $200, x
        lda SAVESCR + $300, x
        sta SCREEN + $300, x
        lda SAVECOL, x
        sta COLRAM, x
        lda SAVECOL + $100, x
        sta COLRAM + $100, x
        lda SAVECOL + $200, x
        sta COLRAM + $200, x
        lda SAVECOL + $300, x
        sta COLRAM + $300, x
        inx
        bne -
        ldx #ZPSAVE_LEN - 1
-       lda zpsave, x
        sta ZPSAVE_START, x
        dex
        bpl -
        lda #0
        sta uifont
        sta tsaved
        lda s_d018
        sta $d018
        lda s_shl
        sta $0291
        lda s_col
        sta $0286
        lda s_rvs
        sta $c7
        lda s_quote
        sta $d4
        lda s_ins
        sta $d8
        lda s_bg
        sta $d021
        lda #0                  ; (saved without the cursor)
        sta acur
        lda #$1b                ; screen on
        sta $d011
        jmp ashow

zpsave  !fill ZPSAVE_LEN, 0
s_d018  !byte 0
s_shl   !byte 0
tsaved  !byte 0
s_col   !byte 0
s_rvs   !byte 0
s_quote !byte 0
s_ins   !byte 0
s_bg    !byte 0

; termxfer: C= F3: the transfer page straight from the board's screen;
; back to it after
termxfer
        lda online
        beq +
        lda xok
        bne ++
+       lda #0                  ; (no transfer here: no Auto-Start)
        sta xauto
        jmp tloop
++      jsr dark                ; black while switching
        jsr savet
        lda #$1b
        sta $d011
        jsr xfer
        lda xterm
        cmp #2
        beq sshelp
        jmp backterm            ; (Back too: from where it came)

; ------------------------------------------------------------------ session page (C= F1)
session jsr dark                ; black while switching (SIDAmp's way)
        lda haveterm
        beq +
        jsr savet
+
sessin  lda #0
sessin1 sta spfirst
        lda #11                 ; (sesspage.asm: A = the key that left it)
        jsr partload
        bcs sslist
        jsr OVL
        cmp #1                  ; Save Whole Call (bufsave.asm)
        bne +
        lda #19
        jsr partload
        jsr OVL
        lda #1
        bne sessin1
+       cmp #$88
        bne +
sshelp  lda #2                  ; (Help, then here again)
        jmp helpa
+       cmp #$8a                ; F4, offline: Redial
        bne +
        jmp connect
+       cmp #$86                ; F3: file transfers (xfer.asm)
        bne +
        jsr xfer
        lda xterm               ; (F1 Term there, or Back to Board; F7 Help)
        cmp #2
        beq sshelp
        cmp #1
        beq backterm
        sta xrxn                ; (the page's own UCI calls reuse RXBUF:
        jmp sessin              ; what was left there is gone)
+       cmp #$89                ; F2: the board list
        bne backterm
sslist  jmp boardlist
spfirst !byte 0

backterm
        lda haveterm
        bne +
        jmp boardlist
+       jsr restt
        jmp terminal

secs    !byte 0
mins    !byte 0
hrs     !byte 0

; div24: num /= X, remainder in A
div24   stx dvsr
        lda #0
        ldy #24
-       asl num
        rol num + 1
        rol num + 2
        rol
        cmp dvsr
        bcc +
        sbc dvsr
        inc num
+       dey
        bne -
        rts
dvsr    !byte 0

; ------------------------------------------------------------------ connection lost
lost    jsr capoff              ; (the line's gone: a capture ends)
        jsr tdlg                ; (the board's last screen is kept)
        lda #RED
        sta bandcol
        lda #<d_lost
        ldy #>d_lost
        jsr gdlg
        pha
        jsr tdone
        pla
        bne +
        jmp connect             ; redial
+       cmp #1
        bne +
        jsr restt               ; the board's last screen
        jmp terminal
+       jmp boardlist
d_lost  !byte 8, 9, LRED, 2, 1, 3
        !raw "Connection Lost", 0, "Redial", 0, "View", 0, "List", 0
        !byte 10, 5, WHITE, 3
        !raw " hung up.", 0
        !byte 11, 5, LGREY
        !raw "You were on for ", 4, ".", 0
        !byte $ff

; ------------------------------------------------------------------ overlays
; code used only on its own screen, kept under the I/O chips (1, the edit
; screen) or the KERNAL (2: setup needed, About) and brought out to OVL
; when it's wanted. OVL is ANSI's background sprites: not shown then, and
; drawn again when the board's screen is (bgall)
edit    lda #3                  ; (the edit screen: stu.ovl's 4th)
        jmp ovpart2
about   lda #0                  ; F6: About, F5: Config, F7: Help (the
        sta hlpto               ; parts of stu.ovl, in the REU)
        lda #22
        jmp ovpart2
helpc   lda #1                  ; (from Config)
        !byte $2c
help    lda #0
helpa   sta hlpto               ; (A: where it goes back to)
        lda #21
        jmp ovpart2
; helpbk: back from Help to where it was opened: 0 the board list, 1 Config,
; 2 the Session page, 4 and 5 the Status Bar Editor
hlpto   !byte 0
quip    !byte 0                 ; (About's next light red words)
helpbk  ldx hlpto
        beq hlplist
        dex
        beq config
        dex
        bne *+5
        jmp sessin
        cpx #3 - 1
        bne *+5
        jmp barcfg
        jmp sbed1
hlplist jmp boardlist
config  jsr cfkeep               ; (cfgmods.asm at CFMODS: cfkeep)
        lda #2
ovpart2 pha
        jsr partload
        pla
        bcs +
        jmp OVL                 ; (its first bytes: jmp to its pages)
+       jmp partmiss
; cfkeep: CONFIG's modules code (stu.ovl's 10th part, cfgmods.asm)
; at CFMODS, what's there (the board screen's keep) to the REU first (bank
; 1, $a800: after the modules' list); cfrest puts it back, cfexit too and goes to the board list
CFKREU  = >($8000 + 9 * (OVLEND - OVL))
cfkeep  lda cfin
        beq +
        rts
+
        inc cfin
        lda #$90
        jsr cfdma0
        ldx #5                  ; the code (bank 0)
        lda #$91
        jsr cfdma
        ldx #10                 ; the words: part 14 (rph's)
        lda rph
        sta cfdt + 13
        sta cfdt + 23
        sta cfdt + 28
        sta cfdt + 33
        lda #$91
        jmp cfdma
svofk   lda #2                  ; (the board list's key $01: start-up's
svgo    sta wsset               ; question) saving.asm, to do A
        lda #25
        jmp ovpart2
; Config's Modem Setup: the modem found first (Test Modem's part), then its
; own (msgo); cfmset1: found again after a change
cfmset  lda #0
        sta mspend
cfmset1 ldx #t_msrd1 - t_msrd - 1
-       lda t_msrd, x
        sta CFTXT + $6c0, x     ; (that part's title)
        dex
        bpl -
        lda #1
        !byte $2c
cfmtst  lda #0                  ; Config's Test Modem
        sta mtset
        lda #15
        !byte $2c
msgo    lda #16
        jmp ovpart2
cfmtb   ldx mtset               ; back to Config (A: cfmsg)
        beq +
        jsr cfwords
        lda #0
        sta mtset
+       sta cfmsg
        jmp config
; mswords: Modem Setup's words and the rest of it in, the modules' code to
; the REU; cfwords: Config's own again
mswords lda cfwin
        bne +
        inc cfwin
        ldx #25
        lda #$90
        jsr cfdma
+       ldx #20
        jsr cfget
        ldx #30
        bne cfget
cfwords lda cfwin
        beq +
        dec cfwin
        ldx #25
        jsr cfget
        ldx #10
cfget   lda #$91
        jmp cfdma
+       rts
cfwin   !byte 0                 ; 1: Modem Setup's words are in
mtset   !byte 0                 ; 1: Modem Setup
mtonl   !byte 0                 ; (online, before the modem was opened)
mspend  !byte 0                 ; Modem Setup: 1 back after a change, 2 to save
t_msrd  !raw "Reading Modem", 0
t_msrd1
cfexit  jsr cfrest
        jmp boardlist
cfrest  lda cfin
        beq cfr9
        dec cfin
        lda #0
        sta cfwin
        lda #$91
cfdma0  pha                     ; the board screen's keep and the ANSI font's
        ldx #0                  ; first 7 pages, to the REU or back (A)
        jsr cfdma
        ldx #15
        pla
cfdma   pha
        ldy #0
-       lda cfdt, x
        sta REUC64 + 1, y       ; (the C64's page, the REU's 0 and page, its
        inx                     ; bank; then how many pages)
        iny
        cpy #4
        bne -
        lda cfdt, x
        sta REULEN + 1
        lda #0
        sta REUC64
        sta REULEN
        sta REUCTL
        pla
        sta REUCMD
        rts
cfdt    !byte >CFMODS, 0, $a8, 1, 8
        !byte >CFMODS, 5, CFKREU, 0, 8
        !byte >CFTXT, 5, >(2 * (OVLEND - OVL)), 1, 7 ; (5: its first bytes)
        !byte >CFTXT, 0, $a1, 1, 7
        !byte >CFTXT, 5, >(5 * (OVLEND - OVL)), 1, 7
        !byte >CFMODS, 0, $f0, 1, 8 ; (the modules' code's keep)
        !byte >CFMODS, 5, >(6 * (OVLEND - OVL)), 1, 8
CFTXT   = $7800
cfr9    rts
cfin    !byte 0
address lda #4                  ; (F5: any address: the writer's part of
        jsr partload             ; stu.ovl)
        bcs +
        jmp OVL + 5
+       jmp partmiss

; wrsave: the settings files written (inisave, stu.ovl's 5th part);
; carry set if they couldn't be
wrsave  lda #4
        jsr partload
        bcs +
        jmp OVL
+       ldx #2
        rts
; ovload: overlay A at OVL (if it isn't there now)
ovload  cmp ovcur
        beq +
        sta ovcur
        tay
        lda ovpg - 1, y
        sta bicnt
        ldx ovkeep - 1, y       ; from its page under the chips or ROM
        lda #0
        ldy #>OVL               ; to OVL
        jsr bicopyn
        jsr bgall
+       rts
ovcur   !byte 0
ovpg    !byte OV1PG, OV2PG

; partload: overlay 3 (A = 0: About) or 4 (1: Help) from stu.ovl
; in StrikeTerm's folder to OVL; carry set if it isn't there, or isn't
; this build's (its bytes 3-4 are this program's end_of_program). The file
; is About, padded to OVL's size, then Help; it is assembled with this
; program's labels: tools/build.sh
PARTID   = OVL + 3
OVLPARTS = 26                   ; About, Help, CONFIG, the edit screen,
                                ; the writer (and Quick Connect), the C64 80
                                ; and ANSI fonts, the VT area's two codes,
                                ; CONFIG's Modules page, the call (dial),
                                ; the session page (in the REU to $ec00: the
                                ; saver's SVREU above)
OVLPG   = >(OVLEND - OVL)
OVLP2   = 12                    ; the first part in the other bank
EDWREU  = (20 - OVLP2) * (OVLEND - OVL)  ; the board editor's words there
partload sta partw
        clc
        adc #3
        cmp ovcur
        beq partok
        lda partreu              ; kept in the REU since start-up: from there
        !if NOCHECK = 1 {       ; (VICE: the test puts stu-vice.ovl's part
        beq partchk              ; at OVL)
        } else {
        beq partbad
        }
        lda #$91
        jsr partdma
        jsr bgall
partchk  lda PARTID               ; this build's?
        cmp #<end_of_program
        bne partbad
        lda PARTID + 1
        cmp #>end_of_program
        bne partbad
        lda partw
        clc
        adc #3
        sta ovcur
partok   clc
        rts
partbad  sec
        rts
        !if NOCHECK = 0 {
; partrd: OVL's size of the file (or to its end) to OVL, a page at a time
partrd   lda #<OVL
        sta dp
        lda #>OVL
        sta dp + 1
        lda #OVLPG
        sta partn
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
        dec partn
        bne -
+       rts
        }
partn    !byte 0
partw    !byte 0
partreu  !byte 0                 ; 1: both parts in the REU (bank 0, $8000)
partst   !byte 0                 ; start-up: 0 there, 1 not there, 2 another
                                ; version's

; partopen: OPEN_FILE stu.ovl to read, in StrikeTerm's folder;
; carry set if it can't be. (OVL no longer holds an overlay)
partopen lda #$ff
        sta ovcur
        lda ok_dos
        beq ++
        jsr cdhome
        bcs ++
        lda #$02                ; OPEN_FILE, to read
        jsr dos
        lda #$01
        jsr addch
        lda #<s_ovl
        sta zs
        lda #>s_ovl
        sta zs + 1
        jsr addstr
        jmp dosok
++      sec
        rts

; partdma: part partw of the file between OVL and the REU (bank 0: About at
; $8000, Help at $8900, above the boards), command A ($90 keep, $91 fetch)
partdma  pha
        lda #<OVL
        sta REUC64
        lda #>OVL
        sta REUC64 + 1
        lda #0
        sta REUADR
        sta REUCTL
        ldx partw               ; (part w: $8000 + w * OVL's pages; from 13
        ldy #0                  ; on in a bank of their own: scroll.asm)
        lda #$80
        cpx #OVLP2
        bcc +
        txa
        sbc #OVLP2
        tax
        ldy rph
        lda #0
+       sty REUADR + 2
-       dex
        bmi +
        clc
        adc #>(OVLEND - OVL)
        jmp -
+       sta REUADR + 1
        lda #<(OVLEND - OVL)
        sta REULEN
        lda #>(OVLEND - OVL)
        sta REULEN + 1
        pla
        jmp rgop                ; (a UP9600's bytes can't wait: in pieces)

; partpre (start-up): stu.ovl looked at (partst), and with an REU
; both parts kept there, so Help and About open with no file reading
partpre  lda #1
        sta partst
        lda #0
        sta partreu
        !if NOCHECK = 0 {
        !ifdef UPTEST {         ; (its REU has the parts already)
        sta partst
        inc partreu
        rts
        }
        jsr partopen
        bcs ++
        lda #0                  ; About first: its stamp
        sta partw
        jsr partrd
        lda PARTID
        cmp #<end_of_program
        bne +
        lda PARTID + 1
        cmp #>end_of_program
        bne +
        lda #$90                ; into the REU, and the other parts after
        jsr partdma              ; it (Help, CONFIG)
-       inc partw
        jsr bspin
        jsr partrd
        lda #$90
        jsr partdma
        lda partw
        cmp #OVLPARTS - 1
        bne -
        lda #0
        sta partst
        lda #OVLPARTS - 1 + 3   ; (the last part is at OVL now)
        sta ovcur
        inc partreu
        jmp +++
+       lda #2                  ; another version's
        sta partst
+++     jsr fclose
        jsr bgall
++
        }
        rts
s_ovl   !raw "stu.ovl", 0

; partmiss: a screen without its file
partmiss lda #<d_miss
        ldy #>d_miss
        jsr gdlg
        jmp boardlist
d_miss  !byte 7, 10, LRED, 0, 0, 1
        !raw "Missing File", 0, "Try Again", 0
        !byte 9, 5, WHITE
        !raw "stu.ovl isn't there.", 0
        !byte 11, 5, LGREY
        !raw "It goes next to stu.prg, from", 0
        !byte 12, 5, LGREY
        !raw "the same version.", 0
        !byte $ff
ovkeep  !byte >OV1KEEP, >OV2KEEP

; ------------------------------------------------------------------ quit (F8)
quit    lda online              ; a call open: that first
        beq qnocall
        lda #<d_qcall
        ldy #>d_qcall
        jsr gdlg
        bcs qstay
        lda cfdirty             ; settings not saved?
        beq qgo
qsave   lda #<d_qsave
        ldy #>d_qsave
        jsr gdlg
        cmp #1
        beq qgo
        bcs qstay
        lda mdunsv              ; (the modules' too)
        beq +
        jsr cfkeep
        jsr CFMODS
        lda #1
        jsr CFMODS + 18
+       lda #5                  ; (the settings file)
        jsr svgo
        jmp qgo
qnocall lda cfdirty
        bne qsave
        lda #<d_quit
        ldy #>d_quit
        jsr gdlg
        bcc qgo
qstay   jmp boardlist
qgo
         jsr mstop
        jsr palc64
        lda online
        beq +
        jsr hangup
+       jsr moff                ; (the modem let go)
        lda oldturbo            ; the speed it had before
        cmp #$ff
        beq +
        sta $d031
+       sei
        lda #0                  ; the status bar's sprites off
        sta $d015
        lda #$31                ; KERNAL's IRQ back
        sta $0314
        lda #$ea
        sta $0315
        lda #0
        sta $d01a
        lda $dd00               ; VIC bank 0
        ora #$03
        sta $dd00
        lda #$04
        sta $0288
        lda #$15
        sta $d018
        lda #0
        sta $0291
        cli
        jmp $fce2               ; reset
d_quit  !byte 7, 9, WHITE, 1, 1, 2
        !raw "Quit", 0, "Quit", 0, "Stay", 0
        !byte 9, 5, WHITE
        !raw "Leave StrikeTerm Ultimate?", 0
        !byte 11, 5, LGREY
        !raw "Your settings are saved.", 0
        !byte $ff
d_qcall !byte 7, 9, WHITE, 1, 1, 2
        !raw "Quit", 0, "Quit", 0, "Stay", 0
        !byte 9, 5, WHITE
        !raw "Hang up and quit?", 0
        !byte 11, 5, LGREY
        !raw "This ends your ", 2, "call.", 0
        !byte $ff
d_qsave !byte 7, 10, WHITE, 2, 2, 3
        !raw "Quit", 0, "Save", 0, "Quit", 0, "Stay", 0
        !byte 9, 5, WHITE
        !raw "Save your settings first?", 0
        !byte 11, 5, LGREY
        !raw "Quit without saving loses", 0
        !byte 12, 5, LGREY
        !raw "what you changed in Config.", 0
        !byte $ff

; ------------------------------------------------------------------ text (ASCII)
t_c64   !raw "C64", 0
t_ansi  !raw "ANSI", 0
t_comma !raw ", ", 0
t_utf8s !raw "UTF8", 0
t_vt102 !raw "VT102", 0
t_vt52  !raw "VT52", 0
t_ansiu !raw "ANSI UTF-8", 0
t_columns !raw " Columns", 0
; blsave (the board list's *): "Saving..." on its hint line, the file
; written, the list again
blsave  lda ok_dos
        beq +
        ldx #21
        lda #<t_saving
        ldy #>t_saving
        jsr hint
        jsr wrsave              ; (the writer: stu.ovl)
        bcc +
        lda #<d_nosave
        ldy #>d_nosave
        jsr gdlg
+       jmp boardlist
d_nosave !byte 7, 9, LRED, 0, 0, 1
        !raw "Not Saved", 0, "OK", 0
        !byte 9, 5, WHITE
        !raw "The boards couldn't be saved.", 0
        !byte 11, 5, LGREY
        !raw "They're as you see them here.", 0
        !byte $ff

; favmap: the favorites view's map (fmap: line -> board, nfav of them)
favmap  lda #0
        sta nfav
        lda favon
        beq +++
        ldx #0
-       cpx nboards
        beq +++
        stx fmx
        txa
        jsr recptr
        ldy #R_FAV
        lda (dp), y
        beq +
        lda fmx
        ldy nfav
        sta fmap, y
        inc nfav
+       ldx fmx
        inx
        bne -
+++     rts
; bmap: list line A -> its board (the same, unless favorites); X, Y kept
bmap    pha
        lda favon
        bne +
        pla
        rts
+       pla
        stx fmx2
        tax
        lda fmap, x
        ldx fmx2
        rts
; bmapr: bmap, then recptr
bmapr   jsr bmap
        jmp recptr
favon   !byte 0                 ; 1: the favorites only (F4)
nfav    !byte 0
fmx     !byte 0
fmx2    !byte 0
fmap    !fill 250, 0            ; (MAXBR boards at most: boards.asm)
t_help  !raw "Help", 0
t_f1    !raw "F1", 0
t_f2    !raw "F2", 0
t_f3    !raw "F3", 0
t_f4    !raw "F4", 0
t_f5    !raw "F5", 0
t_f6    !raw "F6", 0
t_f7    !raw "F7", 0
t_f8    !raw "F8", 0
t_return !raw "RETURN", 0
t_crsr  !raw "CRSR", 0
t_fieldw !raw "Field", 0
t_anykey !raw "Press any key for the board list", 0

; ipstr: "Network: a.b.c.d" in ipbuf
ipstr   ldx #0
-       lda t_net, x
        beq +
        sta ipbuf, x
        inx
        bne -
+       stx ipx
        lda #0
        sta ipn
--      ldy ipn
        lda myip, y
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        ldy #0
        ldx ipx
-       lda numtxt, y
        beq +
        sta ipbuf, x
        inx
        iny
        bne -
+       inc ipn
        lda ipn
        cmp #4
        beq +
        lda #'.'
        sta ipbuf, x
        inx
        stx ipx
        jmp --
+       lda #0
        sta ipbuf, x
        rts
ipbuf   !fill 28, 0
ipx     !byte 0
ipn     !byte 0
t_net   !raw "Network: ", 0
t_backw !raw "Back", 0

!source "boards.asm"
!source "modhook.asm"            ; (the resident module: ANSI music, ...)
!source "saver.asm"
!source "xfer.asm"
!source "bgansi.asm"
!source "bars.asm"
!source "capture.asm"
!source "palette.asm"
!source "ansi.asm"
!source "cview.asm"
!source "utf8tab.asm"
!source "gui.asm"
!source "dialog.asm"
!source "scroll.asm"
!source "clock.asm"
!source "modem.asm"


rowlo   !for r, 0, 24 { !byte <(SCREEN + r * 40) }
rowhi   !for r, 0, 24 { !byte >(SCREEN + r * 40) }

; brkchk (irq: neither the raster's nor the timer's): a BRK while the KERNAL
; is out comes here by irqfe (its P above the KERNAL's own frame); else a
; false interrupt. brkh ($0316, once stu.ovl is in): the crash screen,
; crash.asm, from the REU to OVL
brkchk  tsx
        lda $0104, x
        and $0108, x
        and #$10
        bne brkh
        jmp $ea81
brkh    sei
        lda #$36
        sta $01
        ldx #8
-       lda crdma, x
        sta REUC64, x
        dex
        bpl -
        lda rph
        sta REUADR + 2
        lda #$91
        sta REUCMD
        jmp OVL
crdma   !word OVL, (23 - OVLP2) * (OVLEND - OVL)
        !byte 0
        !word $1200
        !byte 0, 0

end_of_program
        !if end_of_program > BOARDS { !error "program runs into the boards" }
; then the high code: run at $c600-$cfff, copied there by ansiinit
HICODE  = $c600
hitail
        !pseudopc HICODE {
!source "config.asm"
!source "watch.asm"             ; (what the terminal watches for)
!source "sdraw.asm"             ; (the bars' text to their sprites)
!source "notes.asm"             ; (a board's notes and hotkeys)
!source "ansi256.asm"           ; (ANSI's 256 colors as its 16)
!source "acolors.asm"
        }
hiend
        !if hiend - hitail > $a00 { !error "the high code is over 2.5K" }
; then the built-in boards: kept under the I/O chips ($d000) from start-up,
; brought out to BIRUN ($a000, the ANSI bitmap's room) when they're used
BIRUN   = $a000
BIKEEP  = $d000
bitail
        !pseudopc BIRUN {
; ------------------------------------------------------------------ built-in boards
; used when there is no stu.ini: name, host (ASCII,
; 0-terminated), port (word), type (0 C64, 1 ANSI), columns. From the
; Telnet BBS Guide, December 2026.
builtins !word b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12, b13
NBUILT  = 13
        !ifndef UPANSI { UPANSI = 0 }
        !if UPANSI = 1 {
b1      !raw "ANSI", 0, "ansi.test", 0
        !word 23
        !byte 1, 80, 0
        } else {
        !if UPANSI = 2 {
b1      !raw "Modem Commands", 0, "at", 0
        !word 23
        !byte 1, 40, 0
        } else {
b1      !raw "Cottonwood BBS", 0, "cottonwoodbbs.dyndns.org", 0
        !word 6502
        !byte 0, 40, 0
        }
        }
b2      !raw "Particles! BBS", 0, "particlesbbs.dyndns.org", 0
        !word 6400
        !byte 0, 40, 0
b3      !raw "The Oasis BBS", 0, "oasisbbs.hopto.org", 0
        !word 6400
        !byte 0, 40, 0
b4      !raw "The Cabin BBS", 0, "thecabinbbs.com", 0
        !word 6400
        !byte 0, 40, 0
b5      !raw "Citadel 64", 0, "citadel64.thejlab.com", 0
        !word 6400
        !byte 0, 40, 0
b6      !raw "C64U Club", 0, "c64u.club", 0
        !word 6400
        !byte 0, 40, 0
b7      !raw "Taco Pronto", 0, "tacopronto.bbs.io", 0
        !word 2064
        !byte 0, 40, 0
b8      !raw "RetroBBS", 0, "lu8fjh-c64.ddns.net", 0
        !word 6402
        !byte 0, 40, 0
b9      !raw "RetroCampus ANSI", 0, "bbs.retrocampus.com", 0
        !word 8088              ; its DOS CP437 port (23 asks; 6 picks it)
        !byte 1, 80, 0
b10     !raw "RetroCampus PETSCII", 0, "bbs.retrocampus.com", 0
        !word 6510
        !byte 0, 40, 0
b11     !raw "RetroCampus Linux", 0, "bbs.retrocampus.com", 0
        !word 8086              ; its Telnet Linux port: UTF-8
        !byte 1, 80, 1
b12     !raw "Clutch BBS", 0, "clutchbbs.com", 0
        !word 23                ; Mystic: DOS ANSI, 80 columns
        !byte 1, 80, 0
b13     !raw "WORD BBS", 0, "wordbbs.hopto.org", 0
        !word 64128
        !byte 0, 40, 0
        }
biend
BILEN   = biend - bitail
        !if BILEN > $300 { !error "the built-in boards are over 3 pages" }
HDKEEP  = $d700                 ; (the side bars' sprites under it: $d2c0)
BARSU   = HDKEEP
hdtail                          ; the side bars' drawing (under the I/O chips)
        !pseudopc HDKEEP {
!source "barsu.asm"
        }
hdend
; and the overlays (see ovload)
OV1PG   = 0                     ; (overlay 1, the edit screen: now in
                                ; stu.ovl)
OV2PG   = 0                     ; (overlay 2, the writer: now in
                                ; stu.ovl too)
VTKEEP  = $f800                 ; the VT area, under the KERNAL: VT102 and
                                ; VT52's code or C64 80's (stu.ovl's
                                ; parts 7 and 8: vt102.asm, vt80.asm)
; and the start-up screen, copied to BOOTRUN by ansiinit
BOOTRUN = $b000
bttail
        !pseudopc BOOTRUN {
!source "boot.asm"
        }
btend
BOOTPG  = >(btend - bttail + 255)
        !if btend - bttail > $f00 { !error "the start-up screen is over $f00 (ANSI's bitmap ends at $bf40)" }
TAILEND = $9800                 ; (the loader's buffers: it brings no more in)
        !if btend > TAILEND { !error "the program's tail is past TAILEND" }
        !if hdend - hdtail > $900 { !error "the side bars' drawing is over 9 pages" }
        !if * > TAILEND { !error "the program's tail runs past TAILEND (nothing there before the copies; the test build reaches into the buffers, unused before them)" }
        !if * > TAILEND { !error "the program's tail runs past TAILEND (nothing there before the copies; the test build reaches into the buffers, unused before them)" }
                                ; (ANSI's colors at $8000, the sprites at
                                ; $8400 and $8600 come after the copies)
        !if $8000 + (OVLP2 - 1) * (OVLEND - OVL) + $400 > SVREU { !error "stu.ovl's parts run into the saver's copy in the REU (SVREU)" }
        !ifndef UPTEST { !if end_of_program > STMSET { !error "the program runs into the module area (STMSET, MSLOT)" } }
