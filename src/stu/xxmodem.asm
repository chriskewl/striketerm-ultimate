; StrikeTerm Ultimate - file transfers: Xmodem, Xmodem-CRC, Xmodem-1K and
; Ymodem (part 2 of stu.xfr, run at $8000)
; by Chris Kewl
;
; Xmodem: SOH, block number, its complement, 128 bytes, a checksum (or
; CRC-16 when the receiver starts with C); Xmodem-1K sends STX blocks of
; 1024; EOT ends. Ymodem: block 0 names the file (name, NUL, its size in
; decimal), 1K blocks, the receiver answers the first EOT with NAK; an
; empty block 0 ends the batch.

        * = XPROT
        jmp precv
        jmp psend

XBUF    = XPROT + $0be0         ; a block: 1024 (to $8fe0)

K_SOH     = $01
K_STX     = $02
K_EOT     = $04
K_ACK     = $06
K_NAK     = $15
K_CAN     = $18
K_CPMEOF  = $1a

; ------------------------------------------------------------------ receiving
precv   lda xproto
        cmp #P_YMOD
        bne +
        jmp yrecv
+       jsr fopenw              ; Xmodem: one file, XNAME
        bcc +
        rts
+       lda #0
        sta fsize
        sta fsize + 1
        sta fsize + 2
        jsr pfile
        lda #'C'                ; CRC for -CRC and -1K, a checksum for Xmodem
        ldx xproto
        cpx #P_XMOD
        bne +
        lda #K_NAK
+       sta xinit
        lda #1
        sta xexp
        lda #0
        sta xexp + 1
        sta ycount
        jsr xrdata
        php
        jsr fclosew
        plp
        jmp presult

; xrdata: blocks from xexp on, into the open file, to EOT; carry set:
; failed
xrdata  lda #10                 ; the start: xinit till a block comes
        sta xtries
        lda #4                  ; (C four times, then a checksum: Xmodem-
        sta xcrcn               ; CRC and -1K fall back like the others)
xrstart lda xinit
        jsr lput
        jsr lflush
        ldx #10
        jsr lget
        bcc xrhead
        lda xabort
        bne xrfail
        lda xinit               ; no answer: C a few times, then NAK
        cmp #'C'
        bne +
        lda xproto
        cmp #P_YMOD
        beq +
        dec xcrcn
        bne +
        lda #K_NAK
        sta xinit
+       dec xtries
        bne xrstart
xrfail  lda #K_CAN                ; (CAN CAN: the other side stops)
        jsr lput
        lda #K_CAN
        jsr lput
        jsr lflush
        sec
        rts
xrnext  ldx #10                 ; a block's first byte
        jsr lget
        bcc xrhead
        lda xabort
        bne xrfail
        jsr perr
        lda #K_NAK
        jsr lputf
        dec xtries
        bne xrnext
        beq xrfail
xrhead  cmp #K_SOH
        bne +
        lda #<128
        ldx #>128
        jmp xrblk
+       cmp #K_STX
        bne +
        lda #<1024
        ldx #>1024
        jmp xrblk
+       cmp #K_EOT
        bne +
        jmp xreot
+       cmp #K_CAN
        bne xrnext
        ldx #2                  ; CAN CAN: the sender stopped
        jsr lget
        bcs xrnext
        cmp #K_CAN
        bne xrnext
        sec
        rts

; xrblk: a block of A/X bytes after its first byte
xrblk   sta xlen
        stx xlen + 1
        lda #10
        sta xtries
        lda xinit               ; (a checksum: NAK started it)
        cmp #'C'
        beq +
        lda #0
        !byte $2c
+       lda #1
        sta xcrc
        ldx #3
        jsr lget
        bcc *+5
        jmp xrbad
        sta xblk
        ldx #3
        jsr lget
        bcc *+5
        jmp xrbad
        eor xblk
        cmp #$ff
        beq *+5
        jmp xrbad
        lda #<XBUF              ; the data
        sta xp
        lda #>XBUF
        sta xp + 1
        lda #0
        sta crc
        sta crc + 1
        sta xsum
        lda xlen
        sta xc
        lda xlen + 1
        sta xc + 1
-       ldx #3
        jsr lget
        bcc *+5
        jmp xrbad
        ldy #0
        sta (xp), y
        jsr crcadd
        clc
        adc xsum
        sta xsum
        inc xp
        bne +
        inc xp + 1
+       lda xc
        bne +
        dec xc + 1
+       dec xc
        lda xc
        ora xc + 1
        bne -
        lda xcrc
        beq +
        ldx #3                  ; CRC: high byte first
        jsr lget
        bcs xrbad
        cmp crc + 1
        bne xrbad
        ldx #3
        jsr lget
        bcs xrbad
        cmp crc
        bne xrbad
        jmp xrgood
+       ldx #3
        jsr lget
        bcs xrbad
        cmp xsum
        bne xrbad
xrgood  lda xblk                ; the one expected?
        cmp xexp
        beq xrnew
        clc                     ; the one before, again: ACK it again
        adc #1
        cmp xexp
        bne xrbad
        lda #K_ACK
        jsr lputf
        jmp xrnext
xrnew   jsr xwrite
        bcs xrfail2
        inc xexp
        jsr pblk
        lda #10
        sta xtries
        lda #K_ACK
        jsr lputf
        jmp xrnext
xrfail2 jmp xrfail
xrbad   lda xabort
        bne xrfail2
        jsr perr
        ldx #10                 ; what's left of it, gone
        jsr ldrain
        lda #K_NAK
        jsr lputf
        dec xtries
        beq xrfail2
        jmp xrnext

; xreot: EOT: Ymodem NAKs the first and ACKs the second
xreot   lda xproto
        cmp #P_YMOD
        bne +
        lda #K_NAK
        jsr lputf
        ldx #10
        jsr lget
        bcs +
+       lda #K_ACK
        jsr lputf
        clc
        rts

; xwrite: the block in XBUF (xlen bytes) to the file; Ymodem: no more than
; the size still to come
xwrite  lda xlen
        sta xc
        lda xlen + 1
        sta xc + 1
        lda ysize               ; (Ymodem, a size given: the rest at most)
        ora ysize + 1
        ora ysize + 2
        beq ++
        lda ysize + 2
        bne ++
        lda ysize + 1
        cmp xc + 1
        bcc +
        bne ++
        lda ysize
        cmp xc
        bcs ++
+       lda ysize
        sta xc
        lda ysize + 1
        sta xc + 1
++      lda xc                  ; ysize less what's written
        ora ysize
        ora ysize + 1
        ora ysize + 2
        beq +
        lda ysize
        sec
        sbc xc
        sta ysize
        lda ysize + 1
        sbc xc + 1
        sta ysize + 1
        lda ysize + 2
        sbc #0
        sta ysize + 2
+       lda #<XBUF
        sta xp
        lda #>XBUF
        sta xp + 1
        lda xc
        sta xn
        lda xc + 1
        sta xn + 1
-       lda xn
        ora xn + 1
        beq +++
        ldy #0
        lda (xp), y
        jsr fput
        bcs ++
        inc xp
        bne +
        inc xp + 1
+       lda xn
        bne +
        dec xn + 1
+       dec xn
        jmp -
+++     lda xc                  ; the progress
        ldx xc + 1
        jsr padd16
        clc
++      rts

; padd16: done += A/X (padd takes a byte)
padd16  sta xa16
        stx xa16 + 1
-       lda xa16 + 1
        beq +
        lda #255
        jsr padd
        lda #1
        jsr padd
        dec xa16 + 1
        jmp -
+       lda xa16
        jmp padd

; yrecv: Ymodem: block 0, the file, again till an empty block 0
yrecv   lda #'C'
        sta xinit
        lda #0
        sta ycount
ynext   lda #0                  ; block 0
        sta xexp
        sta ysize
        sta ysize + 1
        sta ysize + 2
        jsr y0recv
        bcc +
        rts
+       lda XBUF                ; an empty name: the end
        bne +
        lda #K_ACK
        jsr lputf
        clc
        rts
+       jsr yname               ; XNAME, ysize (and fsize)
        lda #K_ACK
        jsr lputf
        jsr fopenw
        bcc +
        rts
+       jsr pfile
        lda #1
        sta xexp
        jsr xrdata
        php
        jsr fclosew
        plp
        jsr presult
        bcc ynext
        rts

; y0recv: block 0 (C till it comes); carry set: failed
y0recv  lda #10
        sta xtries
-       lda #'C'
        jsr lputf
        ldx #10                 ; (10 seconds between Cs, as Ymodem says:
        jsr lget                ; sooner, they pile up as NAKs)
        bcs +
        cmp #K_SOH
        beq ++
        cmp #K_STX
        beq ++
        cmp #K_EOT                ; (a late EOT: ACK it)
        bne -
        lda #K_ACK
        jsr lputf
        jmp -
+       lda xabort
        bne +
        dec xtries
        bne -
+       sec
        rts
++      ldx #<128               ; its size, then the rest of it
        ldy #>128
        cmp #K_SOH
        beq +
        ldx #<1024
        ldy #>1024
+       stx xlen
        sty xlen + 1
        lda #1
        sta xcrc
        ldx #3
        jsr lget
        bcs y0bad
        sta xblk
        ldx #3
        jsr lget
        bcs y0bad
        lda #<XBUF
        sta xp
        lda #>XBUF
        sta xp + 1
        lda #0
        sta crc
        sta crc + 1
        lda xlen
        sta xc
        lda xlen + 1
        sta xc + 1
-       ldx #3
        jsr lget
        bcs y0bad
        ldy #0
        sta (xp), y
        jsr crcadd
        inc xp
        bne +
        inc xp + 1
+       lda xc
        bne +
        dec xc + 1
+       dec xc
        lda xc
        ora xc + 1
        bne -
        ldx #3
        jsr lget
        bcs y0bad
        cmp crc + 1
        bne y0bad
        ldx #3
        jsr lget
        bcs y0bad
        cmp crc
        bne y0bad
        lda xblk
        bne y0bad
        clc
        rts
y0bad   jsr perr
        ldx #10
        jsr ldrain
        jmp y0recv

; yname: XNAME = block 0's name (no folders), ysize = its size
yname   ldx #0
        ldy #0
-       lda XBUF, x
        beq ++
        inx
        cmp #'/'                ; a folder in it: from after it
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
        inx                     ; the size: decimal digits
        lda #0
        sta ysize
        sta ysize + 1
        sta ysize + 2
-       lda XBUF, x
        sec
        sbc #'0'
        bcc +
        cmp #10
        bcs +
        pha                     ; ysize = ysize * 10 + digit
        jsr ymul10
        pla
        clc
        adc ysize
        sta ysize
        bcc ++
        inc ysize + 1
        bne ++
        inc ysize + 2
++      inx
        bne -
+       lda ysize
        sta fsize
        lda ysize + 1
        sta fsize + 1
        lda ysize + 2
        sta fsize + 2
        rts
ymul10  lda ysize               ; * 2, keep, * 4, + kept
        asl
        sta yt
        lda ysize + 1
        rol
        sta yt + 1
        lda ysize + 2
        rol
        sta yt + 2
        asl yt
        rol yt + 1
        rol yt + 2
        asl yt
        rol yt + 1
        rol yt + 2
        lda ysize               ; yt = 8x; + 2x
        asl
        sta ysize
        rol ysize + 1
        rol ysize + 2
        lda ysize
        clc
        adc yt
        sta ysize
        lda ysize + 1
        adc yt + 1
        sta ysize + 1
        lda ysize + 2
        adc yt + 2
        sta ysize + 2
        rts

; lputf: A to the board, now
lputf   jsr lput
        jmp lflush

; ------------------------------------------------------------------ sending
psend   lda #0
        sta xfi
        lda xproto
        cmp #P_YMOD
        beq ysend
        jsr xpick               ; Xmodem: the first picked
        jsr fopenr
        bcs ++
        jsr pfile
        jsr xwaitc              ; C or NAK: CRC or a checksum
        bcs +
        jsr xsdata
+       php
        jsr fclose
        plp
        jmp presult
++      rts

; ysend: Ymodem: block 0 and the file, each picked; an empty block 0
ysend   lda #1
        sta xcrc
-       jsr xpick
        jsr fopenr
        bcs ++
        jsr pfile
        jsr xwaitc
        bcs +
        jsr y0send
        bcs +
        jsr xwaitc
        bcs +
        jsr xsdata
+       php
        jsr fclose
        plp
        jsr presult
        bcs ++
        inc xfi
        lda xfi
        cmp npick
        bne -
        jsr xwaitc              ; the end: an empty block 0
        bcs ++
        lda #0
        sta XNAME
        sta fsize
        sta fsize + 1
        sta fsize + 2
        jmp y0send
++      sec
        rts

; xpick: XNAME = PICKS + xfi * 32
xpick   lda xfi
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

; xwaitc: the receiver's start: C (xcrc 1) or NAK (0); 60 seconds
xwaitc  lda #60
        sta xtries
-       ldx #1
        jsr lget
        bcc +
        lda xabort
        bne ++
        dec xtries
        bne -
        beq ++
+       pha                     ; (the copies sent while we weren't ready
        jsr xpurge              ; yet: thrown away, or each would read as
        pla                     ; "again" and send that block twice)
        cmp #'C'
        bne +
        lda #1
        sta xcrc
        clc
        rts
+       cmp #K_NAK
        bne +
        lda #0
        sta xcrc
        clc
        rts
+       cmp #K_CAN
        bne -
++      sec
        rts

; xpurge: whatever the board has sent and we haven't read, gone
xpurge  ldx #0
        jsr lget
        bcc xpurge
        rts

; y0send: block 0: XNAME, NUL, its size in decimal (128, CRC)
y0send  ldx #0
        txa
-       sta XBUF, x
        inx
        bpl -
        ldx #0
-       lda XNAME, x
        sta XBUF, x
        beq +
        inx
        bne -
+       lda XNAME
        beq +                   ; (the end: all zeros)
        inx
        stx yx
        lda fsize               ; (not known, from a disk drive: none said)
        ora fsize + 1
        ora fsize + 2
        beq +
        lda fsize
        sta num
        lda fsize + 1
        sta num + 1
        lda fsize + 2
        sta num + 2
        jsr numstr
        ldx yx
        ldy #0
-       lda numtxt, y
        beq +
        sta XBUF, x
        inx
        iny
        bne -
+       lda #0
        sta xblk
        lda #<128
        sta xlen
        lda #>128
        sta xlen + 1
        jsr xsblk               ; sent till ACK
        rts

; xsdata: the open file in blocks from 1, then EOT
xsdata  lda #1
        sta xblk
xsnext  jsr xfill               ; xlen: the bytes read (0: the end)
        lda xlen
        ora xlen + 1
        beq xseot
        lda xlen + 1            ; 1K blocks when there's more than 128
        beq +
        lda #<1024
        sta xlen
        lda #>1024
        sta xlen + 1
        jmp ++
+       lda #128
        sta xlen
++      jsr xsblk
        bcs xsfail
        lda xread
        ldx xread + 1
        jsr padd16
        jsr pblk
        inc xblk
        jmp xsnext
xseot   lda #10
        sta xtries
-       lda #K_EOT
        jsr lputf
        ldx #10
        jsr lget
        bcs +
        cmp #K_ACK
        beq ++
        cmp #K_CAN
        beq xsfail
+       lda xabort
        bne xsfail
        dec xtries
        bne -
xsfail  sec
        rts
++      clc
        rts

; xfill: XBUF from the file: 1024 for -1K and Ymodem, else 128; padded
; with ^Z; xread = the bytes read, xlen = xread (0 at the end)
xfill   lda #<128
        sta xn
        lda #>128
        sta xn + 1
        lda xproto
        cmp #P_X1K
        beq +
        cmp #P_YMOD
        bne ++
+       lda #<1024
        sta xn
        lda #>1024
        sta xn + 1
++      lda #<XBUF
        sta xp
        lda #>XBUF
        sta xp + 1
        lda #0
        sta xread
        sta xread + 1
-       lda xn
        ora xn + 1
        beq +++
        jsr fget
        bcs ++
        ldy #0
        sta (xp), y
        inc xp
        bne +
        inc xp + 1
+       inc xread
        bne +
        inc xread + 1
+       lda xn
        bne +
        dec xn + 1
+       dec xn
        jmp -
++
xfpad   lda xn                  ; the end: ^Z to the block's end
        ora xn + 1
        beq +++
        lda #K_CPMEOF
        ldy #0
        sta (xp), y
        inc xp
        bne +
        inc xp + 1
+       lda xn
        bne +
        dec xn + 1
+       dec xn
        jmp xfpad
+++     lda xread
        sta xlen
        lda xread + 1
        sta xlen + 1
        rts

; xsblk: block xblk (XBUF, xlen bytes) till ACK; carry set: it never was
xsblk   lda #10
        sta xtries
xsagain lda #K_SOH
        ldx xlen + 1
        beq +
        lda #K_STX
+       jsr lput
        lda xblk
        jsr lput
        lda xblk
        eor #$ff
        jsr lput
        lda #<XBUF
        sta xp
        lda #>XBUF
        sta xp + 1
        lda #0
        sta crc
        sta crc + 1
        sta xsum
        lda xlen
        sta xc
        lda xlen + 1
        sta xc + 1
-       ldy #0
        lda (xp), y
        jsr crcadd
        pha
        clc
        adc xsum
        sta xsum
        pla
        jsr lput
        inc xp
        bne +
        inc xp + 1
+       lda xc
        bne +
        dec xc + 1
+       dec xc
        lda xc
        ora xc + 1
        bne -
        lda xcrc
        beq +
        lda crc + 1
        jsr lput
        lda crc
        jsr lput
        jmp ++
+       lda xsum
        jsr lput
++      jsr lflush
-       ldx #10                 ; ACK, NAK (again), C (again), CAN CAN
        jsr lget
        bcs +
        cmp #K_ACK
        beq xsok
        cmp #K_CAN
        beq xsbfail
        cmp #K_NAK
        beq +
        cmp #'C'
        bne -
+       lda xabort
        bne xsbfail
        jsr perr
        dec xtries
        beq xsbfail
        jmp xsagain
xsok    clc
        rts
xsbfail sec
        rts

; ------------------------------------------------------------------ numbers
xinit   !byte 0
xcrc    !byte 0
xcrcn   !byte 0
xtries  !byte 0
xexp    !word 0
xblk    !byte 0
xlen    !word 0
xc      !word 0
xn      !word 0
xsum    !byte 0
xread   !word 0
xfi     !byte 0
yx      !byte 0
ycount  !byte 0
ysize   !byte 0, 0, 0
yt      !byte 0, 0, 0
xa16    !word 0

        !if * > XBUF { !error "Xmodem's code runs into its buffer" }
        !fill XPROT + XPSIZE - *, 0
