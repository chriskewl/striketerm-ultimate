; StrikeTerm Ultimate - the call: part 10 of stu.ovl (PART 10), run
; at OVL from the REU (stu.asm's connect). A board is called over the
; Ultimate's network (OPEN_TCP), or by modem: the ACIA (6551) CONFIG's
; Modem group names, told ATDT host:port (or a phone number, with no port).
; The modem's code that stays during the call is modem.asm (resident)
; by Chris Kewl

swap    jsr partload            ; (OVL + 5, in part 12 too: it's that part's
        jmp swapgo              ; swapgo that this comes back to)
        jmp favask              ; (OVL + 11: the board list's *: favs.asm)
dial    lda #$ff
        sta ovcur
        lda uifont              ; (from the board's own screen)
        bne +
        jsr cls
        jsr header
+       lda #'0'                ; (the seconds)
        sta t_dsec
        sta t_dsec + 1
        lda online              ; a call already open: hang it up first
        beq +
        jsr hangup
+       jsr moff                ; (a modem's ACIA let go: set up again below)
        jsr gddim               ; the box: yellow, over the screen dimmed
        ldx #2
-       lda t_dbox, x
        sta gdr, x
        dex
        bpl -
        jsr gdbox
        lda #<t_dbox + 3
        sta zs
        lda #>t_dbox + 3
        sta zs + 1
        jsr gdtxt
        jsr gdttl
        lda zs
        ldy zs + 1
        jsr gtext               ; (the board's name)
        jsr dbar
        lda bmodem
        beq +
        lda #0                  ; Cancel: a modem's call can be stopped
        sta gdsel
        ldx #1
        stx gdn
        lda #<t_dcan
        sta gdb
        lda #>t_dcan
        sta gdb + 1
        jsr gdbut
+       lda #<bhost             ; (a port in the address, from a list
        sta dp                  ; written by hand or by an older build)
        lda #>bhost
        sta dp + 1
        jsr hostport
        ldx #m_port - m_busy
        bcs dfailj
        lda bmodem
        beq dnet
        jmp dmodem
; dstat: what it's doing, at A/Y, under the bar
dstat   pha
        tya
        pha
        lda #11
        sta prow
        lda #5
        sta pcolm
        lda #LGREEN
        sta pcl
        lda #32
        ldx #30
        jsr fillrow
        lda #5
        sta pcolm
        pla
        sta dp + 1
        pla
        sta dp
        jmp prints
; dbar: the bar, moving a little each second
dbar    lda #10
        sta prow
        lda #5
        sta pcolm
        lda #LGREEN
        sta pcl
dbarc   lda #G_CHECK
        eor #$80
        sta dbarc + 1
        ldx #30
        jmp fillrow

; ------------------------------------------------------------------ the network
dnet    lda #0                  ; (Baud Rate slows it down, unless it's the
        ldx cfcon               ; modem's)
        bne +
        lda cfspd
+       sta cfthr
        lda #<t_dcall
        ldy #>t_dcall
        jsr dstat
dnet1   lda ok_uci
        bne +
        !ifdef fakeconn {
        jmp fakeconn            ; VICE test build: a pretend board
        }
        ldx #m_nouci - m_busy
dfailj  ldy #0
        jmp dfail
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
        beq ++
        ldx #m_nohost - m_busy
        lda STAT + 3            ; (84,UNRESOLVED HOST)
        cmp #'U'
        beq +
        ldx #0
+                               ; (and what the Ultimate said)
        lda #<STAT
        ldy #>STAT
        jmp dfail
++      lda RXBUF
        sta sock
; dgood: the call is on
dgood   jsr dspeed
        lda #1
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
        jmp freshgo

; ------------------------------------------------------------------ the modem
dmodem  ldx cfcon
        cpx #3
        bcc +
        lda #12                 ; (the user port: usrmodem.asm)
        jmp swap
+       jsr acopen
        bcc dmgo
        jsr dfall               ; (no cartridge there)
dnoans  ldx #m_noans - m_busy
        ldy #0
        jmp dfail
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
+       lda #0
        sta mat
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
        inc mat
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
        lda #<dbuf
        ldy #>dbuf
        jsr dputs
        lda #13
        jsr mput
        lda #0
        sta dlen
        lda $a1                 ; a minute or so for an answer
        sta dt0
        lda $a2
        sta dtk
        jsr dwstat
; the modem's lines (any control byte, or a third of a second quiet, ends
; one): CONNECT is the
; call; NO CARRIER, NO ANSWER, NO DIALTONE, BUSY, ERROR end it; the rest (the
; command echoed, OK, RING) wait on
dwait   jsr svreset             ; (no screen saver while it dials)
        lda $a2                 ; each second: the time, and the bar
        sec
        sbc dtk
        cmp #60
        bcc +
        lda dtk
        adc #59
        sta dtk
        jsr dsecs
+       jsr GETIN
        cmp #3                  ; RUN/STOP, <- or RETURN (Cancel): not now
        beq +
        cmp #13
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
        jmp dnoans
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
+       ldx #0                  ; (what the modem said)
        lda #<dlbuf
        ldy #>dlbuf
; dfail: No Connection, and why: m_busy + X, and what was said at A/Y (Y 0:
; nothing). Redial or Cancel
dfail   cpy #0
        bne +
        lda #<t_none
        ldy #>t_none
+       sta gtsrc
        sty gtsrc + 1
        ldy #0
-       lda m_busy, x
        sta d_nomsg, y
        inx
        iny
        cpy #m_noans - m_busy
        bne -
        jsr moff
        ldx #0                  ; (the board's name, then spaces)
        ldy #0
-       lda bname, x
        beq +
        inx
        !byte $2c
+       lda #' '
        sta t_dname, y
        iny
        cpy #28
        bne -
        lda #<d_nocon
        ldy #>d_nocon
        jsr gdlg
        php
        lda #<bname
        sta gtsrc
        lda #>bname
        sta gtsrc + 1
        plp
        bcs +
        jmp dial
+       jmp boardlist
; dsecs: a second more
dsecs   jsr dbar
        inc t_dsec + 1
        lda t_dsec + 1
        cmp #'9' + 1
        bne dwstat
        lda #'0'
        sta t_dsec + 1
        inc t_dsec
dwstat  lda #<t_dwait
        ldy #>t_dwait
        jmp dstat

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
        lda #<t_usenet
        ldy #>t_usenet
        jsr dstat
        jmp dnet1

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
        cmp #2
        bne *+8
        jsr moff
        jmp boardlist
        tax
        beq +
        jsr dfall               ; (it isn't there: by the network?)
        jmp dnoans
+       lda UPV + 11
        cmp #4
        bcc +
        inc bmsl
+
        lda #6                  ; flow control: RTS off, or left on
        ldx cfmflow
        bne +
        lda #4
+       sta mnc - 1
        lda $dd01               ; (PB4 with no carrier)
        and #$10
        sta UPV + 4
        jmp dmgo
t_upsp  !raw "9600 2400 1200 300  2400 1200 300  4800 9600 192003840057600"
bmsl    !byte 0                 ; 1: a normal user port modem

; dspeed: ispd = the call's speed for the bars, "9600 bps" (ispn: where its
; " bps" is); nothing for the network at full speed
dspeed  lda #0
        sta ispd
        lda bmodem
        bne +
        ldx cfthr               ; (Baud Rate slows it down)
        bne dspc
        rts
+       lda UPV + 11
        ldx cfcon
        cpx #3
        bcs +
        ldx cfspd               ; (an ACIA: Config's)
dspc    lda dspt, x
+       sta zd                  ; * 5
        asl
        asl
        adc zd
        tax
        ldy #0
-       lda t_upsp, x
        cmp #' '
        beq +
        sta ispd, y
        inx
        iny
        cpy #5
        bne -
+       sty ispn
        ldx #0
-       lda t_dbps, x
        sta ispd, y
        inx
        iny
        cpx #5
        bne -
        inc idirty
        rts
dspt    !byte 10, 10, 9, 0, 1, 2, 3 ; (Baud Rate's place in t_upsp)
t_dbps  !raw " bps", 0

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
t_upf0  !raw "ATF0R1", 13, 0       ; (and CR LF line ends)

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

!source "aciaopen.asm"
dt0     !byte 0
dtk     !byte 0
dtl     !byte 0
dlen    !byte 0
; the command and the modem's line: OVL's end
dbuf    = OVLEND - 230
dlbuf   = dbuf + 84

; the texts
t_dbox  !byte 7, 11, YELLOW
        !raw "Dialing", 0
        !byte 9, 5, WHITE, 3, 0
        !byte $ff
t_dcan  !raw "Cancel"
t_none  !raw 0
t_dcall !raw "Calling the Board", 0
t_dwait !raw "Waiting for an answer 0:"
t_dsec  !raw "00", 0
t_usenet !raw "No modem. Trying the network", 0
d_nocon !byte 7, 11, LRED, 0, 1, 2
        !raw "No Connection", 0, "Redial", 0, "Cancel", 0
        !byte 9, 5, WHITE
t_dname !fill 28, 32
        !byte 0
        !byte 13, 5, DGREY, 3, 0
d_nomsg !fill 44, 0             ; (m_busy's length)
m_busy  !byte 11, 5, LGREY
        !raw "The board is busy, or not", 0
        !byte 12, 5, LGREY
        !raw "answering.", 0
        !byte $ff
m_noans !byte 11, 5, LGREY
        !raw "The modem isn't answering.", 0, $ff
        !if m_noans - m_busy != 44 { !error "dial: d_nomsg's length" }
m_port  !byte 11, 5, LGREY
        !raw "Ports go up to 65535.", 0, $ff
m_nohost !byte 11, 5, LGREY
        !raw "There's no such address.", 0, $ff
m_nouci !byte 11, 5, LGREY
        !raw "No command interface here.", 0, $ff
        !fill 20, $ff
t_atdt  !raw "ATDT"
