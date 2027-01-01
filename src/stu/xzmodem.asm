; StrikeTerm Ultimate - file transfers: Zmodem (part 3 of stu.xfr,
; run at $8000)
; by Chris Kewl
;
; Chuck Forsberg's Zmodem with 16-bit CRCs (StrikeTerm never offers 32):
; headers in hex or binary, data in subpackets up to 1K escaped with ZDLE,
; each with its CRC; the receiver asks for a position again (ZRPOS) when
; something goes wrong. Batch both ways.

        * = XPROT
        jmp zrecv
        jmp zsend

ZBUF    = XPROT + $0b00         ; a subpacket: 1024 (to $8f00)
ZMAX    = 1024

ZPAD    = '*'
ZDLE    = $18
ZRQINIT = 0
ZRINIT  = 1
ZSINIT  = 2
ZACK    = 3
ZFILE   = 4
ZSKIP   = 5
ZNAK    = 6
ZABORT  = 7
ZFIN    = 8
ZRPOS   = 9
ZDATA   = 10
ZEOF    = 11
ZFERR   = 12
ZCAN    = 16
ZCRCE   = 'h'
ZCRCG   = 'i'
ZCRCQ   = 'j'
ZCRCW   = 'k'

; ------------------------------------------------------------------ bytes
; zgetc: a byte from the line (ztmo seconds); carry set: none
zgetc   ldx ztmo
        jmp lget

; zdlread: a data byte, ZDLE undone (zend: 0, or the subpacket's end
; character, which A holds then); XON / XOFF let go; carry set: none (or
; five CANs: cancelled)
zdlread lda #0
        sta zend
-       jsr zgetc
        bcs +
        cmp #ZDLE
        beq zesc
        cmp #$11
        beq -
        cmp #$13
        beq -
        cmp #$91
        beq -
        cmp #$93
        beq -
        clc
+       rts
zesc    jsr zgetc
        bcc +
        rts
+       cmp #ZDLE               ; CAN again: cancelled after five
        bne +
        inc zcans
        lda zcans
        cmp #4
        bcc zesc
        lda #1
        sta xabort
        sec
        rts
+       ldx #0
        stx zcans
        cmp #ZCRCE
        bcc ++
        cmp #ZCRCW + 1
        bcs +
        sta zend                ; a subpacket's end
        clc
        rts
+       cmp #'l'                ; ZRUB0, ZRUB1
        bne +
        lda #$7f
        clc
        rts
+       cmp #'m'
        bne ++
        lda #$ff
        clc
        rts
++      cmp #$11                ; (XON / XOFF after ZDLE: let go)
        beq zesc
        cmp #$13
        beq zesc
        eor #$40
        clc
        rts

; zputb: A to the board, ZDLE-escaped where Zmodem asks (ZDLE, DLE, XON,
; XOFF, with or without bit 7)
zputb   pha
        and #$7f
        cmp #ZDLE
        beq +
        cmp #$10
        beq +
        cmp #$11
        beq +
        cmp #$13
        beq +
        pla
        jmp lput
+       lda #ZDLE
        jsr lput
        pla
        eor #$40
        jmp lput

; zputhex: A as two lower-case hex digits
zputhex pha
        lsr
        lsr
        lsr
        lsr
        jsr +
        pla
        and #$0f
+       tax
        lda hexdig, x
        jmp lput
hexdig  !raw "0123456789abcdef"

; zgethex: two hex digits to A; carry set: none, or not hex
zgethex jsr zhexn
        bcs +
        asl
        asl
        asl
        asl
        sta zt
        jsr zhexn
        bcs +
        ora zt
+       rts
zhexn   jsr zgetc
        bcs ++
        and #$7f
        sec
        sbc #'0'
        bcc +
        cmp #10
        bcc ++
        sbc #'a' - '0' - 10     ; (a-f)
        cmp #10
        bcc +
        cmp #16
        bcc ++
        sbc #'a' - 'A'          ; (A-F)
        cmp #10
        bcc +
        cmp #16
        bcc ++
+       sec
        rts
++      clc
        rts

; ------------------------------------------------------------------ headers
; zgethdr: a header (X seconds): carry clear, A = its type, ZHDR + 1-4
; its four bytes; carry set: none (or garbled, or cancelled)
zgethdr stx ztmo
        lda #0
        sta zcans
        lda #<16000             ; (this much else at most: after a ZRPOS
        sta zgarb               ; the sender may have a lot on its way)
        lda #>16000
        sta zgarb + 1
zg1     jsr zgetc
        bcs zgfail
        cmp #ZPAD
        beq zg2
        cmp #ZDLE               ; CANs: cancelled after five
        bne +
        inc zcans
        lda zcans
        cmp #5
        bcc zg1
        lda #1
        sta xabort
        bne zgfail
+       lda #0
        sta zcans
        lda zgarb
        bne +
        dec zgarb + 1
        bmi zgfail
+       dec zgarb
        jmp zg1
zg2     jsr zgetc
        bcs zgfail
        cmp #ZPAD
        beq zg2
        cmp #ZDLE
        bne zg1
        jsr zgetc
        bcs zgfail
        cmp #'B'
        beq zghex
        cmp #'A'
        beq zgbin
        cmp #'C'
        beq zgb32
        jmp zg1
zgfail  sec
        rts
zghex   ldx #0                  ; hex: type, 4 bytes, CRC: 7 bytes
-       stx zx
        jsr zgethex
        bcs zgfail
        ldx zx
        sta ZHDR, x
        inx
        cpx #7
        bne -
        jmp zgcheck
zgbin   ldx #0                  ; binary, CRC-16
-       stx zx
        jsr zdlread
        bcs zgfail
        ldx zx
        sta ZHDR, x
        inx
        cpx #7
        bne -
zgcheck lda #0                  ; the CRC over all 7: 0 when right
        sta crc
        sta crc + 1
        ldx #0
-       lda ZHDR, x
        jsr crcadd
        inx
        cpx #7
        bne -
        lda crc
        ora crc + 1
        bne zgfail
        lda ZHDR
        clc
        rts
zgb32   ldx #0                  ; (binary, CRC-32: not asked for; taken
-       stx zx                  ; as it is)
        jsr zdlread
        bcs zgfail
        ldx zx
        sta ZHDR, x
        inx
        cpx #9
        bne -
        lda ZHDR
        clc
        rts

; zhhex: a hex header, type A, ZHDR + 1-4
zhhex   sta ZHDR
        lda #ZPAD
        jsr lput
        lda #ZPAD
        jsr lput
        lda #ZDLE
        jsr lput
        lda #'B'
        jsr lput
        lda #0
        sta crc
        sta crc + 1
        ldx #0
-       stx zx
        lda ZHDR, x
        jsr crcadd
        jsr zputhex
        ldx zx
        inx
        cpx #5
        bne -
        lda crc + 1
        jsr zputhex
        lda crc
        jsr zputhex
        lda #$0d
        jsr lput
        lda #$8a
        jsr lput
        lda ZHDR                ; XON, but after ZACK and ZFIN
        cmp #ZACK
        beq +
        cmp #ZFIN
        beq +
        lda #$11
        jsr lput
+       jmp lflush

; zhbin: a binary (CRC-16) header, type A, ZHDR + 1-4
zhbin   sta ZHDR
        lda #ZPAD
        jsr lput
        lda #ZDLE
        jsr lput
        lda #'A'
        jsr lput
        lda #0
        sta crc
        sta crc + 1
        ldx #0
-       stx zx
        lda ZHDR, x
        jsr crcadd
        jsr zputb
        ldx zx
        inx
        cpx #5
        bne -
        lda crc + 1
        jsr zputb
        lda crc
        jsr zputb
        jmp lflush

; zpos2h: ZHDR + 1-4 = zpos (low first); zflags: ZHDR + 1-4 = 0
zpos2h  lda zpos
        sta ZHDR + 1
        lda zpos + 1
        sta ZHDR + 2
        lda zpos + 2
        sta ZHDR + 3
        lda #0
        sta ZHDR + 4
        rts
zflags  lda #0
        sta ZHDR + 1
        sta ZHDR + 2
        sta ZHDR + 3
        sta ZHDR + 4
        rts

; ------------------------------------------------------------------ subpackets
; zrdata: a subpacket into ZBUF (zlen bytes); carry clear with A = its end
; (ZCRCE, G, Q or W); carry set: bad or none
zrdata  lda #0
        sta zlen
        sta zlen + 1
        sta crc
        sta crc + 1
        lda #<ZBUF
        sta xp
        lda #>ZBUF
        sta xp + 1
-       jsr zdlread
        bcs ++
        ldx zend
        bne +
        ldy #0
        sta (xp), y
        jsr crcadd
        inc xp
        bne ++++
        inc xp + 1
++++    inc zlen
        bne -
        inc zlen + 1
        lda zlen + 1
        cmp #(>ZMAX) + 1
        bcc -
        sec                     ; (too long: not a subpacket)
++      rts
+       sta zfe                 ; the end: it and the two CRC bytes too
        jsr crcadd
        jsr zdlread
        bcs ++
        jsr crcadd
        jsr zdlread
        bcs ++
        jsr crcadd
        lda crc
        ora crc + 1
        bne +
        lda zfe
        clc
        rts
+       sec
++      rts

; zsdata: ZBUF's zlen bytes as a subpacket ending A
zsdata  sta zfe
        lda #0
        sta crc
        sta crc + 1
        lda #<ZBUF
        sta xp
        lda #>ZBUF
        sta xp + 1
        lda zlen
        sta zn
        lda zlen + 1
        sta zn + 1
-       lda zn
        ora zn + 1
        beq +
        ldy #0
        lda (xp), y
        jsr crcadd
        jsr zputb
        inc xp
        bne ++
        inc xp + 1
++      lda zn
        bne ++
        dec zn + 1
++      dec zn
        jmp -
+       lda #ZDLE
        jsr lput
        lda zfe
        jsr lput
        jsr crcadd
        lda crc + 1
        jsr zputb
        lda crc
        jsr zputb
        jmp lflush

; ------------------------------------------------------------------ receiving
zrecv   lda #0
        sta zopen
        sta zany
        lda #20
        sta ztries
zrinit  jsr zflags              ; ZRINIT: full duplex, overlapped I/O; no
        lda #3                  ; buffer limit (ZF0 is the fourth byte)
        sta ZHDR + 4
        lda #ZRINIT
        jsr zhhex
zrhdr   ldx #10
        jsr zgethdr
        bcc +
        lda xabort
        bne zrfail
        jsr zrclose0            ; (nothing: ZRINIT again, or ZRPOS)
        dec ztries
        beq zrfail
        lda zopen
        beq zrinit
        jmp zrpos
+       ldx #20
        stx ztries
        cmp #ZRQINIT
        beq zrinit
        cmp #ZFILE
        bne +
        jmp zrfile
+       cmp #ZDATA
        bne +
        jmp zrdat
+       cmp #ZEOF
        bne +
        jmp zreof
+       cmp #ZFIN
        bne +
        jmp zrfin
+       cmp #ZSINIT             ; (its attention string: read, ACKed)
        bne +
        jsr zrdata
        jsr zflags
        lda #ZACK
        jsr zhhex
        jmp zrhdr
+       cmp #ZCAN
        beq zrfail
        cmp #ZABORT
        beq zrfail
        jmp zrhdr
zrfail  jsr zrclose
        jsr zcancel
        sec
        rts
zrclose0
        rts

; zrfile: ZFILE: the name and size in a subpacket; the file opened; ZRPOS 0
zrfile  jsr zrdata
        bcc +
        jmp zrinit
+       jsr zrclose             ; (one still open: closed)
        jsr zname               ; XNAME, fsize
        jsr fopenw
        bcc +
        jsr zflags              ; can't: ZSKIP
        lda #ZSKIP
        jsr zhhex
        jmp zrhdr
+       lda #1
        sta zopen
        jsr pfile
        lda #0
        sta zpos
        sta zpos + 1
        sta zpos + 2
zrpos   jsr zpos2h              ; ZRPOS: from zpos
        lda #ZRPOS
        jsr zhhex
        jmp zrhdr

; zrdat: ZDATA: from our position, the subpackets
zrdat   lda zopen
        bne +
        jmp zrinit
+       jsr zatpos              ; at our position?
        beq zrdloop
        ldx #5                  ; no: what's coming let go, ask again
        jsr ldrain
        jmp zrpos
zrdloop jsr zrdata
        bcc +
        lda xabort
        bne zrfail
        jsr perr                ; bad: ask again from our position
        ldx #5
        jsr ldrain
        jmp zrpos
+       pha
        jsr zwrite              ; ZBUF to the file, zpos on
        bcc +
        pla
        jmp zrfail
+       pla
        cmp #ZCRCG              ; G: more; Q: ACK, more; W: ACK, a header
        beq zrdloop             ; next; E: a header next
        cmp #ZCRCE
        beq ++
        pha
        jsr zpos2h
        lda #ZACK
        jsr zhhex
        pla
        cmp #ZCRCQ
        beq zrdloop
++      jmp zrhdr

; zreof: ZEOF: all of it here? the file done, ZRINIT for the next
zreof   lda zopen
        beq +
        jsr zatpos
        bne ++                  ; (not all yet: a ZRPOS will come)
        lda #0                  ; closed, noted as good
        sta zopen
        jsr fclosew
        jsr presult
        inc zany
+       jmp zrinit
++      jmp zrhdr

; zrfin: ZFIN: ZFIN back, then OO
zrfin   jsr zrclose
        jsr zflags
        lda #ZFIN
        jsr zhhex
        ldx #1                  ; (the sender's OO)
        jsr lget
        ldx #1
        jsr lget
        lda zany                ; (no file at all: failed)
        bne +
        sec
        rts
+       clc
        rts

; zrclose: an open file closed, its result noted as failed (ZEOF notes
; the good ones first)
zrclose lda zopen
        beq +
        lda #0
        sta zopen
        jsr fclosew
        sec
        jsr presult
+       rts

; zatpos: Z set when ZHDR's position is zpos
zatpos  lda ZHDR + 1
        cmp zpos
        bne +
        lda ZHDR + 2
        cmp zpos + 1
        bne +
        lda ZHDR + 3
        cmp zpos + 2
        bne +
        lda ZHDR + 4
+       rts

; zwrite: ZBUF's zlen bytes to the file; zpos and the progress on
zwrite  lda #<ZBUF
        sta xp
        lda #>ZBUF
        sta xp + 1
        lda zlen
        sta zn
        lda zlen + 1
        sta zn + 1
-       lda zn
        ora zn + 1
        beq +
        ldy #0
        lda (xp), y
        jsr fput
        bcs ++
        inc xp
        bne ++++
        inc xp + 1
++++    lda zn
        bne ++++
        dec zn + 1
++++    dec zn
        jmp -
+       lda zpos
        clc
        adc zlen
        sta zpos
        lda zpos + 1
        adc zlen + 1
        sta zpos + 1
        lda zpos + 2
        adc #0
        sta zpos + 2
        lda zlen + 1            ; the progress
        sta zn
-       lda zn
        beq +
        lda #255
        jsr padd
        lda #1
        jsr padd
        dec zn
        jmp -
+       lda zlen
        jsr padd
        jsr pblk
        clc
++      rts

; zname: ZBUF's name (no folders) to XNAME; fsize from the decimal after it
zname   ldx #0
        ldy #0
-       lda ZBUF, x
        beq ++
        inx
        cmp #'/'
        bne +
        ldy #0
        beq -
+       cpy #40
        bcs -
        sta XNAME, y
        iny
        bne -
++      lda #0
        sta XNAME, y
        sta fsize
        sta fsize + 1
        sta fsize + 2
-       inx
        lda ZBUF, x
        sec
        sbc #'0'
        bcc +
        cmp #10
        bcs +
        pha
        jsr zmul10
        pla
        clc
        adc fsize
        sta fsize
        bcc -
        inc fsize + 1
        bne -
        inc fsize + 2
        jmp -
+       rts
zmul10  lda fsize               ; fsize * 10: 8x + 2x
        asl
        sta zt3
        lda fsize + 1
        rol
        sta zt3 + 1
        lda fsize + 2
        rol
        sta zt3 + 2             ; zt3 = 2x
        lda zt3
        asl
        sta fsize
        lda zt3 + 1
        rol
        sta fsize + 1
        lda zt3 + 2
        rol
        sta fsize + 2
        asl fsize
        rol fsize + 1
        rol fsize + 2           ; fsize = 8x
        lda fsize
        clc
        adc zt3
        sta fsize
        lda fsize + 1
        adc zt3 + 1
        sta fsize + 1
        lda fsize + 2
        adc zt3 + 2
        sta fsize + 2
        rts

; zcancel: CAN eight times, then backspaces
zcancel ldx #8
-       lda #ZDLE
        stx zx
        jsr lput
        ldx zx
        dex
        bne -
        ldx #8
-       lda #8
        stx zx
        jsr lput
        ldx zx
        dex
        bne -
        jmp lflush

; ------------------------------------------------------------------ sending
zsend   lda #0
        sta zfi
        lda #10
        sta ztries
-       lda #'r'                ; "rz", then ZRQINIT till ZRINIT
        jsr lput
        lda #'z'
        jsr lput
        lda #$0d
        jsr lput
        jsr zflags
        lda #ZRQINIT
        jsr zhhex
        ldx #10
        jsr zgethdr
        bcs +
        cmp #ZRINIT
        bne +
        ldx #5                  ; (more ZRINITs it sent while we waited:
        jsr ldrain              ; let go)
        jmp zsfile
+       cmp #ZCHALL             ; (a challenge: its number back)
        bne -
        jmp -
+       lda xabort
        bne zsfail
        dec ztries
        bne -
zsfail  jsr zcancel
        sec
        rts
ZCHALL  = 14

; zsfile: the next picked file: ZFILE, then its data
zsfile  lda zfi
        cmp npick
        bne +
        jmp zsfin
+       jsr zpick
        jsr fopenr
        bcs zsfail
        jsr pfile
        lda #0
        sta zpos
        sta zpos + 1
        sta zpos + 2
        jsr zfinfo              ; ZBUF: name, NUL, size, NUL
        lda #6
        sta ztries
zsfhdr  jsr zflags              ; ZFILE (binary: ZCBIN)
        lda #1
        sta ZHDR + 4
        lda #ZFILE
        jsr zhbin
        lda #ZCRCW
        jsr zsdata
-       ldx #10
        jsr zgethdr
        bcc +
        lda xabort
        bne zsfail
        dec ztries
        bne zsfhdr
        beq zsfail
+       cmp #ZRPOS
        beq zsdat
        cmp #ZSKIP
        bne +
        jsr fclose              ; skipped: on to the next
        clc
        jsr presult
        inc zfi
        jmp zsfile
+       jmp -                   ; (a late ZRINIT: still waiting)

; zsdat: ZRPOS: from its position, the data, then ZEOF
zsdat   jsr zseek
zsdhdr  jsr zpos2h              ; ZDATA, position
        lda #ZDATA
        jsr zhbin
zsnext  jsr zfill               ; up to 1K from the file
        lda zlen
        ora zlen + 1
        bne +
        lda #ZCRCE              ; the end: an empty E
        jsr zsdata
        jmp zseof
+       lda zrem                ; the last of it: E (a header next), else G
        ora zrem + 1
        ora zrem + 2
        bne +
        lda #ZCRCE
        jsr zsdata
        jsr zsadv
        jmp zseof
+       lda #ZCRCG
        bit mon                 ; a modem: Q, and its ZACK waited for. A
        bpl +                   ; Zimodem has no way to say wait: it holds 4K,
        lda #ZCRCQ              ; passes it on a byte at a time and loses the
+       jsr zsdata              ; rest (at 38400 an upload never got done)
        jsr zsadv
        ldx #10
        bit mon
        bmi +
        jsr lpeek               ; the receiver said something? (ZRPOS)
        bcs zsnext
        ldx #2
+       jsr zgethdr
        bcs zsnext
        cmp #ZRPOS
        bne zsnext
        jsr perr
        jmp zsdat
zseof   lda #6
        sta ztries
-       jsr zpos2h              ; ZEOF, then ZRINIT (the next) or ZRPOS
        lda #ZEOF
        jsr zhhex
--      ldx #10
        jsr zgethdr
        bcc +
        lda xabort
        bne zsfail2
        dec ztries
        bne -
zsfail2 jmp zsfail
+       cmp #ZRPOS
        bne +
        jsr perr
        jmp zsdat
+       cmp #ZRINIT
        bne --
        jsr fclose              ; this one done
        clc
        jsr presult
        inc zfi
        jmp zsfile

; zsfin: ZFIN till ZFIN, then OO
zsfin   lda #6
        sta ztries
-       jsr zflags
        lda #ZFIN
        jsr zhhex
        ldx #10
        jsr zgethdr
        bcc +
        dec ztries
        bne -
        beq ++
+       cmp #ZFIN
        bne -
++      lda #'O'
        jsr lput
        lda #'O'
        jsr lput
        jsr lflush
        clc
        rts

; zsadv: zpos, the progress, after a subpacket sent
zsadv   lda zpos
        clc
        adc zlen
        sta zpos
        lda zpos + 1
        adc zlen + 1
        sta zpos + 1
        lda zpos + 2
        adc #0
        sta zpos + 2
        lda zlen + 1
        sta zn
-       lda zn
        beq +
        lda #255
        jsr padd
        lda #1
        jsr padd
        dec zn
        jmp -
+       lda zlen
        jsr padd
        jmp pblk

; zseek: the file to ZHDR's position (ZRPOS); zpos, zrem
zseek   lda ZHDR + 1
        sta zpos
        sta fpos
        lda ZHDR + 2
        sta zpos + 1
        sta fpos + 1
        lda ZHDR + 3
        sta zpos + 2
        sta fpos + 2
        jsr fseek
        lda zpos                ; the progress: where it is now
        sta done
        lda zpos + 1
        sta done + 1
        lda zpos + 2
        sta done + 2
        lda zsz                 ; zrem = its size - zpos
        sec
        sbc zpos
        sta zrem
        lda zsz + 1
        sbc zpos + 1
        sta zrem + 1
        lda zsz + 2
        sbc zpos + 2
        sta zrem + 2
        bcs +
        lda #0
        sta zrem
        sta zrem + 1
        sta zrem + 2
+       rts

; zfill: ZBUF from the file, 1K at most (zlen); zrem less it
zfill   lda #<ZBUF
        sta xp
        lda #>ZBUF
        sta xp + 1
        lda #0
        sta zlen
        sta zlen + 1
-       lda zlen + 1
        cmp #>ZMAX
        beq +
        lda zrem
        ora zrem + 1
        ora zrem + 2
        beq +
        jsr fget
        bcs ++
        ldy #0
        sta (xp), y
        inc xp
        bne ++++
        inc xp + 1
++++    inc zlen
        bne ++++
        inc zlen + 1
++++    lda zrem
        bne ++++
        lda zrem + 1
        bne +++
        dec zrem + 2
+++     dec zrem + 1
++++    dec zrem
        jmp -
++      lda #0                  ; (the file ended early)
        sta zrem
        sta zrem + 1
        sta zrem + 2
+       rts

; zfinfo: ZBUF = name, NUL, size in decimal, NUL (zlen)
zfinfo  ldx #0
-       lda XNAME, x
        sta ZBUF, x
        beq +
        inx
        bne -
+       inx
        stx zx
        lda fsize
        sta zsz
        lda fsize + 1
        sta zsz + 1
        lda fsize + 2
        sta zsz + 2
        ora fsize
        ora fsize + 1
        bne +
        sta ZBUF, x             ; (not known, from a disk drive: none said,
        lda #$ff                ; and sent till the file ends)
        sta zsz
        sta zsz + 1
        sta zsz + 2
        bne zfinl
+       lda fsize
        sta num
        lda fsize + 1
        sta num + 1
        lda fsize + 2
        sta num + 2
        jsr numstr
        ldx zx
        ldy #0
-       lda numtxt, y
        sta ZBUF, x
        beq +
        inx
        iny
        bne -
+
zfinl   inx
        stx zlen
        lda #0
        sta zlen + 1
        lda zsz                 ; (and what's left to send: all of it)
        sta zrem
        lda zsz + 1
        sta zrem + 1
        lda zsz + 2
        sta zrem + 2
        rts
zsz     !byte 0, 0, 0

; zpick: XNAME = PICKS + zfi * 32
zpick   lda zfi
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #0
-       lda PICKS, x
        sta XNAME, y
        beq +
        inx
        iny
        cpy #31
        bne -
        lda #0
        sta XNAME, y
+       rts

; ------------------------------------------------------------------ numbers
ZHDR    !fill 9, 0
ztmo    !byte 0
zend    !byte 0
zfe     !byte 0
zcans   !byte 0
zt      !byte 0
zx      !byte 0
zgarb   !word 0
zlen    !word 0
zn      !word 0
zpos    !byte 0, 0, 0
zrem    !byte 0, 0, 0
zt3     !byte 0, 0, 0
ztries  !byte 0
zopen   !byte 0
zany    !byte 0
zfi     !byte 0

        !if * > ZBUF { !error "Zmodem's code runs into its buffer" }
        !fill XPROT + XPSIZE - *, 0
