; StrikeTerm Ultimate - the modem: an ACIA (6551) at $DE00 or $DF80, the
; Ultimate's modem emulation (Ultimate II+, Ultimate 64, C64U), a SwiftLink
; or Turbo232, or a WiFi modem on one. What stays in memory during a call;
; dialing is stu.ovl's part 10 (dial.asm), which sets the ACIA up
; and points the register addresses below (mns ... mfc) at it.
; by Chris Kewl
;
; Bytes in come by NMI into MRING (256); when it's nearly full RTS goes
; off, so the modem waits, and back on once it's been read. A board's
; screen is drawn between reads, and that can take a while.

MRING   = $9900                 ; (RXBUF's second page: READ_SOCKET's answers
                                ; are 242 bytes at most)

mon     !byte 0                 ; $80: a modem call's ACIA in use; $c0: a
                                ; UP9600 on the user port (up9600.asm)
mrp     !byte 0                 ; the ring's read and write places
mwp     !byte 0
mcar    !byte 0                 ; 1: the carrier's been seen (DCD), so its
                                ; going is the board hanging up
mlt     !byte 0                 ; last there (or bytes came) at this jiffy
mat     !byte 0                 ; 1: the modem itself (address AT), no board
mflt    !byte 0                 ; $80: NO CARRIER looked for (mrecv)
mmi     !byte 0                 ; how much of it's been seen (held)
mst     !byte $20               ; the ACIA's status, as the NMI last read it
mnh     !byte 0                 ; line ends held before it
mhold   !byte 0, 0, 0, 0
bmodem  !byte 0                 ; the session's board: 1 called by modem

; cvnmi: the NMI: RESTORE (nothing), or the ACIA with a byte in (with a
; UP9600: a jump to its own, up9600.asm). With the
; KERNAL in, through $0318 (dial sets it); out, through $fffa (cvinit and
; the VT area set it)
cvnmi   bit mon
        bpl mnret
        pha
        txa
        pha
        lda $01
        pha
        lda #$35                ; (the I/O chips in, whatever was mapped)
        sta $01
mns     lda $de01               ; the status (reading it lets the NMI go;
        sta mst                 ; kept: read nowhere else in a call, a read
        and #$08                ; can eat a byte's NMI, and the next byte
        beq mnout               ; overruns it) a byte in?
mnd     lda $de00
mnr     ldx mwp                 ; (a UP9600's come here too)
        sta MRING, x
        inx
        stx mwp
        txa
        sec
        sbc mrp
        cmp #96                 ; filling: RTS off, the modem waits (it can
                                ; send what it has queued first: 128 or so)
        bcc mnout
        lda #$01
mnc     sta $de02
mnout   bit mon                 ; the user port's: held up at the picture's
        bvc +                   ; end, it opens the bottom border itself (the
        ldx $d012               ; bars' interrupt may come too late)
        cpx #248
        bcc +
        ldx uopn
        stx $d011
+       pla
        sta $01
        pla
        tax
        pla
mnret   rti
mnr9    ldx $d012               ; (a UP9600's: mnout's border, looked at here
        cpx #248                ; too: the next byte's start can cut in
        bcc mnr                 ; before mnout)
        ldx uopn
        stx $d011
        bne mnr                 ; (always)

; a UP9600's code for the call (up9600.asm, copied by the call): where it
; goes, and what doesn't fit there
UPA     = $0200                 ; (89; + 0 a byte out, + 3 off, + 6 DCD)
UPB     = $02a7                 ; (89)
UPC     = $03c8                 ; (56)
UPD     = $0267                 ; (16, the normal way's only)
UPTHR   = UPB + $09             ; (updrv.asm's upthr)
UPV     = $0259                 ; its numbers (updrv.asm; the KERNAL's file
                                ; tables, not used)
; UREV: A's bits the other way round; X, Y kept
UREV    sta urv
        lda #1
-       lsr urv
        rol
        bcc -
        rts
urv     !byte 0
; UALIGN: a clock too many (the CPU was away): on to a whole byte by hand
UALIGN  lda #$08                ; (no interrupt for it: on a real C64 it
        sta $dd0d               ; came in here again and again, until the
        lda #0                  ; stack was full; UPC lets them in again)
        sta $dd0f
        ldx #8
-       lda #$86
        sta $dd01
        lda #$06
        sta $dd01
        lda $dd0d
        and #$08
        bne +
        dex
        bne -
+       lda #$12
        sta $dd0f
        rts
; mrget: the ring's byte X
mrget   lda MRING, x
        bit mon
        bvs UREV
        rts

; mput: A to the modem, once it can take it; X, Y kept
mput    bit mon
        bvc +
        jmp UPA
+       pha
-
mps     lda $de01
        and #$10                ; the last byte's gone
        beq -
        pla
mpd     sta $de00
        rts

; mputp: A bytes from X/Y (low, high) to the modem; the call's count
mputp   stx mpl + 1
        sty mpl + 2
        sta mpn
        ldx #0
-       cpx mpn
        beq +
mpl     lda $ffff, x
        jsr mput
        inc txcount
        bne ++
        inc txcount + 1
        bne ++
        inc txcount + 2
++      inx
        bne -
+       rts
mpn     !byte 0

; mputs: the 0-terminated text at A/Y to the modem
mputs   sta mpt + 1
        sty mpt + 2
        ldx #0
mpt     lda $ffff, x
        beq +
        jsr mput
        inx
        bne mpt
+       rts

; mrecv: up to A bytes from the ring to (dp) + 2, their count at (dp) (a
; word, as READ_SOCKET answers) and in A; carry set when nothing came and
; the carrier's gone (online = 0)
mrecv   cmp #239                ; (at most 239: room left for what the
        bcc +                   ; NO CARRIER filter lets out at once)
        lda #239
+       adc #2
        sta mpn
        bit mon
        bvc +
        jsr UPA + 6
+
        ldx #0                  ; the carrier gone: the modem's NO CARRIER
        lda cfmnoc              ; looked for (held while it might be it,
        ora mat
        bne +                   ; left out once it is; CONFIG: Hide)
        lda mcar
        beq +
mfd     lda mst
        and #$20
        beq +
        ldx #$80
+       stx mflt
        jsr pfchk
        bne mrslow
        jmp PFAST + 6
mrslow  ldy #2
        bit mon                 ; a UP9600 and nothing to look for: quicker
        bvc mrlp                ; (ANSI at 1 MHz: petfast.asm's is PETSCII's)
        lda mflt
        bne mrlp
        lda dp + 1
        cmp #>RXBUF
        bne mrlp
-       ldx mrp
        cpx mwp
        bne *+5
        jmp mrall
        cpy mpn
        bcc *+5
        jmp mrend
        lda MRING, x            ; its bits the other way round, a half at a
        lsr                     ; time
        lsr
        lsr
        lsr
        tax
        lda mrvn, x
        ldx mrp
        sta urv
        lda MRING, x
        and #$0f
        tax
        lda mrvn, x
        asl
        asl
        asl
        asl
        ora urv
        sta RXBUF, y
        iny
        inc mrp
        jmp -
mrvn    !byte 0, 8, 4, 12, 2, 10, 6, 14, 1, 9, 5, 13, 3, 11, 7, 15
mrlp    cpy mpn
        bcc *+5
        jmp mrend
        ldx mrp
        cpx mwp
        bne *+5
        jmp mrall
        jsr mrget
        inc mrp
        bit mflt
        bpl mrst
        ldx mmi                 ; (filtering)
        cpx #10
        bne mrf1
        jsr mrle                ; after it: its line ends left out
        beq mrlp
        ldx #0
        stx mmi
mrf1    cpx #0                  ; before it: line ends held (a board's own
        bne mrf2                ; are let out when it doesn't follow)
        jsr mrle
        bne mrf2
        ldx mnh
        cpx #4
        bcs mrmis
        sta mhold, x
        inc mnh
        bne mrlp
mrf2    cmp t_nocar, x
        bne mrmis
        inx                     ; one more of it: held
        stx mmi
        cpx #10
        bne mrlp
        lda #0                  ; all of it: left out, with its line ends
        sta mnh
        beq mrlp
mrmis   pha                     ; not it: what was held goes out first
        ldx #0
-       cpx mnh
        beq +
        lda mhold, x
        sta (dp), y
        iny
        inx
        bne -
+       ldx #0
-       cpx mmi
        beq +
        lda t_nocar, x
        sta (dp), y
        iny
        inx
        bne -
+       lda #0
        sta mmi
        sta mnh
        pla
        cmp t_nocar             ; (or it starts again here)
        bne mrst
        inc mmi
        beq *+5
        jmp mrlp
mrst    sta (dp), y
        iny
        beq *+5
        jmp mrlp
mrall   lda #$09                ; all read: RTS on again
mrc     sta $de02
mrend   dey
        dey
        tya
        ldy #1
        pha
        lda #0
        sta (dp), y
        pla
        dey
        sta (dp), y
        bne mrwt                ; bytes: fine
mrs     lda mst                 ; none: still a carrier?
        and #$20                ; (DCD: 0 when there is)
        bne +
        lda #1
        sta mcar
        bne mrwt
+       lda mcar
        bne +
        ldx mwp                 ; never one (a modem whose DCD goes nowhere):
        dex                     ; its NO CARRIER, a line end after it, the
        dex                     ; last that came
        ldy #9
-       dex
        jsr mrget
        cmp t_nocar, y
        bne mrwt
        dey
        bpl -
+       lda $a2                 ; gone for a second and a half (not a
        sec                     ; moment's flicker while the modem waits):
        sbc mlt                 ; the board hung up
        cmp #90
        bcc mrok
        lda mat                 ; (at the modem itself: still there, for
        bne mrat                ; its next call)
        jsr moff                ; (the port let go too: Modem Setup and Test
        sec                     ; Modem are gray while it's in use)
        rts
mrat    lda #0
        sta mcar
mrwt    lda $a2
        sta mlt
mrok    ldy #0
        lda (dp), y
        clc
        rts

; mhang: the modem told to hang up (+++ between quiet seconds, ATH), then
; moff
mhang   jsr mquiet
        lda #<t_mplus
        ldy #>t_mplus
        jsr mputs
        jsr mquiet
        lda #<t_math
        ldy #>t_math
        jsr mputs
; moff: the ACIA let go (DTR off, its NMI off), the NMI vector back;
; online = 0
moff    lda mon
        beq +
        lda #$02
mfc     sta $de02
mfs     lda $de01               ; (its status read: no interrupt left on)
        bit mon
        bvc ++
        jsr UPA + 3
        lda #$2c                ; (cvnmi's bit mon again)
        sta cvnmi
        lda #<mon
        sta cvnmi + 1
        lda #>mon
        sta cvnmi + 2
++
        lda #<cvnmi             ; (RESTORE: nothing)
        sta $0318
        lda #>cvnmi
        sta $0319
        lda #0
        sta mon
+       sta online              ; (A: 0)
        rts
; mquiet: about a second and a quarter
mquiet  lda $a2
        clc
        adc #75
-       cmp $a2
        bne -
        rts
t_mplus !raw "+++", 0
t_math  !raw "ATH", 13, 0

mrle    cmp #$0d                ; a line end? (Z)
        beq +
        cmp #$0a
+       rts

t_nocar !raw "NO CARRIER"

; uplst: A = the user port's speed A to start the search with, if it's one of
; X; else the first (9600, of the normal way's 8 with the turbo)
uplst   stx num
        cmp num
        bcc +
        lda #0
        cpx #8
        bcc +
        lda #4
+       rts
; upkeep: the speed that was found (A its place, X 0 a UP9600, 1 normal), for
; the next search and the bars
upkeep  cpx #0
        beq +
        clc
        adc #4
+       sta UPV + 11
        rts
