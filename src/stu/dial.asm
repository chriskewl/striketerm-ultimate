; StrikeTerm Ultimate - the call: part 10 of stu.ovl (PART 10), run
; at OVL from the REU (stu.asm's connect). A board is called over the
; Ultimate's network (OPEN_TCP), or by modem: the ACIA (6551) CONFIG's
; Modem group names, told ATDT host:port (or a phone number, with no port).
; The modem's code that stays during the call is modem.asm (resident)
; by Chris Kewl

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
dnet    +put 9, 2, LGREY, bhost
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
dmodem  ldx cfmodem
        bne +
        +put 12, 2, YELLOW, t_nomdm
        +put 13, 2, LGREY, t_nomdm2
        jmp waitlist
+       cpx #3
        bne +
        jmp dmup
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
        ldx cfmbaud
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
dmgo    lda $a2                 ; a third of a second for what the modem
        clc                     ; had waiting (a NO CARRIER from before),
        adc #20                 ; then it's dropped: not this call's
-       cmp $a2
        bne -
        lda mwp
        sta mrp
        lda bhost               ; (address AT: no call, just the modem, for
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
        ldy #0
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
++      lda #0
        sta dbuf, x
        +put 9, 2, LGREY, dbuf
        +put 16, 2, DGREY, t_dstop
        lda #<dbuf
        ldy #>dbuf
        jsr mputs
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
+++     bit mon                 ; a UP9600: PB4 changed since before the
        bvc +                   ; call: that's DCD with a carrier
        lda $dd01
        and #$10
        cmp updb
        beq +
        sta udv + 1
+       jsr mrecv0              ; (the carrier: seen, so its going is a
        jmp dgood               ; hang-up)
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
        jmp waitlist

; dmup: a UP9600 on the user port: found first (AT at each speed)
dmup    ldx #2                  ; modem.asm's ACIA places: the user port's
-       lda upslo, x            ; RTS and DTR
        sta zs
        lda upshi, x
        sta zs + 1
        lda upval, x
        ldy #0
        sta (zs), y
        ldy #2
        lda #$01
        sta (zs), y
        iny
        lda #$dd
        sta (zs), y
        dex
        bpl -
        lda #$01                ; (its status, read as it hangs up)
        sta mfs + 1
        lda #$dd
        sta mfs + 2
        +put 10, 2, DGREY, t_upat2
        jsr upfind
        bcc +
        lda #<t_noans
        sta dp
        lda #>t_noans
        sta dp + 1
        jmp dfail
+       lda #<t_upin            ; set up for the call (not saved in it): it
        ldy #>t_upin            ; waits for RTS, hangs up as DTR goes off
        jsr mputs               ; (+++ can go to the board as typing)
        lda #60
        jsr upwait
        lda upspd               ; its speed shown
        asl
        asl
        tax
        ldy #0
-       lda t_upsp, x
        sta t_upnm + 10, y
        inx
        iny
        cpy #4
        bne -
        lda #6                  ; flow control: RTS off, or left on
        ldx cfmflow
        bne +
        lda #4
+       sta mnc - 1
        +put 10, 2, DGREY, t_upnm
        lda $dd01               ; (PB4 with no carrier)
        and #$10
        sta updb
        jmp dmgo
updb    !byte 0
upslo   !byte <(mnc - 1), <(mrc - 1), <(mfc - 1)
upshi   !byte >(mnc - 1), >(mrc - 1), >(mfc - 1)
upval   !byte $04, $06, $00
t_upin  !raw "AT&D2", 13, "AT&K1", 13, 0 ; (one line each: a WiModem
                                ; told &K1&D2 says OK and turns &K off)
t_upat2 !raw "Finding modem...", 0
!source "up9600.asm"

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
dbaud   !byte $1f, $1e, $1c, $18 ; 38400, 19200, 9600, 2400
dt0     !byte 0
dtl     !byte 0
dlen    !byte 0
; the command and the modem's line: over up9600.asm's copies, once they're
; in place (dial has the part read again for the next call)
dbuf    = upa
dlbuf   = upa + 84

t_connt !raw "Connecting", 0
t_calling !raw "Calling", 0
t_nouci !raw "No command interface on this machine.", 0
t_failed !raw "Could not connect:", 0
t_nomdm !raw "No modem is set up.", 0
t_nomdm2 !raw "CONFIG, Modem, Interface: which one.", 0
t_noans !raw "No answer from the modem.", 0
t_dstop !raw "RUN/STOP stops dialing.", 0
t_atdt  !raw "ATDT"
