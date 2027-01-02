; StrikeTerm Ultimate - files on a disk drive (stu.drv): a C64 without an
; Ultimate's command interface
; by Chris Kewl
;
; Everything in StrikeTerm asks for files with the Ultimate's DOS commands
; (dosfn.asm: a command in CMDBUF, its answer in RXBUF or at (dp), its status
; in STAT). This answers the same ones from a drive, 8 to 30, by the KERNAL's
; serial routines, so nothing else has to know.
;
; The loader loads this file (to $a000) when there's no command interface, and
; starts it: it loads stu.reu from the same drive, puts the driver itself in
; the REU (bank 0, DRVREU), and its doorstep where uci.asm's own routines were.
; A command changes places with gui.asm's code (DRUN: nothing there runs
; meanwhile), works, and changes back, so what it remembers stays with it.
;
; A drive has one folder here: the disk. CHANGE_DIR always works, and a
; path's last part is the file's name. A name ending in .prg, .seq or .usr is
; written as that type without the ending (odd.seq: "odd", SEQ); anything else
; is a SEQ file by its whole name. Reading looks for the whole name first.
;
; In a modem call the modem is told to wait, and its last bytes let in, before
; the drive is talked to (the serial bus can't be interrupted).

        !cpu 6502
!source "stusyms.asm"           ; (the program's labels)
!source "ldsyms.asm"            ; (the loader's: L_...)

LISTEN  = $ffb1
SECOND  = $ff93
CIOUT   = $ffa8
UNLSN   = $ffae
TALK    = $ffb4
TKSA    = $ff96
ACPTR   = $ffa5
UNTLK   = $ffab

DRVREU  = $f800                 ; (bank 0: after the saver's screen, SVREU)
DRUN    = gtext                 ; where it runs: gui.asm's code
DMAX    = gpq - gtext           ; (and the room there)
DRVSIZE = XTEMP + 124           ; (the list of files looks here: xpick.asm)
p       = $22                   ; (the transfers' too: kept)
dfn     = $24

        * = $a000
        jmp dinst
        !word end_of_program    ; (this build's)

; ------------------------------------------------------------------ start-up
; (run by the loader: its lines, its screen)
dinst   jsr L_line
        !byte 1                 ; (WARN)
        !raw "NO ULTIMATE: BOARDS BY MODEM", 0
        jsr L_nl
        jsr L_line
        !byte 0                 ; (OK)
        !raw "DRIVE ", 0
        ldx #'0' - 1            ; its number
        lda $ba
        sec
-       inx
        sbc #10
        bcs -
        adc #10 + '0'
        pha
        txa
        cmp #'0'
        beq +
        sta t_home + 6
        jsr L_putzd
        pla
        sta t_home + 7
        lda #'/'
        sta t_home + 8
        lda t_home + 7
        bne ++
+       pla
        sta t_home + 6
++      jsr L_putzd
        jsr L_nl
        lda $ba
        sta dimg + ddev - DRUN
        jsr pkload              ; packed (drvload.asm), or stu.reu as it is
        bcc dgot
        jsr L_line
        !byte 3
        !raw "LOADING STU.REU (MAIN)", 0
        lda #1
        ldx dimg + ddev - DRUN
        ldy #1                  ; (to where it says)
        jsr $ffba
        lda #7
        ldx #<dn_main
        ldy #>dn_main
        jsr $ffbd
        lda #0
        jsr $ffd5
        bcc +
        jmp L_nomain
+
dgot    lda L_mainid            ; this build's?
        cmp #<end_of_program
        bne +
        lda L_mainid + 1
        cmp #>end_of_program
        beq ++
+       jmp L_badmain
++      lda #0                  ; the driver to the REU
        sta $df04
        sta $df0a
        lda #<dimg
        sta $df02
        lda #>dimg
        sta $df03
        lda #>DRVREU
        sta $df05
        lda #0
        sta $df06
        lda #<DLEN
        sta $df07
        lda #>DLEN
        sta $df08
        jsr pkreu
        ldx #0                  ; its doorstep, into the program
-       lda dsimg, x
        sta ucmd, x
        inx
        cpx #DSLEN
        bne -
        inc ok_dos              ; (files: yes)
        lda #$a9                ; (an Ultimate's command interface: it isn't
        sta ckuci               ; used, its routines are the drive's now)
        lda #0
        sta ckuci + 1
        lda #$ea
        sta ckuci + 2
        lda #$ad                ; no turbo, if it has one: a drive's files go
        sta trbo                ; bad with it, even between two blocks (1541
        lda L_oldspd            ; ultimate issue 1204)
        cmp #$ff
        beq +
        lda #0
        sta L_oldspd
+
        lda #3                  ; Connect With: a UP9600 to start with
        sta hitail + cfcon - $c600
        lda #LGREY              ; the bar: "Drive 8", not an address
        sta sbnoc + 1
        lda #$a9                ; (lda nnet: lda #0, and a nop)
        sta sbnet
        lda #0
        sta sbnet + 1
        lda #$ea
        sta sbnet + 2
        ldx #0
-       lda t_home, x
        cmp #'/'
        bne +
        lda #0
+       sta t_sbnonet, x
        beq +
        inx
        bne -
+
        ldx #0                  ; "its folder"
-       lda t_home, x
        sta L_hand + 1, x
        inx
        cpx #10
        bne -
        jmp L_loaded
t_home  !raw "Drive 8/", 0, 0, 0
dn_main !pet "stu.reu"

!source "drvload.asm"

; ------------------------------------------------------------------ the doorstep
dsimg
        !pseudopc ucmd {
; ucmd: the command in CMDBUF, all of it: what it reads is at (dp) already
        jmp dscmd
dsswap  php                     ; the driver and gui.asm's code change places
        sei
        ldx #8
-       lda dstab, x
        sta $df02, x
        dex
        bpl -
        lda #$92
        sta $df01
        plp
        rts
dstab   !word DRUN, DRVREU
        !byte 0
        !word DLEN
        !byte 0, 0
dsdir   !byte 0                 ; 1: a directory is being read
dscmd   bit mon                 ; a modem call: RTS off, as the NMI does it when
        bmi +                   ; the ring fills, and what's on its way let in
        jmp dsgo
+       ldx #2
-       lda mnc, x
        sta dsoff, x
        dex
        bpl -
        lda mnc - 1
        jmp dsoff
        !if * > unext { !error "the doorstep: past unext" }
        !fill unext - *, $ea
; unext: another packet is coming (a directory's): nothing to do
dsrts   rts
dsoff   sta $ffff
dswt    lda mwp
        ldx #0
        ldy #5                  ; (6 ms with nothing)
-       dex
        bne -
        dey
        bne -
        cmp mwp
        bne dsmore
        jmp dsgo
        !if * > uread { !error "the doorstep: past uread" }
        !fill uread - *, $ea
; uread: a directory's next name to (dp); the rest have answered already
        lda dsdir
        beq dsrts
        jsr dsswap
        jsr DRUN + 3
        jmp dsswap
dsgo    jsr dsswap
        jsr DRUN
        jmp dsswap
; uack: A $30: another packet comes
dsack   lda #$20
        ldx dsdir
        beq dsrts
        jsr dsswap
        jsr DRUN + 6
        pha
        jsr dsswap
        pla
        rts
        !if * > uack { !error "the doorstep: past uack" }
        !fill uack - *, $ea
        jmp dsack
dsmore  dec dstry               ; (a modem that won't wait: 1.5 s, then on)
        bne dswt
        jmp dsgo
dstry   !byte 0
        !if * > udo { !error "the doorstep: past udo" }
        }
DSLEN   = * - dsimg
        !if DSLEN > 255 { !error "the doorstep is over 255 bytes" }

; ------------------------------------------------------------------ the driver
dimg
        !pseudopc DRUN {
        jmp dcmds
        jmp ddnext
        jmp ddmore
; dcmds: a command (a normal modem's line out is $dd00's bit 2, and a fast loader's ROM leaves
; it any way: put back)
dcmds   lda interm              ; the bars off while a drive's busy: it holds
        bne +                   ; the interrupts up so long that the border
        lda bmode               ; opened too late, and they flickered, and the
        bne +                   ; picture's ends with them. The next GETIN
        lda #$80 | B_OFF        ; has them back (bmset)
        sta bmode
        lda #0                  ; (the sprites gone for a whole frame first:
        sta $d015               ; one half drawn can spoil a byte, W13)
-       lda $d011
        bmi -
-       lda $d011
        bpl -
-       lda $d011
        bmi -
+       lda $dd00
        and #$04
        sta dtxl
        jsr dcmd
        lda $dd00
        and #$fb
        ora dtxl
        sta $dd00
        rts
dtxl    !byte 0

; dcmd: a command, by its number
dcmd    lda dsdir               ; (a directory not read to its end: closed)
        beq +
        jsr zpkeep
        jsr dirend
        jsr zpback
+       lda #0
        sta $90
        sta dsdir
        lda #'0'                ; (fine, unless it says otherwise)
        sta STAT
        sta STAT + 1
        lda #0
        sta STAT + 2
        ldx CMDBUF              ; (only the first DOS: no second one, no
        dex                     ; network, no controls)
        bne dcno
        jsr zpkeep
        lda CMDBUF + 1
        ldx #dcte - dctab - 1
-       cmp dctab, x
        beq +
        dex
        bpl -
        bmi dcno1
+       txa
        asl
        tax
        lda dcgo, x
        sta p
        lda dcgo + 1, x
        sta p + 1
        jsr +
        jmp zpback
+       jmp (p)
dcno1   jsr zpback
dcno    lda #'8'                ; "81": it can't
        sta STAT
        lda #'1'
        sta STAT + 1
        rts
dctab   !byte $02, $03, $04, $05, $06, $07, $08, $09, $0a, $11, $12, $13, $14, $16
dcte
dcgo    !word dopen, dclose, dread, dwrite, dseek, dsize, dstat, ddel, dren, dok, dpath
        !word dodir, drdir, dok
dok     rts

; zpkeep: zero page a fast loader's ROM may use ($22-$2b), and ours
zpkeep  ldx #9
-       lda $22, x
        sta zpk, x
        dex
        bpl -
        rts
zpback  ldx #9
-       lda zpk, x
        sta $22, x
        dex
        bpl -
        rts
zpk     !fill 10, 0

; ---------------- the serial bus
; JiffyDOS's timing holds unless sprites take the CPU's time while a byte
; goes: with a bar in a border, each starts where none are (PAL has room under
; the bottom one too). The KERNAL's own way isn't that tight.
vwait   pha
        lda bmode
        bne +
        lda $ee13               ; (the KERNAL's own reading: no JiffyDOS)
        cmp #$78
        beq +
-       lda $d012
        bit $d011
        bmi ++
        cmp #48
        bcc -
        cmp #214
        bcs -
vw0     lda #0                  ; (JiffyDOS turns them off itself, and waits
        sta $d015               ; 1.3 ms, if they're on. The bar's own
+       pla                     ; interrupt has them on again in time)
        rts
++      lda $02a6
        beq -
        lda $d012
        cmp #28
        bcc -
        cmp #46
        bcs -
        bcc vw0
; lsn: the drive listens, for channel A ($6x data, $ex close, $fx open);
; tlk: it talks
lsn     pha
        jsr vwait
        lda ddev
        jsr LISTEN
        pla
        jmp SECOND
tlk     pha
        jsr vwait
        lda ddev
        jsr TALK
        pla
        jmp TKSA
out     jsr xykeep              ; (X and Y kept, whatever ROM's in)
        jsr CIOUT
        jmp xyback
xykeep  stx dkx
        sty dky
        jmp vwait
xyback  ldx dkx
        ldy dky
        rts
dkx     !byte 0
dky     !byte 0
unl     jsr vwait
        jmp UNLSN
unt     jsr vwait
        jmp UNTLK
in      jsr xykeep
        jsr ACPTR
        jmp xyback

; dst: the drive's own status ("00, OK,00,00") to STAT; "01" and "50" are fine
; too. Nobody there: "74"
dst     lda $90
        bmi dsnone
        lda #$6f
        jsr tlk
        ldx #0
-       jsr in
        cmp #$0d
        beq +
        sta STAT, x
        cpx #40
        bcs ++
        inx
++      lda $90
        beq -
+       lda #0
        sta STAT, x
        jsr unt
        lda $90
        bmi dsnone
        lda STAT                ; (01,FILES SCRATCHED)
        cmp #'0'
        bne +
        sta STAT + 1
+       lda STAT
        cmp #'5'                ; (50: a relative file's, not ours)
        rts
dsnone  lda #'7'
        sta STAT
        lda #'4'
        sta STAT + 1
        lda #0
        sta STAT + 2
        rts

; ---------------- names
; name: the name in the command from CMDBUF + X on, to dnm in PETSCII: the last
; part of its path. dnl its length, dty its type by its ending (0: none), dnb
; the length without that
name    stx dfn
        ldy #0
-       cpx cmdlen
        bcs nend
        lda CMDBUF, x
        beq nend
        cmp #'/'
        bne +
        ldy #$ff
        bne ++
+       cpy #31
        bcs nend
        jsr topet
        sta dnm, y
++      inx
        iny
        jmp -
nend    sty dnl
        sty dnb
        lda #0
        sta dty
        cpy #5
        bcc nrts
        lda dnm - 4, y
        cmp #'.'
        bne nlong
        ldx #2
-       lda dnm - 3, y          ; .prg .seq .usr
        cmp dt1, x
        bne +
        lda dnm - 2, y
        cmp dt2, x
        bne +
        lda dnm - 1, y
        cmp dt3, x
        beq ++
+       dex
        bpl -
        bmi nlong
++      lda dt1, x
        sta dty
        tya
        sec
        sbc #4
        sta dnb
        rts
nlong   cpy #17                 ; 16 at most: its ending kept
        bcc nrts
        ldx #0
-       lda dnm - 4, y
        sta dnm + 12, x
        iny
        inx
        cpx #4
        bne -
        lda #16
        sta dnl
        sta dnb
nrts    rts
dt1     !pet "psu"
dt2     !pet "res"
dt3     !pet "gqr"
; topet: ASCII A to PETSCII; toasc: back
topet   cmp #'a'
        bcc +
        cmp #'z' + 1
        bcs ++
        and #$df                ; (small letters: $41-$5a)
        rts
+       cmp #'A'
        bcc ++
        cmp #'Z' + 1
        bcs ++
        ora #$80                ; (capitals: $c1-$da)
++      rts
toasc   cmp #$41
        bcc ++
        cmp #$5b
        bcs +
        ora #$20
        rts
+       cmp #$c1
        bcc ++
        cmp #$db
        bcs ++
        and #$7f
++      rts
; sname: Y letters of dnm to the drive
sname   sty dfn
        ldx #0
-       cpx dfn
        bcs +
        lda dnm, x
        jsr out
        inx
        bne -
+       rts
; scmd: a command's start: A, "0:"
scmd    pha
        lda #$6f
        jsr lsn
        pla
        jsr out
        lda #'0'
        jsr out
        lda #':'
        jmp out

; ---------------- files (channel 2)
dopen   jsr dclose
        ldx #3
        jsr name
        lda CMDBUF + 2
        and #$02
        bne dopw
        ldy dnl                 ; to read: by its whole name, any type
        lda #0
        jsr dopr
        bcc ++
        lda dty
        beq dop9
        ldy dnb                 ; then without its ending, that type
        lda #1
        jsr dopr
        bcs dop9
++      lda #1
        sta dfile
dop9    rts
; dopr: opened by Y letters, A 1: and its type; carry set if it isn't there
dopr    sta dwt
        sty dwl
dopr1   lda #$f2
        jsr lsn
        ldy dwl
        jsr sname
        lda dwt
        beq +
        lda #','
        jsr out
        lda dty
        jsr out
+       jsr unl
        lda #0
        sta deof
        jsr dst
        lda STAT
        cmp #'1'
        bcs +
        rts
+       lda #$e2                ; (not there: its channel let go)
        jsr lsn
        jsr unl
        sec
        rts
dopw    lda #'S'                ; to write: one there goes first (one by
        jsr scmd                ; another type's name doesn't: asked before)
        ldy dnb
        jsr sname
        jsr unl
        lda #$f2
        jsr lsn
        ldy dnb
        jsr sname
        lda #','
        jsr out
        lda dty
        bne +
        lda #'S'
+       jsr out
        lda #','
        jsr out
        lda #'W'
        jsr out
        jsr unl
        lda #2
        sta dfile
        jmp dst

; dclose: the file, if one's open; one written: how that went
dclose  lda dfile
        beq +
        pha
        lda #0
        sta dfile
        lda #$e2
        jsr lsn
        jsr unl
        pla
        cmp #2
        bne +
        jmp dst
+       rts

; dread: up to CMDBUF + 2 (a word) bytes to (dp); cnt how many
dread   lda dfile
        cmp #1
        bne drdone
        lda deof
        bne drdone
        lda #$62
        jsr tlk
-       lda CMDBUF + 2
        ora CMDBUF + 3
        beq drend
        jsr in
        tax
        lda $90
        and #$83                ; (nothing came)
        bne dreof
        ldy #0
        txa
        sta (dp), y
        inc dp
        bne +
        inc dp + 1
+       inc cnt
        bne +
        inc cnt + 1
+       lda CMDBUF + 2
        bne +
        dec CMDBUF + 3
+       dec CMDBUF + 2
        bit $90
        bvc -
dreof   inc deof
drend   jsr unt
drdone  rts

; dwrite: what's after the command's 4 bytes, to the file
dwrite  lda dfile
        cmp #2
        bne dwno
        lda #$62
        jsr lsn
        ldx #4
-       cpx cmdlen
        beq +
        lda CMDBUF, x
        jsr out
        inx
        bne -
+       jsr unl
        inc dwn                 ; how it went: after a big one, or 8 small ones
        lda dwn                 ; (and when it's closed)
        and #7
        beq +
        lda $90
        bmi +
        lda cmdlen
        cmp #200
        bcs +
        rts
+       jmp dst
dwn     !byte 0
dwno    jmp dcno

; dseek: to byte CMDBUF + 2 (3 bytes) of the file being read: from its start
dseek   ldx #2
-       lda CMDBUF + 2, x
        sta dsk, x
        dex
        bpl -
        lda dfile
        cmp #1
        bne dwno
        lda #$e2
        jsr lsn
        jsr unl
        jsr dopr1
        lda #$62
        jsr tlk
-       lda dsk
        ora dsk + 1
        ora dsk + 2
        beq drend
        jsr in
        lda $90
        bne dreof
        lda dsk
        bne ++
        lda dsk + 1
        bne +
        dec dsk + 2
+       dec dsk + 1
++      dec dsk
        jmp -

; ddel: DELETE_FILE
ddel    ldx #2
        jsr name
        ldy dnl
        jsr ddel1
        lda STAT + 20           ; ("01, FILES SCRATCHED,00,00": by its whole
        ora STAT + 21           ; name there's none: without its ending)
        cmp #'0'
        bne +
        lda dty
        beq +
        ldy dnb
ddel1   sty dwl
        lda #'S'
        jsr scmd
        ldy dwl
        jsr sname
        jsr unl
        jmp dst
+       rts

; dren: RENAME_FILE: the old name, 0, the new one ("R0:NEW=OLD")
dren    ldx #2
-       lda CMDBUF, x
        beq +
        inx
        bne -
+       inx
        jsr name
        lda #'R'
        jsr scmd
        ldy dnb
        jsr sname
        lda #'='
        jsr out
        ldx #2
        jsr name
        ldy dnb
        jsr sname
        jsr unl
        jmp dst

; dpath: GET_PATH: "Drive 8/"
dpath   ldx #0
-       lda inidir, x
        beq +
        sta RXBUF, x
        inx
        bne -
+       stx cnt
        rts

; ---------------- the directory (channel 0)
; dstat: FILE_STAT: is a name there, whatever its type? By opening it: a 1541
; whose directory's been opened by a name ("$0:NAME") a few times writes no
; more ("74, DRIVE NOT READY"). No size (0); the list of files has those
dstat   ldx #2
        jsr name
        ldy dnl
        jsr dst1
        bcc dsize
        lda dty
        beq dstno
        ldy dnb
        jsr dst1
        bcc dsize
dstno   lda #'6'
        sta STAT
        lda #'2'
        sta STAT + 1
        rts
; dsize: FILE_INFO: no drive says a file's size: 0, not known
dsize   ldx #3
        lda #0
-       sta RXBUF, x
        dex
        bpl -
        lda #4
        sta cnt
        rts
; dst1: Y letters of dnm opened to read (channel 3), and closed; carry clear
; if it was there
dst1    sty dwl
        lda #$f3
        jsr lsn
        ldy dwl
        jsr sname
        jsr unl
        jsr dst
        lda STAT
        cmp #'1'
        php
        lda #$e3
        jsr lsn
        jsr unl
        plp
        rts
; dirop: the directory opened, the disk's own line skipped. Carry set: no
; directory
dirop   lda #0
        sta $90
        lda #$f0
        jsr lsn
        lda #'$'
        jsr out
        jsr unl
        lda #$60
        jsr tlk
        jsr in                  ; (its load address)
        jsr in
        lda $90
        bne dironf
        jmp dline
dironf  sec
        rts
dirend  jsr unt
        lda #$e0
        jsr lsn
        jmp unl
; dline: the next line: dbl its blocks, ddn its name (PETSCII; ddl), dty its
; type's letter. Carry set: no more names
dline   jsr in                  ; the link
        jsr in
        jsr in
        sta dbl
        jsr in
        sta dbl + 1
        lda $90
        bne dironf
        ldx #0
        stx ddl
-       jsr in                  ; to the first quote
        cmp #0
        beq dironf              ; (none: BLOCKS FREE)
        cmp #'"'
        bne -
-       jsr in
        cmp #'"'
        beq +
        ldx ddl
        cpx #16
        bcs -
        sta ddn, x
        inc ddl
        lda $90
        beq -
        sec
        rts
+
-       jsr in                  ; its type, after spaces (and *: not closed)
        cmp #' '
        beq -
        cmp #'*'
        beq -
        sta dty
-       cmp #0
        beq +
        jsr in
        ldx $90
        beq -
+       clc
        rts

; dodir: OPEN_DIR, and its first name, ready; ddnext (uread): the one ready to
; (dp), as READ_DIR answers: an attribute (0, a file), then its name; ddmore
; (uack): is there another? That one's made ready
dodir   jsr dirop
        bcs +
        lda #0
        sta ddrdy
        jsr ddget
        bcs ++
        inc ddrdy
        rts
+       jsr dirend
        jmp dcno
++      jmp dirend
; drdir: READ_DIR: the names come by uread and uack
drdir   lda ddrdy
        sta dsdir
        rts
; ddget: the next file's line (not a DEL)
ddget   jsr dline
        bcs +
        lda dty
        cmp #'D'
        beq ddget
        clc
+       rts
ddnext  ldy #0
        tya
        sta (dp), y
-       cpy ddl
        beq +
        lda ddn, y
        jsr toasc
        iny
        sta (dp), y
        bne -
+       tya                     ; its type as its ending, if it has none
        tax
        cpx #5
        bcc ++
        dey
        dey
        dey
        lda (dp), y
        cmp #'.'
        bne +
        txa
        tay
        bne dn9
+       txa
        tay
++      ldx #2
-       lda dt1, x
        cmp dty
        beq +
        dex
        bpl -
        bmi dn9
+       iny
        lda #'.'
        sta (dp), y
        iny
        lda dt1, x
        jsr toasc
        sta (dp), y
        iny
        lda dt2, x
        jsr toasc
        sta (dp), y
        iny
        lda dt3, x
        jsr toasc
        sta (dp), y
dn9     iny
        sty cnt
        lda dbl                 ; its size, 254 a block, for the list of files
        asl
        sta dsk
        lda dbl + 1
        rol
        sta dsk + 1
        sec
        lda #0
        sbc dsk
        sta DRVSIZE
        lda dbl
        sbc dsk + 1
        sta DRVSIZE + 1
        lda dbl + 1
        sbc #0
        sta DRVSIZE + 2
        rts
ddmore  jsr zpkeep
        jsr ddget
        bcc +
        lda #0
        sta dsdir
        jsr dirend
        jsr zpback
        lda #$20
        rts
+       jsr zpback
        lda #$30
        rts

ddev    !byte 8                 ; the drive
ddrdy   !byte 0                 ; 1: a directory's open, a name ready
dfile   !byte 0                 ; the file: 1 being read, 2 being written
deof    !byte 0                 ; 1: all of it's been read
dwt     !byte 0
dwl     !byte 0
dty     !byte 0
dnl     !byte 0
dnb     !byte 0
dbl     !word 0
dsk     !byte 0, 0, 0
dnm     !fill 33, 0             ; (a command's name)
ddl     !byte 0                 ; (a directory line's)
ddn     !fill 17, 0
        }
DLEN    = * - dimg
        !if DLEN > $800 { !error "the driver is over its 2K in the REU" }
        !if DLEN > DMAX { !error "the driver is over gui.asm's room" }
