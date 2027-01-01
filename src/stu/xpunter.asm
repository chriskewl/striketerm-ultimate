; StrikeTerm Ultimate - file transfers: Punter (C1) and Multi-Punter
; (part 1 of stu.xfr, run at $8000)
; by Chris Kewl
;
; Steve Punter's C1 protocol, as the C64 terminals and boards run it (see
; Michael Steil's write-up, pagetable.com/?p=1663, and CCGMS Future):
; three-letter handshake words; a block is a 7-byte header (additive and
; cyclic checksums over the block from its fifth byte, the next block's
; size, the block number; low bytes first) and up to 248 bytes. The file
; type block: 1 PRG, 2 SEQ, 3 USR. Multi-Punter: 16 TABs, NAME,P and CR
; before each file; 16 TABs, 16 EOTs and CR at the end.

        * = XPROT
        jmp precv
        jmp psend

PBUF    = XPROT + $0f00         ; a block (255)
PMAX    = 248

W_GOO   = 0
W_BAD   = 1
W_ACK   = 2
W_SB    = 3
W_SYN   = 4
wordc0  !raw "GBAS"
        !raw "S"
wordc1  !raw "OAC/Y"
wordc2  !raw "ODKBN"

; ------------------------------------------------------------------ handshakes
; pword: the next handshake word (A = W_...), X seconds for each byte;
; carry set: none came (or cancelled)
pword   stx pwt
-       lda xabort
        bne +
        ldx pwt
        jsr lget
        bcs ++
        ldx pw1
        stx pw0
        ldx pw2
        stx pw1
        sta pw2
        ldx #4
--      lda pw0
        cmp wordc0, x
        bne +++
        lda pw1
        cmp wordc1, x
        bne +++
        lda pw2
        cmp wordc2, x
        bne +++
        lda #0                  ; (a word: the window empty again)
        sta pw2
        sta pw1
        txa
        clc
        rts
+++     dex
        bpl --
        jmp -
+       sec
++      rts

; pputw: word X to the board
pputw   stx pwx
        lda wordc0, x
        jsr lput
        ldx pwx
        lda wordc1, x
        jsr lput
        ldx pwx
        lda wordc2, x
        jsr lput
        jmp lflush

; hs: send word A (resent each second; $ff: nothing) till word X comes,
; Y tries; carry set: it didn't
hs      sta hsend
        stx hwant
        sty htries
hsloop  ldx hsend
        bmi +
        jsr pputw
+       ldx #1
        jsr pword
        bcs hsto
-       cmp hwant
        bne +
        clc
        rts
+       ldx #1                  ; (another word: listen on, no resending)
        jsr pword
        bcc -
hsto    lda xabort
        bne +
        dec htries
        bne hsloop
+       sec
        rts

; expect: wait X seconds (per byte) for word A; carry set: it didn't come
expect  sta hwant
        stx pwt2
-       ldx pwt2
        jsr pword
        bcs +
        cmp hwant
        bne -
        clc
+       rts

; ------------------------------------------------------------------ blocks
; pcsum: the checksums of PBUF's pblen bytes (from the fifth) into PBUF 0-3
pcsum   lda #0
        sta ckadd
        sta ckadd + 1
        sta ckclc
        sta ckclc + 1
        ldx #4
-       cpx pblen
        beq +
        lda PBUF, x
        pha
        clc
        adc ckadd
        sta ckadd
        bcc ++
        inc ckadd + 1
++      pla
        eor ckclc
        sta ckclc
        asl ckclc               ; rotated left, 16 bits
        rol ckclc + 1
        bcc ++
        inc ckclc
++      inx
        bne -
+       rts

; psblk: send PBUF (pblen bytes): ACK / S/B, the block, then GOO (or BAD:
; again); carry set: it never got through
psblk   jsr pcsum
        lda ckadd
        sta PBUF
        lda ckadd + 1
        sta PBUF + 1
        lda ckclc
        sta PBUF + 2
        lda ckclc + 1
        sta PBUF + 3
        lda #10
        sta ptries
psbtry  lda #W_ACK
        ldx #W_SB
        ldy #10
        jsr hs
        bcs psbfail
        ldx #0
-       stx px
        lda PBUF, x
        jsr lput
        ldx px
        inx
        cpx pblen
        bne -
        jsr lflush
-       ldx #10
        jsr pword
        bcs +
        cmp #W_GOO
        beq psbok
        cmp #W_BAD
        bne -
+       lda xabort
        bne psbfail
        jsr perr
        dec ptries
        bne psbtry
psbfail sec
        rts
psbok   clc
        rts

; endoff: ACK / S/B, SYN / SYN, then S/B three times a second apart
endoff  lda #W_ACK
        ldx #W_SB
        ldy #10
        jsr hs
        bcs +
        lda #W_SYN
        ldx #W_SYN
        ldy #10
        jsr hs
        bcs +
        lda #3
        sta ptries
-       ldx #W_SB
        jsr pputw
        ldx #10                 ; (waiting, not reading: the board's own
        jsr lwait               ; words after this are for the screen)
        dec ptries
        bne -
        clc
+       rts

; prblk: receive a block of A bytes into PBUF (S/B first; BAD and again
; if its checksums are wrong); carry set: it never came right
prblk   sta pblen
        lda #10
        sta ptries
prbtry  ldx #W_SB
        jsr pputw
        ldx #0
-       stx px
        ldx #5
        jsr lget
        bcs prbbad
        ldx px
        sta PBUF, x
        inx
        cpx #3                  ; (a late ACK or S/B: not the block)
        bne +
        lda PBUF
        cmp #'A'
        beq ++
        cmp #'S'
        bne +
        lda PBUF + 1
        cmp #'/'
        bne +
        ldx #0
        beq -
++      lda PBUF + 1
        cmp #'C'
        bne +
        lda PBUF + 2
        cmp #'K'
        bne +
        ldx #0
        beq -
+       cpx pblen
        bne -
        jsr pcsum
        lda PBUF
        cmp ckadd
        bne prbbad
        lda PBUF + 1
        cmp ckadd + 1
        bne prbbad
        lda PBUF + 2
        cmp ckclc
        bne prbbad
        lda PBUF + 3
        cmp ckclc + 1
        bne prbbad
        lda #W_GOO
        ldx #W_ACK
        ldy #10
        jmp hs
prbbad  lda xabort
        bne +
        jsr perr
        lda #W_BAD
        ldx #W_ACK
        ldy #10
        jsr hs
        bcs +
        dec ptries
        beq +
        jmp prbtry
+       sec
        rts

; ------------------------------------------------------------------ one file
; psfile: XNAME (open for reading, fsize known) sent; carry set: failed
psfile  jsr pfile
        jsr ptype               ; (the type from the name: .seq, .usr)
        sta pftype
        lda #W_GOO              ; phase A: the file type
        ldx #W_GOO
        ldy #60
        jsr hs
        bcc *+5
        jmp psfail
        lda #8
        sta pblen
        lda #0
        sta PBUF + 4
        lda #$ff
        sta PBUF + 5
        sta PBUF + 6
        lda pftype
        sta PBUF + 7
        jsr psblk
        bcc *+5
        jmp psfail
        jsr endoff
        bcc *+5
        jmp psfail
        lda #W_GOO              ; phase B: the data
        ldx #20
        jsr expect
        bcc *+5
        jmp psfail
        lda #0                  ; rem = fsize
        sta pidx
        sta pidx + 1
        lda fsize
        sta prem
        lda fsize + 1
        sta prem + 1
        lda fsize + 2
        sta prem + 2
        ora prem
        ora prem + 1
        sta pknow
        jsr pahead
        jsr pnext               ; the first: a header only, the next size
        lda #7
        sta pblen
        lda #0
        sta PBUF + 5
        sta PBUF + 6
        jsr psblk
        bcs psfail
psdata  inc pidx                ; a block of the data
        bne +
        inc pidx + 1
+       jsr pchunk              ; pnum: this block's bytes; prem less them
        ldx #7
-       cpx pend
        beq +
        stx px
        jsr fget
        ldx px
        sta PBUF, x
        inx
        bne -
+       lda pend
        sta pblen
        jsr pahead
        lda prem
        ora prem + 1
        ora prem + 2
        php
        bne +
        lda #$ff                ; the last
        sta PBUF + 5
        sta PBUF + 6
        bne ++
+       lda pidx
        sta PBUF + 5
        lda pidx + 1
        sta PBUF + 6
++      jsr pnext
        jsr psblk
        bcs psfail2
        lda pnum
        jsr padd
        jsr pblk
        plp
        bne psdata
        jmp endoff
psfail2 plp
psfail  sec
        rts

; pchunk: pnum = min(prem, 248), prem -= pnum, pend = pnum + 7
pchunk  lda prem + 1
        ora prem + 2
        bne +
        lda prem
        cmp #PMAX
        bcc ++
+       lda #PMAX
++      sta pnum
        clc
        adc #7
        sta pend
        lda prem
        sec
        sbc pnum
        sta prem
        lda prem + 1
        sbc #0
        sta prem + 1
        lda prem + 2
        sbc #0
        sta prem + 2
        rts

; pnext: PBUF + 4 = the next block's size (min(prem, 248) + 7)
pnext   lda prem + 1
        ora prem + 2
        bne +
        lda prem
        cmp #PMAX
        bcc ++
+       lda #PMAX
++      clc
        adc #7
        sta PBUF + 4
        rts

; ptype: A = the Punter type of XNAME: 2 for .seq, 3 for .usr, else 1
ptype   ldx #0
-       lda XNAME, x
        beq +
        inx
        bne -
+       cpx #4
        bcc +++
        lda XNAME - 4, x
        cmp #'.'
        bne +++
        lda XNAME - 3, x
        ora #$20
        cmp #'s'
        bne +
        lda #2
        rts
+       cmp #'u'
        bne +++
        lda #3
        rts
+++     lda #1
        rts

; prfile: a file received into the open file; carry set: failed
prfile  ldx #30                 ; the sender's GOO (whatever comes)
        jsr pword
        lda xabort
        beq *+5
        jmp prfail
        lda #W_GOO
        ldx #W_ACK
        ldy #30
        jsr hs
        bcc *+5
        jmp prfail
        lda #8                  ; the type block
        jsr prblk
        bcs prfail
        lda PBUF + 7
        sta pftype
        lda #W_SB
        ldx #W_SYN
        ldy #10
        jsr hs
        bcs prfail
        lda #W_SYN
        ldx #W_SB
        ldy #10
        jsr hs
        ldx #25                 ; (the other S/Bs)
        jsr ldrain
        lda #W_GOO
        ldx #W_ACK
        ldy #20
        jsr hs
        bcs prfail
        lda #7
        jsr prblk
        bcs prfail
prnext  lda PBUF + 4            ; the next block
        cmp #7
        bcc prfail
        jsr prblk
        bcs prfail
        ldx #7
-       cpx pblen
        beq +
        stx px
        lda PBUF, x
        jsr fput
        ldx px
        inx
        bne -
+       lda pblen
        sec
        sbc #7
        jsr padd
        jsr pblk
        lda PBUF + 6
        cmp #$ff
        bne prnext
        lda #W_SB               ; the end-off
        ldx #W_SYN
        ldy #10
        jsr hs
        bcs +
        lda #W_SYN
        ldx #W_SB
        ldy #10
        jsr hs
+       jsr lsbskip             ; (its last S/Bs: not onto the screen)
        clc
        rts
prfail  sec
        rts

; ------------------------------------------------------------------ the entries
; precv: download: Punter into XNAME, or Multi-Punter's files
precv   lda xproto
        cmp #P_MULTI
        beq pmrecv
        jsr pfopen
        bcs +
        jsr prfile
        jmp pfclose
+       rts

; pfopen: XNAME opened to write, the progress page told; carry set: no
pfopen  jsr fopenw
        bcs +
        lda #0
        sta fsize
        sta fsize + 1
        sta fsize + 2
        jsr pfile
        clc
+       rts
; pfclose: carry (the transfer's) kept; the file closed, the result noted
pfclose php
        jsr fclosew
        plp
        php
        bcs +                   ; (failed: it goes, under the name it has)
        jsr pmcheck             ; (Multi-Punter: the name's type checked)
+
        plp
        jmp presult

pmrecv  lda #60                 ; Multi-Punter: a name line, or the end
        sta pmto
pmnext  lda #0
        sta pmg1
        sta pmg2
        sta pmlen
        sta pmtab
        sta pmeot
-       ldx pmto
        jsr lget
        bcc +
        lda nres                ; (nothing more: the files so far)
        bne *+5
        jmp pmfail
        lda xabort
        beq *+5
        jmp pmfail
        clc
        rts
+       sta pmg3                ; (the last three bytes: GOO before any
        ldx pmtab               ; name line means the line came before
        bne +                   ; we started, and the terminal had it)
        ldx pmg1
        cpx #'G'
        bne +
        ldx pmg2
        cpx #'O'
        bne +
        cmp #'O'
        bne +
        jmp pmmiss
+       ldx pmg2
        stx pmg1
        sta pmg2
        cmp #$0d
        bne +
        lda pmtab
        bne pmline
        beq -
+       cmp #$09
        bne +
        sta pmtab
        lda #0
        sta pmlen
        beq -
+       cmp #$04                ; EOT: the end
        bne +
        sta pmeot
+       ldx pmlen
        cpx #40
        bcs -
        sta XTEMP, x
        inc pmlen
        bne -
pmline  lda pmeot
        beq +
        clc                     ; the end
        rts
+       ldx #0                  ; NAME,P -> name.prg (lower case)
        ldy #0
pmn1    cpy pmlen
        beq pmnend
        lda XTEMP, y
        iny
        cmp #','
        beq pmntype
        cmp #'A'
        bcc +
        cmp #'Z' + 1
        bcs +
        ora #$20
+       cpx #24
        bcs pmn1
        sta XNAME, x
        inx
        jmp pmn1
pmntype lda #'p'                ; the type letter: s, u, else p
        cpy pmlen
        beq +
        lda XTEMP, y
        ora #$20
+       ldy #8                  ; (pmext: seq 0, usr 4, prg 8)
        cmp #'s'
        bne +
        ldy #0
+       cmp #'u'
        bne +
        ldy #4
+       lda #'.'
        sta XNAME, x
        inx
-       lda pmext, y
        sta XNAME, x
        beq pmnend0
        inx
        iny
        bne -
pmnend  lda #0
        sta XNAME, x
pmnend0 jsr pfopen
        bcs pmfail
        jsr prfile
        jsr pfclose
        bcs pmfail
        lda #20                 ; the next name, or the end
        sta pmto
        jmp pmnext
pmfail  sec
        rts
pmmiss  lda #0
        sta pmg1
        sta pmg2
        lda mpok                ; the name went by on the terminal (under
        beq pmmdl               ; a minute ago)? that one, checked after
        lda #0
        sta mpok
        lda $a1
        sec
        sbc mptime
        cmp #15
        bcs pmmdl
        ldx #0
-       lda mpbuf, x
        sta XTEMP, x
        inx
        cpx mplen
        bne -
        stx pmlen
        lda #1
        sta pmchk
        jmp pmline
pmmdl   ldx #12                 ; else: download.prg
-       lda t_pmdl, x
        sta XNAME, x
        dex
        bpl -
        jmp pmnend0
t_pmdl  !raw "download.prg", 0

; pmcheck: a name from the terminal: its type (,P ,S ,U) must be the one
; Punter sent; if not, it wasn't this file's: renamed download.prg/seq/usr
pmcheck lda pmchk
        beq ++
        lda #0
        sta pmchk
        jsr ptype               ; (A: the name's type)
        cmp pftype
        beq ++
        lda #$0a                ; RENAME XNAME -> download.<the type's>
        jsr dos
        lda #<XNAME
        sta zs
        lda #>XNAME
        sta zs + 1
        jsr addstr
        lda #0
        jsr addch
        ldy #0                  ; ("download.": addch keeps Y)
-       lda t_pmdl, y
        sta XNAME, y            ; (the results show the new name)
        jsr addch
        iny
        cpy #9
        bne -
        sty pmxn
        ldy #8                  ; (pmext: seq 0, usr 4, prg 8)
        lda pftype
        cmp #2
        bne +
        ldy #0
+       cmp #3
        bne +
        ldy #4
+
-       lda pmext, y
        ldx pmxn
        sta XNAME, x
        inc pmxn
        cmp #0
        beq +
        jsr addch
        iny
        bne -
+       jsr dosok
++      rts
pmchk   !byte 0
pmxn    !byte 0
pmg1    !byte 0
pmg2    !byte 0
pmg3    !byte 0
pmext   !raw "seq", 0, "usr", 0, "prg", 0

; pahead: a file whose size isn't known (a disk drive's): a block says how long
; the next one is, so the file's next 255 bytes are read ahead: prem is what
; there is of them
pknow   !byte 0
pahead  lda pknow
        bne +++
        ldx rpos                ; what's left of the last, to the front
        ldy #0
-       cpx frlen
        beq +
        lda RBUF, x
        sta RBUF, y
        inx
        iny
        bne -
+       sty frlen
        lda #0
        sta rpos
        sta prem + 1
        sta prem + 2
        tya
        eor #$ff
        beq ++
        pha
        lda #$04                ; READ_DATA: as many as fit
        jsr dos
        pla
        jsr addch
        lda #0
        jsr addch
        lda #<RBUF
        clc
        adc frlen
        sta dp
        lda #>RBUF
        adc #0
        sta dp + 1
        jsr udodp
        lda cnt
        clc
        adc frlen
        sta frlen
++      lda frlen
        sta prem
+++     rts

; psend: upload: Punter (the first picked) or Multi-Punter (all of them)
psend   lda #0
        sta pmi
psnext  jsr pickname            ; XNAME = PICKS[pmi]
        jsr fopenr
        bcs pserr
        lda xproto
        cmp #P_MULTI
        bne +
        lda pmi                 ; Multi-Punter: the name line first
        beq ++
        ldx #30
        jsr ldrain
++      jsr pmhead
+       jsr psfile
        php
        jsr fclose
        plp
        jsr presult
        bcs pserr
        lda xproto
        cmp #P_MULTI
        bne psok
        inc pmi
        lda pmi
        cmp npick
        bne psnext
        ldx #30                 ; the end: TABs, EOTs, CR
        jsr ldrain
        jsr ptabs
        ldx #16
-       lda #$04
        jsr lput
        dex
        bne -
        lda #$0d
        jsr lput
        jsr lflush
psok    clc
        rts
pserr   sec
        rts

; pickname: XNAME = PICKS + pmi * 32
pickname
        lda pmi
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

; pmhead: 16 TABs, NAME,P (no extension, upper case), CR
pmhead  jsr ptabs
        ldx #0
-       lda XNAME, x
        beq +
        cmp #'.'
        beq +
        cmp #'a'
        bcc ++
        cmp #'z' + 1
        bcs ++
        and #$df
++      stx px
        jsr lput
        ldx px
        inx
        bne -
+       lda #','
        jsr lput
        jsr ptype
        tax
        lda pmtletter - 1, x
        jsr lput
        lda #$0d
        jsr lput
        jmp lflush
pmtletter !raw "PSU"
ptabs   ldx #16
-       lda #$09
        stx px
        jsr lput
        ldx px
        dex
        bne -
        rts

; ------------------------------------------------------------------ numbers
pwx     !byte 0
pw0     !byte 0
pw1     !byte 0
pw2     !byte 0
pwt     !byte 0
pwt2    !byte 0
hsend   !byte 0
hwant   !byte 0
htries  !byte 0
ptries  !byte 0
px      !byte 0
pblen    !byte 0
pend    !byte 0
pnum      !byte 0
pidx    !word 0
prem    !byte 0, 0, 0
pftype  !byte 0
ckadd   !word 0
ckclc   !word 0
pmto    !byte 0
pmlen   !byte 0
pmtab   !byte 0
pmeot   !byte 0
pmi     !byte 0

        !if * > PBUF { !error "Punter's code runs into its buffer" }
        !fill XPROT + XPSIZE - *, 0
