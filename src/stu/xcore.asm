; StrikeTerm Ultimate - file transfers: the core (part 0 of stu.xfr)
; by Chris Kewl
;
; Runs at $a000 (XCORE), called from the Session page's F3 (xfer). The
; progress page (the Files page is xpage.asm, the list of files and the done
; page xpick.asm: parts 4 and 5, at $8000 when no protocol is); the line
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
        ldx #63                 ; (each direction its own)
-       lda FOLDER, x
        sta FOLD2, x
        dex
        bpl -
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
xmgo
; xfiles: the Files page (xpage.asm, part 4); it goes on to xstart, xlist
; or xexit
xfiles  lda #4
        jsr xpart
        jmp XPROT
; xstart: the transfer, then the Files page again
xstart  jsr xrun
        jmp xfiles
; xlist: the list of files (xpick.asm, part 5): A 0 what to send, 1 only to
; look, 2 a folder
xlist   pha
        lda #5
        jsr xpart
        pla
        jsr XPROT
        bcs xstart              ; (F1 Send)
        jmp xfiles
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

; batch: carry set when xproto sends names (Multi-Punter, Ymodem, Zmodem,
; Kermit)
batch   ldx xproto
        lda pbatch, x
        lsr
        rts
pbatch  !byte 0, 1, 0, 0, 0, 1, 1, 1

; ------------------------------------------------------------------ the transfer
; xrun: the transfer: the folder, the protocol part, the progress page,
; then the done page (xpick.asm's)
xrun    jsr fcd
        bcc +
        lda #1                  ; (the Files page says it)
        sta xfmsg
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
        ldx #xtze - xtz - 1
-       sta xtz, x
        dex
        bpl -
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
        ldx xabort              ; canceled: what's still on its way let go
        dex
        bne +
        lda xdir
        bne +
        jsr lquiet
+       plp
        bcs xrdone              ; After Transfer: Back to Board: a good
        lda nbad                ; one (none failed) goes straight back
        bne xrdone
        lda nres
        beq xrdone
        lda cfaft
        bne xrdone
        inc xterm
        jmp xexit
xrdone  lda #0
        rol
        sta xfail               ; (1: it gave up)
        lda #5
        jsr xpart
        jsr XPROT + 3
        lda #0                  ; (the bar: the call's time again)
        sta nfiles
        sta nfchip
        ldx #63
-       lda kfsave, x
        sta XNAME, x
        dex
        bpl -
        rts
ppart   !byte 0, 0, 1, 1, 1, 1, 2, 3

; ------------------------------------------------------------------ the progress page
; ppage: the labels; pfile starts each file's numbers
ppage   lda $a2                 ; Time counts from here till a file
        sta fstart              ; begins (then from the file's start)
        lda $a1
        sta fstart + 1
        jsr cls
        jsr ptitle
        jsr xhead
        lda #<gt_prog
        ldy #>gt_prog
        jsr gtext
        jsr pbar0
        lda #<k_prog
        ldy #>k_prog
        jsr gkeys
        jmp cbar
gt_prog !byte 3, 3, LGREY
t_lfile !raw "File", 0
        !byte 4, 3, LGREY
        !raw "Size", 0
        !byte 11, 3, LGREY
        !raw "Speed", 0
        !byte 12, 3, LGREY
        !raw "Time", 0
        !byte 13, 3, LGREY
        !raw "Blocks", 0
        !byte 14, 3, LGREY
        !raw "Errors", 0
        !byte $ff
k_prog  !raw 30 + $80, "_Cancel", 0, 0

; xhead: the top line and the title in XTEMP
xhead   lda #<gt_head
        ldy #>gt_head
        jsr gtext
        lda #<XTEMP
        sta dp
        lda #>XTEMP
        sta dp + 1
        ldx #1
        lda #WHITE
        jmp bar

; ptitle: XTEMP = "Receiving: Zmodem"
ptitle  jsr xb0
        lda #<t_pdown
        ldy #>t_pdown
        ldx xdir
        beq +
        lda #<t_pup
        ldy #>t_pup
+       jsr xbs
        ldx xproto
        lda pnamelo, x
        ldy pnamehi, x
        jmp xbs

; xb0: a text begun in XTEMP; xbs: the text at A/Y added; xbn: num, with
; commas; xbn8: the number A
xb0     lda #0
        sta xbx
        sta XTEMP
        rts
xbn8    jsr num8
xbn     jsr ncomma
        lda #<(XTEMP + 64)
        ldy #>(XTEMP + 64)
xbs     sta dp
        sty dp + 1
        ldy #0
        ldx xbx
-       lda (dp), y
        sta XTEMP, x
        beq +
        inx
        iny
        bne -
+       stx xbx
        rts

; cbar: the status bar: the call, and its time (or, in a transfer with more
; than one file, which one)
cbar    lda #0
        sta cmon
        ldx #23
        jsr barbeg
        jsr xb0
        lda #<t_con
        ldy #>t_con
        ldx online
        bne +
        lda #<t_coff
        ldy #>t_coff
+       jsr xbs
        lda #<bname
        ldy #>bname
        jsr xbs
        lda #0                  ; (23 at most)
        sta XTEMP + 23
        ldx #LGREEN
        lda online
        bne +
        ldx #LRED
+       ldy #0
        jsr xbitem
        lda nfiles
        beq cbclk
        jsr batch
        bcc cbclk
        jsr xb0
        lda #<t_cfile
        ldy #>t_cfile
        jsr xbs
        lda nfiles
        jsr xbn8
        lda xdir
        beq +
        lda #<t_xof
        ldy #>t_xof
        jsr xbs
        lda npick
        jsr xbn8
+       ldx #LBLUE
        ldy #2
        jsr xbitem
        jmp barend
cbclk   lda #0
        sta nfchip
        jsr cclock
        jmp barend
; xbitem: XTEMP on the bar in color X, Y: where
xbitem  lda #<XTEMP
        sta dp
        lda #>XTEMP
        sta dp + 1
        txa
        jmp baritem
cclock  lda ssec
        sta csec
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
        lda #23
        sta prow
        ldy #2
        lda #LBLUE
        jmp baritem
; ctick: the time again, when it's another
ctick   lda cmon
        ora nfchip
        bne +
        lda ssec
        cmp csec
        bne cclock
+       rts
; cmsg: the text at A/Y on the status bar in color X, till cbar
cmsg    sta dp
        sty dp + 1
        txa
        pha
        ldx #23
        jsr barbeg
        pla
        ldy #0
        jsr baritem
        inc cmon
        jmp barend
t_con   !raw "Online: ", 0
t_coff  !raw "Offline: ", 0
t_cfile !raw "File ", 0

; pfile: a new file: XNAME, fsize (0: not known)
pfile   inc nfiles
        lda #0
        ldx #7                  ; done, blocks, errs
-       sta done, x
        dex
        bpl -
        lda $a2
        sta fstart
        lda $a1
        sta fstart + 1
        lda #3
        jsr pclr
        lda #<XNAME
        ldy #>XNAME
        jsr pstr
        lda #4
        jsr pclr
        jsr pknown
        beq +
        jsr fsznum
        jsr printc
        jsr pbytes
        jmp ++
+       lda #LGREY
        sta pcl
        lda #<t_xnotk
        ldy #>t_xnotk
        jsr pstr
++      ldx #8
        jsr clrin
        jsr pbar0
        jsr plist
        lda #1
        sta nfchip
        jsr cbar
        lda #$ff                ; draw now
        sta plast
        jmp pnums
; pknown: Z clear if the file's size is known
pknown  lda fsize
        ora fsize + 1
        ora fsize + 2
        rts
; pbar0: an empty bar (green: no size to go by)
pbar0   ldx #7
        stx prow
        lda #3
        sta pcolm
        ldx #MGREY
        jsr pknown
        bne +
        ldx #LGREEN
        lda nfiles
        bne +
        ldx #MGREY
+       stx pcl
        lda #G_CHECK
        ldx #34
        jmp fillrow
; plist: the files before this one: the last four, rows 17 to 20
plist   lda nres
        sec
        sbc #4
        bcs +
        lda #0
+       sta pli
        lda #17
        sta prow
-       lda pli
        cmp nres
        bcs +
        ldx prow
        jsr clrin
        lda pli
        jsr presrow
        inc pli
        inc prow
        bne -
+       rts
; presrow: result A on prow: a check, the name and the size, or in red
presrow asl
        asl
        asl
        asl
        asl
        sta prx
        tax
        lda #3
        sta pcolm
        lda RESULTS + 29, x
        sta xt
        bne +
        lda #LGREEN
        sta pcl
        lda #$7a
        jsr putc
        lda #LGREY
        sta pcl
        bne ++
+       lda #LRED
        sta pcl
        lda #'x'
        jsr pch
++      lda #5
        sta pcolm
        lda prx
        clc
        adc #<RESULTS
        sta dp
        lda #>RESULTS
        sta dp + 1
        jsr prints
        lda xt
        beq +
        lda #31
        sta pcolm
        lda #<t_xfail
        ldy #>t_xfail
        jmp pstr
+       lda #MGREY
        sta pcl
        ldx prx
        lda RESULTS + 26, x
        sta num
        lda RESULTS + 27, x
        sta num + 1
        lda RESULTS + 28, x
        sta num + 2
; pright: num with commas, its end at column 36
pright  jsr ncomma
        lda #37
        sec
        sbc nlen
        sta pcolm
        lda #<(XTEMP + 64)
        ldy #>(XTEMP + 64)
        jmp pstr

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
ptick   lda xcanc
        bne +
        jsr stopkey
        bne +
        inc xcanc
+       lda $a2
        sec
        sbc plast
        cmp #15
        bcs pnums
        rts
pnums   lda $a2
        sta plast
        lda idirty              ; (the top bar's time goes on)
        beq +
        jsr ibuild
+       jsr ctick
        lda #8                  ; "41,984 of 65,536 bytes"
        sta prow
        lda #3
        sta pcolm
        lda #LGREEN
        sta pcl
        lda done
        sta num
        lda done + 1
        sta num + 1
        lda done + 2
        sta num + 2
        jsr printc
        jsr pknown
        beq +
        lda #<t_xof
        ldy #>t_xof
        jsr pstr
        jsr fsznum
        jsr printc
+       jsr pbytes
        jsr pknown              ; with the size: the percent and the bar
        bne +
        jmp pnblk
+       jsr percent
        sta pct
        ldx #34                 ; ("64%", its end at column 36)
        cmp #10
        bcs +
        inx
+       cmp #100
        bcc +
        dex
+       stx pcolm
        jsr num8
        jsr printc
        lda #'%'
        jsr pch
        lda #7                  ; the bar: 34 cells
        sta prow
        lda #3
        sta pcolm
        lda pct                 ; cells = pct * 17 / 50
        sta xt
        lda #0
        sta xt + 1
        ldx #4                  ; * 16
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
-       lda xt                  ; / 50
        sec
        sbc #50
        tax
        lda xt + 1
        sbc #0
        bcc +
        sta xt + 1
        stx xt
        inc pcells
        jmp -
+       ldx pcells              ; (the full ones; the rest are there)
        beq pnblk
        lda #$a0
        jsr fillrow
pnblk   lda #13                 ; Blocks
        jsr pclr
        lda blocks
        sta num
        lda blocks + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr printc
        lda #14                 ; Errors
        jsr pclr
        lda errs
        sta num
        lda errs + 1
        sta num + 1
        lda #0
        sta num + 2
        ldx errs
        beq +
        lda #YELLOW
        sta pcl
+       jsr printc
        jsr psecs               ; Speed: done / seconds
        lda #11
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
+       lda #12                 ; Time, and what's left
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
+       rts

; pclr: row A from column 14 cleared, there, white
pclr    sta prow
        lda #14
        sta pcolm
        lda #32
        ldx #25
        jsr fillrow
        lda #14
        sta pcolm
        lda #WHITE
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
printc  jsr ncomma
        lda #<(XTEMP + 64)
        ldy #>(XTEMP + 64)
        jmp pstr
; ncomma: num with commas at XTEMP + 64, nlen long
ncomma  jsr numstr              ; numtxt: the digits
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
        sty nlen
        rts
nlen    !byte 0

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
        lda errs                ; (and every file's errors)
        clc
        adc terrs
        sta terrs
        lda errs + 1
        adc terrs + 1
        sta terrs + 1
        inc nfin
        lda nres
        cmp #NRES
        bcc +
        ldx #0                  ; (more than the page has room for: the first
-       lda RESULTS + 32, x     ; one goes)
        sta RESULTS, x
        inx
        cpx #32 * (NRES - 1)
        bne -
        dec nres
+       lda nres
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
        plp
        rts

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
; stopk: Z set while RUN/STOP or <- is down (the row the KERNAL reads each
; frame has both), or one was typed
stopk   lda $91
        cmp #$7f
        beq +
        cmp #$fd
        beq +
; stopkey: Z set if one was typed (the flag above can be a stray reading)
stopkey lda $c6
        bne ++
        lda #1
+       rts
++      lda $0277
        cmp #$5f
        beq +
        cmp #$03
        beq +
        lda #0                  ; (another key: let go)
        sta $c6
        lda #1
+       rts

; lget: the next byte from the board to A, waiting up to X seconds;
; carry set: nothing came (or RUN/STOP: xabort 1, the line gone: 2)
lget    lda xcanc               ; (ptick saw Cancel: once)
        cmp #1
        bne +
        inc xcanc
        bne lgcan
+       stx lsec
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
        jsr stopk               ; Cancel: still down a jiffy later (one
                                ; stray reading of the flag isn't a press)
        bne +
        lda $a2
-       cmp $a2
        beq -
        jsr stopk
        bne +
lgcan   lda #0
        sta $c6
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
+       jsr stopk                 ; (nothing yet: RUN/STOP, or the time)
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
lpeek   lda xcanc               ; (Cancel: something's there, says lget)
        cmp #1
        beq +
        lda xlpos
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
        jsr stopk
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

; lquiet: what the board still sends of a file let go, till the line has been
; quiet for a sixth of a second. 3 seconds at most: more of it (a modem holds
; a lot) is left to the done page (xclr)
lquiet  lda $a2
        sta lt0
        sta lt0 + 1
-       jsr lqstep
        bcs +
        lda $a2
        sec
        sbc lt0 + 1
        cmp #180
        bcc -
        inc xclr
+       rts
; lqstep: one look at the line, what's there let go; carry set: it's quiet
lqstep  lda #0
        sta xlpos
        sta llen
        jsr lread
        bcs +
        lda llen
        beq ++
        lda $a2
        sta lt0
        clc
+       lda #0                  ; (C kept)
        sta xlpos
        sta llen
        rts
++      lda $a2
        sec
        sbc lt0
        cmp #10
        rts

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
-       jsr stopk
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
t_dname !raw "download.prg", 0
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
t_pdown !raw "Receiving: ", 0
t_pup   !raw "Sending: ", 0
t_bytes !raw " bytes", 0
t_bps   !raw " bytes a second", 0
t_xabout !raw ", about ", 0
t_left  !raw " left", 0
t_xof   !raw " of ", 0
t_xnotk !raw "Not known", 0
t_xfail !raw "Failed", 0

; ------------------------------------------------------------------ the core's numbers
xsp     !byte 0
xtz                             ; (0 as each transfer starts, to xtze)
xabort  !byte 0                 ; 1 canceled, 2 the line went
nres    !byte 0                 ; the results kept
nfin    !byte 0                 ; files that came to an end, well or not
nbad    !byte 0                 ; those that failed
nfiles  !byte 0                 ; files begun
nfchip  !byte 0                 ; 1: which file is on the bar, not the time
terrs   !word 0
xclr    !byte 0                 ; 1: a canceled file still coming
xcanc   !byte 0                 ; 1: Cancel, for lget; 2: it has it
tot     !byte 0, 0, 0
fsize   !byte 0, 0, 0
done    !byte 0, 0, 0           ; (this, blocks and errs in a row: pfile)
blocks  !word 0
errs    !word 0
xtze
xfail   !byte 0
FOLD2   !fill 64, 0             ; the other direction's folder
xfmsg   !byte 0
xbx     !byte 0
cmon    !byte 0
csec    !byte 0
pli     !byte 0
prx     !byte 0
ptot    !byte 0, 0, 0           ; what's picked to send, all together
xdir    !byte 0                 ; 0 download, 1 upload
xproto  !byte 0
tfld    !byte 0
npick   !byte 0
kfsave  = $9bb0                 ; (64, to $9bef: free after PALSAVE)
fpos    !byte 0, 0, 0
xsecs    !word 0
speed   !word 0
pct     !byte 0
pcells  !byte 0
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

xcend
        !if xcend > XCORE + XCSIZE { !error "the transfer core is over 8K: ", xcend - XCORE }
        !fill XCORE + XCSIZE - xcend, 0
