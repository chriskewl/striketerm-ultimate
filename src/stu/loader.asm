; StrikeTerm Ultimate - the loader (stu.prg)
; by Chris Kewl - https://chriskewl.com
;
; What you start: a small program that finds StrikeTerm's folder, picks the
; main program that fits the machine, loads it and starts it. It moves itself
; to $c000 first: the main program goes to $0801-$97ff, over where it was.
; What only start-up needs is here, not in the main program's memory.
;
; Its screen is the start-up screen (GUI Standard, The pre-loader): the logo,
; then a line for each step. The main program goes on under it (boot.asm):
; BHROW the next line's row, BHWARN 1 if there was a WARN.
;
; The main programs (one for now):
;   stu.reu   the whole of StrikeTerm (needs the REU; its own start-up screen
;             says so if it's off)
; Next: stu.mem, for an Ultimate with its REU off.
;
; To the main program: the folder's path at HAND + 1, 'S' at HAND.
;
; Assemble: acme -f cbm -DSTAMP=<end_of_program of the main program> loader.asm
; (tools/build.sh does)

        !cpu 6502
        !source "hw.asm"
        !source "macros.asm"
        !source "date.asm"      ; (the build line)
        !source "hint.asm"      ; (tools/build.sh: a test build's folder, STU_HOME)

RUN     = $c000                 ; (up to $cfff)
LISTS   = $a000                 ; the folder search's: 4 x $400
OVL     = $8600                 ; (fbpath: 96)
MAIN    = $080d                 ; the main program: its start, and its build
MAINID  = $0810
MAINTOP = $98                   ; (it ends below $9800: the buffers)
SCR     = $0400
COL     = $d800
WHITE   = 1
YELLOW  = 7
LGREY   = 15
S_OVLLEN = 7                    ; ("stu.ovl")
LGREEN  = 13
DGREY   = 11
LBLUE   = 14
RED     = 2
LRED    = 10

        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        lda #$36                ; BASIC out: RAM at $a000 (the lists)
        sta $01
        ldx #0                  ; to RUN
-       !for i, 0, 15 {
        lda code + i * 256, x
        sta RUN + i * 256, x
        }
        inx
        bne -
        jmp go

code
        !pseudopc RUN {
go      cld
        lda #0
        sta $d020
        sta $d021
        tax                     ; (home.asm's room)
-       sta $b000, x
        sta $b100, x
        inx
        bne -
        txa                     ; (the clock: seconds from the start)
        sta $a1
        sta $a2
        lda #$15                ; the C64's own capitals and graphics
        sta $d018
        lda #$80                ; (C= SHIFT locked)
        sta $0291
        jsr $e544
        ldx #0                  ; the logo: 5 rows of 8
        stx brow
-       ldx brow
        jsr rowzd
        ldx brow
        lda lrow, x
        tax
        ldy #0
--      lda lcol, x
        sta scol
        lda lcod, x
        sta (zd), y
        lda zd + 1              ; (row 0-4: one page, or the next)
        pha
        ora #>COL
        and #$db
        sta zd + 1
        lda scol
        sta (zd), y
        pla
        sta zd + 1
        inx
        iny
        cpy #8
        bne --
        inc brow
        lda brow
        cmp #5
        bne -
        inc brow
        ldx #WHITE              ; the words beside it
        jsr say
        !byte 0, 9
        !raw "STRIKE", 0
        ldx #LRED
        jsr say
        !byte 0, 15
        !raw "TERM", 0
        ldx #YELLOW
        jsr say
        !byte 0, 20
        !raw "ULTIMATE", 0
        ldx #LGREY
        jsr say
        !byte 0, 29
        +vertext
        !byte 0
        ldx #LBLUE
        jsr say
        !byte 1, 9
        !raw "A TERMINAL FOR THE C64", 0
        ldx #LGREY
        jsr say
        !byte 2, 9
        !raw "BY CHRIS KEWL", 0
        ldx #DGREY
        jsr say
        !byte 4, 9
        +buildtext
        !byte 0
        lda $d031               ; full speed while it loads, if there's a
        sta oldspd              ; turbo (put back for the main program, which
        cmp #$ff                ; sees to its own)
        beq +
        lda #$8f
        sta $d031
+
; the machine
        !ifdef DISK {           ; (the one on a disk, tools/disk.sh: by its
        lda #0                  ; drive, an Ultimate's command interface or not;
        nop                     ; the same size: stu.drv calls into this)
        } else {
        lda UCMD                ; the command interface: reads $c9
        }
        cmp #$c9
        bne cinone
        jsr hwid
        jsr line
        !byte T_OK, 0
        lda #<hname
        ldx #>hname
        jsr puts
        jsr pal
        jsr line
        !byte T_OK
        !raw "COMMAND INTERFACE: ON", 0
        jsr nl
        jsr netup
        bcs +
        jsr line
        !byte T_OK
        !raw "NETWORK: ", 0
        jsr ipput
        jsr nl
        jmp doreu
+       jsr line
        !byte T_WARN
        !raw "NO NETWORK: BOARDS BY MODEM", 0
        jsr nl
        jmp doreu
cinone  jsr line
        !byte T_OK
        !raw "COMMODORE 64", 0
        jsr pal
        lda $ba                 ; a disk drive's: stu.drv (drv.asm), from the
        cmp #8                  ; one this came from
        bcs +
        lda #8
        sta $ba
+       lda #0                  ; (the KERNAL says nothing; a turbo's too fast
        sta $9d                 ; for a drive)
        sta $d031
        lda #1
        ldx $ba
        tay
        jsr $ffba
        lda #7
        ldx #<s_drv
        ldy #>s_drv
        jsr $ffbd
        lda #0
        jsr $ffd5
        bcs +
        lda $a004
        cmp #>STAMP
        bne +
        lda $a003
        cmp #<STAMP
        bne +
        inc ondrv
        bne doreu
+       jsr line
        !byte T_FAIL
        !raw "NO COMMAND INTERFACE", 0
        jsr nl
        jsr more
        !raw "TURN IT ON IN THE ULTIMATE MENU", 0
doreu   jsr reu                 ; the REU: X its size (t_reu)
        bcs +
        cpx #2                  ; (256 KB at least: the program's own rule)
        bcs dore1
        txa
        pha
        jsr line
        !byte T_FAIL
        !raw "NEEDS 256 KB REU, HAS ", 0
        pla
        tax
        jmp dore2
dore1
        jsr line
        !byte T_OK
        !raw "REU: ", 0
        ldx reusz
dore2
        lda t_reul, x
        ldy t_reuh, x
        sty reun
        ldx reun
        jsr puts
        jsr nl
        jmp ++
+       lda reubad              ; (there, but what it's given doesn't come
        beq +                   ; back)
        jsr line
        !byte T_FAIL
        !raw "THE REU ISN'T WORKING", 0
        jsr nl
        jmp ++
+       jsr line
        !byte T_FAIL
        !raw "NEEDS 256 KB REU, HAS NONE", 0
        jsr nl
        lda ondrv               ; (no Ultimate to turn it on in)
        bne ++
        jsr more
        !raw "TURN IT ON IN THE ULTIMATE MENU", 0
++      lda failed
        beq +
        inc brow                ; something needed isn't there: that's it
        jsr more0
        !raw "THIS PROGRAM CAN'T RUN HERE.", 0
        jsr more0
        !raw "NOTHING WAS LOADED.", 0
        jmp halt
; its folder, and the main program
+       lda ondrv               ; (by the drive: drv.asm, then loaded)
        beq +
        jmp $a000
+       jsr line
        !byte T_NONE
        !raw "LOOKING FOR ITS FOLDER", 0
        lda #0
        sta fhloc
        jsr findhome            ; the folder: at inidir
        lda #<inidir
        sta zs
        lda #>inidir
        sta zs + 1
        jsr cdstr
        lda #3                  ; (up to 3 tries)
        sta mtry
        jsr mopen
        bcc +
        jmp nomain
+       jsr line
        !byte T_OK
        !raw "FOLDER ", 0
        ldx #$ff                ; (its last 24)
-       inx
        lda inidir, x
        bne -
        txa
        sec
        sbc #24
        bcs +
        lda #0
+       clc
        adc #<inidir
        ldx #>inidir
        bcc +
        inx
+       jsr puts
        jsr nl
        jsr line
        !byte T_NONE
        !raw "LOADING STU.REU (MAIN)", 0
-       jsr mload
        php
        jsr fclose
        plp
        bcc +
        dec mtry
        beq badmain
        jsr mopen
        bcc -
        bcs badmain
+
        lda MAINID              ; this build's?
        cmp #<STAMP
        bne badmain
        lda MAINID + 1
        cmp #>STAMP
        bne badmain
        jmp loaded
mopen   lda #<s_main            ; the main program
        ldx #>s_main
        jmp openf
mtry    !byte 0
loaded  jsr line
        !byte T_OK
        !raw "LOADED STU.REU (MAIN)", 0
        jsr nl
        lda oldspd
        cmp #$ff
        beq +
        sta $d031
+       lda #'S'
        sta HAND
        lda brow
        sta BHROW
        ldx reusz
        inx
        stx BHREU
        lda warned
        sta BHWARN
        jmp MAIN

badmain jsr line
        !byte T_FAIL
        !raw "STU.REU DOESN'T MATCH STU.PRG", 0
        jsr nl
        jsr more
        !raw "COPY ALL THE FILES AGAIN", 0
        jmp halt
nomain  jsr line
        !byte T_FAIL
        !raw "STU.REU NOT FOUND", 0
        jsr nl
        jsr more
        !raw "KEEP ALL ITS FILES TOGETHER", 0
halt    inc brow
        jsr more0
        !raw "PRESS ANY KEY TO RESET", 0
        lda #0
        sta $c6
-       jsr GETIN_
        beq -
        lda oldspd
        cmp #$ff
        beq +
        sta $d031
+       sei
        lda #$37
        sta $01
        jmp $fce2

T_OK    = 0
T_WARN  = 1
T_FAIL  = 2
T_NONE  = 3
lrow    !byte 0, 8, 16, 24, 32
brow    !byte 0
warned  !byte 0
failed  !byte 0
ondrv   !byte 0                 ; 1: by a disk drive, no Ultimate
s_drv   !pet "stu.drv"
reun    !byte 0
reusz   !byte 0                 ; 64 KB << this: for drvload.asm
; line: a step's line on row brow, tag and text after the jsr; zd after it
line    pla
        sta zs
        pla
        sta zs + 1
        jsr snext
        sta ltag
        ldx brow
        jsr rowzd
        ldy #39
        lda #' '
-       sta (zd), y
        dey
        bpl -
        ldx #WHITE
        stx scol
        lda #'['
        jsr putzd
        ldx ltag
        cpx #T_WARN
        bne +
        sta warned
+       cpx #T_FAIL
        bne +
        sta failed
+       lda t_tagc, x
        sta scol
        lda t_tagn, x
        tax
-       lda t_tags, x
        stx ltag
        jsr putzd
        ldx ltag
        inx
        txa
        and #7
        cmp #6
        bne -
        ldx #WHITE
        stx scol
        lda #']'
        jsr putzd
        lda #' '
        jsr putzd
        jmp sayrest
ltag    !byte 0
t_tagc  !byte LGREEN, YELLOW, RED, LGREY
t_tagn  !byte 0, 8, 16, 24
t_tags  !raw "  OK    "
        !raw " WARN   "
        !raw "FAILED  "
        !raw "        "
nl      inc brow
        rts
; more: a line under it, from column 9, light grey; more0: from column 0,
; white (its text after the jsr)
more    lda #9
        ldx #LGREY
        bne +
more0   lda #0
        ldx #WHITE
+       sta ltag
        stx scol
        pla
        sta zs
        pla
        sta zs + 1
        ldx brow
        inc brow
        jsr rowzd
        lda ltag
        clc
        adc zd
        sta zd
        bcc +
        inc zd + 1
+       jmp sayrest
; pal: ", PAL" or ", NTSC", and on to the next line
pal     lda #<t_pal
        ldx #>t_pal
        ldy $02a6
        bne +
        lda #<t_ntsc
        ldx #>t_ntsc
+       jsr puts
        jmp nl
t_pal   !raw ", PAL", 0
t_ntsc  !raw ", NTSC", 0
; puts: the text at A/X at zd
puts    sta pts + 1
        stx pts + 2
        ldx #0
pts     lda $ffff, x
        beq +
        stx ptx
        jsr putzd
        ldx ptx
        inx
        bne pts
+       rts
ptx     !byte 0
; spin: the step at work: | / - \ in its brackets
spin    inc spn
        lda spn
        and #3
        tax
        lda t_spin, x
        pha
        ldx brow
        jsr rowzd
        pla
        ldy #4
        sta (zd), y
        rts
spn     !byte 0
t_spin  !byte $5d, $4e, $40, $4d

; hwid: the Ultimate's name (CONTROL GET_HWINFO 0, firmware 3.15 on), or a
; name from what's there: hname
hwid    ldx #4
        lda #$28
        jsr cmd3
        lda #0
        jsr addch
        jsr udo
        jsr statcode
        bne hwg
        ldx cnt
        beq hwg
        cpx #23
        bcc +
        ldx #23
+       lda #0
        sta hname, x
-       dex
        bmi +
        lda RXBUF, x
        sta hname, x
        jmp -
hwg     ldx #t_hwu - t_hwc
        lda oldspd
        cmp #$ff
        bne ++
        ldx #0
++      ldy #0
-       lda t_hwc, x
        sta hname, y
        beq +
        inx
        iny
        bne -
+       rts
t_hwc   !raw "ULTIMATE CARTRIDGE", 0
t_hwu   !raw "ULTIMATE 64 OR C64U", 0
hname   = $02a8                 ; (24, free there)

; netup: the first interface with an address: carry clear, at RXBUF
netup   ldx #3
        lda #$02                ; GET_INTERFACE_COUNT
        jsr cmd3
        jsr udo
        jsr statcode
        bne nonet
        lda RXBUF
        beq nonet
        sta ifcn
        lda #0
        sta ifn
--      ldx #3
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
        clc
        rts
+       inc ifn
        lda ifn
        cmp ifcn
        bne --
nonet   sec
        rts
ifn     !byte 0
ifcn    !byte 0
; ipput: RXBUF's address, as a.b.c.d
ipput   ldx #0
-       stx ifn
        lda RXBUF, x
        ldy #0                  ; (Y: a digit shown already)
        ldx #100
        jsr ipdig
        ldx #10
        jsr ipdig
        ora #$30
        jsr putzd
        ldx ifn
        inx
        cpx #4
        beq +
        lda #'.'
        stx ifn
        jsr putzd
        ldx ifn
        jmp -
+       rts
ipdig   stx ipd1 + 1
        stx ipd2 + 1
        ldx #$30
        sec
ipd1    sbc #0
        bcc +
        inx
        bne ipd1
+
ipd2    adc #0
        cpx #$30
        bne +
        cpy #0
        beq ++
+       pha
        txa
        jsr putzd
        ldy #1
        pla
++      rts

; reu: is there one (carry clear), and X: 64 KB << X. Looked at again when it
; isn't, and its size until two in a row agree: an Ultimate II+ turns its REU
; off for a moment after it starts a program (WORKAROUND W1, #1329)
reu     lda #30
        sta reun
        lda #0
        sta reubad
--      lda #$a5                ; its address register holds a value
        sta $df02
        lda #$5a
        sta $df03
        lda $df02
        cmp #$a5
        bne +
        lda $df03
        cmp #$5a
        beq ++
+
reuw    lda $a2                 ; (a frame)
-       cmp $a2
        beq -
        dec reun
        bne --
        sec
        rts
++      jsr reu1
        stx reubad
        cpx #$ff                ; (nothing's come back)
        beq reuw
-       stx reusz
        jsr reu1
        cpx reusz
        beq ++
        dec reun
        bne -
++      clc
        rts
reu1    ldx #8                  ; a byte in banks 128, 64 ... 1, 0: where it
-       lda reub, x             ; comes round again, there are no more
        jsr reuset
        lda #$90
        sta $df01
        dex
        bpl -
        ldx #0
-       lda reub, x
        jsr reuset
        lda #$55                ; (so it can only be right if it's come back)
        sta reut
        lda #$91
        sta $df01
        lda reut
        cmp reub, x
        bne +
        inx
        cpx #9
        bne -
+       dex
        rts
reuset  sta reut
        sta $df06
        lda #<reut
        sta $df02
        lda #>reut
        sta $df03
        lda #0
        sta $df04
        sta $df05
        sta $df0a
        sta $df08
        lda #1
        sta $df07
        rts
reut    !byte 0
reubad  !byte 0                 ; $ff: it's there but gives nothing back
reub    !byte 0, 1, 2, 4, 8, 16, 32, 64, 128
t_reul  !byte <t_r0, <t_r1, <t_r2, <t_r3, <t_r4, <t_r5, <t_r6, <t_r7, <t_r8
t_reuh  !byte >t_r0, >t_r1, >t_r2, >t_r3, >t_r4, >t_r5, >t_r6, >t_r7, >t_r8
t_r0    !raw "64 KB", 0
t_r1    !raw "128 KB", 0
t_r2    !raw "256 KB", 0
t_r3    !raw "512 KB", 0
t_r4    !raw "1 MB", 0
t_r5    !raw "2 MB", 0
t_r6    !raw "4 MB", 0
t_r7    !raw "8 MB", 0
t_r8    !raw "16 MB", 0

oldspd  !byte 0
GETIN_  = $ffe4

wclear  rts                     ; (home.asm: its line is written over)

; mload: the open file to where it says it goes ($0801): 512 at a time;
; carry set if it isn't a whole one (nothing, or past MAINTOP)
mload   lda #2                  ; its load address
        ldx #0
        jsr rdata
        lda cnt
        cmp #2
        bne mlbad
        lda RXBUF
        cmp #$01
        bne mlbad
        lda RXBUF + 1
        cmp #$08
        bne mlbad
        lda #<$0801
        sta mlp
        lda #>$0801
        sta mlp + 1
-       jsr spin
        lda #0                  ; ($200)
        ldx #2
        jsr rcmd
        lda mlp
        sta dp
        lda mlp + 1
        sta dp + 1
        jsr udodp
        lda dp                  ; (dp: past what came)
        sta mlp
        lda dp + 1
        sta mlp + 1
        cmp #MAINTOP
        bcs mlbad
        lda cnt
        ora cnt + 1
        bne -
        lda mlp                 ; (all of it? A file can come in short:
        cmp #<MAINEND           ; WORKAROUND W4)
        bne mlbad
        lda mlp + 1
        cmp #>MAINEND
        bne mlbad
        clc
        rts
mlbad   sec
        rts
mlp     !word 0
; rdata: READ_DATA, A/X bytes, to RXBUF; rcmd: only the command made
rdata   jsr rcmd
        jmp udo
rcmd    sta rn
        stx rn + 1
        lda #$04
        jsr dos
        lda rn
        jsr addch
        lda rn + 1
        jmp addch
rn      !word 0

; say: the text after the jsr (row, column, ASCII, 0) in color X
say     stx scol
        pla
        sta zs
        pla
        sta zs + 1
        jsr snext
        tax                     ; the row
        jsr rowzd
        jsr snext               ; the column
        clc
        adc zd
        sta zd
        bcc sayrest
        inc zd + 1
sayrest jsr snext
        beq +
        jsr putzd
        jmp sayrest
+       lda zs + 1              ; (back after the 0)
        pha
        lda zs
        pha
        rts
; rowzd: zd = row X
rowzd   lda #<SCR
        sta zd
        lda #>SCR
        sta zd + 1
-       dex
        bmi +
        lda zd
        clc
        adc #40
        sta zd
        bcc -
        inc zd + 1
        bne -
+       rts
snext   inc zs
        bne +
        inc zs + 1
+       ldy #0
        lda (zs), y
        rts
; putzd: the ASCII character A at zd, color scol; zd + 1
putzd   cmp #'_'
        bne +
        lda #$64
        bne ++
+       cmp #$40                ; letters: 1-26
        bcc ++
        and #$1f
++      ldy #0
        sta (zd), y
        lda zd + 1
        pha
        clc
        adc #>(COL - SCR)
        sta zd + 1
        lda scol
        sta (zd), y
        pla
        sta zd + 1
        inc zd
        bne +
        inc zd + 1
+       rts
scol    !byte 0

; wshow: a folder looked at (home.asm)
wshow   = spin

; openf: OPEN_FILE the name at A/X here, to read; carry clear if it opened
openf   sta zs
        stx zs + 1
        lda #$02
        jsr dos
        lda #$01
        jsr addch
        jsr addstr
        jmp dosok
; iniopen: is stu.ini here? (left open)
iniopen lda #<s_ini
        ldx #>s_ini
        bne openf
s_main  !raw "stu.reu", 0
s_ini   !raw "stu.ini", 0
s_ovl   !raw "stu.ovl", 0
s_folder !raw "stu", 0
s_root  !raw "/", 0
inidir  = HAND + 1

!source "logo.asm"
!source "uci.asm"
!source "dosfn.asm"
!source "home.asm"
        }
codeend
        !if codeend - code > $1000 { !error "the loader is over 4K" }
