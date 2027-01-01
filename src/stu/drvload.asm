; StrikeTerm Ultimate - a faster start from a disk (in stu.drv, start-up only)
; by Chris Kewl
;
; A disk has the program packed (tools/pack.py): stu.pk1 and stu.pk2, the
; parts of stu.ovl and stu.xfr, which go to the REU where the program would
; have put them itself, and stu.pk3, stu.reu. Without them stu.reu is loaded,
; and the program reads the other two. A 1541 (or a 1571) is read by a program
; of our own in the drive, two bits at a time; anything else by LOAD.

pktop   = $3a00                 ; stu.pk1 and 2 load here
pk3top  = $2c00                 ; stu.pk3 here
pkout   = $0a00                 ; and a piece at a time is unpacked here
us      = $24                   ; (the unpacker's: from, to, a copy's from)
ud      = $26
um      = $28

; pkload: all three. Carry set: not there (stu.reu, then)
pkload  ldx L_reusz             ; (256 KB at least: the program's own rule)
        cpx #2
        bcs +
        jsr L_line
        !byte 2
        !raw "THE REU IS TOO SMALL", 0
        jsr L_nl
        jsr L_more
        !raw "IT TAKES 256 KB", 0
        jmp L_halt
+
        lda #1                  ; the parts' bank: half the REU's
-       dex
        beq ++
        asl
        bne -
++      sta pkrph
        jsr fkind
        lda #'1'
        jsr pkone
        bcs pkno
        lda #'2'
        jsr pkone
        bcs pkno
        lda #'3'
        jsr pkfile
        bcs pkno
        lda #$01                ; over itself, from $0801
        sta ud
        lda #$08
        sta ud + 1
        jsr unpack
        lda #$60                ; (rts: the program needn't read them)
        sta bttail + partpre - BOOTRUN
        lda #0
        sta bttail + partst - BOOTRUN
        sta bttail + xst - BOOTRUN
        lda #$ff
        sta ovcur
        lda #1
        sta partreu
        sta xok
        lda #$60
        sta bttail + xpre - BOOTRUN
        clc
        rts
pkno    sec
        rts
; pkone: stu.pk(A) loaded, and its pieces to the REU
pkone   jsr pkfile
        bcs pkno
        lda pktop               ; this build's?
        cmp #<end_of_program
        bne +
        lda pktop + 1
        cmp #>end_of_program
        beq ++
+       jmp L_badmain
++      lda #2
        sta us
pkpc    jsr L_spin
        ldy #0
        lda (us), y             ; a piece: its bank in the REU, page, pages
        cmp #$fe
        beq pkdone
        cmp #$ff
        bne +
        lda pkrph
+       sta pkd + 4
        iny
        lda (us), y
        sta pkd + 3
        iny
        lda (us), y
        sta pkd + 6
        lda #3
        jsr usadd
        lda #0
        sta ud
        lda #>pkout
        sta ud + 1
        jsr unpack
        ldx #8
-       lda pkd, x
        sta $df02, x
        dex
        bpl -
        jsr pkreu
        jmp pkpc
; pkreu: the REU's registers are set: there it goes, and looked at: an
; Ultimate II+ turns its REU off for a moment after a start (WORKAROUND W1)
pkreu   lda #$b0                ; (the registers keep what they say)
        sta $df01
        lda #$b3
        sta $df01
        lda $df00
        and #$20
        bne pkreu
        rts
pkdone  clc
        rts
pkd     !word pkout
        !byte 0, 0, 0
        !word 0
        !byte 0, 0
pkrph   !byte 0

; unpack: (us) to (ud), to its end
unpack  ldy #0
        lda (us), y
        beq uend
        bmi ucopy
        sta ulen                ; so many bytes as they are
        lda #1
        jsr usadd
        ldy #0
-       lda (us), y
        sta (ud), y
        iny
        cpy ulen
        bne -
        tya
        jsr usadd
unext1  lda ulen
        clc
        adc ud
        sta ud
        bcc +
        inc ud + 1
+       jmp unpack
uend    lda #1
usadd   clc
        adc us
        sta us
        bcc +
        inc us + 1
+       rts
ucopy   iny
        cmp #$c0
        bcs +
        pha
        and #3
        sta ufh
        pla
        lsr
        lsr
        and #15
        clc
        adc #3
        ldx #2
        bne ucgo
+       cmp #$e0
        bcs +
        and #31
        adc #2                  ; (carry clear here)
        ldx #0
        stx ufh
        ldx #2
        bne ucgo
+       and #31
        cmp #31
        beq +
        adc #4
        sta ulen
        ldy #2
        lda (us), y
        sta ufh
        ldx #3
        bne ucof
+       ldy #2
        lda (us), y
        sta ufh
        iny
        lda (us), y
        clc
        adc #35
        sta ulen
        ldx #4
        bne ucof
ucgo    sta ulen
ucof    ldy #1
        clc                     ; (one further back than it says)
        lda ud
        sbc (us), y
        sta um
        lda ud + 1
        sbc ufh
        sta um + 1
        txa
        jsr usadd
        ldy #0
-       lda (um), y
        sta (ud), y
        iny
        cpy ulen
        bne -
        jmp unext1
ulen    !byte 0
ufh     !byte 0

; pkfile: stu.pk(A) to where it says: our own way, or LOAD; (us) its start
pkfile  sta pkn + 6
        pha
        jsr L_line
        !byte 3
        !raw "LOADING PROGRAM,   OF 3", 0
        ldx L_brow
        jsr L_rowzd
        ldy #26
        pla
        sta ($12), y            ; (zd)
        lda fok
        beq pkld
        jsr fload
        bcc pkgot
        lda fdst                ; (0: it isn't there)
        bne pkld
        sec
        rts
pkld    lda #1
        ldx dimg + ddev - DRUN
        ldy #1
        jsr $ffba
        lda #7
        ldx #<pkn
        ldy #>pkn
        jsr $ffbd
        lda #0
        jsr $ffd5
        bcs +
pkgot   ldx #>pktop             ; where it is (pack.py puts them there)
        lda pkn + 6
        cmp #'3'
        bne ++
        ldx #>pk3top
++      stx us + 1
        lda #0
        sta us
        clc
+       rts
pkn     !pet "stu.pk1", $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0, $a0

; ---------------------------------------------------------------- the drive
; fkind: fok 1 if it's a 1541 or 1571 that runs what it's told: its ROM says
; so, and a small program in it leaves its mark (an SD2IEC won't)
fkind   lda #0
        sta fok
        lda #<$e5c6
        ldx #>$e5c6
        jsr fmr
        cmp #'4'
        beq +
        cmp #'7'
        bne fkno
+       lda #0                  ; our program into it, 32 bytes at a time
        sta fw
-       jsr flisn
        jsr fsay
        !byte $4d, $2d, $57, 0  ; (M-W)
        lda fw
        jsr CIOUT
        lda fwh
        jsr CIOUT
        lda #32
        jsr CIOUT
        ldx #0
--      stx fwx
fwsrc   lda dcode, x
        jsr CIOUT
        ldx fwx
        inx
        cpx #32
        bne --
        jsr UNLSN
        lda fwsrc + 1
        clc
        adc #32
        sta fwsrc + 1
        bcc +
        inc fwsrc + 2
+       lda fw
        clc
        adc #32
        sta fw
        bcc +
        inc fwh
+       lda fwsrc + 1           ; (all of it?)
        cmp #<dcodee
        lda fwsrc + 2
        sbc #>dcodee
        bcs +
        jmp -
+
        lda #<dcmark
        ldx #>dcmark
        jsr fme
        lda #<dcmk
        ldx #>dcmk
        jsr fmr
        cmp #$5a
        bne fkno
        inc fok
fkno    rts
fok     !byte 0
fw      !byte 0
fwh     !byte >DCODE
fwx     !byte 0

flisn   lda dimg + ddev - DRUN
        jsr LISTEN
        lda #$6f
        jmp SECOND
; fsay: the bytes after the jsr, to a 0
fsay    pla
        sta us
        pla
        sta us + 1
-       inc us
        bne +
        inc us + 1
+       ldy #0
        lda (us), y
        beq +
        jsr CIOUT
        jmp -
+       lda us + 1
        pha
        lda us
        pha
        rts
; fme: M-E at A/X
fme     sta fa
        stx fa + 1
        jsr flisn
        jsr fsay
        !byte $4d, $2d, $45, 0
        lda fa
        jsr CIOUT
        lda fa + 1
        jsr CIOUT
        jmp UNLSN
; fmr: the drive's byte at A/X
fmr     sta fa
        stx fa + 1
        jsr flisn
        jsr fsay
        !byte $4d, $2d, $52, 0
        lda fa
        jsr CIOUT
        lda fa + 1
        jsr CIOUT
        lda #1
        jsr CIOUT
        jsr UNLSN
        lda dimg + ddev - DRUN
        jsr TALK
        lda #$6f
        jsr TKSA
        jsr ACPTR
        pha
-       lda $90                 ; (to the end of what it says)
        bne +
        jsr ACPTR
        jmp -
+       jsr UNTLK
        lda #0
        sta $90
        pla
        rts
fa      !word 0

; fload: the file pkn by our own program. Carry set: fdst 0, it isn't there;
; or 1, something went wrong (fok 0: LOAD from now on)
fload   jsr flisn               ; its name
        jsr fsay
        !byte $4d, $2d, $57, 0
        lda #<dcname
        jsr CIOUT
        lda #>dcname
        jsr CIOUT
        lda #16
        jsr CIOUT
        ldx #0
-       stx fwx
        lda pkn, x
        jsr CIOUT
        ldx fwx
        inx
        cpx #16
        bne -
        jsr UNLSN
        lda $dd00               ; the lines: both let go, and the clock and
        and #$07                ; data ones
        sta frel
        ora #$20
        sta fhld
        lda frel                ; what's always there in what's read
        lsr
        lsr
        eor frel
        sta fk
        lda frel
        lsr
        lsr
        lsr
        lsr
        eor fk
        sta fk
        lda #<dcload
        ldx #>dcload
        jsr fme
        ldy #0                  ; it's at it when the clock line is low
        ldx #0
-       bit $dd00
        bvc +
        inx
        bne -
        iny
        bne -
        jmp fbad
+       lda fhld
        sta $dd00
        jsr fbyte               ; the first block: its bytes 0 and 1 are
        bcs fbad1               ; where it goes
        cmp #$ff
        beq fnone1
        sec
        sbc #2
        sta fn
        jsr fbyte
        sta ud
        jsr fbyte
        sta ud + 1
        jmp fblk
fbad1   jmp fbad
fnone1  jmp fnone
fnext   cli
        jsr L_spin
        jsr fbyte
        bcs fbad1
        cmp #$ff
        beq fnone1
        sta fn
        cmp #0
        beq fdone
fblk    ldy #0
        lda frel
        sta fb1 + 1
        lda fhld
        sta fb2 + 1
        sei
fbl     bit $dd00               ; (fbyte, the short way: the drive's at it,
        bvs fbl1                ; a byte is never far; if it isn't, fbyte
        jsr fbyte               ; waits for it)
        bcs fbad1
        sei
        bcc fbl2
fbl1    lda $d012
        sec
        sbc #1
        and #7
        cmp #3
        bcc fbl1
fb1     lda #0
        sta $dd00
        !fill 8, $ea
        lda $dd00               ; (the 20th cycle)
        lsr
        lsr
        !fill 4, $ea
        eor $dd00
        lsr
        lsr
        !fill 4, $ea
        eor $dd00
        lsr
        lsr
        !fill 4, $ea
        eor $dd00
        eor fk
fb2     ldx #0
        stx $dd00
fbl2    sta (ud), y
        iny
        cpy fn
        bne fbl
        cli
        tya
        clc
        adc ud
        sta ud
        bcc +
        inc ud + 1
+       jmp fnext
fdone   jsr ffree
        clc
        rts
fnone   jsr fbyte               ; no more: why
        bcs fbad
        cmp #0
        beq +
        jsr ffree               ; (LOAD would go round and round on it)
        jsr L_line
        !byte 2
        !raw "THE DISK CAN'T BE READ", 0
        jsr L_nl
        jsr L_more
        !raw "TRY ANOTHER COPY OF IT", 0
        jmp L_halt
fbad    lda #0
        sta fok
        lda #1
+       sta fdst
        jsr ffree
        sec
        rts
; ffree: the lines let go, and time for the drive to come back from it
ffree   lda frel
        sta $dd00
        cli
        ldx #0
        ldy #40
-       dex
        bne -
        dey
        bne -
        rts
fdst    !byte 0
fn      !byte 0
frel    !byte 0
fhld    !byte 0
fk      !byte 0

; fbyte: a byte: carry set if none comes. (Y kept.) The drive lets the clock
; line go when it has one; letting the data line go is the start, on a raster
; line with no bad one near (the rows' start takes the CPU); then it puts two
; bits on the lines every 16 cycles
fbyte   lda #0
        sta fto
        lda #8
        sta fto2
        ldx #0
-       bit $dd00
        bvs fbgo
        inx
        bne -
        inc fto                 ; (2.8 ms a round: up to 5.7 s in all, for a
        bne -                   ; block the drive tries again and again)
        dec fto2
        bne -
        sec
        rts
fbgo    sei
-       lda $d012
        sec
        sbc #1
        and #7
        cmp #3
        bcc -
        lda frel
        sta $dd00
        !fill 8, $ea
        lda $dd00               ; (the 20th cycle)
        lsr
        lsr
        !fill 4, $ea
        eor $dd00
        lsr
        lsr
        !fill 4, $ea
        eor $dd00
        lsr
        lsr
        !fill 4, $ea
        eor $dd00
        eor fk
        ldx fhld
        stx $dd00
        ldx #5                  ; (the drive's clock line is low again)
-       dex
        bne -
        cli
        clc
        rts
fto     !byte 0
fto2    !byte 0

; ---------------------------------------------------------------- in the drive
DCODE   = $0500
dzi     = $08                   ; (buffer 1, where dch is: its track)
dch     = $0400                 ; (buffer 1: dct for a byte's high nibble)
dcode
        !pseudopc DCODE {
; dcload: the file dcname, a block at a time: how many bytes (1-254), then
; them; 0 at its end. $ff: no more: then 0, it isn't there; 1, can't be read
dcload  sei
        lda #$08                ; the clock line low: at work
        sta $1800
        ldx #0
-       txa
        lsr
        lsr
        lsr
        lsr
        tay
        lda dct, y
        sta dch, x
        inx
        bne -
        ldx #18                 ; the directory
        ldy #1
dcd     stx $06
        sty $07
        jsr dcrd
        bcs dcerr
        ldx #0
dce     lda $0302, x            ; (its type: a PRG, closed)
        cmp #$82
        bne dcne
        stx dcx
        ldy #0
-       lda $0305, x
        cmp dcname, y
        bne dcne0
        inx
        iny
        cpy #16
        bne -
        ldx dcx
        lda $0303, x
        ldy $0304, x
        tax
        jmp dcf
dcne0   ldx dcx
dcne    txa
        clc
        adc #32
        tax
        bne dce
        ldx $0300
        ldy $0301
        txa
        bne dcd
        lda #0
        beq +
dcerr   lda #1
+       pha
        lda #$ff
        jsr dcput
        pla
dcend   jsr dcput
        lda #0
        sta $1800
        cli
        rts
dcf     stx $06
        sty $07
        jsr dcrd
        bcs dcerr
        lda #254
        ldx $0300
        bne +
        ldx $0301
        dex
        txa
+       sta dcn
        jsr dcput
        ldx #0
dcb     lda $0302, x            ; (dcput's work, with the next byte's begun
        stx dzi                 ; while the last two bits stand)
        tax
        ldy dch, x
        and #15
        tax
        lda dct, x
        tax
        lda #0                  ; (ready. The C64 has held its line since it
        sta $1800               ; read the last bits: no need to look)
        lda #1
-       bit $1800
        bne -
        txa
        sta $1800
        asl
        and #15
        !fill 4, $ea
        sta $1800
        tya
        !fill 5, $ea
        sta $1800
        asl
        and #15
        !fill 4, $ea
        sta $1800
        ldx dzi
        inx
        !fill 3, $ea
        lda #$08
        sta $1800
        cpx dcn
        bne dcb
        ldx $0300
        ldy $0301
        txa
        beq +
        jmp dcf
+       jmp dcend               ; (A: 0)
; dcrd: the block at $06/$07 to $0300; carry set: can't
dcrd    lda #6
        sta dcx
-       lda #$80
        sta $00
        cli
--      lda $00
        bmi --
        sei
        cmp #1
        beq +
        dec dcx
        bne -
        sec
        rts
+       clc
        rts
; dcput: byte A
dcput   pha
        lsr
        lsr
        lsr
        lsr
        tax
        ldy dct, x
        pla
        and #15
        tax
        lda dct, x
        tax
        lda #1                  ; the C64 holds the data line: ready
-       bit $1800
        beq -
        lda #0
        sta $1800
        lda #1                  ; it lets go: now
-       bit $1800
        bne -
        txa
        sta $1800
        asl
        and #15
        !fill 4, $ea
        sta $1800
        tya
        !fill 5, $ea
        sta $1800
        asl
        and #15
        !fill 4, $ea
        sta $1800
        !fill 5, $ea
        lda #$08
        sta $1800
        rts
; (a nibble's bits as the C64 puts them together: 3210 to 0213, and a 1 is a
; line let go)
dct     !for dcni, 0, 15 { !byte 15 - (((dcni & 1) << 3) | (dcni & 4) | (dcni & 2) | ((dcni & 8) >> 3)) }
dcmark  lda #$5a
        sta dcmk
        rts
dcmk    !byte 0
dcx     !byte 0
dcn     !byte 0
dcname  !fill 16, $a0
        }
dcodee
        !if dcodee - dcode > $200 { !error "the drive's program is over two blocks of its memory" }
