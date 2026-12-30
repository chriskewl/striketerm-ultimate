; StrikeTerm Ultimate - the call: part 10 of stu.ovl (PART 10), run
; at OVL from the REU (stu.asm's connect). A board is called over the
; Ultimate's network (OPEN_TCP), or by modem: the ACIA (6551) CONFIG's
; Modem group names, told ATDT host:port (or a phone number, with no port).
; The modem's code that stays during the call is modem.asm (resident)
; by Chris Kewl

swap    jsr partload            ; (OVL + 5, in part 12 too: it's that part's
        jmp swapgo              ; swapgo that this comes back to)
dial    lda #$ff
        sta ovcur
        jsr cls
        jsr header
        lda #<t_connt
        sta dp
        lda #>t_connt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #<bhost             ; (a port in the address, from a list
        sta dp                  ; written by hand or by an older build)
        lda #>bhost
        sta dp + 1
        jsr hostport
        bcc +
        +put 12, 2, YELLOW, t_porthi
        jmp waitlist
+
        +put 6, 2, LGREY, t_calling
        +put 8, 2, WHITE, bname
        lda online              ; a call already open: hang it up first
        beq +
        jsr hangup
+       jsr moff                ; (a modem's ACIA let go: set up again below)
        lda bmodem
        beq dnet
        jmp dmodem

; ------------------------------------------------------------------ the network
dnet    lda #0                  ; (Baud Rate slows it down, unless it's the
        ldx cfcon               ; modem's)
        bne +
        lda cfspd
+       sta cfthr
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
        lda ok_uci
        bne +
        !ifdef fakeconn {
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
; dgood: the call is on
dgood   lda #1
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

; ------------------------------------------------------------------ the modem
dmodem  ldx cfcon
        cpx #3
        bcc +
        lda #12                 ; (the user port: usrmodem.asm)
        jmp swap
+       lda #$09                ; (as they are for an ACIA)
        sta mrc - 1
        lda #$02
        sta mfc - 1
        lda dbaselo - 1, x      ; zd: the ACIA
        sta zd
        lda dbasehi - 1, x
        sta zd + 1
        ldx #NSITE - 1          ; modem.asm's register addresses: at it
-       lda dsitelo, x
        sta zs
        lda dsitehi, x
        sta zs + 1
        lda zd
        clc
        adc dsreg, x
        ldy #1
        sta (zs), y
        iny
        lda zd + 1
        sta (zs), y
        dex
        bpl -
        lda #0                  ; the ACIA: reset, its speed (8 bits, one
        ldy #1                  ; stop bit), the ring empty
        sta (zd), y
        sta mrp
        sta mwp
        sta mcar
        sta mmi
        sta mnh
        lda #$20                ; (no carrier yet: the NMI's status)
        sta mst
        ldx cfspd
        lda dbaud, x
        ldy #3
        sta (zd), y
        sei                     ; its NMI to cvnmi (with the KERNAL in:
        lda #<cvnmi             ; $0318; out: $fffa is already)
        sta $0318
        lda #>cvnmi
        sta $0319
        lda #$80
        sta mon
        cli
        lda #$01                ; flow control: RTS off when the ring's
        ldx cfmflow             ; nearly full (cvnmi), or (none) left on
        beq +
        lda #$09
+       sta mnc - 1
        lda #$09                ; DTR on, its NMI on, RTS on
        ldy #2
        sta (zd), y
        dey                     ; its status read, and a byte waiting: an
        lda (zd), y             ; interrupt left from before (a hang-up's
        dey                     ; OK, DSR going) let go, or the NMI line
        lda (zd), y             ; stays low and no byte in starts one
        iny
        lda (zd), y
dmgo    lda #<t_math            ; a call it's still on (a hang-up it didn't
        ldy #>t_math            ; hear, STU started again): hung up, or it
        jsr dputs               ; answers ERROR to every new one
        lda $a2                 ; a third of a second for what the modem
        clc                     ; had waiting (a NO CARRIER from before),
        adc #20                 ; then it's dropped: not this call's
-       cmp $a2
        bne -
        jsr upzi
        lda upzg                ; (nothing at all to ATI)
        bne +
        bit mon
        bvs +
        jsr dfall
+       lda bhost               ; (address AT: no call, just the modem, for
        cmp #'a'                ; its own commands)
        beq +
        cmp #'A'
        bne ++
+       lda bhost + 1
        and #$df
        cmp #'T'
        bne ++
        lda bhost + 2
        bne ++
        jsr mrecv0
        jmp dgood
++      ldx #0                  ; the command: ATDT host[:port]
-       lda t_atdt, x
        sta dbuf, x
        inx
        cpx #4
        bne -
        lda upzf                ; (a Zimodem; not for a phone number, that's
        beq +                   ; its own phone book)
        lda port
        ora port + 1
        beq +
        lda #$22                ; ("...": its first letters would be taken
        sta dbuf + 3            ; for T and the like)
+       ldy #0
-       lda bhost, y
        beq +
        sta dbuf, x
        inx
        iny
        bne -
+       lda port                ; (no port: a phone number)
        ora port + 1
        beq ++
        lda #':'
        sta dbuf, x
        inx
        stx dlen
        lda port
        sta num
        lda port + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr numstr
        ldx dlen
        ldy #0
-       lda numtxt, y
        beq ++
        sta dbuf, x
        inx
        iny
        bne -
++      lda dbuf + 3
        cmp #$22
        bne +
        sta dbuf, x
        inx
+       lda #0
        sta dbuf, x
        +put 9, 2, LGREY, dbuf
        +put 16, 2, DGREY, t_dstop
        lda #<dbuf
        ldy #>dbuf
        jsr dputs
        lda #13
        jsr mput
        lda #0
        sta dlen
        lda $a1                 ; a minute or so for an answer
        sta dt0
; the modem's lines (any control byte, or a third of a second quiet, ends
; one), each shown: CONNECT is the
; call; NO CARRIER, NO ANSWER, NO DIALTONE, BUSY, ERROR end it; the rest (the
; command echoed, OK, RING) wait on
dwait   jsr svreset             ; (no screen saver while it dials)
        jsr GETIN
        cmp #3                  ; RUN/STOP or <-: not now
        beq +
        cmp #$5f
        bne ++
+       jsr mhang
        jmp boardlist
++      lda $a1
        sec
        sbc dt0
        cmp #14
        bcc +
        lda #<t_noans
        sta dp
        lda #>t_noans
        sta dp + 1
        jmp dfail
+       ldx mrp
        cpx mwp
        bne +
        lda dlen                ; nothing new: a line with no end yet, and
        beq dwait               ; a third of a second quiet, counts as
        lda $a2                 ; ended (the modem's may come with no CR)
        sec
        sbc dtl
        cmp #20
        bcc dwait
        bcs dline
+       jsr mrget
        inc mrp
        jsr rtson
        ldx $a2
        stx dtl
        cmp #32                 ; any control byte ends a line (CR, LF, or
        bcc dline               ; what else a modem ends one with)
        cmp #$80
        bcs dline
        ldx dlen
        cpx #36
        bcs dwait
        sta dlbuf, x
        inc dlen
        bne dwait
dline   ldx dlen
        beq dwait
        lda #0
        sta dlbuf, x
        sta dlen
        lda #12                 ; shown
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        +put 12, 2, LGREY, dlbuf
        lda dlbuf
        cmp #'C'                ; CONNECT
        bne +
        lda $a2                 ; (its LF, if one follows, not the board's:
        clc                     ; a tenth of a second for it)
        adc #6
        sta dt0
-       ldx mrp
        cpx mwp
        bne ++
        lda $a2
        cmp dt0
        bne -
        beq +++
++      jsr mrget
        cmp #10
        bne +++
        inc mrp
+++
dconn   jsr mrecv0              ; (the carrier: seen, so its going is a
        lda mnc + 1             ; hang-up). RTS off: the board waits while the
        sta zd                  ; call's screen is made (a byte was lost); the
        lda mnc + 2             ; terminal's first look lets it go on
        sta zd + 1
        ldy #0
        lda mnc - 1
        sta (zd), y
        jmp dgood
+       cmp #'N'
        beq +
        cmp #'B'
        beq +
        cmp #'E'
        beq *+5
        jmp dwait
+       lda #<dlbuf
        sta dp
        lda #>dlbuf
        sta dp + 1
dfail   lda dp
        pha
        lda dp + 1
        pha
        jsr moff
        lda #12
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #120
        jsr fillrow
        +put 12, 2, YELLOW, t_failed
        pla
        sta dp + 1
        pla
        sta dp
        lda #13
        sta prow
        lda #2
        sta pcolm
        lda #LGREY
        sta pcl
        jsr prints
        lda dnomo               ; (a user port modem that's not there)
        beq +
        lda cview
        bne +
        +put 14, 2, LGREY, t_noan2
+       jmp waitlist
dnomo   !byte 0

; dfall: the modem doesn't answer at all: the call by the network, if Config's
; Network Fallback says so (it doesn't come back then)
dfall   lda cffall
        and ok_uci
        beq +
        lda bhost + 2           ; (not for the modem's own commands)
        bne ++
+       rts
++      pla
        pla
        jsr moff
        lda #0
        sta bmodem
        sta dnomo
        +put 11, 2, YELLOW, t_usenet
        jmp dnet

; dputs: mputs, a normal user port modem's with a moment after each
; character for its echo
dputs   sta zs
        sty zs + 1
        ldy #0
-       lda (zs), y
        beq ++
        jsr mput
        lda bmsl
        beq +
        lda $a2
        clc
        adc #2
--      cmp $a2
        bne --
+       iny
        bne -
++      rts

; swapgo: back from part 12 (the user port's modem: found or not)
swapgo  lda #$ff
        sta ovcur
        lda UPV + 10
        sta dnomo
        beq +
        jsr dfall               ; (it isn't there: by the network?)
        lda #<t_noans
        sta dp
        lda #>t_noans
        sta dp + 1
        jmp dfail
+       lda UPV + 11            ; its speed shown
        cmp #4
        bcc +
        inc bmsl
        ldx #5
-       lda t_upnn, x
        sta t_upnm, x
        dex
        bpl -
+       lda UPV + 11
        sta zd
        asl
        asl
        adc zd
        tax
        ldy #0
-       lda t_upsp, x
        sta t_upnm + 10, y
        inx
        iny
        cpy #5
        bne -
        lda #6                  ; flow control: RTS off, or left on
        ldx cfmflow
        bne +
        lda #4
+       sta mnc - 1
        +put 10, 2, DGREY, t_upnm
        lda $dd01               ; (PB4 with no carrier)
        and #$10
        sta UPV + 4
        jmp dmgo
t_upnm  !raw "UP9600 at       baud", 0
t_upsp  !raw "9600 2400 1200 300  2400 1200 300  4800 9600 192003840057600"
bmsl    !byte 0                 ; 1: a normal user port modem
t_upnn  !raw "Normal"

; upzi: a Zimodem? ATI tells. Its firmware says OK to AT&K1 and does nothing:
; it's ATF0 that has it wait for RTS (asked first, as F0 may be something else
; to another modem). And its ATDT speaks telnet, but only half: CR NUL stays
; CR NUL, no good to a file. So it's called with ATD"host:port", and STU does
; the telnet, as on the network
upzi    lda mwp
        sta mrp
        lda #<t_upati
        ldy #>t_upati
        jsr dputs
upz1    lda $a2
        sta dt0
-       ldx mrp
        cpx mwp
        bne +
        lda $a2                 ; (half a second quiet: that's all of it)
        sec
        sbc dt0
        cmp #30
        bcc -
        lda upwf                ; (a WiModem)
        beq ++
        lda #<t_upt0
        ldy #>t_upt0
        jsr dputs
        jmp mquiet
++      lda upzf
        beq upzr
        lda #<t_upf0
        ldy #>t_upf0
        jsr dputs
        jmp mquiet
+       inc upzg
        jsr mrget
        inc mrp
        jsr rtson
        ldx #3                  ; its last four letters
-       ldy upzw, x
        sta upzw, x
        tya
        dex
        bpl -
        ldx #11
-       txa
        and #3
        tay
        lda upzw, y
        cmp t_upzi, x
        bne +
        dex
        tya
        bne -
        cpx #7                  ; (which one it was)
        bne ++
        inc upwf
        bne upz1
++      inc upzf
        bne upz1
+       txa                     ; the one before
        and #$fc
        beq upz1
        tax
        dex
        bne -
upzr    rts
upwf    !byte 0                 ; not 0: it's a WiModem: AT*T0, its own telnet
                                ; off (Chris's black one had it on: only half
                                ; of it, as the Zimodem's, and files failed)
t_upt0  !raw "AT*T0", 13, 0
upzg    !byte 0                 ; not 0: it said something
upzf    !byte 0                 ; not 0: it's a Zimodem
upzw    !fill 4, 0
t_upzi  !raw "C64NZimoWiMo"
t_upati !raw "ATI", 13, 0
t_upf0  !raw "ATF0", 13, 0

; rtson: once the ring's empty, RTS on again (cvnmi puts it off when it
; fills; in a call it's mrecv that does this). At 38400 ATI's answer filled
; it, and the modem waited for good. Not over and over: the Ultimate's own
; modem stopped sending when it was. A kept
rtson   pha
        lda mrp
        cmp mwp
        bne +
        lda mrc + 1
        sta zd
        lda mrc + 2
        sta zd + 1
        ldy #0
        lda mrc - 1
        sta (zd), y
+       pla
        rts

; mrecv0: the carrier looked at (mrecv, asked for none)
mrecv0  lda #<dlbuf
        sta dp
        lda #>dlbuf
        sta dp + 1
        lda #0
        jmp mrecv

; modem.asm's places the ACIA's addresses go, and which register each is
dsitelo !byte <mns, <mnd, <mnc, <mps, <mpd, <mrc, <mfc, <mfs
dsitehi !byte >mns, >mnd, >mnc, >mps, >mpd, >mrc, >mfc, >mfs
dsreg   !byte 1, 0, 2, 1, 0, 2, 2, 1
NSITE   = 8
dbaselo !byte $00, $80          ; $DE00, $DF80
dbasehi !byte $de, $df
; its speeds (the control register: the internal clock, 8 bits, one stop;
; a SwiftLink's crystal runs twice the 6551's usual)
dbaud   !byte $1f, $1f, $1e, $1c, $18, $17, $15 ; auto (38400), 38400 ... 300
dt0     !byte 0
dtl     !byte 0
dlen    !byte 0
; the command and the modem's line: OVL's end
dbuf    = OVLEND - 230
dlbuf   = dbuf + 84

t_connt !raw "Connecting", 0
t_calling !raw "Calling", 0
t_nouci !raw "No command interface on this machine.", 0
t_failed !raw "Could not connect:", 0
t_noans !raw "No answer from the modem.", 0
t_noan2 !raw "Its speed: 2400 at most (UP9600: 9600).", 0
t_usenet !raw "No modem there. Using Network.", 0
t_dstop !raw "RUN/STOP stops dialing.", 0
t_atdt  !raw "ATDT"
