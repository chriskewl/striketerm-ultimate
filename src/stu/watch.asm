; StrikeTerm Ultimate - what the terminal watches for in the board's text
; (tout calls mpwatch and xwatch for every byte shown): Multi-Punter's
; name lines, transfers' signatures (Auto-Start), files' names. Part of the
; high code ($c600-).
; by Chris Kewl

; mpwatch (tout): Multi-Punter sends each file's name as a line of TABs
; (8 or more), NAME,P (or ,S ,U) and RETURN. A board often sends it before
; the transfer is started; the last such line is kept (mpbuf, mplen) with
; the time ($a1: 4.3 s units), for xpunter.asm. A, X, Y kept.
mpwatch pha
        cmp #9
        bne +
        inc mptabs              ; a TAB: counted; a name after 8+
        bne ++
        dec mptabs
++      lda #0
        sta mplen
        beq mpw9
+       ldx mptabs
        cpx #8
        bcc mpw0
        cmp #$0d                ; RETURN: a name with ,P ,S or ,U?
        bne mpwch
        ldx mplen
        cpx #3
        bcc mpw0
        lda mpbuf - 2, x
        cmp #','
        bne mpw0
        lda $a1
        sta mptime
        lda #1
        sta mpok
        ldx cfauto              ; Auto-Start: Multi-Punter
        bne mpw0
        lda #4
        sta xauto
        bne mpw0
mpwch   ldx mplen
        cpx #20
        bcs mpw0                ; (too long: not one)
        sta mpbuf, x
        inc mplen
        bne mpw9
mpw0    lda #0                  ; anything else: not one (or done)
        sta mptabs
mpw9    pla
        rts
mptabs  !byte 0
mplen   !byte 0
mpok    !byte 0                 ; 1: mpbuf holds a name line
mptime  !byte 0
mpbuf   = $03b4                 ; (the cassette buffer: 20, to $03c7)

; xwatch (tout): a transfer's signature, for Auto-Start (CONFIG): Zmodem's
; ZRQINIT (** ^X B00: the board sends) or ZRINIT (** ^X B01: it waits for
; ours), Kermit's Send-Init (^A, a length, space, S); Multi-Punter's name
; line is mpwatch's. xauto: 1 Zmodem down, 2 up, 3 Kermit, 4 Multi-Punter.
; And gwatch: the last file name shown. A, X, Y kept.
xwatch  sta xwa
        txa
        pha
        tya
        pha
        lda xwa
        jsr gwatch
        lda xwa
        ldx zst                 ; Zmodem: * ^X B 0, then 0 (down) or 1 (up)
        cpx #4
        bne xwz1
        ldx #0
        stx zst
        sec
        sbc #'0'
        cmp #2
        bcs xwk
        adc #1                  ; (1 down, 2 up)
        bne xwset
xwz1    cmp zsig, x
        beq xwz2
        ldx #$ff                ; (no: a * starts it again)
        cmp #'*'
        bne xwz2
        ldx #0
xwz2    inx
        stx zst
xwk     lda xwa
        ldx kst                 ; Kermit: ^A, any length, space, S
        cpx #1
        beq xwk1
        cmp ksig, x
        beq xwk1
        ldx #0                  ; (no: a ^A starts it again)
        cmp #1
        bne xwk3
xwk1    inx
        cpx #4
        bne xwk3
        ldx #0
        lda #3
        stx kst
xwset   ldy cfauto
        bne xw9
        sta xauto
        beq xw9
xwk3    stx kst
xw9     pla
        tay
        pla
        tax
        lda xwa
        rts
xwa     !byte 0
zst     !byte 0
kst     !byte 0
zsig    !byte '*', $18, 'B', '0'
ksig    !byte 1, 0, ' ', 'S'
xauto   !byte 0

; gwatch: a word that looks like a C64 file's name (name.prg, .seq, .usr:
; letters in lower case) kept in gname, with the time, for Xmodem and
; Punter, which send no name (gnuse, xcore.asm)
gwatch  cmp #$c1                ; shifted letters
        bcc gw1
        cmp #$db
        bcs gwend
        and #$7f
gw1     cmp #$41
        bcc gw3
        cmp #$5b
        bcs gw2
        ora #$20
        bne gwadd
gw2     cmp #$61
        bcc gwend
        cmp #$7b
        bcc gwadd
        bcs gwend
gw3     cmp #'0'
        bcc gw4
        cmp #'9' + 1
        bcc gwadd
        bcs gwend
gw4     cmp #'.'
        beq gwadd
        cmp #'-'
        beq gwadd
        cmp #'!'
        beq gwadd
gwend   ldx glen                ; the word's end: a name?
        lda #0
        sta glen
        cpx #24
        bcs gw9
        cpx #5
        bcc gw9
        lda gbuf - 1, x         ; (a sentence's last '.')
        cmp #'.'
        bne +
        dex
+       lda gbuf - 4, x
        cmp #'.'
        bne gw9
        ldy #0
gwx     lda gbuf - 3, x
        cmp gext, y
        bne gwnx
        lda gbuf - 2, x
        cmp gext + 1, y
        bne gwnx
        lda gbuf - 1, x
        cmp gext + 2, y
        beq gwok
gwnx    iny
        iny
        iny
        cpy #9
        bne gwx
        rts
gwok    ldy #0
-       lda gbuf, y
        sta gname, y
        iny
        dex
        bne -
        lda #0
        sta gname, y
        lda $a1
        sta gntime
        lda #1
        sta gnok
gw9     rts
gwadd   ldx glen
        cpx #24
        bcs +
        sta gbuf, x
        inc glen
        rts
+       lda #$ff                ; (too long: not a name)
        sta glen
        rts
gext    !raw "prgsequsr"
glen    !byte 0
gnok    !byte 0
gntime  !byte 0
gbuf    = $0380                 ; (the cassette buffer: IBUF uses $0334+)
gname   = $0398                 ; (25: to $03b0)

