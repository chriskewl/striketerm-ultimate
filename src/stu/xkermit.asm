; StrikeTerm Ultimate - file transfers: Kermit (part 4 of st-ultimate.xfr,
; run at $8000)
; by Chris Kewl
;
; Classic Kermit: packets of SOH, LEN, SEQ, TYPE, data, a type-1 check and
; the other side's end of line. LEN, SEQ and the check are "tochar" (plus
; 32). S starts (each side's settings), F names a file, D carries its data
; (control characters sent as # and the character xor 64), Z ends the file,
; B the batch, E an error. Every packet is answered: Y (ACK) or N (NAK).
; We ask for packets of 94, no 8-bit quoting, no repeats, check type 1.

        * = XPROT
        jmp precv
        jmp psend

KIN     = XPROT + $0e00         ; a packet in (LEN on: up to 96)
KOUT    = XPROT + $0e80         ; a packet's data out (up to 94)
KPKT    = XPROT + $0f00         ; the last packet out, whole (to resend)

K_SOH   = $01
KQ      = '#'                   ; our control prefix

; ------------------------------------------------------------------ receiving
precv   jsr kminit
        lda #20                 ; S: waiting for it (a NAK now and then)
        sta kmtries
kmr0    ldx #10
        jsr kmgetp
        bcc +
        lda xabort
        beq *+5
        jmp kmrfail
        dec kmtries
        bne *+5
        jmp kmrfail
        lda #0
        jsr kmnak
        jmp kmr0
+       cmp #'E'
        bne *+5
        jmp kmrfail
        cmp #'S'
        bne kmr0
        jsr kmparam             ; their settings
        jsr kmours              ; ours, in the ACK
        lda kmrseq
        sta kmseq
        jsr kmack
        jsr kmnext
kmrloop lda #10
        sta kmtries
kmrget  ldx #10
        jsr kmgetp
        bcc +
        lda xabort
        bne kmrfail
        dec kmtries
        beq kmrfail
        lda kmseq               ; nothing (or bad): NAK what we want
        jsr kmnak
        jmp kmrget
+       sta kmtype
        cmp #'E'
        beq kmrfail
        lda kmrseq
        cmp kmseq
        beq kmrthis
        clc                     ; the one before? its answer again
        adc #1
        and #63
        cmp kmseq
        bne +
        jsr kmresend
        jmp kmrget
+       lda kmseq               ; else: NAK what we want
        jsr kmnak
        jmp kmrget

kmrthis lda kmtype
        cmp #'F'
        beq kmrf
        cmp #'D'
        bne *+5
        jmp kmrd
        cmp #'Z'
        bne +
        jmp kmrz
+       cmp #'B'
        bne +
        jmp kmrb
+       cmp #'A'
        bne kmrfail             ; (anything else: we stop)
        jsr kmack0              ; attributes: fine
        jmp kmrloop

kmrfail jsr kmclose             ; (a file open: closed, failed)
        jsr kmerr
        sec
        rts

; F: the name (the path cut off); the file opened
kmrf    jsr kmclose
        lda #1                  ; into XTEMP
        sta kmto
        lda #0
        sta kmtn
        jsr kmdec
        ldx kmtn
        lda #0
        sta XTEMP, x
        ldx #0                  ; XNAME: after the last / or \
        ldy #0
-       lda XTEMP, x
        beq ++
        inx
        cmp #'/'
        beq +
        cmp #'\\'
        bne +++
+       ldy #0
        beq -
+++     cpy #40
        bcs -
        cmp #'A'                ; (Kermit's common form is capitals: a
        bcc +                   ; lowercase name, like other Kermits)
        cmp #'Z' + 1
        bcs +
        ora #$20
+       sta XNAME, y
        iny
        bne -
++      lda #0
        sta XNAME, y
        sta fsize
        sta fsize + 1
        sta fsize + 2
        cpy #0
        beq kmrfail
        jsr fopenw
        bcs kmrfail
        lda #1
        sta kmopen
        jsr pfile
        jsr kmack0
        jmp kmrloop

; D: data to the file
kmrd    lda kmopen
        beq kmrfail
        lda #0
        sta kmto
        sta kmtn
        jsr kmdec
        bcc *+5             ; (the write failed)
        jmp kmrfail
        lda kmtn
        jsr padd
        jsr pblk
        jsr kmack0
        jmp kmrloop

; Z: the end of the file (data D: they gave it up)
kmrz    lda kmopen
        beq +
        lda #0
        sta kmopen
        jsr fclosew
        bcs ++
        lda kmrlen
        beq ++                  ; (carry clear)
        lda KIN + 2
        cmp #'D'
        clc
        bne ++
        sec
++      jsr presult
        lda #1
        sta kmany
+       jsr kmack0
        jmp kmrloop

; B: the end
kmrb    jsr kmack0
        clc
        rts

; kmclose: a file still open: closed, noted as failed
kmclose lda kmopen
        beq +
        lda #0
        sta kmopen
        jsr fclosew
        sec
        jsr presult
+       rts

; kmdec: the packet's data, the prefixes undone, to the file (kmto 0) or
; XTEMP (1); kmtn counts; carry set: the write failed
kmdec   ldx #0
        stx kmi
-       ldx kmi
        cpx kmrlen
        bcs ++
        lda KIN + 2, x
        inx
        cmp kmrq
        bne +
        cpx kmrlen              ; the prefix: the next, as it says
        bcs ++
        lda KIN + 2, x
        inx
        pha
        and #$7f
        cmp #$3f
        bcc +++
        cmp #$60
        bcs +++
        pla
        eor #$40
        jmp +
+++     pla
+       stx kmi
        ldx kmto
        bne +
        jsr fput
        bcs +++
        inc kmtn
        jmp -
+       ldx kmtn
        cpx #120
        bcs -
        sta XTEMP, x
        inc kmtn
        jmp -
++      clc
+++     rts

; ------------------------------------------------------------------ sending
psend   jsr kminit
        jsr kmours              ; S: ours; their ACK: theirs
        lda #'S'
        jsr kmsendw
        bcs kmsfail
        jsr kmparam
        lda #0
        sta kmfi
kmsfile lda kmfi
        cmp npick
        bne +
        jmp kmseot
+       jsr kmpick
        jsr fopenr
        bcs kmsfail
        lda #1
        sta kmopen
        jsr pfile
        lda #0                  ; F: the name
        sta kmolen
        ldx #0
-       lda XNAME, x
        beq +
        stx kmi
        jsr kmenc
        ldx kmi
        inx
        cpx #60
        bcc -
+       lda #'F'
        jsr kmsendw
        bcs kmsfail
        lda #0
        sta kmhave
        sta kmeof
kmsdata jsr kmfill              ; D: the data
        lda kmolen
        beq kmsz
        lda #'D'
        jsr kmsendw
        bcs kmsfail
        lda kmraw
        jsr padd
        jsr pblk
        lda kmrlen              ; X or Z in the ACK: stop
        beq kmsdata
        lda KIN + 2
        cmp #'X'
        beq kmsstop
        cmp #'Z'
        beq kmsstop
        jmp kmsdata
kmsfail jsr kmclose2
        jsr kmerr
        sec
        rts
kmsstop jsr kmclose2            ; they stopped it: Z with D, the batch ends
        lda #'D'
        sta KOUT
        lda #1
        sta kmolen
        lda #'Z'
        jsr kmsendw
        jmp kmseot
kmsz    lda #0                  ; Z: the end of the file
        sta kmolen
        lda #'Z'
        jsr kmsendw
        bcs kmsfail
        lda #0
        sta kmopen
        jsr fclose
        clc
        jsr presult
        inc kmfi
        jmp kmsfile
kmseot  lda #0                  ; B: the end
        sta kmolen
        lda #'B'
        jsr kmsendw
        clc                     ; (no answer to B: fine all the same)
        rts

; kmclose2: a file being sent: closed, noted as failed
kmclose2
        lda kmopen
        beq +
        lda #0
        sta kmopen
        jsr fclose
        sec
        jsr presult
+       rts

; kmpick: XNAME = PICKS + kmfi * 32
kmpick  lda kmfi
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

; kmfill: KOUT from the file, as much as fits (kmdmax); kmraw the bytes
kmfill  lda #0
        sta kmolen
        sta kmraw
-       lda kmhave              ; one held from before?
        beq +
        lda kmheld
        jmp ++
+       lda kmeof
        bne +++
        jsr fget
        bcc ++
        lda #1
        sta kmeof
        bne +++
++      sta kmheld
        jsr kmlen               ; does it fit?
        clc
        adc kmolen
        cmp kmdmax
        beq +
        bcs ++++
+       lda kmheld
        jsr kmenc
        lda #0
        sta kmhave
        inc kmraw
        jmp -
++++    lda #1                  ; no: next time
        sta kmhave
+++     rts

; kmlen: A's length encoded (1 or 2)
kmlen   and #$7f
        cmp #32
        bcc +
        cmp #127
        beq +
        cmp #KQ
        beq +
        lda #1
        rts
+       lda #2
        rts

; kmenc: A encoded onto KOUT
kmenc   sta kmb
        and #$7f
        cmp #32
        bcc +
        cmp #127
        beq +
        cmp #KQ
        beq ++
        lda kmb
        jmp kmput
+       lda #KQ
        jsr kmput
        lda kmb
        eor #$40
        jmp kmput
++      lda #KQ
        jsr kmput
        lda kmb
kmput   ldx kmolen
        sta KOUT, x
        inc kmolen
        rts

; kmsendw: packet A (KOUT, kmolen) sent with kmseq till its ACK; kmseq
; on; carry set: no
kmsendw jsr kmbuild
        lda #10
        sta kmtries
kmsw1   jsr kmresend
kmsw2   ldx #7
        jsr kmgetp
        bcc +
        lda xabort
        bne kmswno
-       dec kmtries
        bne kmsw1
kmswno  sec
        rts
+       cmp #'E'
        beq kmswno
        cmp #'Y'
        bne +
        lda kmrseq
        cmp kmseq
        beq kmswok
        jmp kmsw2               ; (an old ACK: still waiting)
+       cmp #'N'
        bne -
        lda kmseq               ; a NAK for the next: as good as an ACK
        clc
        adc #1
        and #63
        cmp kmrseq
        bne -
        lda #0
        sta kmrlen
kmswok  jsr kmnext
        clc
        rts

; ------------------------------------------------------------------ packets
; kminit: the settings till theirs come
kminit  lda #0
        sta kmseq
        sta kmopen
        sta kmany
        lda #80
        sta kmmaxl
        lda #77
        sta kmdmax
        lda #13
        sta kmeol
        lda #KQ
        sta kmrq
        rts

; kmours: our settings into KOUT: MAXL 94, TIME 10, NPAD 0, PADC 0,
; EOL CR, QCTL #, QBIN N, CHKT 1, REPT none
kmours  ldx #8
-       lda kmpar, x
        sta KOUT, x
        dex
        bpl -
        lda #9
        sta kmolen
        rts
kmpar   !byte 94 + 32, 10 + 32, 0 + 32, $40, 13 + 32, KQ, 'N', '1', ' '

; kmparam: theirs, from the packet in: MAXL, EOL, QCTL
kmparam lda kmrlen
        beq ++
        lda KIN + 2             ; MAXL
        sec
        sbc #32
        cmp #10
        bcc +
        cmp #95
        bcc ++++
        lda #94
++++    sta kmmaxl
        sec
        sbc #3
        sta kmdmax
+       lda kmrlen
        cmp #5
        bcc ++
        lda KIN + 6             ; EOL
        sec
        sbc #32
        cmp #32
        bcs +
        sta kmeol
+       lda kmrlen
        cmp #6
        bcc ++
        lda KIN + 7             ; QCTL
        cmp #33
        bcc ++
        cmp #127
        bcs ++
        sta kmrq
++      rts

; kmnext: kmseq on
kmnext  lda kmseq
        clc
        adc #1
        and #63
        sta kmseq
        rts

; kmack0: an empty ACK for kmseq, kmseq on; kmack: ACK with KOUT
kmack0  lda #0
        sta kmolen
        jsr kmack
        jmp kmnext
kmack   lda #'Y'
        jsr kmbuild
        jmp kmresend

; kmnak: a NAK for seq A (sent as it is: KPKT keeps the last answer)
kmnak   clc
        adc #32
        sta kmb
        lda #K_SOH
        jsr lput
        lda #3 + 32
        sta kmsum
        jsr lput
        lda kmb
        jsr lput
        lda kmb
        jsr kmadd
        lda #'N'
        jsr lput
        lda #'N'
        jsr kmadd
        jsr kmchk
        jsr lput
        lda kmeol
        jsr lput
        jmp lflush

; kmerr: an E packet ("Cancelled")
kmerr   ldx #8
-       lda t_kmcan, x
        sta KOUT, x
        dex
        bpl -
        lda #9
        sta kmolen
        lda #'E'
        jsr kmbuild
        jmp kmresend
t_kmcan !text "Cancelled"

; kmbuild: KPKT = SOH LEN SEQ TYPE(A) KOUT check EOL; kmplen
kmbuild sta kmtype
        lda #K_SOH
        sta KPKT
        lda kmolen
        clc
        adc #3 + 32
        sta KPKT + 1
        sta kmsum
        lda kmseq
        clc
        adc #32
        sta KPKT + 2
        jsr kmadd
        lda kmtype
        sta KPKT + 3
        jsr kmadd
        ldx #0
        ldy #4
-       cpx kmolen
        bcs +
        lda KOUT, x
        sta KPKT, y
        jsr kmadd
        inx
        iny
        bne -
+       sty kmi                 ; check: (s + (s & 192) / 64) & 63, + 32
        jsr kmchk
        ldy kmi
        sta KPKT, y
        iny
        lda kmeol
        sta KPKT, y
        iny
        sty kmplen
        rts
kmadd   clc
        adc kmsum
        sta kmsum
        rts

; kmresend: KPKT sent (again)
kmresend
        ldx #0
-       stx kmi
        lda KPKT, x
        jsr lput
        ldx kmi
        inx
        cpx kmplen
        bne -
        jmp lflush

; kmchk: the check of kmsum, as a character
kmchk   lda kmsum
        and #$c0
        lsr
        lsr
        lsr
        lsr
        lsr
        lsr
        clc
        adc kmsum
        and #63
        clc
        adc #32
        rts

; kmgetp: a packet within X seconds a byte: A its type, kmrseq, its data
; at KIN + 2 (kmrlen); carry set: none, or bad
kmgetp  stx kmwait
        lda #0
        sta kmjunk
        sta kmjunk + 1
-       ldx kmwait              ; SOH first
        jsr lget
        bcs kmgno
        cmp #K_SOH
        beq kmglen
        inc kmjunk
        bne -
        inc kmjunk + 1
        lda kmjunk + 1
        cmp #8
        bcc -
kmgno   sec
        rts
kmglen  ldx kmwait
        jsr lget
        bcs kmgno
        cmp #K_SOH
        beq kmglen
        sta kmsum
        sec
        sbc #32
        cmp #3
        bcc kmgno
        cmp #95
        bcs kmgno
        sta kmn                 ; SEQ, TYPE, data, check
        ldy #0
-       sty kmi
        ldx kmwait
        jsr lget
        bcs kmgno
        cmp #K_SOH
        beq kmglen
        ldy kmi
        sta KIN, y
        iny
        cpy kmn
        bne -
        dey                     ; the check: of LEN to the data
        sty kmn
        ldy #0
-       lda KIN, y
        jsr kmadd
        iny
        cpy kmn
        bne -
        jsr kmchk
        cmp KIN, y
        bne kmgno
        lda KIN
        sec
        sbc #32
        and #63
        sta kmrseq
        lda kmn
        sec
        sbc #2
        sta kmrlen
        lda KIN + 1
        clc
        rts

kmtries !byte 0
kmseq   !byte 0
kmrseq  !byte 0
kmtype  !byte 0
kmrlen  !byte 0
kmolen  !byte 0
kmplen  !byte 0
kmsum   !byte 0
kmmaxl  !byte 0
kmdmax  !byte 0
kmeol   !byte 0
kmrq    !byte 0
kmopen  !byte 0
kmany   !byte 0
kmto    !byte 0
kmtn    !byte 0
kmi     !byte 0
kmn     !byte 0
kmb     !byte 0
kmfi    !byte 0
kmhave  !byte 0
kmheld  !byte 0
kmeof   !byte 0
kmraw   !byte 0
kmsv    !byte 0
kmwait  !byte 0
kmjunk  !byte 0, 0

        !fill XPROT + XPSIZE - *, 0
