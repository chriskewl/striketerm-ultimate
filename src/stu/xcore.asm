; StrikeTerm Ultimate - file transfers: the core (part 0 of stu.xfr)
; by Chris Kewl
;
; Runs at $a000 (XCORE), called from the session page's F7 (xfer). The
; transfer page, the file picker, the progress and done pages; the line
; (lget / lput, telnet's 255s and CR NULs when the board speaks telnet);
; the files (fopenw / fput / fclosew, fopenr / fget); CRC-16. The protocol
; parts (at $8000) use these.

        * = XCORE
        jmp xmain
        !word end_of_program    ; (this build's: the parts must match)

LINEBUF = $9c00                 ; the line's bytes as read (1K: ANSI's papers,
                                ; kept in the REU meanwhile)

; ------------------------------------------------------------------ start
xmain   tsx
        stx xsp
        jsr crcinit
        lda #0
        sta npick
        sta tnst
        sta lastcr
        sta xlpos
        sta llen
        lda xlast               ; (the last direction and protocol)
        and #$7f
        sta xproto
        lda xlast
        rol
        rol
        and #1
        sta xdir
        jsr fdefault
        lda #<t_dname
        ldy #>t_dname
        jsr setname
        jsr gnuse               ; (or the name seen on the board's screen)
        ldx xauto               ; Auto-Start: the protocol, the direction
        beq xmgo
        lda #0
        sta xauto
        lda auproto - 1, x
        sta xproto
        lda audir - 1, x
        sta xdir
        lda autauto - 1, x
        sta tauto
xmgo    jmp tpage
; xauto's: 1 Zmodem down, 2 Zmodem up, 3 Kermit down, 4 Multi-Punter down
auproto !byte P_ZMOD, P_ZMOD, P_KERM, P_MULTI
audir   !byte 0, 1, 0, 0
autauto !byte 1, 2, 1, 1        ; 1: started, 2: the picker (an upload)
tauto   !byte 0

; gnuse: XNAME = the last file name the board showed (gwatch, stu.asm),
; if it was in the last 3 minutes (Xmodem and Punter send no name)
gnuse   lda gnok
        beq +
        lda $a1
        sec
        sbc gntime
        cmp #42                 ; ($a1: 4.3 s)
        bcs +
        lda #<gname
        ldy #>gname
        jmp setname
+       rts

; xexit: back to the session page (whatever the stack holds); what was
; read and not used (the board's text after a transfer) goes to the
; terminal: RXBUF, xrxn
xexit   bit mon                 ; a modem: told to wait (mnc: how), and what's
        bpl +                   ; on its way let in, as putting all back stops
        lda mnc + 1             ; the CPU for longer than a byte (the terminal's
        sta dp                  ; first look at the ring lets it go on)
        lda mnc + 2
        sta dp + 1
        ldy #0
        lda mnc - 1
        sta (dp), y
        ldx #4
        jsr lwait
+       ldy #0
        ldx xlpos
-       cpx llen
        bcs +
        cpy #240
        bcs +
        lda LINEBUF + 2, x
        sta RXBUF + 2, y
        inx
        iny
        bne -
+       sty xrxn
        lda xproto
        ldx xdir
        beq +
        ora #$80
+       sta xlast
        ldx xsp
        txs
        rts

; fdefault: FOLDER = the board's Save To, or downloads
fdefault
        lda sel
        jsr bmapr
        ldy #R_SAVE
        lda (dp), y
        bne +
        lda #<s_xdl
        sta dp
        lda #>s_xdl
        sta dp + 1
        ldy #0
+       ldx #0
-       lda (dp), y
        sta FOLDER, x
        beq +
        iny
        inx
        cpx #63
        bne -
        lda #0
        sta FOLDER, x
+       rts

; setname: XNAME = the text at A/Y
setname sta xp
        sty xp + 1
        ldy #0
-       lda (xp), y
        sta XNAME, y
        beq +
        iny
        bne -
+       rts

; ------------------------------------------------------------------ the transfer page
tpage   jsr cls
        jsr header
        lda #<t_xtitle
        sta dp
        lda #>t_xtitle
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #<bname
        sta dp
        lda #>bname
        sta dp + 1
        ldx #22
        lda #LBLUE
        jsr bar
        +fkey 23, 0, t_f1, t_xstart, 1   ; columns 0, 15, 32
        +fkey 23, 15, t_f3, t_xboard, 1
        +fkey 23, 32, t_f5, t_xfiles, 1
        +fkeyw 24, 0, t_crsr, t_fieldw, 1, 5
        +fkeyw 24, 15, t_return, t_xchg, 1, 7
        +fkey 24, 32, t_f8, t_xback, 1
        lda #0
        sta tfx
-       jsr tfield
        inc tfx
        lda tfx
        cmp #TFN
        bne -
        jsr thelp
        lda tauto               ; Auto-Start: straight on
        beq tkeys
        ldx #0
        stx tauto
        cmp #2
        beq tapick
        jmp tgo
tapick  lda #3                  ; (an upload: the File field's picker)
        sta tfld
        jsr tfall
        jsr picker
        jmp tpage
tkeys   jsr GETIN
        beq tkeys
        cmp #$11                ; CRSR down
        bne +
        lda tfld
        cmp #TFN - 1
        beq tkeys
        inc tfld
        bne tmoved
+       cmp #$91                ; CRSR up
        bne +
        lda tfld
        beq tkeys
        dec tfld
        jmp tmoved
+       cmp #$0d                ; RETURN: change (on Start: go)
        bne +
        lda tfld
        cmp #TFN - 1
        bne tret
        jmp xgo
tret    jmp tchange
+       cmp #$1d                ; CRSR right / left on Protocol: the next,
        bne +                   ; the one before
        lda tfld
        cmp #1
        bne tkeys
        jmp tpnext
+       cmp #$9d
        bne +
        lda tfld
        cmp #1
        bne tkeys
        jmp tpprev
+       cmp #$85                ; F1: start
        beq tgo
+       cmp #$86                ; F3: straight back to the board
        bne +
        inc xterm
        jmp xexit
+       cmp #$87                ; F5: the folder's files, to look at
        bne +
        jsr kbrowse
        jmp tpage
+       cmp #$8c                ; F8, <-: back to the session page
        beq ++
        cmp #$5f
        bne +
++      jmp xexit
+       jmp tkeys

tmoved  jsr tfall
        jmp tkeys

; tfall: every field again (the one on in white), and its help
tfall   lda #0
        sta tfx
-       jsr tfield
        inc tfx
        lda tfx
        cmp #TFN
        bne -
        jmp thelp

; tstart: F1: Start lit (yellow) first, so it shows it's going, then on
tgo     lda #TFN - 1
        sta tfld
        jsr tfall
        jmp xgo

tchange lda tfld
        bne +
        lda xdir                ; Direction
        eor #1
        sta xdir
        lda #0
        sta npick
        jmp tmoved
+       cmp #1
        bne +
tpnext  inc xproto              ; Protocol
        lda xproto
        cmp #8
        bcc tmoved
        lda #0
        sta xproto
        jmp tmoved
+       cmp #2
        bne +
        jsr kfolder             ; Folder: browsed for (the picker's Pick
        jmp tpage               ; Folder: F1 uses the one it's in)
+       lda xdir                ; File
        beq +
        jsr picker              ; upload: picked
        jmp tpage
+       jsr batch
        bcs +
        lda #9                  ; download, one file: its name
        ldx #<XNAME
        ldy #>XNAME
        jsr tedit
+       jmp tmoved

tpprev  dec xproto
        bpl +
        lda #7
        sta xproto
+       jmp tmoved

; batch: carry set when xproto sends names (Multi-Punter, Ymodem, Zmodem,
; Kermit)
batch   ldx xproto
        lda pbatch, x
        lsr
        rts
pbatch  !byte 0, 1, 0, 0, 0, 1, 1, 1

; tfield: field tfx, row 3 + 2 * tfx; Start (the last): a button on row 13
TFN     = 5                     ; Direction, Protocol, Folder, File, Start
tfield  lda tfx
        cmp #TFN - 1
        bne tfrow
        lda #13
        sta prow
        lda #15
        sta pcolm
        lda #WHITE
        ldx tfld
        cpx #TFN - 1
        bne +
        lda #YELLOW
+       sta pcl
        lda #<t_xbtn
        sta dp
        lda #>t_xbtn
        sta dp + 1
        +rev $80
        jsr prints
        +rev 0
        rts
tfrow   lda tfx
        asl
        clc
        adc #3
        sta prow
        lda #0                  ; (the row clear)
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        lda #2
        sta pcolm
        ldx tfx
        lda #MGREY
        cpx tfld
        bne +
        lda #WHITE
+       sta pcl
        lda tnamelo, x
        sta dp
        lda tnamehi, x
        sta dp + 1
        jsr prints
        lda #15
        sta pcolm
        ldx tfx
        lda #LGREY
        cpx tfld
        bne +
        lda #WHITE
+       sta pcl
        txa
        bne +
        lda #<t_xdown           ; Direction
        ldy #>t_xdown
        ldx xdir
        beq tfput
        lda #<t_xup
        ldy #>t_xup
        jmp tfput
+       cpx #1
        bne +
        ldx xproto              ; Protocol
        lda pnamelo, x
        ldy pnamehi, x
        jmp tfput
+       cpx #2
        beq tfolder
+       lda xdir                ; File
        bne tfup
        jsr batch
        bcc +
        lda #DGREY
        sta pcl
        lda #<t_xnamed
        ldy #>t_xnamed
        jmp tfput
+       lda #<XNAME
        ldy #>XNAME
        jmp tfput
tfup    lda npick
        bne +
        lda #<t_xnone
        ldy #>t_xnone
        jmp tfput
+       cmp #1
        bne +
        lda #<PICKS
        ldy #>PICKS
        jmp tfput
+       sta num                 ; "3 files marked"
        lda #0
        sta num + 1
        sta num + 2
        jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #<t_xmarked
        ldy #>t_xmarked
tfput   sta dp
        sty dp + 1
        jmp prints

; tfolder: FOLDER, its last 24 characters if longer
tfolder ldx #0
-       lda FOLDER, x
        beq +
        inx
        bne -
+       txa
        sec
        sbc #24
        bcs +
        lda #0
+       clc
        adc #<FOLDER
        sta dp
        lda #>FOLDER
        adc #0
        sta dp + 1
        jmp prints

; thelp: row 20, what the field does
thelp   jsr eclr
        lda #20
        sta prow
        lda #2
        sta pcolm
        lda #LGREY
        sta pcl
        lda tfld
        cmp #TFN - 1
        bne thnot
        lda #<t_hstart
        ldy #>t_hstart
        jmp tfput
thnot   cmp #1
        bne +
        ldx xproto              ; each protocol's line
        lda phelplo, x
        ldy phelphi, x
        jmp tfput
+       cmp #3
        bne ++
        lda xdir
        beq +
        lda #<t_hpick
        ldy #>t_hpick
        jmp tfput
+       jsr batch
        bcs thnamed
        lda #<t_xhname          ; (and how a name goes, row 21)
        ldy #>t_xhname
        jsr tfput
        inc prow
        lda #<t_xhnm2
        ldy #>t_xhnm2
        jmp tfput
thnamed
        lda #<t_hnamed
        ldy #>t_hnamed
        jmp tfput
++      tax
        lda thelplo, x
        ldy thelphi, x
        jmp tfput

; tedit: type into the text at X/Y (63 at most), on field A's row, from
; column 15; RETURN keeps it, <- or F8 puts it back as it was
tedit   stx xp
        sty xp + 1
        lda tfld                ; (the field's own row)
        asl
        clc
        adc #3
        sta prow
        ldy #63                 ; a copy, for <-
-       lda (xp), y
        sta XTEMP, y
        dey
        bpl -
        ldy #0
-       lda (xp), y
        beq +
        iny
        bne -
+       sty tlen
tedraw  lda #15
        sta pcolm
        lda #32
        ldx #24
        jsr fillrow
        lda #15
        sta pcolm
        lda #WHITE
        sta pcl
        lda tlen                ; the end of it, 23 characters at most
        sec
        sbc #23
        bcs +
        lda #0
+       clc
        adc xp
        sta dp
        lda xp + 1
        adc #0
        sta dp + 1
        jsr prints
        lda pcolm               ; the cursor
        clc
        adc plen
        sta pcolm
        lda #CYAN
        sta pcl
        lda #$a0
        jsr putc
-       jsr GETIN
        beq -
        cmp #$0d
        beq tedone
        cmp #$5f                ; <- / F8: as it was
        beq +
        cmp #$8c
        bne ++
+       ldy #63
-       lda XTEMP, y
        sta (xp), y
        dey
        bpl -
tedone  rts
++      cmp #$14                ; DEL
        bne +
        ldy tlen
        beq tedraw
        dey
        sty tlen
        lda #0
        sta (xp), y
        jmp tedraw
+       jsr xp2a
        bcs tedraw
        ldy tlen
        cpy #63
        bcs tedraw
        sta (xp), y
        iny
        sty tlen
        lda #0
        sta (xp), y
        jmp tedraw

; xp2a: a typed key to ASCII; carry set if it isn't a character
xp2a cmp #$41                ; a-z (unshifted, the menus' lower case)
        bcc ++
        cmp #$5b
        bcs +
        ora #$20
        clc
        rts
+       cmp #$c1                ; A-Z
        bcc +
        cmp #$db
        bcs +
        and #$7f
        clc
        rts
+       cmp #$5f
        beq +
        cmp #$60
        bcs +
        clc
        rts
+       sec
        rts
++      cmp #$20                ; below space: none (carry set)
        bcc +
        clc                     ; space to @: as they are
        rts
+       sec
        rts

; ------------------------------------------------------------------ start
xgo  lda xdir
        beq +
        lda npick               ; upload: something picked
        bne ++
        jsr eclr
        +put 20, 2, YELLOW, t_xpickf
        jmp tkeys
+       jsr batch               ; download: a name, unless the board names
        bcs ++                  ; them
        lda XNAME
        bne ++
        jsr eclr
        +put 20, 2, YELLOW, t_xnamef
        jmp tkeys
++      jsr xrun
        jmp tpage

; xrun: the transfer: the folder, the protocol part, the progress page,
; then the done page
xrun    jsr fcd
        bcc +
        jsr eclr
        +put 20, 2, YELLOW, t_xfold
        jsr waitk
        rts
+       ldx #63                 ; (the name as it is: a file gets another when
-       lda XNAME, x            ; it's there already, and the next try would
        sta kfsave, x           ; start from that one)
        dex
        bpl -
        ldx xproto
        lda ppart, x
        jsr xpart               ; (resident: the part to $8000)
        lda #0
        sta nres
        sta nbad
        sta nfiles
        sta xabort
        sta tot
        sta tot + 1
        sta tot + 2
        lda $a2
        sta tstart0
        lda $a1
        sta tstart0 + 1
        jsr ppage
        lda xdir
        bne +
        jsr PRECV
        jmp ++
+       jsr PSEND
++      php
        jsr lflush
        plp
        bcs xrdone              ; After Transfer: Back to Board: a good
        lda nbad                ; one (none failed) goes straight back
        bne xrdone
        lda nres
        beq xrdone
        lda cfaft
        bne xrdone
        inc xterm
        jmp xexit
xrdone  jsr dpage
        ldx #63
-       lda kfsave, x
        sta XNAME, x
        dex
        bpl -
waitk   jsr GETIN
        cmp #$8c
        beq +
        cmp #$5f
        beq +
        cmp #$0d
        bne waitk
+       rts
ppart   !byte 0, 0, 1, 1, 1, 1, 2, 3

; ------------------------------------------------------------------ the progress page
; ppage: the labels; pfile starts each file's numbers
ppage   lda $a2                 ; Time counts from here till a file
        sta fstart              ; begins (then from the file's start)
        lda $a1
        sta fstart + 1
        jsr cls
        jsr header
        jsr ptitle
        ldx #1
        lda #WHITE
        jsr bar
        jsr pbarstate
        +fkeyw 24, 0, t_xstopk, t_xcancel, 1, 9
        ldx #0
-       lda plrow, x
        sta prow
        lda #2
        sta pcolm
        lda #MGREY
        sta pcl
        lda pllo, x
        sta dp
        lda plhi, x
        sta dp + 1
        txa
        pha
        jsr prints
        pla
        tax
        inx
        cpx #8
        bne -
        rts
plrow   !byte 4, 5, 7, 11, 12, 13, 14, 16
pllo    !byte <t_lfile, <t_lsize, <t_ldone, <t_lblk, <t_lerr, <t_lspd, <t_ltime, <t_xfiles
plhi    !byte >t_lfile, >t_lsize, >t_ldone, >t_lblk, >t_lerr, >t_lspd, >t_ltime, >t_xfiles

; ptitle: dp = "Download: Zmodem" (in XTEMP)
ptitle  ldx #0
        lda xdir
        bne +
        ldy #0
-       lda t_pdown, y
        beq ++
        sta XTEMP, x
        inx
        iny
        bne -
+       ldy #0
-       lda t_pup, y
        beq ++
        sta XTEMP, x
        inx
        iny
        bne -
++      lda xproto
        tay
        lda pnamelo, y
        sta xp
        lda pnamehi, y
        sta xp + 1
        ldy #0
-       lda (xp), y
        sta XTEMP, x
        beq +
        inx
        iny
        bne -
+       lda #<XTEMP
        sta dp
        lda #>XTEMP
        sta dp + 1
        rts

pbarstate
        lda #<t_xrecv
        ldy #>t_xrecv
        ldx xdir
        beq +
        lda #<t_xsend
        ldy #>t_xsend
+       sta dp
        sty dp + 1
        ldx #22
        lda #YELLOW
        jmp bar

; pfile: a new file: XNAME, fsize (0: not known)
pfile   inc nfiles
        lda #0
        sta done
        sta done + 1
        sta done + 2
        sta blocks
        sta blocks + 1
        sta errs
        sta errs + 1
        lda $a2
        sta fstart
        lda $a1
        sta fstart + 1
        lda #4
        jsr pclr
        +put 4, 13, WHITE, XNAME
        lda #5
        jsr pclr
        lda fsize
        ora fsize + 1
        ora fsize + 2
        beq +
        jsr fsznum
        jsr printc
        jsr pbytes
+       lda #$ff                ; draw now
        sta plast
        jmp pnums

; padd: done += A (and the progress page now and then)
padd    clc
        adc done
        sta done
        bcc +
        inc done + 1
        bne +
        inc done + 2
+       jmp ptick

; pblk / perr: one more block / error
pblk    inc blocks
        bne ptick
        inc blocks + 1
        jmp ptick
perr    inc errs
        bne +
        inc errs + 1
+       lda #$ff
        sta plast

; ptick: the numbers again, a quarter second apart at most
ptick   lda $a2
        sec
        sbc plast
        cmp #15
        bcs pnums
        rts
pnums   lda $a2
        sta plast
        lda done                ; Done
        sta num
        lda done + 1
        sta num + 1
        lda done + 2
        sta num + 2
        lda #7
        jsr pclr
        jsr printc
        jsr pbytes
        lda fsize               ; with the size: the percent and the bar
        ora fsize + 1
        ora fsize + 2
        bne +
        jmp pnblk
+       jsr percent
        sta pct
        lda #','
        jsr pch
        lda #' '
        jsr pch
        lda pct
        jsr num8
        jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #'%'
        jsr pch
        lda #9                  ; the bar: 36 cells
        sta prow
        lda #2
        sta pcolm
        lda pct                 ; cells = pct * 9 / 25
        sta xt
        lda #0
        sta xt + 1
        ldx #3                  ; * 8
-       asl xt
        rol xt + 1
        dex
        bne -
        lda xt
        clc
        adc pct
        sta xt
        bcc +
        inc xt + 1
+       lda #0
        sta pcells
-       lda xt                  ; / 25
        sec
        sbc #25
        tax
        lda xt + 1
        sbc #0
        bcc +
        sta xt + 1
        stx xt
        inc pcells
        jmp -
+       ldx #0
-       lda #$a0
        ldy #LGREEN
        cpx pcells
        bcc +
        lda #G_CHECK
        ldy #DGREY
+       sty pcl
        stx pcx
        jsr putc
        ldx pcx
        inx
        cpx #36
        bne -
pnblk   lda blocks              ; Blocks
        sta num
        lda blocks + 1
        sta num + 1
        lda #0
        sta num + 2
        lda #11
        jsr pclr
        jsr printc
        lda errs                ; Errors
        sta num
        lda errs + 1
        sta num + 1
        lda #0
        sta num + 2
        lda #12
        jsr pclr
        lda #LGREY
        ldx errs
        beq +
        lda #YELLOW
+       sta pcl
        jsr printc
        jsr psecs               ; Speed: done / seconds
        lda #13
        jsr pclr
        lda xsecs
        ora xsecs + 1
        beq +
        lda done
        sta dv
        lda done + 1
        sta dv + 1
        lda done + 2
        sta dv + 2
        lda xsecs
        ldy xsecs + 1
        jsr xdiv
        lda dv
        sta num
        sta speed
        lda dv + 1
        sta num + 1
        sta speed + 1
        lda dv + 2
        sta num + 2
        jsr printc
        lda #<t_bps
        ldy #>t_bps
        jsr pstr
+       lda #14                 ; Time, and what's left
        jsr pclr
        lda xsecs
        ldy xsecs + 1
        jsr pmmss
        lda fsize
        ora fsize + 1
        ora fsize + 2
        beq +
        lda speed
        ora speed + 1
        beq +
        lda fsize               ; left = (size - done) / speed
        sec
        sbc done
        sta dv
        lda fsize + 1
        sbc done + 1
        sta dv + 1
        lda fsize + 2
        sbc done + 2
        sta dv + 2
        bcc +
        lda speed
        ldy speed + 1
        jsr xdiv
        lda #<t_xabout
        ldy #>t_xabout
        jsr pstr
        lda dv
        ldy dv + 1
        jsr pmmss
        lda #<t_left
        ldy #>t_left
        jsr pstr
+       lda #16                 ; Files: n (of m)
        jsr pclr
        lda nfiles
        jsr num8
        jsr printc
        lda xdir
        beq +
        lda #<t_xof
        ldy #>t_xof
        jsr pstr
        lda npick
        jsr num8
        jsr printc
+       rts

; pclr: row A from column 13 cleared, there, light grey
pclr    sta prow
        lda #13
        sta pcolm
        lda #32
        ldx #27
        jsr fillrow
        lda #13
        sta pcolm
        lda #LGREY
        sta pcl
        rts
pch     jsr asc2scr
        jmp putc
pstr    sta dp
        sty dp + 1
        jsr prints
        lda pcolm
        clc
        adc plen
        sta pcolm
        rts
pbytes  lda #<t_bytes
        ldy #>t_bytes
        jmp pstr

; psecs: xsecs = the seconds since this file began
psecs   lda $a2
        sec
        sbc fstart
        sta dv
        lda $a1
        sbc fstart + 1
        sta dv + 1
        lda #0
        sta dv + 2
        ldx $02a6
        lda sfps, x
        ldy #0
        jsr xdiv
        lda dv
        sta xsecs
        lda dv + 1
        sta xsecs + 1
        rts

; pmmss: A/Y seconds as m:ss
pmmss   sta dv
        sty dv + 1
        lda #0
        sta dv + 2
        lda #60
        ldy #0
        jsr xdiv               ; dv = minutes, rem = seconds
        lda dv
        sta num
        lda dv + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #':'
        jsr pch
        lda rem
        cmp #10
        bcs +
        pha
        lda #'0'
        jsr pch
        pla
+       sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        rts

; percent: A = done * 100 / fsize (100 at most)
percent lda fsize               ; q = fsize / 100 (at least 1)
        sta dv
        lda fsize + 1
        sta dv + 1
        lda fsize + 2
        sta dv + 2
        lda #100
        ldy #0
        jsr xdiv
        lda dv
        ora dv + 1
        bne +
        lda #1
        sta dv
+       lda dv
        sta xt
        lda dv + 1
        sta xt + 1
        lda done
        sta dv
        lda done + 1
        sta dv + 1
        lda done + 2
        sta dv + 2
        lda xt
        ldy xt + 1
        jsr xdiv
        lda dv + 1
        ora dv + 2
        bne +
        lda dv
        cmp #101
        bcc ++
+       lda #100
++      rts

; xdiv: dv (24 bits) /= A/Y (16 bits); rem = the remainder
xdiv   sta dsr
        sty dsr + 1
        lda #0
        sta rem
        sta rem + 1
        ldx #24
-       asl dv
        rol dv + 1
        rol dv + 2
        rol rem
        rol rem + 1
        lda rem
        sec
        sbc dsr
        tay
        lda rem + 1
        sbc dsr + 1
        bcc +
        sta rem + 1
        sty rem
        inc dv
+       dex
        bne -
        rts

; printc: num with commas, at prow/pcolm (pcolm moves past it)
printc  jsr numstr              ; numtxt: the digits
        ldx #0
-       lda numtxt, x
        beq +
        inx
        bne -
+       stx nlen
        ldx #0
        ldy #0
pcloop  lda numtxt, x
        beq pcend
        sta XTEMP + 64, y
        iny
        inx
        stx fx
        lda nlen                ; a comma when 3, 6.. digits are left
        sec
        sbc fx
        beq pcloop
-       cmp #3
        bcc pcloop
        beq +
        sbc #3
        jmp -
+       lda #','
        sta XTEMP + 64, y
        iny
        jmp pcloop
pcend   sta XTEMP + 64, y
        lda #<(XTEMP + 64)
        ldy #>(XTEMP + 64)
        jmp pstr
nlen    !byte 0

; printcw: nlen = num's width with commas (num kept)
printcw lda num
        pha
        lda num + 1
        pha
        lda num + 2
        pha
        jsr numstr
        pla
        sta num + 2
        pla
        sta num + 1
        pla
        sta num
        ldx #0
-       lda numtxt, x
        beq +
        inx
        bne -
+       stx nlen
        dex                     ; + (digits - 1) / 3 commas
        txa
        ldx #0
-       cmp #3
        bcc +
        sbc #3
        inx
        bne -
+       txa
        clc
        adc nlen
        sta nlen
        rts

; num8: num = A
num8    sta num
        lda #0
        sta num + 1
        sta num + 2
        rts

; fsznum: num = fsize
fsznum  lda fsize
        sta num
        lda fsize + 1
        sta num + 1
        lda fsize + 2
        sta num + 2
        rts

; presult: carry clear: this file OK, set: failed; to the done page's list
presult php
        lda #0
        rol
        sta xt                  ; 1: failed
        beq +
        inc nbad
        lda xdir                ; a download that failed: its file goes, as
        bne +                   ; there's no resuming it (fopenw made it, so
                                ; it's no one else's)
        lda #$09                ; DELETE_FILE
        jsr xfcmd
+
        lda done                ; the total
        clc
        adc tot
        sta tot
        lda done + 1
        adc tot + 1
        sta tot + 1
        lda done + 2
        adc tot + 2
        sta tot + 2
        lda nres
        cmp #NRES
        bcs ++
        asl                     ; RESULTS + nres * 32
        asl
        asl
        asl
        asl
        tax
        ldy #0
-       lda XNAME, y
        beq +
        sta RESULTS, x
        inx
        iny
        cpy #25
        bne -
+       lda #0
        sta RESULTS, x
        lda nres
        asl
        asl
        asl
        asl
        asl
        tax
        lda done
        sta RESULTS + 26, x
        lda done + 1
        sta RESULTS + 27, x
        lda done + 2
        sta RESULTS + 28, x
        lda xt
        sta RESULTS + 29, x
        inc nres
++      plp
        rts

; ------------------------------------------------------------------ the done page
; dpage: carry from the protocol (set: failed)
dpage   bcc dpg0                ; cancelled only after every file came
        ldx xabort              ; through (the goodbye cut short): done
        dex
        bne dpgf
        lda nbad
        bne dpgf
        lda nres
        bne dpg0 - 1            ; (the clc below)
dpgf    sec
        !byte $24               ; (bit zp: skips the clc)
        clc
dpg0    php
        ldx #3                  ; the progress page's rows 3-21, cleared
        jsr clr5
        ldx #8
        jsr clr5
        ldx #13
        jsr clr5
        ldx #18
        jsr clr5
        lda #24
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        lda #3
        sta prow
        lda #2
        sta pcolm
        lda #WHITE
        sta pcl
        plp
        bcc +
        lda xabort              ; cancelled, the line gone, or failed
        tax
        lda dfaillo, x
        ldy dfailhi, x
        jsr pstr
        lda #<t_xfail
        ldy #>t_xfail
        ldx #LRED
        jmp ++
+       lda #<t_dok             ; "Done: 3 files, 78,982 bytes in 0:19."
        ldy #>t_dok
        jsr pstr
        lda nres
        jsr num8
        jsr printc
        lda #<t_dfiles
        ldy #>t_dfiles
        jsr pstr
        lda tot
        sta num
        lda tot + 1
        sta num + 1
        lda tot + 2
        sta num + 2
        jsr printc
        lda #<t_din
        ldy #>t_din
        jsr pstr
        lda $a2
        sec
        sbc tstart0
        sta dv
        lda $a1
        sbc tstart0 + 1
        sta dv + 1
        lda #0
        sta dv + 2
        ldx $02a6
        lda sfps, x
        ldy #0
        jsr xdiv
        lda dv
        ldy dv + 1
        jsr pmmss
        lda #'.'
        jsr pch
        lda #<t_ldone
        ldy #>t_ldone
        ldx #LGREEN
++      sta dp
        sty dp + 1
        txa
        ldx #22
        jsr bar
        +fkey 24, 33, t_f8, t_xback, 1
        lda #0                  ; the files
        sta dx
-       lda dx
        cmp nres
        bcs +++
        clc
        adc #5
        sta prow
        lda #2
        sta pcolm
        lda #LGREY
        sta pcl
        lda dx
        asl
        asl
        asl
        asl
        asl
        tax
        clc
        adc #<RESULTS
        sta dp
        lda #>RESULTS
        sta dp + 1
        lda RESULTS + 26, x
        sta num
        lda RESULTS + 27, x
        sta num + 1
        lda RESULTS + 28, x
        sta num + 2
        lda RESULTS + 29, x
        sta xt
        jsr prints
        jsr printcw             ; the size, right-aligned to column 27
        lda #27
        sec
        sbc nlen
        sta pcolm
        jsr printc
        lda #29
        sta pcolm
        lda #<t_ok
        ldy #>t_ok
        ldx #LGREEN
        lda xt
        beq +
        lda #<t_xfailed
        ldy #>t_xfailed
        ldx #LRED
        jmp ++
+       lda #<t_ok
        ldy #>t_ok
++      stx pcl
        jsr pstr
        inc dx
        jmp -
+++     lda nres                ; under the files: where downloads went,
        clc                     ; then the errors (bad blocks, sent again)
        adc #6
        sta prow
        lda #MGREY
        sta pcl
        lda xdir
        bne +
        lda nres                ; (all of them failed: nothing's there)
        cmp nbad
        beq +
        lda #2
        sta pcolm
        lda #<t_dsaved
        ldy #>t_dsaved
        jsr pstr
        lda #<FOLDER
        ldy #>FOLDER
        jsr pstr
        lda #'.'
        jsr pch
        inc prow
+       lda #2
        sta pcolm
        lda #<t_derr
        ldy #>t_derr
        jsr pstr
        lda errs
        sta num
        lda errs + 1
        sta num + 1
        lda #0
        sta num + 2
        jmp printc
dx      !byte 0

; clr5: rows X to X + 4 cleared
clr5    stx prow
        lda #0
        sta pcolm
        lda #32
        ldx #200
        jmp fillrow

; ------------------------------------------------------------------ the file picker
; picker: the folder's files; RETURN picks one, * marks (batch), F1 sends,
; F8 back
; kbrowse: F5 Files: the same list, only to look (folders open); FOLDER
; as it was after
kbrowse lda #1
        !byte $2c
; kfolder: the Folder field's Browse: the same list, folders open, F1 uses
; the one it's in (FOLDER: its path); F8: FOLDER as it was
kfolder lda #2
        sta kview
        ldx #63
-       lda FOLDER, x
        sta kfsave, x
        dex
        bpl -
        lda #0
        sta kuse
        jsr kpick0
        lda #0
        sta kview
        lda kuse                ; (Pick Folder's F1: FOLDER stays: here)
        bne +
        ldx #63
-       lda kfsave, x
        sta FOLDER, x
        dex
        bpl -
+       rts
kuse    !byte 0

picker  lda #0
        sta kview
kpick0  lda #0
        sta ktop
        sta kcur
        jsr fcd
        bcc kfill
        jsr cdhome
kfill   jsr klist
kdraw   jsr cls
        jsr header
        lda kview
        bne *+5
        jmp kdpick
        cmp #2
        bne *+5
        jmp kdfold
        lda #<t_xfiles          ; "Files": only to look
        sta dp
        lda #>t_xfiles
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +fkeyw 24, 0, t_return, t_kopen, 1, 7
        +fkey 24, 32, t_f8, t_xback, 1
        +put 20, 2, LGREY, t_kvhelp
        jmp kredraw
kdfold  lda #<t_kpfold          ; "Pick Folder": F1 uses the one it's in
        sta dp
        lda #>t_kpfold
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +fkeyw 23, 0, t_return, t_kopen, 1, 7
        +fkey 24, 0, t_f1, t_kuse, 1
        +fkey 24, 32, t_f8, t_xback, 1
        +put 20, 2, LGREY, t_kvhelp
        jmp kredraw
kdpick  lda #<t_kpick           ; "Pick Files"
        sta dp
        lda #>t_kpick
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +fkeyw 23, 0, t_return, t_kpk, 1, 7
        +fkey 23, 15, t_star, t_kmark, 1
        +fkey 24, 0, t_f1, t_ksend, 1
        +fkey 24, 32, t_f8, t_xback, 1
        +put 20, 2, LGREY, t_khelp
kredraw jsr krows
        jsr kbar
kkeys   jsr GETIN
        beq kkeys
        cmp #$11
        bne +
        lda kcur
        clc
        adc #1
        cmp kn
        bcs kkeys
        sta kcur
        jmp kscroll
+       cmp #$91
        bne +
        lda kcur
        beq kkeys
        dec kcur
        jmp kscroll
+       cmp #$0d
        bne +
        jmp kret
+       ldx kview               ; (looking only: no marks, no send;
        beq kkpick              ; Pick Folder: F1 uses this one)
        cpx #2
        bne kknot
        cmp #$85
        bne kknot
        inc kuse
        rts
kkpick
        cmp #'*'
        beq +
        cmp #' '                ; (SPACE marks too)
        bne ++
+       jmp kstar
++      cmp #$85
        bne kknot
        jmp ksend
kknot
+       cmp #$8c
        beq +
        cmp #$5f
        bne kkeys
+       rts

kscroll lda kcur                ; 16 rows: 3-18
        cmp ktop
        bcs +
        sta ktop
+       lda kcur
        sec
        sbc ktop
        cmp #16
        bcc +
        lda kcur
        sec
        sbc #15
        sta ktop
+       jmp kredraw

; krows: the visible names
krows   lda #0
        sta krow
-       lda krow
        clc
        adc #3
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        lda krow
        clc
        adc ktop
        cmp kn
        bcs +
        jsr kentry              ; xp = the entry
        jsr kshow
+       inc krow
        lda krow
        cmp #16
        bne -
        rts

; kshow: entry xp on prow (krow + ktop is kcur: white)
kshow   lda krow
        clc
        adc ktop
        cmp kcur
        php
        ldy #0
        lda (xp), y
        bpl +
        lda #1                  ; marked: a yellow > (the C64's way)
        sta pcolm
        lda #YELLOW
        sta pcl
        lda #'>'
        jsr putc
+       ldy #0
        lda (xp), y
        and #$10
        sta kisdir
        lda #LGREY
        ldx kisdir
        beq +
        lda #LBLUE
+       plp
        bne +
        lda #WHITE
+       sta pcl
        lda #3
        sta pcolm
        lda xp
        clc
        adc #4
        sta dp
        lda xp + 1
        adc #0
        sta dp + 1
        jsr prints
        lda kisdir
        beq +
        lda pcolm
        clc
        adc plen
        sta pcolm
        ldy #4                  ; (not "..")
        lda (xp), y
        cmp #'.'
        beq ++
        lda #'/'
        jmp pch
+       ldy #1                  ; a file: its size, right-aligned to 38
        lda (xp), y
        sta num
        iny
        lda (xp), y
        sta num + 1
        iny
        lda (xp), y
        sta num + 2
        jsr printcw
        lda #39
        sec
        sbc nlen
        sta pcolm
        jmp printc
++      rts

; kentry: xp = entry A
kentry  sta xt                  ; * 33
        lda #0
        sta xt + 1
        sta xp + 1
        lda xt
        asl
        rol xp + 1
        asl
        rol xp + 1
        asl
        rol xp + 1
        asl
        rol xp + 1
        asl
        rol xp + 1
        clc
        adc xt
        sta xp
        lda xp + 1
        adc #>DIRBUF
        sta xp + 1
        rts

; kbar: "3 Marked, 78,982 bytes", or the folder
kbar    lda kview
        beq kbmark
        ldx #0                  ; looking: the folder, its last 32
-       lda FOLDER, x
        beq +
        inx
        bne -
+       txa
        sec
        sbc #32
        bcs +
        lda #0
+       clc
        adc #<FOLDER
        sta dp
        lda #>FOLDER
        adc #0
        sta dp + 1
        ldx #22
        lda #LBLUE
        jmp bar
kbmark  lda #0
        sta km
        sta kbytes
        sta kbytes + 1
        sta kbytes + 2
        sta kx
-       lda kx
        cmp kn
        bcs +
        jsr kentry
        ldy #0
        lda (xp), y
        bpl ++
        inc km
        ldy #1
        lda (xp), y
        clc
        adc kbytes
        sta kbytes
        iny
        lda (xp), y
        adc kbytes + 1
        sta kbytes + 1
        iny
        lda (xp), y
        adc kbytes + 2
        sta kbytes + 2
++      inc kx
        jmp -
+       lda km
        bne +
        lda #<t_knone           ; nothing marked
        sta dp
        lda #>t_knone
        sta dp + 1
        jmp ++
+       sta num                 ; into XTEMP: "3 Marked, 78,982 bytes"
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        ldx #0
        jsr kcpy
        ldy #0
-       lda t_kmk, y
        sta XTEMP, x
        beq +
        inx
        iny
        bne -
+       lda kbytes
        sta num
        lda kbytes + 1
        sta num + 1
        lda kbytes + 2
        sta num + 2
        jsr numstr
        jsr kcpy
        ldy #0
-       lda t_bytes, y
        sta XTEMP, x
        beq +
        inx
        iny
        bne -
+       lda #<XTEMP
        sta dp
        lda #>XTEMP
        sta dp + 1
++      ldx #22
        lda #LBLUE
        jmp bar
kcpy    ldy #0
-       lda numtxt, y
        beq +
        sta XTEMP, x
        inx
        iny
        bne -
+       rts

; kret: RETURN: into a folder, or this file picked (only it)
kret    lda kcur
        jsr kentry
        ldy #0
        lda (xp), y
        and #$10
        beq +
        lda xp                  ; a folder: there
        clc
        adc #4
        sta zs
        lda xp + 1
        adc #0
        sta zs + 1
        jsr cdstr
        jsr kpath
        lda #0
        sta kcur
        sta ktop
        jmp kfill
+       lda kview               ; (looking only: a file stays)
        beq +
        jmp kkeys
+       jsr kmarked             ; a file: the marked ones, if any,
        lda npick               ; else this one
        bne +
        lda kcur
        jsr kadd
+       rts

; kstar: * marks (batch) or picks (one file)
kstar   jsr batch
        bcc kret
        lda kcur
        jsr kentry
        ldy #0
        lda (xp), y
        and #$10
        bne +
        lda (xp), y
        eor #$80
        sta (xp), y
+       lda kcur                ; and on to the next
        clc
        adc #1
        cmp kn
        bcs +
        sta kcur
+       jmp kscroll

; ksend: F1: the marked ones (or this one), then the transfer
ksend   jsr kmarked
        lda npick
        bne +
        lda kcur
        jsr kentry
        ldy #0
        lda (xp), y
        and #$10
        bne ++
        lda kcur
        jsr kadd
+       pla                     ; (not back to tpage: straight on)
        pla
        jsr xrun
        jmp tpage
++      jmp kkeys

; kmarked: PICKS = the marked entries (npick of them)
kmarked lda #0
        sta npick
        sta kx
-       lda kx
        cmp kn
        bcs +
        jsr kentry
        ldy #0
        lda (xp), y
        bpl ++
        lda kx
        jsr kadd
++      inc kx
        jmp -
+       rts

; kadd: entry A to PICKS (8 at most)
kadd    jsr kentry
        lda npick
        cmp #NPICK
        bcs ++
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #4
-       lda (xp), y
        sta PICKS, x
        beq +
        inx
        iny
        cpy #33
        bne -
+       inc npick
++      rts

; kpath: FOLDER = where we are now (GET_PATH)
kpath   lda #<FOLDER
        sta zd
        lda #>FOLDER
        sta zd + 1
        jmp getpath

; klist: the folder into DIRBUF: "..", the folders, then the files (two
; passes); each file's size from FILE_STAT
klist   lda #0
        sta kn
        lda #$10                ; ".."
        sta DIRBUF
        lda #'.'
        sta DIRBUF + 4
        sta DIRBUF + 5
        lda #0
        sta DIRBUF + 6
        inc kn
        lda #$10
        jsr kpass
        lda #$00
        jsr kpass
        ldx #0                  ; the sizes
        stx kx
-       lda kx
        cmp kn
        bcs +
        jsr kentry
        ldy #0
        lda (xp), y
        and #$10
        bne ++
        jsr kstat
++      inc kx
        jmp -
+       rts

; kpass: READ_DIR, the entries whose folder bit ($10) is A
kpass   sta kwant
        lda #$13                ; OPEN_DIR
        jsr dos
        jsr dosok
        bcs kpdone
        lda #$14                ; READ_DIR: a packet a name
        jsr dos
        jsr ucmd
kpnext  lda #<XTEMP
        sta dp
        lda #>XTEMP
        sta dp + 1
        lda #0
        sta cnt
        sta cnt + 1
        jsr uread
        lda cnt
        cmp #2
        bcc kpack
        lda XTEMP
        and #$10
        cmp kwant
        bne kpack
        lda XTEMP + 1           ; (no . / .. / hidden)
        cmp #'.'
        beq kpack
        lda kn
        cmp #DIRMAX
        bcs kpack
        jsr kentry
        ldy #0
        lda XTEMP
        and #$10
        sta (xp), y
        ldy #4
        ldx #1
-       cpx cnt
        beq +
        cpy #32
        beq +
        lda XTEMP, x
        sta (xp), y
        inx
        iny
        bne -
+       lda #0
        sta (xp), y
        inc kn
kpack   jsr uack
        cmp #$30                ; more?
        bne kpdone
        jsr unext
        jmp kpnext
kpdone  rts

; kstat: entry xp's size (FILE_STAT)
kstat   lda #$08
        jsr dos
        lda xp
        clc
        adc #4
        sta zs
        lda xp + 1
        adc #0
        sta zs + 1
        jsr addstr
        lda #0                  ; (the name ended: see xuniq)
        jsr addch
        jsr udo
        jsr statcode
        bne +
        ldy #1
        lda RXBUF
        sta (xp), y
        iny
        lda RXBUF + 1
        sta (xp), y
        iny
        lda RXBUF + 2
        sta (xp), y
+       rts

; ------------------------------------------------------------------ the folder and files
; fcd: StrikeTerm's folder, then FOLDER (made if it isn't there); carry
; set if it can't be
fcd     jsr cdhome
        lda #<FOLDER
        sta zs
        lda #>FOLDER
        sta zs + 1
        lda FOLDER
        beq +
        jsr cdstr
        bcc +
        lda #$16                ; CREATE_DIR, then there
        jsr dos
        jsr addstr
        jsr dosok
        lda #<FOLDER
        sta zs
        lda #>FOLDER
        sta zs + 1
        jmp cdstr
+       clc
        rts

; fopenw: XNAME to write (new: see xuniq); carry set: no
fopenw  jsr xuniq
        lda #0
        sta wlen
        lda #$02
        jsr dos
        lda #$0a                ; write, create always
        jsr addch
xfnam   lda #<XNAME
        sta zs
        lda #>XNAME
        sta zs + 1
        jsr addstr
        jmp dosok

; xuniq: XNAME's name (before the last '.', the type) fits 16, and is
; new: a name already there gets 01..99 (file.prg, file01.prg;
; whatalongfilename.prg is whatalongfilenam.prg, then
; whatalongfilen01.prg; boardlist.ini.prg's name is boardlist.ini);
; 99 taken: the last replaced
xuniq   ldx #$ff
        stx xdot
        inx
-       lda XNAME, x            ; the last '.'
        beq +
        cmp #'.'
        bne ++
        stx xdot
++      inx
        bne -
+       lda xdot
        cmp #$ff
        bne +
        stx xdot                ; (none: the extension is empty)
+       ldx xdot                ; the extension (with its '.') kept
        ldy #0
-       lda XNAME, x
        sta xext, y
        beq +
        inx
        iny
        cpy #16
        bne -
        lda #0
        sta xext, y
+       lda #16                 ; the name: 16 (the extension is its type)
        sta xbmax
        lda xdot
        cmp xbmax
        bcc +
        lda xbmax
+       sta xbl
        lda #0
        sta xnum
xutry   ldx xbl
        lda xnum
        beq ++
        ldy #'0' - 1            ; the number, two digits
        sec
-       iny
        sbc #10
        bcs -
        adc #10 + '0'
        sta XNAME + 1, x
        tya
        sta XNAME, x
        inx
        inx
++      ldy #0
-       lda xext, y
        sta XNAME, x
        beq +
        inx
        iny
        bne -
+       lda #$08                ; there already? (FILE_STAT)
        jsr xfcmd
        bcs xunew
        inc xnum
        lda xnum
        cmp #100
        beq xunew
        cmp #1
        bne xutry
        lda xbmax               ; (with a number: 2 less room)
        sec
        sbc #2
        cmp xbl
        bcs xutry
        sta xbl
        jmp xutry
xunew   rts
; xfcmd: DOS command A with XNAME; carry set: no
xfcmd   jsr dos
        lda #<XNAME
        sta zs
        lda #>XNAME
        sta zs + 1
        jsr addstr
        lda #0                  ; (the Ultimate's FILE_STAT doesn't end the
        jsr addch               ; name itself: it reads on into old bytes)
        jmp dosok
xdot    !byte 0
xbmax   !byte 0
xbl     !byte 0
xnum    !byte 0
xext    !fill 17, 0

; fput: A to the file
fput    ldx wlen
        sta WBUF, x
        inx
        stx wlen
        cpx #240
        bcs fflush
        rts
; fflush: the file's waiting bytes written; carry set: the write failed
fflush  lda wlen
        beq +
        lda #$05                ; WRITE_DATA
        jsr dos
        lda #0
        jsr addch
        jsr addch
        ldx #0
-       stx fx
        lda WBUF, x
        jsr addch
        ldx fx
        inx
        cpx wlen
        bne -
        lda #0
        sta wlen
        jmp dosok
+       clc
        rts

fclosew jsr fflush
        php
        jsr fclose
        plp
        rts

; fopenr: XNAME to read; fsize its size; carry set: no
fopenr  lda #0
        sta frlen
        sta rpos
        lda #$02
        jsr dos
        lda #$01
        jsr addch
        jsr xfnam
        bcs +
        lda #$07                ; FILE_INFO: the size
        jsr dos
        jsr dosok
        lda RXBUF
        sta fsize
        lda RXBUF + 1
        sta fsize + 1
        lda RXBUF + 2
        sta fsize + 2
        clc
+       rts

; fget: the next byte to A; carry set at the end (or an error)
fget    ldx rpos
        cpx frlen
        bcc +
        lda #$04                ; READ_DATA, 255
        jsr dos
        lda #255
        jsr addch
        lda #0
        jsr addch
        lda #<RBUF
        sta dp
        lda #>RBUF
        sta dp + 1
        jsr udodp
        lda cnt
        sta frlen
        beq ++
        ldx #0
        stx rpos
+       lda RBUF, x
        inc rpos
        clc
        rts
++      sec
        rts

; fseek: the read position to fpos (3 bytes)
fseek   lda #$06
        jsr dos
        lda fpos
        jsr addch
        lda fpos + 1
        jsr addch
        lda fpos + 2
        jsr addch
        lda #0
        jsr addch
        lda #0
        sta frlen
        sta rpos
        jmp dosok

; ------------------------------------------------------------------ the line
; lget: the next byte from the board to A, waiting up to X seconds;
; carry set: nothing came (or RUN/STOP: xabort 1, the line gone: 2)
lget    stx lsec
        lda $a2
        sta lt0
        lda $a1
        sta lt0 + 1
lgetl   lda xlpos
        cmp llen
        bcc lgot
        jsr lread
        bcs lgone
        lda llen
        bne lgetl
        jsr ptick
        lda $91                 ; RUN/STOP: still down a jiffy later (one
        cmp #$7f                ; stray reading of the flag isn't a press)
        bne +
        lda $a2
-       cmp $a2
        beq -
        lda $91
        cmp #$7f
        bne +
        lda #1
        sta xabort
        sec
        rts
+       lda $a2                 ; waited long enough?
        sec
        sbc lt0
        sta lw
        lda $a1
        sbc lt0 + 1
        sta lw + 1
        jsr lwlimit
        bcc lgetl
        rts
lgone   lda #2
        sta xabort
        sec
        rts

; lwlimit: carry set when lw (frames) has reached lsec seconds
lwlimit ldx $02a6
        lda sfps, x
        sta lfr
        lda #0
        sta lmax
        sta lmax + 1
        ldx lsec
        beq ++
-       lda lmax
        clc
        adc lfr
        sta lmax
        bcc +
        inc lmax + 1
+       dex
        bne -
++      lda lw + 1
        cmp lmax + 1
        bne +
        lda lw
        cmp lmax
+       rts

; lgot: a byte from LINEBUF, through telnet's escaping when the board
; speaks it
lgot    ldx xlpos
        lda LINEBUF + 2, x
        inc xlpos
        ldx tnseen
        bne +
        clc
        rts
+       ldx tnst
        bne lt1
        cmp #$ff
        bne +
        lda #1
        sta tnst
        jmp lgetl
+       ldx lastcr
        beq +
        ldx #0
        stx lastcr
        cmp #0                  ; CR NUL: the CR alone
        beq lgetlj
+       cmp #$0d
        bne +
        ldx #1
        stx lastcr
+       clc
        rts
lgetlj  jmp lgetl
lt1     cpx #1
        bne lt2
        ldx #0
        stx tnst
        stx lastcr
        cmp #$ff                ; IAC IAC: 255
        bne +
        clc
        rts
+       cmp #$fa                ; SB: to IAC SE
        bne +
        lda #3
        sta tnst
        bne lgetlj
+       cmp #$fb                ; WILL..DONT: the option follows
        bcc lgetlj
        lda #2
        sta tnst
        bne lgetlj
lt2     cpx #2
        bne +
        lda #0                  ; (the option: let go)
        sta tnst
        beq lgetlj
+       cpx #3
        bne +
        cmp #$ff
        bne lgetlj
        lda #4
        sta tnst
        bne lgetlj
+       ldx #3                  ; 4: IAC SE ends it
        cmp #$f0
        bne +
        ldx #0
+       stx tnst
        jmp lgetl

; lread: READ_SOCKET into LINEBUF (254 at most); carry set: the line's gone
lread   lda #0
        sta xlpos
        sta llen
        lda online
        bne +
        sec
        rts
+       lda #<LINEBUF
        sta dp
        lda #>LINEBUF
        sta dp + 1
        bit mon                 ; a modem call: from the ring (253: mrecv
        bpl +                   ; counts to it + 2 in a byte)
        lda #253
        jsr mrecv
        sta llen
        rts
+       ldx #3
        lda #$10
        jsr cmd3
        lda sock
        jsr addch
        lda #254
        jsr addch
        lda #0
        jsr addch
        jsr udodp
        jsr statcode
        beq +
        cmp #2                  ; 02,NO DATA
        beq ++
        lda #0                  ; closed
        sta online
        sec
        rts
+       lda LINEBUF
        sta llen
++      clc
        rts

; lsbskip: the sender's last S/B words (3 seconds at most), let go; the
; first other byte stays, for the terminal
lsbskip lda $a2
        sta sbt0
-       jsr lpeek
        bcs +
        ldx xlpos
        lda LINEBUF + 2, x
        cmp #'S'
        beq ++
        cmp #'/'
        beq ++
        cmp #'B'
        bne +++
++      ldx #1
        jsr lget
        jmp lsbskip             ; (3 seconds again, from this one)
+       lda $91                 ; (nothing yet: RUN/STOP, or the time)
        cmp #$7f
        beq +++
        lda $a2
        sec
        sbc sbt0
        cmp #180
        bcc -
+++
sbdone  rts
sbt0    !byte 0

; lpeek: carry clear if a byte waits (nothing read)
lpeek   lda xlpos
        cmp llen
        bne +
        jsr lread
        bcs ++
        lda llen
        beq ++
+       clc
        rts
++      sec
        rts

; ldrain: everything the board sends for X tenths of a second (42 at
; most), let go
ldrain  stx lsec
        ldy $02a6
        lda #0
        cpx #0
        beq ++
-       clc
        adc fptenth, y
        dex
        bne -
++      sta lmax
        lda $a2
        sta lt0
-       jsr lread
        bcs +
        lda $91
        cmp #$7f
        beq +
        lda $a2
        sec
        sbc lt0
        cmp lmax
        bcc -
+       lda #0
        sta xlpos
        sta llen
        rts
fptenth !byte 6, 5              ; frames a tenth: NTSC, PAL

; lwait: X tenths pass, the line left alone (what the board sends next
; stays for the terminal); RUN/STOP ends it
lwait   ldy $02a6
        lda #0
        cpx #0
        beq ++
-       clc
        adc fptenth, y
        dex
        bne -
++      sta lmax
        lda $a2
        sta lt0
-       lda $91
        cmp #$7f
        beq +
        lda $a2
        sec
        sbc lt0
        cmp lmax
        bcc -
+       rts

; lput: A to the board (telnet: 255 twice, CR then NUL)
lput    ldx tnseen
        beq lputr
        cmp #$ff
        bne +
        jsr lputr
        lda #$ff
        jmp lputr
+       cmp #$0d
        bne lputr
        jsr lputr
        lda #0
lputr   ldx txlen
        sta TXBUF, x
        inx
        stx txlen
        cpx #240
        bcs lflush
        rts

; lflush: the waiting bytes to the board (WRITE_SOCKET)
lflush  lda txlen
        beq ++
        bit mon                 ; a modem call
        bpl +
        ldx #<TXBUF
        ldy #>TXBUF
        jsr mputp
        jmp lflz
+       ldx #3
        lda #$11
        jsr cmd3
        lda sock
        jsr addch
        ldx #0
-       stx fx
        lda TXBUF, x
        jsr addch
        ldx fx
        inx
        cpx txlen
        bne -
        jsr udo
lflz    lda #0
        sta txlen
++      rts

; lputs: the 0-terminated text at A/Y to the board
lputs   sta xq
        sty xq + 1
        ldy #0
-       lda (xq), y
        beq +
        sty fx2
        jsr lput
        ldy fx2
        iny
        bne -
+       rts

; ------------------------------------------------------------------ CRC-16
; crcinit: the CRC-16/XMODEM table (polynomial $1021)
crcinit ldx #0
--      lda #0
        sta xt
        stx xt + 1              ; crc = i << 8
        ldy #8
-       asl xt
        rol xt + 1
        bcc +
        lda xt
        eor #$21
        sta xt
        lda xt + 1
        eor #$10
        sta xt + 1
+       dey
        bne -
        lda xt
        sta CRCLO, x
        lda xt + 1
        sta CRCHI, x
        inx
        bne --
        rts

; crcadd: crc (crc: low, crc + 1: high) with byte A; A, X, Y kept
crcadd  pha
        stx crcx
        eor crc + 1
        tax
        lda crc
        eor CRCHI, x
        sta crc + 1
        lda CRCLO, x
        sta crc
        ldx crcx
        pla
        rts
crcx    !byte 0

; ------------------------------------------------------------------ texts and names
s_xdl   !raw "downloads", 0
t_xtitle !raw "Transfer", 0
t_xchg  !raw "Change", 0
t_xstart !raw "Start", 0
t_xback !raw "Back", 0
t_xboard !raw "Board", 0
t_xfiles !raw "Files", 0
t_xbtn  !raw "  Start  ", 0
t_hstart !raw "RETURN starts the transfer.", 0
t_kopen !raw "Open", 0
t_kvhelp !raw "RETURN opens a folder.", 0
t_kpfold !raw "Pick Folder", 0
t_kuse  !raw "Use This Folder", 0
t_dname !raw "download.prg", 0
t_tdir  !raw "Direction", 0
t_tpro  !raw "Protocol", 0
t_tfold !raw "Folder", 0
tnamelo !byte <t_tdir, <t_tpro, <t_tfold, <t_lfile
tnamehi !byte >t_tdir, >t_tpro, >t_tfold, >t_lfile
t_xdown !raw "Download", 0
t_xup   !raw "Upload", 0
t_xnamed !raw "Named by the board", 0
t_xnone !raw "None picked", 0
t_xmarked !raw " files marked", 0
t_hdir  !raw "Download or upload.", 0
t_hfold !raw "RETURN picks the folder.", 0
t_hpick !raw "RETURN: pick what to send.", 0
t_xhname !raw "RETURN: the name to save it as.", 0
t_xhnm2 !raw "Name up to 16, then .prg, .seq or .usr", 0
t_hnamed !raw "Batch: the board names the files.", 0
thelplo !byte <t_hdir, 0, <t_hfold
thelphi !byte >t_hdir, 0, >t_hfold
t_xpickf !raw "Pick a file first (File: RETURN).", 0
t_xnamef !raw "Name it first (File: RETURN).", 0
t_xfold !raw "That folder can't be used.", 0

t_pn0   !raw "Punter", 0
t_pn1   !raw "Multi-Punter", 0
t_pn2   !raw "Xmodem", 0
t_pn3   !raw "Xmodem-CRC", 0
t_pn4   !raw "Xmodem-1K", 0
t_pn5   !raw "Ymodem", 0
t_pn6   !raw "Zmodem", 0
t_pn7   !raw "Kermit", 0
pnamelo !byte <t_pn0, <t_pn1, <t_pn2, <t_pn3, <t_pn4, <t_pn5, <t_pn6, <t_pn7
pnamehi !byte >t_pn0, >t_pn1, >t_pn2, >t_pn3, >t_pn4, >t_pn5, >t_pn6, >t_pn7
t_ph0   !raw "Punter: C64 boards, one file.", 0
t_ph1   !raw "Multi-Punter: C64 boards, many files.", 0
t_ph2   !raw "Xmodem: one file, no name or size.", 0
t_ph3   !raw "Xmodem-CRC: better checked.", 0
t_ph4   !raw "Xmodem-1K: 1K blocks.", 0
t_ph5   !raw "Ymodem: names and sizes, many files.", 0
t_ph6   !raw "Zmodem: one file or many.", 0
t_ph7   !raw "Kermit: slow but sure, many files.", 0
phelplo !byte <t_ph0, <t_ph1, <t_ph2, <t_ph3, <t_ph4, <t_ph5, <t_ph6, <t_ph7
phelphi !byte >t_ph0, >t_ph1, >t_ph2, >t_ph3, >t_ph4, >t_ph5, >t_ph6, >t_ph7

t_pdown !raw "Download: ", 0
t_pup   !raw "Upload: ", 0
t_xrecv !raw "Receiving...", 0
t_xsend !raw "Sending...", 0
t_xstopk !raw "RUN/STOP", 0
t_xcancel !raw "Cancel", 0
t_lfile !raw "File", 0
t_lsize !raw "Size", 0
t_ldone !raw "Done", 0
t_lblk  !raw "Blocks", 0
t_lerr  !raw "Errors", 0
t_derr  !raw "Errors: ", 0
t_lspd  !raw "Speed", 0
t_ltime !raw "Time", 0
t_bytes !raw " bytes", 0
t_bps   !raw " bytes a second", 0
t_xabout !raw ", about ", 0
t_left  !raw " left", 0
t_xof    !raw " of ", 0

t_dok   !raw "Done: ", 0
t_dfiles !raw " file(s), ", 0
t_din   !raw " bytes in ", 0
t_xfail !raw "Failed", 0
t_ok    !raw "OK", 0
t_xfailed !raw "FAILED", 0
t_dsaved !raw "Saved in ", 0
t_df0   !raw "The board gave up.", 0
t_df1   !raw "Cancelled.", 0
t_df2   !raw "The line went.", 0
dfaillo !byte <t_df0, <t_df1, <t_df2
dfailhi !byte >t_df0, >t_df1, >t_df2

t_kpick !raw "Pick Files", 0
t_kpk   !raw "Pick", 0
t_star  !raw "*", 0
t_kmark !raw "Mark", 0
t_ksend !raw "Send", 0
t_khelp !raw "* or SPACE marks files for a batch.", 0
t_knone !raw "Nothing marked", 0
t_kmk   !raw " Marked, ", 0

; ------------------------------------------------------------------ the core's numbers
xsp     !byte 0
xdir    !byte 0                 ; 0 download, 1 upload
xproto  !byte 0
xabort  !byte 0                 ; 1 cancelled, 2 the line went
tfld    !byte 0
tfx     !byte 0
tlen    !byte 0
npick   !byte 0
nres    !byte 0
nbad    !byte 0
kview   !byte 0
kfsave  = $9bb0                 ; (64, to $9bef: free after PALSAVE)
nfiles  !byte 0
tot     !byte 0, 0, 0
done    !byte 0, 0, 0
fsize   !byte 0, 0, 0
fpos    !byte 0, 0, 0
blocks  !word 0
errs    !word 0
xsecs    !word 0
speed   !word 0
pct     !byte 0
pcells  !byte 0
pcx     !byte 0
plast   !byte 0
fstart  !word 0
tstart0 !word 0
dv      !byte 0, 0, 0
dsr     !word 0
rem     !word 0
crc     !word 0
wlen    !byte 0
frlen    !byte 0
rpos    !byte 0
fx      !byte 0
fx2     !byte 0
txlen   !byte 0
xlpos    !byte 0
llen    !byte 0
lsec    !byte 0
lt0     !word 0
lw      !word 0
lmax    !word 0
lfr     !byte 0
tnst    !byte 0
lastcr  !byte 0
ktop    !byte 0
kcur    !byte 0
kn      !byte 0
krow    !byte 0
kx      !byte 0
km      !byte 0
kisdir  !byte 0
kwant   !byte 0
kbytes  !byte 0, 0, 0

xcend
        !if xcend > XCORE + XCSIZE { !error "the transfer core is over 8K: ", xcend - XCORE }
        !fill XCORE + XCSIZE - xcend, 0
