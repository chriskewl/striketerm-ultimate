; StrikeTerm Ultimate - the Session page (C= F1), to the GUI Standard: part
; 11 of stu.ovl, run at OVL. Its keys too; what leaves it comes back to
; stu.asm (session) as the key in A
; by Chris Kewl

SPV     = 14                    ; the values' column

sespag_ lda spfirst             ; (the one lit: Save Whole Call after it)
        sta spfld
        jsr spavail
spredo  jsr spdraw
        lda #$1b
        sta $d011
spkeys  jsr sptick
        jsr GETIN
        beq spkeys
        pha
        lda spmon               ; (a message: till a key)
        beq +
        jsr spbar
+       pla
        cmp #$5f                ; <- and RUN/STOP: the board, as F1
        beq spterm
        cmp #$03
        beq spterm
        cmp #$85                ; F1 Term, F2 List, F7 Help
        beq spout
        cmp #$89
        beq spout
        cmp #$88
        beq spout
        cmp #$86                ; F3 Files
        beq spfiles
        cmp #$8a                ; F4 Hang Up, or Redial
        beq sphang
        cmp #$11
        beq spdown
        cmp #$91
        beq spup
        cmp #$0d
        beq sppress
        pha
        jsr hotkey              ; 1-4: that hotkey sent, back to the board
        pla
        bcs spkeys
spterm  lda #$85
spout   rts
spfiles ldx online
        beq spkeys
        ldx xok
        beq spkeys
        rts
sphang  ldx online
        beq spout               ; (offline: Redial)
        jsr askup
        bcs +
        jsr hangup
+       jsr spavail
        jmp spredo
spdown  ldx spfld
-       inx
        cpx #6
        bcs spkeys
        lda spok, x
        beq -
        bne spgoto
spup    ldx spfld
-       dex
        bmi spkeys
        lda spok, x
        beq -
spgoto  lda spfld
        stx spfld
        tax
        jsr spfield
        ldx spfld
        jsr spfield
        jsr sphint
        jmp spkeys
sppress ldx spfld
        beq spcapt
        dex
        beq spsave
        txa                     ; a hotkey
        clc
        adc #'0'
        jsr hotkey
        bcc spterm
        jmp spkeys
spsave  lda #1                  ; (bufsave.asm)
        rts
spcapt  jsr captoggle
        ldx #0
        jsr spfield
        lda capfail
        beq +
        lda #0
        sta capfail
        lda #<t_spnocap
        ldy #>t_spnocap
        ldx #LRED
        jsr smsg
+       jmp spkeys

; spavail: which of its six can be used, and one of them lit
spavail lda online
        and ok_uci              ; (a capture is a file: the Ultimate's)
        sta spok
        lda #1
        sta spok + 1
        jsr bxget
        ldx #0
        bcc +
        stx BXKEYS              ; (no record: none)
        stx BXKEYS + 16
        stx BXKEYS + 32
        stx BXKEYS + 48
        stx BXNOTE
+
-       txa
        asl
        asl
        asl
        asl
        tay
        lda BXKEYS, y
        beq +
        lda online
+       sta spok + 2, x
        inx
        cpx #4
        bne -
        ldx spfld
        lda spok, x
        bne +
        lda #1
        sta spfld
+       rts

; spdraw: the page
spdraw  jsr cls
        lda #<gt_head
        ldy #>gt_head
        jsr gtext
        lda #<t_sess
        sta dp
        lda #>t_sess
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        jsr spaddr
        ldx #3
-       stx spi
        jsr spval
        lda #3
        sta pcolm
        lda #LGREY
        sta pcl
        lda splblo, x
        sta dp
        lda splbhi, x
        sta dp + 1
        jsr prints
        ldx spi
        dex
        bpl -
        ldx #0                  ; Screen: this build's kind for it
        jsr spval
        ldx bcols
        lda btype
        beq +
        cmp #2                  ; (kind: 1 ANSI, 2 ANSI UTF-8, 3 VT102,
        bcc ++                  ; 4 VT52)
        adc #0
        bne +
++      adc bcset
+       jsr kindline
        ldx #1
        jsr spval
        jsr spconn
        ldx #2
        jsr spval
        ldx #0
        jsr spbytes
        ldx #3
        jsr spval
        ldx #3
        jsr spbytes
        jsr spnote
        ldx #0
-       stx spi
        jsr spfield
        ldx spi
        inx
        cpx #6
        bne -
        lda #<k_sp
        ldy #>k_sp
        jsr gkeys
        lda #<k_spon
        ldy #>k_spon
        ldx online
        bne +
        lda #<k_spoff
        ldy #>k_spoff
+       jsr gkeys
        lda online
        and xok
        bne +
        lda #<k_spnof
        ldy #>k_spnof
        jsr gkeys
+       jsr sphint
; spbar: the status bar: the call, its time
spbar   lda #<t_spon
        ldy #>t_spon
        ldx online
        bne +
        lda #<t_spoff
        ldy #>t_spoff
+       sta dp
        sty dp + 1
        ldy #$ff
-       iny
        lda (dp), y
        sta tbuf, y
        bne -
        ldx #0
-       lda bname, x
        sta tbuf, y
        beq +
        inx
        iny
        cpy #23
        bne -
        lda #0
        sta tbuf, y
+       lda #0
        sta spmon
        ldx #22
        jsr barbeg
        lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        ldy #0
        lda #LGREEN
        ldx online
        bne +
        lda #LRED
+       jsr baritem
        jsr spclock
        jmp barend
; spclock: the call's time, at the right
spclock lda ssec
        sta spsec
        jsr mktime
        lda #<stime             ; (0:12:34)
        ldy #>stime
        ldx stime
        cpx #'0'
        bne +
        clc
        adc #1
        bcc +
        iny
+       sta dp
        sty dp + 1
        lda #22
        sta prow
        ldy #2
        lda #LBLUE
        jmp baritem
sptick  lda spmon
        bne +
        lda ssec
        cmp spsec
        bne spclock
+       rts
; smsg: the text at A/Y on the status bar, in color X, till a key
smsg    sta dp
        sty dp + 1
        txa
        pha
        ldx #22
        jsr barbeg
        pla
        ldy #0
        jsr baritem
        lda #1
        sta spmon
        jmp barend

; spval: prow, pcolm, pcl for value X (Screen 0, ...)
spval   txa
        clc
        adc #4
        adc splong
        sta prow
        lda #SPV
        sta pcolm
        lda #WHITE
        sta pcl
        rts

; spaddr: the address; one too long with its port has it on a line of its own
spaddr  ldy #$ff
-       iny
        lda bhost, y
        bne -
        sty spi
        lda port
        sta num
        lda port + 1
        sta num + 1
        lda #0
        sta num + 2
        sta splong
        jsr numstr
        ldx #$ff                ; tbuf: ":6400", its length X
-       inx
        lda numtxt, x
        sta tbuf + 1, x
        bne -
        inx
        lda #':'
        sta tbuf
        lda port                ; (none: a phone number)
        ora port + 1
        bne +
        sta tbuf
        tax
+       stx spl
        +put 3, 3, LGREY, t_spaddr
        txa
        clc
        adc spi
        cmp #26
        lda #14
        bcc spad1
        inc splong
        +put 4, 3, LGREY, t_spport
        lda #SPV
        sta pcolm
        lda #WHITE
        sta pcl
        lda #<(tbuf + 1)
        sta dp
        lda #>(tbuf + 1)
        sta dp + 1
        jsr prints
        lda #0
        sta tbuf
        lda #39                 ; (longer still: from further left)
        sec
        sbc spi
        cmp #11
        bcs +
        lda #11
+       cmp #SPV
        bcc spad1
        lda #SPV
spad1   sta pcolm
        lda #3
        sta prow
        lda #WHITE
        sta pcl
        ldx #0
-       lda bhost, x
        beq +
        jsr spputc
        inx
        lda pcolm
        cmp #39
        bcc -
        rts
+       ldx #0
-       lda tbuf, x
        beq +
        jsr spputc
        inx
        bne -
+       rts

spputc  stx spx                 ; the character A, X kept
        jsr asc2scr
        jsr putc
        ldx spx
        rts

; spconn: "Network", or "UP9600, 9600 Baud"
spconn  ldx #0                  ; which name
        ldy bmodem
        beq spcn
        inx                     ; SwiftLink
        cpy #3
        bcs +
        ldx cfspd
        lda spaspd, x
        ldx #1
        bne ++
+       lda UPV + 11
        inx
        cpy #4                  ; Zimodem
        beq +++
        inx                     ; UP9600, Normal Modem
        cmp #4
        bcc +++
        inx
+++     tay
        lda spuspd, y
++      sta spl
        jsr spcn
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #<t_comma
        sta dp
        lda #>t_comma
        sta dp + 1
        jsr prints
        inc pcolm
        inc pcolm
        ldx spl
        lda spblo, x
        sta num
        lda spbhi, x
        sta num + 1
        lda #0
        sta num + 2
        jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        ldx #5
spcn    lda spnlo, x
        sta dp
        lda spnhi, x
        sta dp + 1
        jmp prints
spaspd  !byte 6, 6, 5, 4, 2, 1, 0
spuspd  !byte 4, 2, 1, 0, 2, 1, 0, 3, 4, 5, 6, 7
spblo   !byte <300, <1200, <2400, <4800, <9600, <19200, <38400, <57600
spbhi   !byte >300, >1200, >2400, >4800, >9600, >19200, >38400, >57600
spnlo   !byte <t_spnet, <t_spsl, <t_spzi, <t_spup, <t_spnm, <t_spbd
spnhi   !byte >t_spnet, >t_spsl, >t_spzi, >t_spup, >t_spnm, >t_spbd

; spbytes: rxcount (X 0) or txcount (3): "44,277 bytes"
spbytes ldy #0
-       lda rxcount, x
        sta num, y
        inx
        iny
        cpy #3
        bne -
        jsr numstr
        ldy #$ff
-       iny
        lda numtxt, y
        bne -
        sty spl                 ; digits left
        ldx #0
        ldy #0
-       lda numtxt, y
        beq ++
        sta tbuf, x
        inx
        iny
        dec spl
        beq -
        lda spl
        cmp #3
        beq +
        cmp #6
        bne -
+       lda #','
        sta tbuf, x
        inx
        bne -
++      tay
-       lda t_spby, y
        sta tbuf, x
        beq +
        inx
        iny
        bne -
+       jmp tbprint

; spnote: the board's notes, 25 a line, rows 13 to 15, broken at spaces
spnote  +put 13, 3, LGREY, t_spnotes
        lda BXNOTE
        bne +
        lda #DGREY
        sta pcl
        lda #3
        sta pcolm
        jsr prints
        +put 13, SPV, DGREY, t_spnone
        rts
+       ldx #0
-       stx spi                 ; this line's start
        lda #0
        sta spl
        ldy #0                  ; its end: the last space that fits
--      lda BXNOTE, x
        beq +
        cmp #' '
        bne ++
        sty spl
++      inx
        iny
        cpy #26
        bne --
        lda spl
        bne ++
        lda #25                 ; (one long word)
        bne ++
+       tya
++      sta spl
        lda #SPV
        sta pcolm
        lda #WHITE
        sta pcl
        ldx spi
--      lda spl
        beq +
        lda BXNOTE, x
        jsr spputc
        inx
        dec spl
        bpl --
+       lda BXNOTE, x
        beq +
        cmp #' '
        bne ++
        inx
++      inc prow
        lda prow
        cmp #16
        bne -
+       rts

; spfield: number X of what can be picked, lit if it's the one
spfield jsr spfl1
        jmp shend
spfl1   stx spx
        lda #LGREY              ; its label's color
        ldy spok, x
        bne +
        lda #DGREY
+       cpx spfld
        bne +
        lda #WHITE
+       sta pcl
        lda sprow, x
        sta prow
        jsr spshb
        lda #3
        sta pcolm
        cpx #1
        bcs *+5
        jmp spf0
        bne *+5
        jmp spf1
        txa                     ; Hotkey 1-4
        clc
        adc #'0' - 1
        sta t_sphkn
        lda #<t_sphk
        sta dp
        lda #>t_sphk
        sta dp + 1
        jsr prints
        lda #SPV - 1
        sta pcolm
        ldx spx
        cpx spfld
        php
        bne +
        lda #CYAN
        sta pcl
        +rev $80
+       lda #' '
        ora prev
        ldx #18
        jsr fillrow
        lda #SPV
        sta pcolm
        lda spx
        sec
        sbc #2
        asl
        asl
        asl
        asl
        adc #<BXKEYS
        sta dp
        lda #>BXKEYS
        adc #0
        sta dp + 1
        ldy #0
        lda (dp), y
        bne +
        lda #<t_spunset
        sta dp
        lda #>t_spunset
        sta dp + 1
+       jsr prints
        +rev 0
        plp
        lda #32
        sta pcolm
        ldx spx
        lda #DGREY
        ldy spok, x
        beq +
        lda #CYAN
+       sta pcl
        txa
        asl
        adc #'1' - 4
        sta t_spctn
        lda #<t_spctl
        sta dp
        lda #>t_spctl
        sta dp + 1
        jmp prints
spf0    lda #<t_spcap           ; Capture [ ]
        sta dp
        lda #>t_spcap
        sta dp + 1
        jsr prints
        lda #SPV
        sta pcolm
        ldx #MGREY
        ldy #0
        lda spfld
        bne +
        ldx #CYAN
        ldy #$80
+       lda spok
        bne +
        ldx #DGREY
+       stx pcl
        sty prev
        lda #$1b
        ora prev
        jsr putc
        lda pcl
        pha
        lda #32
        ldx capt
        beq +
        lda #$7a
        ldx prev
        bne +
        ldx #LGREEN
        stx pcl
+       ora prev
        jsr putc
        pla
        sta pcl
        lda #$1d
        ora prev
        jsr putc
        +rev 0
        rts
spf1    lda #SPV                ; [Save Whole Call]
        sta pcolm
        ldx #LGREY
        lda spfld
        cmp #1
        bne +
        ldx #CYAN
+       stx pcl
        +rev $80
        lda #<t_spsave
        sta dp
        lda #>t_spsave
        sta dp + 1
        jsr prints
        +rev 0
        rts

spshb   tax
        jsr shbeg
        ldx spx
        rts

sphint  ldx spfld
        cpx #2
        bcc +
        txa
        adc #'0' - 2            ; (C set)
        sta t_sph2n
        ldx #2
+       lda sphlo, x
        ldy sphhi, x
        ldx #21
        jmp hint
sphlo   !byte <t_sph0, <t_sph1, <t_sph2
sphhi   !byte >t_sph0, >t_sph1, >t_sph2

sprow   !byte 9, 11, 16, 17, 18, 19
spok    !fill 6, 0
spfld   !byte 0
spmon   !byte 0
spsec   !byte 0
splong  !byte 0
spi     !byte 0
spl     !byte 0
spx     !byte 0

splblo  !byte <t_spscr, <t_spcon, <t_sprcv, <t_spsnt
splbhi  !byte >t_spscr, >t_spcon, >t_sprcv, >t_spsnt
t_spscr !raw "Screen", 0
t_spcon !raw "Connection", 0
t_sprcv !raw "Received", 0
t_spsnt !raw "Sent", 0
t_sess  !raw "Session", 0
t_spaddr !raw "Address", 0
t_spport !raw "Port", 0
t_spnotes !raw "Notes", 0
t_spnone !raw "(none)", 0
t_spcap !raw "Capture", 0
t_spsave !raw " Save Whole Call ", 0
t_sphk  !raw "Hotkey "
t_sphkn !raw "1", 0
t_spctl !raw "CTRL F"
t_spctn !raw "1", 0
t_spunset !raw "(not set)", 0
t_spon  !raw "Online: ", 0
t_spoff !raw "Offline: ", 0
t_spby  !raw " bytes", 0
t_spnet !raw "Network", 0
t_spsl  !raw "SwiftLink", 0
t_spzi  !raw "Zimodem", 0
t_spup  !raw "UP9600", 0
t_spnm  !raw "Normal Modem", 0
t_spbd  !raw " Baud", 0
t_sph0  !raw "Keeps what comes in from now on.", 0
t_sph1  !raw "Saves this call, from the start.", 0
t_sph2  !raw "RETURN or "
t_sph2n !raw "1 sends it.", 0
t_spnocap !raw "Couldn't Open capture.ans", 0
k_sp    !raw 1, "1Term", 0, 31, "7Help", 0, $81, "2List", 0, 0
k_spon  !raw 11, "3Files", 0, $8b, "4Hang Up", 0, 0
k_spoff !raw $8b, "4Redial", 0, 0
k_spnof !raw $4b, "3Files", 0, 0
