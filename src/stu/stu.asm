; StrikeTerm Ultimate v0.4 (test build)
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
; Assemble: acme -f cbm -o st-ultimate.prg stu.asm

        !cpu 6502

        !ifndef NOCHECK { NOCHECK = 0 }   ; 1: skip the machine check (VICE)

; ------------------------------------------------------------------ hardware
UCTL    = $df1c                 ; command interface: control / status
UCMD    = $df1d                 ; command bytes; reads $c9 when present
UDAT    = $df1e                 ; response data
USTA    = $df1f                 ; status text

SCREEN  = $c000
COLRAM  = $d800
FONT_UP = $e000                 ; ROM uppercase/graphics set
FONT_LO = $e800                 ; ROM lowercase/uppercase set
FONT_UI = $f000                 ; StrikeTerm's own font
D018_TERM = $08                 ; screen $c000, font $e000 (+2: $e800)
D018_UI   = $0c                 ; screen $c000, font $f000

!source "../modules/stmapi.asm" ; (the module API: MSLOT, MBUF, STMSET ...)
OVL     = $8600                 ; overlays run here (ANSI's background
OVLEND  = $8f00                 ; sprites' room, BGSPR; up to MBUF)
OV1KEEP = $d600                 ; overlay 1 kept under the I/O chips,
OV2KEEP = $f800                 ; 2 under the KERNAL
SAVESCR = $9000
SAVECOL = $9400
RXBUF   = $9800                 ; 512
CMDBUF  = $9a00                 ; 256
STAT    = $9b00                 ; 64
TXB     = $9b40                 ; bytes to send (64)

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

; zero page ($fb-$fe are free for programs; $02 too)
dp      = $fb                   ; data pointer (command replies, text)
sp      = $fd                   ; screen pointer
cp      = $02                   ; (one byte) temp
; BASIC never runs, so its zero page is ours too
zs      = $10                   ; source pointer
zd      = $12                   ; destination pointer
ab      = $14                   ; ANSI: bitmap pointer
fp      = $16                   ; ANSI: font pointer

; ------------------------------------------------------------------ start
!source "macros.asm"
!source "xdefs.asm"
!source "hint.asm"                ; (tools/build.sh: a test build's folder, STU_HOME)
        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start

start   sei
        cld
        ldx #$ff
        txs
        lda #$36                ; BASIC ROM out: RAM at $a000 (ANSI's
        sta $01                 ; screen is read back there)
        jsr fonts               ; fonts -> $e000-$ffff (RAM under ROM)
        jsr ansiinit            ; ANSI's font, right-hand copy
        lda $dd02               ; VIC bank 3
        ora #$03
        sta $dd02
        lda $dd00
        and #$fc
        sta $dd00
        lda #$c0                ; the KERNAL's screen is at $c000
        sta $0288
        lda #BLACK
        sta $d020
        sta $d021
        lda #$80                ; C= SHIFT locked: StrikeTerm owns the case
        sta $0291
        jsr sbinit              ; the status bar's sprites
        jsr irqon
        cli
        lda #D018_UI
        sta $d018
        jsr $e544               ; clear the screen, line links for $c000

        lda cfbar               ; (no status bar on the start-up screen:
        sta bootbar             ; its setting kept, for the file to change)
        lda #1
        sta cfbar
recheck jsr checks              ; the start-up screen (overlay 2): the
        lda ok_reu              ; machine first (the REU's size for it)
        beq +
        jsr reusize
+       jsr boot1_
        bcc +                   ; (something needed missing: a key, again)
-       jsr GETIN
        beq -
        jmp recheck
+       jsr turboon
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
        lda cfbar
        sta bootbar
        lda #1
        sta cfbar
        jsr boot2_              ; the folder and the boards
        jsr partpre              ; st-ultimate.ovl (into the REU, if any)
        lda #7                  ; (the VT area's code: the clock's there)
        jsr vtimg
        jsr xpre                ; st-ultimate.xfr (into the REU's bank 1)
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
        jsr capply              ; the settings from the file at work
        lda cflist              ; (CONFIG: all the boards, or favorites)
        sta favon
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

; loadboards: the boards from st-ultimate.ini (the built-in ones
; if there is none, or no command interface)
loadboards
        !ifdef INITEST {        ; (a test build: a settings file parsed
        lda #0                  ; from memory, as if read)
        sta nboards
        sta lpos
        lda #$ff
        sta cur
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
        lda ok_uci              ; (the start-up screen says how it went)
        bne +
        jmp builtin
+       jsr findhome
        jmp iniload
bootbar !byte 0
bootrow !byte 0                 ; (the start-up screen's next line)
hwname  !fill 24, 0             ; the Ultimate's name (start-up: hwident)

; ------------------------------------------------------------------ fonts
; copy both ROM character sets, then build StrikeTerm's font: the
; lowercase set (mixed case) with the graphics it lacks put into slots
; it doesn't need: rounded corners, heart. Reversed copies in 128-255.
fonts   lda #$33                ; character ROM at $d000 (I/O off)
        sta $01
        ldx #0
-       !for i, 0, 15 {
        lda $d000 + i * 256, x
        sta FONT_UP + i * 256, x
        }
        inx
        bne -
-       !for i, 0, 7 {
        lda $d800 + i * 256, x
        sta FONT_UI + i * 256, x
        }
        inx
        bne -
        ldy #0                  ; patches: from the uppercase set
-       lda patch_src, y
        beq +
        jsr patchone
        iny
        bne -
+       lda #$36                ; (BASIC stays out)
        sta $01
        rts

; patchone: copy uppercase-set glyph patch_src,y to StrikeTerm's font slot
; patch_dst,y (and its reverse to slot + 128)
patchone
        lda patch_src, y
        jsr glyphaddr           ; dp = FONT_UP + A * 8
        lda dp                  ; source: the same glyph in the character ROM
        sta sp                  ; ($e000 reads the KERNAL ROM while $01 = $33)
        lda dp + 1
        sec
        sbc #(>FONT_UP) - $d0
        sta sp + 1
        lda patch_dst, y
        jsr glyphaddr           ; destination: StrikeTerm's font
        lda dp + 1
        clc
        adc #(>FONT_UI) - (>FONT_UP)
        sta dp + 1
        tya
        pha
        ldy #7
-       lda (sp), y
        sta (dp), y
        eor #$ff
        pha
        lda dp + 1              ; reverse: + 128 chars = + $400
        clc
        adc #4
        sta dp + 1
        pla
        sta (dp), y
        lda dp + 1
        sec
        sbc #4
        sta dp + 1
        dey
        bpl -
        pla
        tay
        rts

; glyphaddr: dp = FONT_UP + A * 8
glyphaddr
        sta dp
        lda #0
        sta dp + 1
        asl dp
        rol dp + 1
        asl dp
        rol dp + 1
        asl dp
        rol dp + 1
        lda dp + 1
        clc
        adc #>FONT_UP
        sta dp + 1
        rts

G_TL = $5b                      ; StrikeTerm's font: rounded corners, heart
G_TR = $5c
G_BL = $5e
G_BR = $5f
G_HEART = $1c
G_H  = $40                      ; horizontal line (in both sets)
G_V  = $5d                      ; vertical line
G_CHECK = $66                   ; checkerboard
patch_src !byte $55, $49, $4a, $4b, $53, 0
patch_dst !byte G_TL, G_TR, G_BL, G_BR, G_HEART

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

irq     lda $d019
        and #$01
        bne +
        lda $dc0d               ; the KERNAL's timer IRQ (keys, clock)?
        bmi irqcia
        jmp $ea81               ; neither: a false one (at turbo speed the
                                ; CPU is back before the 1 MHz chips let go
                                ; of the IRQ line): straight back out
irqcia  cli                     ; acknowledged and opened up, so the border
        jmp $ea31               ; changes can cut in and stay on their line
+       sta $d019
        ldx rphase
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
        jsr svframe             ; (the saver's count)
        lda svon
        bne irqsv
        jsr sbar                ; line 249: the status bar
irqsv   jsr throt               ; (and the baud rate's allowance,
        jsr mtick               ; and ANSI music)
        jsr cvcheck             ; (the turbo running yet?)
        lda #10
        ldx #1
        jmp irqnext
+       dex
        bne +
        jsr $ffea               ; line 10: the clock (UDTIM) and the keys
        jsr $ff9f               ; (SCNKEY), once a frame
        jsr sbtop               ; the bottom border closed again
        lda #BLACK              ; (vertical blank): border back
        sta $d020
        lda uifont              ; in the menus: StrikeTerm's font, whatever
        beq nouif               ; a board or C= SHIFT did
        sta $d018
nouif   lda #ITOP - 6           ; line 29: the info line
        ldx #8
        jmp irqnext
irq30   lda svon                ; the saver showing: no info line, no
        beq irqtop              ; sprites, StrikeTerm's font all the way
        lda #0
        sta $d015
        lda #D018_UI
        sta $d018
        jmp irq251
irqtop  jsr itop                ; (back at line 46)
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
        lda #SPLIT1
        ldx #2
        jmp irqnext
+       dex
        bne +
        lda #D018_UI            ; the box rows: StrikeTerm's font
        sta $d018
        lda #SPLIT2
        ldx #3
        jmp irqnext
+       lda splitd              ; below the box: the board's font again
        sta $d018
irq251  lda #249
        ldx #0
        jmp irqnext
; scrollback (PETSCII): the top row's case, then a switch at each row
; where the kept lines' case changes (sbcase). At turbo speed the font
; goes in as the row's first line starts, before its characters are read;
; at 1 MHz, at the end of the line before it, after that row's last
irqsb   lda sbsn
        beq irq251
        lda sbtopd
        sta $d018
        lda #0
        sta sbi
        lda sbsl
        sec
        sbc #3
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
irqband txa                     ; band 1-4 (phase 4-7)
        sec
        sbc #3
        tax
        jsr bgswitch
        ldx bgi
        cpx #4
        beq irq251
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
SPLIT1  = 51 + 8 * 8 + 3        ; inside row 8
SPLIT2  = 51 + 16 * 8 + 3       ; inside row 16
split   !byte 0
uifont  !byte 0
splitd  !byte D018_TERM
rphase  !byte 0
bandcol !byte BLACK

; ------------------------------------------------------------------ command interface
; (the routines of chriskewl/c64u-2600's loader)
; ucmd: send cmdlen bytes of CMDBUF, push, wait for the answer
ucmd    lda UCTL
        and #$08
        beq +
        lda #$08                ; clear an old error
        sta UCTL
+       lda UCTL
        and #$30
        beq +
        lda #$04                ; not idle: abort what was going on
        sta UCTL
-       lda UCTL
        and #$30
        bne -
+       ldx #0
-       lda CMDBUF, x
        sta UCMD
        inx
        cpx cmdlen
        bne -
        lda #$01                ; push
        sta UCTL
uwait   lda UCTL
        and #$01                ; command still pending
        bne uwait
unext   lda UCTL
        bmi +                   ; data available
        and #$30
        cmp #$20                ; Data Last (nothing more)
        bne unext
+       rts

; uread: this answer's data to (dp), status text to STAT; cnt += bytes
uread   ldy #0
-       lda UCTL
        bpl +
        lda UDAT
        sta (dp), y
        inc dp
        bne ++
        inc dp + 1
++      inc cnt
        bne -
        inc cnt + 1
        jmp -
+       ldx #0
-       bit UCTL
        bvc +
        lda USTA
        cpx #62
        bcs -
        sta STAT, x
        inx
        bne -
+       lda #0
        sta STAT, x
        rts

uack    lda UCTL
        and #$30
        pha
        lda #$02
        sta UCTL
        pla
        rts

; udo: send the command, read every packet of the answer to RXBUF
udo     lda #<RXBUF
        sta dp
        lda #>RXBUF
        sta dp + 1
; udodp: the same, the answer to (dp)
udodp   lda #0
        sta cnt
        sta cnt + 1
        jsr ucmd
--      jsr uread
        jsr uack
        cmp #$30
        bne +
        jsr unext
        jmp --
+       rts

; statcode: A = the status's first two digits as a number (0 = OK)
statcode
        lda STAT
        sec
        sbc #$30
        asl
        sta cp
        asl
        asl
        clc
        adc cp                  ; * 10
        sta cp
        lda STAT + 1
        sec
        sbc #$30
        clc
        adc cp
        rts

cmd3    sta CMDBUF + 1          ; start a command: target X, command A
        stx CMDBUF
        lda #2
        sta cmdlen
        rts

addch   ldx cmdlen
        sta CMDBUF, x
        inc cmdlen
        rts

cnt     !word 0
cmdlen  !byte 0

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
+       lda $d031               ; turbo registers: $ff when not there
        cmp #$ff
        beq +
        inc ok_turbo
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
+       lda ok_uci              ; needed: an Ultimate's command interface,
        and ok_net              ; the network and its REU (every Ultimate
        and ok_reu              ; has one: the boards and the modules live
        !if NOCHECK = 1 { lda #1 } ; there). The turbo (C64U, U64) is
        sta allok               ; welcome, not needed
        rts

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
ok_turbo !byte 0
ok_reu  !byte 0
ok_net  !byte 0
allok   !byte 0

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
        adc #(>COLRAM) - (>SCREEN)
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
        adc #(>COLRAM) - (>SCREEN)
        sta sp + 1
        lda pcl
        sta (sp), y
        inc pcolm
        rts

; fillrow: X copies of screen code A from prow/pcolm, color pcl
fillrow sta cp + 0
        stx fcount
-       lda cp + 0
        jsr putc
        dec fcount
        bne -
        rts
fcount  !byte 0

prow    !byte 0
pcolm   !byte 0
pcl     !byte 0
prev    !byte 0
plen    !byte 0

; cls: menu screen: all spaces, StrikeTerm's font, black
cls     lda #0                  ; (the bar: StrikeTerm's, not the call's
        sta interm              ; keys)
        inc sdirty
        jsr palc64              ; (the C64's colors back)
        lda #0
        sta bandcol
        sta vbmm                ; (text mode: the status bar keeps it)
        lda $dd00               ; VIC bank 3, text (from ANSI's bitmap)
        and #$fc
        sta $dd00
        lda $d011
        and #$9f
        sta $d011
        lda #$80                ; C= SHIFT locked in the menus
        sta $0291
        lda #D018_UI
        sta $d018
        sta uifont              ; and set back every frame
        lda #1                  ; no KERNAL cursor in the menus
        sta $cc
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
        lda #BLACK
        sta $d020
        sta $d021
        rts

; header: the name line, row 0
header  +put 0, 8, WHITE, t_name1
        +put 0, 19, YELLOW, t_name2
        +put 0, 28, LGREY, t_ver
        rts

; bar: row X: a line, with the label at dp centered and reversed in color A
bar     sta barcol
        stx prow
        lda #0
        sta pcolm
        lda #DGREY
        sta pcl
        lda #G_H
        ldx #40
        jsr fillrow
        ldy #0                  ; label length
-       lda (dp), y
        beq +
        iny
        bne -
+       sty plen
        lda #38                 ; its first column: a space, the label,
        sec                     ; a space, centered
        sbc plen
        lsr
        sta bl0
        sta pcolm
        lda barcol
        sta pcl
        lda #$a0                ; reversed space
        jsr putc
        +rev $80
        jsr prints
        lda bl0
        sec
        adc plen
        sta pcolm
        lda #$a0
        jsr putc
        +rev 0
        lda pcolm
        sta bl1                 ; the first column after it
        ldx prow                ; the line's colors
        lda rowlo, x
        sta zs
        sta zd
        lda rowhi, x
        sta zs + 1
        clc
        adc #>(COLRAM - SCREEN)
        sta zd + 1
        ldy #1
-       cpy bl0                 ; d: the distance from the label
        bcs +
        tya
        eor #$ff
        sec
        adc bl0                 ; bl0 - y
        jmp ++
+       cpy bl1
        bcc +++                 ; (the label itself)
        tya
        sec
        sbc bl1
        clc
        adc #1                  ; y - bl1 + 1
++      ldx #DGREY              ; SIDAmp's: lit near the label
        cmp #5
        bcs +
        ldx #MGREY
        cmp #3
        bcs +
        ldx #LGREY
+       txa
        sta (zd), y
+++     iny
        cpy #39
        bne -
        lda #32                 ; the ends blank
        ldy #0
        sta (zs), y
        ldy #39
        sta (zs), y
        rts
barcol  !byte 0
bl0     !byte 0
bl1     !byte 0

; box: rounded frame, top prow, left pcolm, bw wide, bh high, color pcl
box     lda prow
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
LTOP    = 3                     ; the list: screen rows 3-15
LROWS   = 13

boardlist
        jsr cls
        jsr header
        jsr favmap              ; (F4: favorites only)
        lda #<t_blist
        ldy #>t_blist
        ldx favon
        beq +
        lda #<t_favt
        ldy #>t_favt
+       sta dp
        sty dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +put 2, 1, DGREY, t_hname
        +put 2, 25, DGREY, t_hport
        +put 2, 30, DGREY, t_htype
        +put 2, 36, DGREY, t_hcol
        ldx nboards             ; after the boards: Quick Connect, then Add a
        cpx maxb                ; board (unless the list is full)
        bcs +
        inx
+       lda favon               ; (favorites: only them)
        beq +
        ldx nfav
        beq +
        dex
+       stx lslast
        lda sel                 ; (a board taken away: the list is shorter)
        cmp lslast
        bcc +
        beq +
        lda lslast
        sta sel
+       lda lslast              ; a shorter list: no blank lines under it
        sec                     ; (ltop at most entries - LROWS)
        sbc #LROWS - 1
        bcs +
        lda #0
+       cmp ltop
        bcs +
        sta ltop
+       jsr seetop
        jsr listrows
        jsr details
        jsr listbar
        +fkey 23, 0, t_f1, t_connect, 1
        lda online              ; F3: lit only with a session to go back to
        ora haveterm
        bne +
        +fkey 23, 11, t_f3, t_session, 0
        jmp ++
+       +fkey 23, 11, t_f3, t_session, 1
++      +fkey 23, 22, t_f5, t_help, 1
        +fkey 23, 31, t_f7, t_config, 1
        lda cfdirty             ; (unsaved settings: a red * before F7)
        beq +
        +put 23, 30, RED, t_rstar
+
        +fkey 24, 0, t_f2, t_edit, 1
        lda favon
        bne +
        +fkey 24, 11, t_f4, t_favs, 1
        jmp ++
+       +fkey 24, 11, t_f4, t_allw, 1
++
        +fkey 24, 22, t_f6, t_about, 1
        +fkey 24, 33, t_f8, t_quit, 1
blkeys  jsr GETIN
        beq blkeys
        cmp #$11                ; CRSR down
        bne +
        lda sel
        cmp lslast              ; (the last line)
        beq blkeys
        sta oldsel
        inc sel
        jsr movesel
blk3    jmp blkeys              ; (the keys again: a jump within reach)
+       cmp #$91                ; CRSR up
        bne +
        lda sel
        beq blkeys
        sta oldsel
        dec sel
        jsr movesel
        jmp blkeys
+       cmp #$0d                ; RETURN / F1: connect
        beq +
        cmp #$85
        bne ++
+       jsr selnone
        bcs blk3
        lda favon               ; (favorites: every line is a board)
        bne blcall
        lda sel
        cmp nboards
        bcc blcall
        bne +
        jmp address             ; (on Quick Connect: its page)
+       jmp edit                ; (on Add a board: the edit screen)
blcall  jsr askhang             ; (a call open: hang it up? Yes / No)
        bcc +
        jmp boardlist
+       jsr selboard
        jmp connect
++      cmp #$89                ; F2: edit the board, or add one
        bne +
        jsr selnone
        bcs blk3
        lda favon
        bne blf2
        lda sel
        cmp nboards
        beq blk3                ; (not Quick Connect)
blf2    jmp edit
+       cmp #$86                ; F3: back to the session, if one is open
        bne +
        lda online
        ora haveterm
        beq blk3
        jmp session
+       cmp #$87                ; F5: help
        bne +
        jmp help
+       cmp #$8a                ; F4: favorites only, or all again
        bne +
        lda favon
        eor #1
        sta favon
        lda #0
        sta sel
        sta ltop
        jmp boardlist
+       cmp #'*'                ; *: favorite on or off
        bne ++
        jsr selnone
        bcs blk2
        lda favon
        bne +
        lda sel
        cmp nboards
        bcs blk2
+       lda sel
        jsr bmapr
        ldy #R_FAV
        lda (dp), y
        eor #1
        sta (dp), y
        jsr recput
        jmp blsave              ; (saved to the file, the list again)
++
+       cmp #$88                ; F7: config
        bne +
        jmp config
+       cmp #$8b                ; F6: about
        bne +
        jmp about
+       cmp #$8c                ; F8: quit
        bne +
        jmp quit
+       cmp #$14                ; DEL: take the board away (Yes / No)
        bne +
        jsr selnone
        bcs +
        lda favon
        bne ++
        lda sel
        cmp nboards
        bcs +
++
        lda #<t_qdel
        ldy #>t_qdel
        jsr ask
        bcs ++
        lda #3                  ; (the edit screen's delete: st-ultimate.ovl)
        jsr partload
        bcs ++
        lda sel
        jsr bmap
        jmp OVL + 5
++      jmp boardlist
+
blk2    jmp blkeys

; seetop: ltop so that sel is on the screen; carry set if ltop changed
seetop  lda ltop
        sta oldtop
        lda sel
        cmp ltop
        bcs +
        sta ltop                ; above: it becomes the top line
        jmp ++
+       sec
        sbc #LROWS - 1
        bcc ++
        beq ++
        cmp ltop
        bcc ++
        sta ltop                ; below: it becomes the bottom line
++      lda ltop
        cmp oldtop
        beq +
        sec
        rts
+       clc
        rts
oldtop  !byte 0

; movesel: the cursor moved: redraw only the line it left, the line it
; is on, and the text in the details box (all lines if the list scrolled)
movesel jsr seetop
        bcc +
        jsr listrows
        jmp detailtext
+       lda oldsel
        sta lrow
        jsr listrow
        lda sel
        sta lrow
        jsr listrow
        jsr lsbar               ; (the two lines covered its column)
        jmp detailtext

; lsbar: a longer list than the screen: c64u-2600's scroll bar in column
; 39, a checkered track, the marker at row 3 + ltop * 12 / (entries - 13)
lsbar   ldx lslast              ; the entries
        inx
        stx lsn
        txa
        cmp #LROWS + 1
        bcc lsret
        +rev 0
        lda #LTOP
        sta prow
-       lda #39
        sta pcolm
        lda #DGREY
        sta pcl
        lda #$66                ; the track
        jsr putc
        inc prow
        lda prow
        cmp #LTOP + LROWS
        bne -
        lda #0                  ; ltop * 12 (16 bits)
        sta lsq
        sta lsq + 1
        ldx #12
-       lda lsq
        clc
        adc ltop
        sta lsq
        bcc +
        inc lsq + 1
+       dex
        bne -
        lda lsn                 ; / (entries - 13)
        sec
        sbc #LROWS
        sta lsd
        ldx #0
-       lda lsq
        sec
        sbc lsd
        tay
        lda lsq + 1
        sbc #0
        bcc +
        sta lsq + 1
        sty lsq
        inx
        bne -
+       cpx #LROWS              ; (12 at most)
        bcc +
        ldx #LROWS - 1
+       txa
        clc
        adc #LTOP
        sta prow
        lda #39
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$a0                ; the marker
        jsr putc
lsret   rts
lsn     !byte 0
lslast  !byte 0                 ; the last entry (Add a board, unless full)
lsd     !byte 0
lsq     !word 0
oldsel  !byte 0
ltop    !byte 0

; listrows: every line of the list
listrows
        lda ltop
        sta lrow
-       jsr listrow
        inc lrow
        lda lrow
        sec
        sbc ltop
        cmp #LROWS
        bne -
        jmp lsbar

; listrow: the line of entry lrow (a board, or Add a board after the last;
; past that, a blank line), the chosen one reversed
listrow lda lrow
        sec
        sbc ltop
        bcc lrout               ; (not on the screen)
        cmp #LROWS
        bcc +
lrout   rts
+       clc
        adc #LTOP
        sta prow
        lda #0                  ; clear the line
        sta pcolm
        lda #LGREY
        sta pcl
        jsr selnone             ; (favorites, none: no bar on an empty line)
        bcs +
        ldx lrow
        cpx sel
        bne +
        lda #WHITE
        sta pcl
        lda #$a0
        ldx #40
        jsr fillrow
        +rev $80
        jmp ++
+       lda #32
        ldx #40
        jsr fillrow
        +rev 0
++      lda favon               ; favorites: a board, or nothing
        beq +
        lda lrow
        cmp nfav
        bcc lrboard
        jmp lrdone
+       lda lrow
        cmp nboards
        bcc lrboard
        bne lradd
        lda #1                  ; Quick Connect (light blue)
        sta pcolm
        ldx lrow
        cpx sel
        beq +
        lda #LBLUE
        sta pcl
+       lda #<t_mdial
        sta dp
        lda #>t_mdial
        sta dp + 1
        jsr prints
        jmp lrdone
lradd   cmp lslast              ; (full: no Add a board line)
        bne lrdone
        lda #1                  ; Add a board
        sta pcolm
        ldx lrow
        cpx sel
        beq +
        lda #MGREY
        sta pcl
+       lda #<t_addb
        sta dp
        lda #>t_addb
        sta dp + 1
        jsr prints
lrdone  +rev 0
lrret   rts
lrboard lda #1                  ; name
        sta pcolm
        lda lrow
        jsr bmapr
        jsr prints
        lda favon               ; (favorites: no hearts, all of them are)
        bne +
        lda lrow                ; a favorite: a heart in front, red (on
        jsr bmapr               ; the chosen line, reversed in its white)
        ldy #R_FAV
        lda (dp), y
        beq +
        lda #0
        sta pcolm
        lda pcl
        pha
        lda #G_HEART | $80
        ldx lrow
        cpx sel
        beq ++
        lda #LRED
        sta pcl
        lda #G_HEART
++      jsr putc
        pla
        sta pcl
+
        lda #25                 ; port
        sta pcolm
        lda lrow
        jsr bmapr
        ldy #R_PORT
        lda (dp), y
        sta num
        iny
        lda (dp), y
        sta num + 1
        lda #0
        sta num + 2
        jsr printnum
        lda #30                 ; type
        sta pcolm
        lda lrow
        jsr bmap
        jsr rectype
        jsr prints
        lda #36                 ; columns
        sta pcolm
        lda lrow
        jsr bmapr
        ldy #R_COLS
        lda (dp), y
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr printnum
        +rev 0
        rts
lrow    !byte 0

; a board's kind: 0 C64, 1 ANSI (CP437), 2 ANSI UTF-8 (its type and
; charset in one), 3 VT102, 4 VT52
; reckind: A = the kind of record A
reckind jsr recptr
        ldy #R_TYPE
        lda (dp), y
        beq +
        cmp #2                  ; (VT102: kind 3, VT52: 4)
        bcc ++
        adc #0
        rts
++      ldy #R_CSET
        lda (dp), y
        clc
        adc #1
+       rts

; rectype: dp = the list's short name for record A's kind
rectype jsr reckind
        tax
        lda kshlo, x
        sta dp
        lda kshhi, x
        sta dp + 1
        rts
; typetxt: dp = the name of kind A
typetxt tax
        lda knamlo, x
        sta dp
        lda knamhi, x
        sta dp + 1
        rts
kshlo   !byte <t_c64, <t_ansi, <t_utf8s, <t_vt102, <t_vt52
kshhi   !byte >t_c64, >t_ansi, >t_utf8s, >t_vt102, >t_vt52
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

printtmp
        lda dp
        pha
        lda dp + 1
        pha
        lda tmp
        sta dp
        lda tmp + 1
        sta dp + 1
        jsr prints
        pla
        sta dp + 1
        pla
        sta dp
        rts
tmp     !word 0

; skipstr: dp past the 0-terminated string at dp
skipstr ldy #0
-       lda (dp), y
        beq +
        iny
        bne -
+       iny
        tya
        clc
        adc dp
        sta dp
        bcc +
        inc dp + 1
+       rts

; details: the chosen board in the box under the list
details lda #17
        sta prow
        lda #0
        sta pcolm
        lda #40
        sta bw
        lda #5
        sta bh
        lda #MGREY
        sta pcl
        jsr box
; detailtext: the chosen board's text inside the box
detailtext
        ldx #18
        jsr clrin
        ldx #19
        jsr clrin
        ldx #20
        jsr clrin
        lda favon               ; favorites: the board, or (none) a note
        beq +
        lda nfav
        bne dtgo
        ldx #P3_NOFAV
        jmp put3
+       lda sel
        cmp nboards
        bcs +
dtgo    jmp dtboard
+       bne +
        ldx #P3_MDIAL
        jmp put3
+       ldx #P3_ADD
        jmp put3
dtboard lda #18
        sta prow
        lda #2
        sta pcolm
        lda #WHITE
        sta pcl
        lda sel
        jsr bmapr
        jsr prints              ; name
        lda favon               ; (favorites: no heart)
        bne +
        lda sel                 ; a favorite: a heart and the word
        jsr bmapr
        ldy #R_FAV
        lda (dp), y
        beq +
        +put 18, 29, LGREY, t_favw
        lda #27
        sta pcolm
        lda #LRED
        sta pcl
        lda #G_HEART
        jsr putc
+       lda #19
        sta prow
        lda #2
        sta pcolm
        lda #LGREY
        sta pcl
        lda sel
        jsr bmapr
        lda dp
        clc
        adc #R_HOST
        sta dp
        bcc +
        inc dp + 1
+       jsr prints              ; host
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #':'
        jsr putc
        lda sel
        jsr bmapr
        ldy #R_PORT
        lda (dp), y
        sta num
        iny
        lda (dp), y
        sta num + 1
        lda #0
        sta num + 2
        jsr printnum
        lda #20
        sta prow
        lda #2
        sta pcolm
        lda sel
        jsr bmapr
        ldy #R_COLS
        lda (dp), y
        pha
        lda sel
        jsr bmap
        jsr reckind
        tay
        pla
        tax
        tya
        jmp kindline

clrin   stx prow
        lda #1
        sta pcolm
        lda #32
        ldx #38
        jmp fillrow

listbar lda favon               ; favorites: "2 favorites"
        beq +
        lda nfav
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        jsr tbstart
        lda #<t_favn
        ldy #>t_favn
        ldx nfav
        dex
        bne ++
        lda #<t_fav1
        ldy #>t_fav1
++      jsr tbadd
        jmp tbbar
+       lda nboards             ; "10 boards" ("(built in)": no file yet)
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        jsr tbstart
        lda #<t_boards
        ldy #>t_boards
        ldx nboards
        dex
        bne +
        lda #<t_board1
        ldy #>t_board1
+       jsr tbadd
        lda inifile
        bne +
        lda #<t_builtin
        ldy #>t_builtin
        jsr tbadd
+       jmp tbbar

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
tbuf    !fill 40, 0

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

sel     !byte 0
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
connect jsr cls
        jsr header
        lda #<t_connt
        sta dp
        lda #>t_connt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +put 6, 2, LGREY, t_calling
        +put 8, 2, WHITE, bname
        +put 9, 2, LGREY, bhost
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #':'
        jsr putc
        lda port
        sta num
        lda port + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr printnum
        lda online              ; a call already open: hang it up first
        beq +
        jsr hangup
+       lda ok_uci
        bne +
        !if NOCHECK = 1 {
        jmp fakeconn            ; VICE test build: a pretend board
        }
        +put 12, 2, YELLOW, t_nouci
        jmp waitlist
+       ldx #3
        lda #$07                ; OPEN_TCP
        jsr cmd3
        lda port
        jsr addch
        lda port + 1
        jsr addch
        ldx #0
-       lda bhost, x
        beq +
        stx cp
        jsr addch
        ldx cp
        inx
        bne -
+       jsr udo
        jsr statcode
        beq +
        +put 12, 2, YELLOW, t_failed
        +put 13, 2, LGREY, STAT
waitlist
        +put 16, 2, DGREY, t_anykey
-       jsr GETIN
        beq -
        jmp boardlist
+       lda RXBUF
        sta sock
        lda #1
        sta online
        sta haveterm
        sta sreset              ; (the status bar's time from 0)
        jsr sbreset             ; (no scrollback yet)
        lda #0                  ; counters
        sta rxcount
        sta rxcount + 1
        sta rxcount + 2
        sta txcount
        sta txcount + 1
        sta txcount + 2
        sta tstate
        sta tnseen              ; (telnet: not until the board says so)
        sta mpok                ; (no Multi-Punter name from before)
        sta xauto               ; (nor a transfer, nor a file's name)
        sta gnok
        sta glen
        sta zst
        sta kst
        lda $a2                 ; start time (jiffies)
        sta tstart
        lda $a1
        sta tstart + 1
        lda $a0
        sta tstart + 2
        jsr freshterm
        jmp terminal

; freshterm: a new screen for the session's board: ANSI's or the C64's
freshterm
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

terminal
        lda #1                  ; (the bar: the call's keys)
        sta interm
        inc sdirty
        lda #GREEN
        ldx online
        bne +
        lda #RED
+       sta bandcol
tloop   jsr ablink              ; (a blinking cursor, if CONFIG says)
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
        jsr ahide
        jsr showrx
        jsr ashow
+       lda xauto               ; a transfer's signature: Auto-Start
        beq tsnoat
        jmp termxfer
tsnoat  lda online
        bne tkey
        jmp lost                ; the board hung up
tkey    jsr GETIN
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
        lda cfspd
        beq +
        ldy allow
        bne +
        sty rxlen               ; (none yet)
        rts
+       sty rdmax
        ldx #3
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
        lda RXBUF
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
showrx  ldx #0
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
tout1   jmp tout
telnet  ldx tstate
        bne tstat1
        cmp #$ff
        bne tout1
        lda #1
        sta tstate
        rts
tstat1  cpx #1
        bne tstat2
        ldx #0
        stx tstate
        cmp #$ff                ; IAC IAC: a 255
        beq tout1
        cmp #$fa                ; SB: skip to IAC SE
        bne +
        lda #3
        sta tstate
        rts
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
        jmp tout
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
        jmp tanswer
+       cmp #$fb                ; WILL x -> DO (echo, SGA) or DONT
        bne ++
        lda topt
        cmp #1
        beq +
        cmp #3
        beq +
        lda #$fe
        jmp tanswer
+       lda #$fd
        jmp tanswer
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
+       stx tstate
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
-       lda $d9, x              ; filled to its end isn't joined to the next)
        ora #$80
        sta $d9, x
        dex
        bpl -
+       rts

; tanswer: IAC A topt to the board
tanswer sta tverb
        ldx #3
        lda #$11                ; WRITE_SOCKET
        jsr cmd3
        lda sock
        jsr addch
        lda #$ff
        jsr addch
        lda tverb
        jsr addch
        lda topt
        jsr addch
        jmp udo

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
        ldx #3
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
        ldx #3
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
        jsr ahide               ; the cursor off the board's screen
        lda amode               ; ANSI: its screen stays in bank 2
        beq +
        rts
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
        lda #0
        sta tsaved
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
; back to it after, or to the session page (F8 there)
termxfer
        lda online
        beq +
        lda xok
        bne ++
+       lda #0                  ; (no transfer here: no Auto-Start)
        sta xauto
        jmp tloop
++      lda #$0b                ; black while switching
        sta $d011
        jsr savet
        lda #$1b
        sta $d011
        jsr xfer
        lda xterm
        beq +
        jmp backterm
+       lda #0                  ; (see above: RXBUF)
        sta xrxn
        lda #$0b
        sta $d011
        jmp sessin

; ------------------------------------------------------------------ session page (C= F1)
session lda #$0b                ; black while switching (SIDAmp's way)
        sta $d011
        lda haveterm
        beq +
        jsr savet
+
sessin  jsr sesspage
        lda #$1b
        sta $d011
--      jsr sesstime
-       jsr GETIN
        bne +
        lda online              ; keep reading, so the board's screen
        beq --                  ; keeps up underneath? (0.1: no)
        jmp --
+       cmp #$85                ; F1: back to the board
        beq backterm
        cmp #$8b                ; F6: hang up (Yes / No)
        bne +
        lda online
        beq --
        lda #<t_qhang
        ldy #>t_qhang
        jsr ask
        bcs ++
        jsr hangup
++      jsr sesspage
        jmp --
+       cmp #$88                ; F7: capture on / off
        bne +
        jsr captoggle
        jsr capline
        jmp --
+       cmp #$87                ; F5: the call's bytes to a file
        bne +
        jsr bufsave
        jsr bufline
        jmp --
+       cmp #$86                ; F3: file transfers (xfer.asm)
        bne +
        lda online
        beq --
        jsr xfer
        lda xterm               ; (F3 Board there, or Back to Board)
        beq ++
        jmp backterm
++      lda #0                  ; (the session page's own UCI calls reuse
        sta xrxn                ; RXBUF: what was left there is gone)
        jsr sesspage
        jmp --
+       cmp #$8c                ; F8: the board list
        bne +
        jmp boardlist
+       jsr hotkey              ; 1-4: a hotkey sent, back to the board
        bcs --
        jmp backterm

backterm
        lda haveterm
        bne +
        jmp boardlist
+       jsr restt
        jmp terminal

sesspage
        jsr cls
        jsr header
        lda #<t_sess
        sta dp
        lda #>t_sess
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #3                  ; the box: rows 3-13
        sta prow
        lda #0
        sta pcolm
        lda #40
        sta bw
        lda #11
        sta bh
        lda #MGREY
        sta pcl
        jsr box
        +put 4, 2, MGREY, t_board
        +put 4, 13, LGREY, bname
        +put 5, 2, MGREY, t_host
        +put 5, 13, LGREY, bhost
        +put 6, 2, MGREY, t_port
        lda #6
        sta prow
        lda #13
        sta pcolm
        lda port
        sta num
        lda port + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr printnum
        +put 7, 2, MGREY, t_screen
        lda #7                  ; the screen this build gives it
        sta prow
        lda #13
        sta pcolm
        lda #LGREY
        sta pcl
        ldx bcols
        lda btype
        beq +
        cmp #2                  ; (kind: 1 ANSI, 2 ANSI UTF-8, 3 VT102,
        bcc ++                  ; 4 VT52)
        adc #0
        bne +
++      adc bcset
+       jsr kindline
        +put 9, 2, MGREY, t_recv
        lda #9
        sta prow
        lda #13
        sta pcolm
        lda rxcount
        sta num
        lda rxcount + 1
        sta num + 1
        lda rxcount + 2
        sta num + 2
        jsr printnum
        +put 10, 2, MGREY, t_sent
        lda #10
        sta prow
        lda #13
        sta pcolm
        lda txcount
        sta num
        lda txcount + 1
        sta num + 1
        lda txcount + 2
        sta num + 2
        jsr printnum
        +put 8, 2, MGREY, t_time
        lda #<t_online          ; the call's state, on the keys' bar:
        sta dp                  ; green online, red offline
        lda #>t_online
        sta dp + 1
        lda #GREEN
        ldx online
        bne +
        lda #<t_offline
        sta dp
        lda #>t_offline
        sta dp + 1
        lda #LRED
+       ldx #22
        jsr bar
        +fkey 23, 0, t_f1, t_board2, 1   ; columns 0, 15, 32: F1 F3 F5 on 23,
        lda online                       ; F6 F7 F8 on 24
        beq +
        +fkey 24, 0, t_f6, t_hangup, 1
        jmp ++
+       +fkey 24, 0, t_f6, t_hangup, 0   ; (offline: nothing to hang up)
++      lda online              ; F3: transfers, while online with the parts
        beq +
        lda xok
        beq +
        +fkey 23, 15, t_f3, t_xfer, 1
        jmp ++
+       +fkey 23, 15, t_f3, t_xfer, 0
++      +fkey 24, 32, t_f8, t_list, 1
        +fkey 23, 32, t_f5, t_bsave, 1   ; (F7 Capture: capline)
        jsr bufline
        jsr sessnk              ; (notes and hotkeys: notes.asm)
        jmp capline             ; (capture: capture.asm)

; sesstime: time online, hh:mm:ss, row 3 (only while online)
sesstime
        lda #8                  ; the time online (the status clock:
        sta prow                ; stopped when the call ended)
        lda #13
        sta pcolm
        lda #LGREY
        sta pcl
        lda shr
        jsr two
        lda #':'
        jsr asc2scr
        jsr putc
        lda smin
        jsr two
        lda #':'
        jsr asc2scr
        jsr putc
        lda ssec
        jmp two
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

; two: A (0-99) as two digits at prow/pcolm
two     ldx #$2f
        sec
-       inx
        sbc #10
        bcs -
        adc #$3a
        pha
        txa
        jsr putc
        pla
        jmp putc

; ------------------------------------------------------------------ connection lost
lost    jsr capoff              ; (the line's gone: a capture ends)
        jsr tdlg                ; (the board's last screen is kept)
        lda #RED
        sta bandcol
        lda #<t_lostt
        ldy #>t_lostt
        jsr dbox
        +put 10, 6, WHITE, t_hungup
        lda #<plost
        sta ptab
        lda #>plost
        sta ptab + 1
        lda #3
        sta pn
        lda #0                  ; Redial first; RUN/STOP: the last screen
        sta psel
        lda #1
        sta pcancel
        jsr pick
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
plost   !byte 12, 6, 'R'           ; (a row under the message)
        !word t_predial
        !byte 13, 6, 'V'
        !word t_plast
        !byte 14, 6, 'B'
        !word t_plist
t_predial !raw " Redial ", 0
t_plast !raw " View the last screen ", 0
t_plist !raw " Board list ", 0

; ------------------------------------------------------------------ overlays
; code used only on its own screen, kept under the I/O chips (1, the edit
; screen) or the KERNAL (2: setup needed, About) and brought out to OVL
; when it's wanted. OVL is ANSI's background sprites: not shown then, and
; drawn again when the board's screen is (bgall)
edit    lda #3                  ; (the edit screen: st-ultimate.ovl's 4th)
        !byte $2c
about   lda #0                  ; F6: About, F5: Help, F7: CONFIG (the
        !byte $2c               ; parts of st-ultimate.ovl, in the REU)
help    lda #1
        !byte $2c
config  jsr cfkeep               ; (cfgmods.asm at CFMODS: cfkeep)
        lda #2
        pha
        jsr partload
        pla
        bcs +
        jmp OVL                 ; (its first bytes: jmp to its pages)
+       jmp partmiss
; cfkeep: CONFIG's modules code (st-ultimate.ovl's 10th part, cfgmods.asm)
; at CFMODS, what's there (the board screen's keep) to the REU first (bank
; 0, $e800); cfrest puts it back, cfexit too and goes to the board list
CFKREU  = >($8000 + 9 * (OVLEND - OVL))
cfkeep  lda cfin
        bne cfr9
        inc cfin
        ldx #$e8
        lda #$90
        jsr cfdma0
        ldx #CFKREU
        ldy #5
        lda #$91
        bne cfdma
cfexit  jsr cfrest
        jmp boardlist
cfrest  lda cfin
        beq cfr9
        dec cfin
        ldx #$e8
        lda #$91
cfdma0  ldy #0
cfdma   stx REUADR + 1
        sty REUADR
        ldx #0
        stx REUC64
        stx REULEN
        stx REUCTL
        stx REUADR + 2
        ldx #>CFMODS
        stx REUC64 + 1
        ldx #8
        stx REULEN + 1
        sta REUCMD
cfr9    rts
cfin    !byte 0
address lda #4                  ; (F5: any address: the writer's part of
        jsr partload             ; st-ultimate.ovl)
        bcs +
        jmp OVL + 5
+       jmp partmiss

; wrsave: the settings files written (inisave, st-ultimate.ovl's 5th part);
; carry set if they couldn't be
wrsave  lda #4
        jsr partload
        bcs +
        jmp OVL
+       rts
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

; partload: overlay 3 (A = 0: About) or 4 (1: Help) from st-ultimate.ovl
; in StrikeTerm's folder to OVL; carry set if it isn't there, or isn't
; this build's (its bytes 3-4 are this program's end_of_program). The file
; is About, padded to OVL's size, then Help; it is assembled with this
; program's labels: tools/build.sh
PARTID   = OVL + 3
OVLPARTS = 10                   ; About, Help, CONFIG, the edit screen,
                                ; the writer (and Quick Connect), the C64 80
                                ; and ANSI fonts, the VT area's two codes,
                                ; CONFIG's Modules page (in the REU to $da00:
                                ; the saver's SVREU above)
OVLPG   = >(OVLEND - OVL)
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

; partopen: OPEN_FILE st-ultimate.ovl to read, in StrikeTerm's folder;
; carry set if it can't be. (OVL no longer holds an overlay)
partopen lda #$ff
        sta ovcur
        lda ok_uci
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
        sta REUADR + 2
        sta REUCTL
        lda partw                ; (part w: $8000 + w * OVL's pages)
        tax
        lda #$80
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
        sta REUCMD
        rts

; partpre (start-up): st-ultimate.ovl looked at (partst), and with an REU
; both parts kept there, so Help and About open with no file reading
partpre  lda #1
        sta partst
        lda #0
        sta partreu
        !if NOCHECK = 0 {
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
s_ovl   !raw "st-ultimate.ovl", 0

; partmiss: Help or About without its file: a box saying so, a key, the list
partmiss lda #<t_ovt
        ldy #>t_ovt
        jsr dbox
        ldx #P3_OVL
        jsr put3
-       jsr GETIN
        beq -
        jmp boardlist
t_ovt   !raw " Missing file ", 0

; put3: three lines from table entry X (row, column, three texts): the
; first white, the others light grey
put3    lda p3tab, x
        sta prow
        lda p3tab + 1, x
        sta p3c
        lda #WHITE
        sta pcl
        lda #3
        sta p3n
-       lda p3c
        sta pcolm
        lda p3tab + 2, x
        sta dp
        lda p3tab + 3, x
        sta dp + 1
        stx p3x
        jsr prints
        ldx p3x
        inx
        inx
        inc prow
        lda #LGREY
        sta pcl
        dec p3n
        bne -
        rts
p3n     !byte 0
p3x     !byte 0
p3c     !byte 0
P3_MDIAL = 0
P3_ADD  = 8
P3_OVL  = 16
P3_NOFAV = 24
p3tab   !byte 18, 2                     ; (row, column, the texts)
        !word t_mdial, t_mdial1, t_mdial2
        !byte 18, 2
        !word t_addb, t_addb1, t_addb2
        !byte 11, 6
        !word t_ov1, t_ov2, t_ov3
        !byte 18, 2
        !word t_nofav, t_nofav1, t_nofav2
t_ov1   !raw "st-ultimate.ovl isn't there", 0
t_ov2   !raw "(or is another version's). It", 0
t_ov3   !raw "goes next to st-ultimate.prg.", 0
ovkeep  !byte >OV1KEEP, >OV2KEEP

; ------------------------------------------------------------------ quit (F8)
quit    lda online          ; a call open: Yes / No first
        beq +
        lda #<t_qquit
        ldy #>t_qquit
        jsr ask
        bcc +
        jmp boardlist
+       lda cfdirty             ; unsaved settings: save them first?
        beq +
        lda #<t_qsave
        ldy #>t_qsave
        jsr ask
        bcs +
        inc wsset               ; (the settings file)
        jsr wrsave
+       jsr mstop
        jsr palc64
        lda online
        beq +
        jsr hangup
+       lda oldturbo            ; the speed it had before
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

; ------------------------------------------------------------------ text (ASCII)
t_name1 !raw "StrikeTerm", 0
t_name2 !raw "Ultimate", 0
t_ver   !raw "v0.40", 0
t_blist !raw "Board List", 0
t_hname !raw "Name", 0
t_hport !raw "Port", 0
t_htype !raw "Type", 0
t_hcol  !raw "Col", 0
t_c64   !raw "C64", 0
t_boards !raw " boards", 0
t_board1 !raw " board", 0
t_builtin !raw " (built in)", 0
t_ansi  !raw "ANSI", 0
t_comma !raw ", ", 0
t_utf8s !raw "UTF8", 0
t_vt102 !raw "VT102", 0
t_vt52  !raw "VT52", 0
t_ansiu !raw "ANSI UTF-8", 0
t_columns !raw " columns", 0
t_addb  !raw "+ Add a board", 0
t_mdial !raw "Quick Connect", 0
t_mdial1 !raw "Any address and port, without", 0
t_mdial2 !raw "adding it to the list.", 0
t_favw  !raw "Favorite", 0
t_favt  !raw "Favorites", 0
t_allw  !raw "All", 0
t_favn  !raw " favorites", 0
t_fav1  !raw " favorite", 0
t_nofav !raw "No favorites yet", 0
t_nofav1 !raw "* on a board in the list adds one;", 0
t_nofav2 !raw "F4 shows all the boards again.", 0

; blsave (the board list's *): "Saving..." in the list's bar, the file
; written, the list again; an error in the details box, then a key
blsave  lda ok_uci
        beq +++
        lda #<t_saving
        sta dp
        lda #>t_saving
        sta dp + 1
        ldx #22
        lda #LBLUE
        jsr bar
        jsr wrsave              ; (the writer: st-ultimate.ovl)
        bcc +++
        ldx #18
        jsr clrin
        ldx #19
        jsr clrin
        ldx #20
        jsr clrin
        +put 18, 2, YELLOW, t_savefail
        +put 19, 2, LGREY, STAT
        +put 20, 2, DGREY, t_anykey
-       jsr GETIN
        beq -
+++     jmp boardlist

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
; selnone: carry set if there's no board to act on (favorites, none)
selnone lda favon
        beq +
        lda nfav
        bne +
        sec
        rts
+       clc
        rts
favon   !byte 0                 ; 1: the favorites only (F4)
nfav    !byte 0
fmx     !byte 0
fmx2    !byte 0
fmap    !fill 250, 0            ; (MAXBR boards at most: boards.asm)
t_help  !raw "Help", 0
t_addb1 !raw "RETURN or F2: a new board, saved", 0
t_addb2 !raw "in boardlist.ini.", 0
t_qdel  !raw "Delete this board?", 0
t_f1    !raw "F1", 0
t_f2    !raw "F2", 0
t_f3    !raw "F3", 0
t_f4    !raw "F4", 0
t_f5    !raw "F5", 0
t_f6    !raw "F6", 0
t_f7    !raw "F7", 0
t_f8    !raw "F8", 0
t_larr  !byte $5f, 0
t_connect !raw "Connect", 0
t_session !raw "Session", 0
t_config !raw "Config", 0
t_edit  !raw "Edit", 0
t_favs  !raw "Favs", 0
t_about !raw "About", 0
t_quit  !raw "Quit", 0
t_qsave !raw "Save changes first?", 0
t_rstar !raw "*", 0
t_return !raw "RETURN", 0
t_crsr  !raw "CRSR", 0
t_fieldw !raw "Field", 0
t_connt !raw "Connecting", 0
t_calling !raw "Calling", 0
t_nouci !raw "No command interface on this machine.", 0
t_failed !raw "Could not connect:", 0
t_anykey !raw "Press any key for the board list", 0
t_sess  !raw "Session", 0
t_online !raw " Online ", 0
t_offline !raw " Offline ", 0
t_board !raw "Board", 0
t_host  !raw "Host", 0
t_port  !raw "Port", 0
t_screen !raw "Screen", 0
t_recv  !raw "Received", 0
t_sent  !raw "Sent", 0
t_time  !raw "Time", 0
t_board2 !raw "Board", 0
t_hangup !raw "Hang Up", 0
t_xfer  !raw "Transfer", 0
t_list  !raw "List", 0
t_lostt !raw " Connection Lost ", 0
t_hungup !raw "The board hung up.", 0
t_tchk1 !raw "Turbo found:     d031:", 0
t_tchk2 !raw "Turns a line:    checks:", 0

; anum: A in decimal at prow/pcolm (DGREY)
anum    sta num
        lda #0
        sta num + 1
        sta num + 2
        lda #DGREY
        sta pcl
        jmp printnum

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
!source "capture.asm"
!source "palette.asm"
!source "ansi.asm"
!source "cview.asm"
!source "utf8tab.asm"
!source "dialog.asm"
!source "scroll.asm"
!source "clock.asm"


rowlo   !for r, 0, 24 { !byte <(SCREEN + r * 40) }
rowhi   !for r, 0, 24 { !byte >(SCREEN + r * 40) }

end_of_program
        !if end_of_program > BOARDS { !error "program runs into the boards" }
; the ANSI font last: ansiinit copies it to AFL before the boards are
; loaded over it
        !if * > AFL { !error "the font must start below AFL (copied last page first)" }
ansifl  !binary "ansifont.bin"  ; 256 x 8, left-hand (high nibbles)
; then the high code: run at $c600-$cfff, copied there by ansiinit
HICODE  = $c600
hitail
        !pseudopc HICODE {
!source "config.asm"
!source "watch.asm"             ; (what the terminal watches for)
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
; used when there is no st-ultimate.ini: name, host (ASCII,
; 0-terminated), port (word), type (0 C64, 1 ANSI), columns. From the
; Telnet BBS Guide, December 2026.
builtins !word b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12
NBUILT  = 12
b1      !raw "Cottonwood BBS", 0, "cottonwoodbbs.dyndns.org", 0
        !word 6502
        !byte 0, 40, 0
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
        }
biend
BILEN   = biend - bitail
        !if BILEN > $300 { !error "the built-in boards are over 3 pages" }
; and the settings file's header, read in place there when it's written
HDKEEP  = $d300
hdtail
        !pseudopc HDKEEP {
        }
hdend
; and the overlays (see ovload)
OV1PG   = 0                     ; (overlay 1, the edit screen: now in
                                ; st-ultimate.ovl)
OV2PG   = 0                     ; (overlay 2, the writer: now in
                                ; st-ultimate.ovl too)
VTKEEP  = $f800                 ; the VT area, under the KERNAL: VT102 and
                                ; VT52's code or C64 80's (st-ultimate.ovl's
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
TAILEND = $a000                 ; (up to the bitmap: ansiinit copies the tail
                                ; away before anything uses $9800-$9fff)
        !if btend > TAILEND { !error "the program's tail is past TAILEND" }
        !if hdend - hdtail > $300 { !error "the header is over 3 pages" }
        !if * > TAILEND { !error "the program's tail runs past TAILEND (nothing there before the copies; the test build reaches into the buffers, unused before them)" }
        !if * > TAILEND { !error "the program's tail runs past TAILEND (nothing there before the copies; the test build reaches into the buffers, unused before them)" }
                                ; (ANSI's colors at $8000, the sprites at
                                ; $8400 and $8600 come after the copies)
        !if $8000 + OVLPARTS * (OVLEND - OVL) > SVREU { !error "st-ultimate.ovl's parts run into the saver's copy in the REU (SVREU)" }
        !if end_of_program > STMSET { !error "the program runs into the module area (STMSET, MSLOT)" }
