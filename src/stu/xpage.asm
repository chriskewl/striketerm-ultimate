; StrikeTerm Ultimate - file transfers: the Files page (part 6 of stu.xfr, run
; at $8000 while no protocol is there), to Chris Kewl's GUI Standard
; by Chris Kewl
;
; Goes on to the core: xstart (F1), xlist (the list of files), xexit.

        * = XPROT
TFV     = 14                    ; the values' column
TFN     = 5                     ; Direction, Protocol, Save To, File, Start

        lda tauto               ; Auto-Start: straight on
        beq tpage
        ldx #0
        stx tauto
        cmp #2
        beq +
        jmp xgo
+       lda #3                  ; (an upload: what to send)
        sta tfld
        lda #0
        jmp xlist

tpage   jsr cls
        jsr xb0
        lda #<t_xtitle
        ldy #>t_xtitle
        jsr xbs
        jsr xhead
        lda #<k_page
        ldy #>k_page
        jsr gkeys
        lda tfld                ; (gone with the direction or protocol: Start)
        jsr tskip
        bcc +
        lda #TFN - 1
        sta tfld
+       jsr tall
        jsr cbar
        lda xfmsg
        beq tkeys
        lda #0
        sta xfmsg
        lda #<t_xfold
        ldy #>t_xfold
tbad    ldx #YELLOW
        jsr cmsg
tkeys   jsr ctick
        jsr GETIN
        beq tkeys
        ldx cmon                ; (a message: till a key)
        beq +
        pha
        jsr cbar
        pla
+       ldx tfld
        cmp #$11                ; CRSR down
        bne +
-       inx
        cpx #TFN
        bcs tkeys
        txa
        jsr tskip
        bcs -
        bcc tgoto
+       cmp #$91                ; CRSR up
        bne +
-       dex
        bmi tkeys
        txa
        jsr tskip
        bcs -
tgoto   stx tfld
        jsr tall
        jmp tkeys
+       cmp #$0d
        bne +
        jmp tret
+       cmp #$1d                ; right, left: the next, the one before
        bne +
        lda #1
        jmp tstep
+       cmp #$9d
        bne +
        lda #$ff
        jmp tstep
+       cmp #$85                ; F1: start
        bne +
        lda #TFN - 1
        sta tfld
        jsr tall
        jmp xgo
+       cmp #$89                ; F2: the folder's files, to look at
        bne +
        lda #1
        jmp xlist
+       cmp #$88                ; F7 Help
        bne +
        lda #2
        sta xterm
        jmp xexit
+       cmp #$86                ; F3, <-, RUN/STOP: back
        beq +
        cmp #$5f
        beq +
        cmp #$03
        beq +
        jmp tkeys
+       jmp xexit

; tskip: carry set if field A can't be picked now (X kept)
tskip   cmp #2
        beq +                   ; Save To: not for an upload
        cmp #3
        bne tsok
        lda xdir                ; File: not when the board names them
        bne tsok
        stx tskx
        jsr batch
        ldx tskx
        rts
+       lda ok_uci              ; (nor on a disk drive: it's the disk)
        eor #1
        ora xdir
        cmp #1
        rts
tsok    clc
        rts
tskx     !byte 0

; tstep: Direction or Protocol, A on
tstep   ldx tfld
        cpx #2
        bcs ++
        cpx #1
        bcs +
        lda xdir
        eor #1
        jmp tsetd
+       clc
        adc xproto
        cmp #8
        bcs ++
        sta xproto
        jmp tredo
++      jmp tkeys
tsetd   jsr tdset
; tredo: the fields again (row 11: only a download's)
tredo   lda xdir
        beq +
        ldx #11
        jsr clrin
+
        jsr tall
        jmp tkeys

tret    cpx #2                  ; RETURN
        bcc tlist
        bne +
        txa                     ; Save To (2: a folder)
        jmp xlist
+       cpx #3
        beq *+5
        jmp xgo
        lda xdir
        beq +
        lda #0                  ; what to send
        jmp xlist
+       jsr tedit
        jmp tredo
tlist   lda #<t_tdir            ; a box to pick from
        ldy #>t_tdir
        dex
        bmi +
        lda #<t_tpro
        ldy #>t_tpro
+       sta gpt
        sty gpt + 1
        ldx tfld
        lda tlqlo, x
        sta gpq
        lda tlqhi, x
        sta gpq + 1
        lda tlolo, x
        sta gpo
        lda tlohi, x
        sta gpo + 1
        lda tlon, x
        sta gpn
        lda xdir
        cpx #0
        beq *+5
        lda xproto
        jsr gpick
        bcs +
        ldx tfld
        bne ++
        jsr tdset
        jmp tpage
++      sta xproto
+       jmp tpage
; tdset: the direction A (tsetd's, without the screen)
tdset   cmp xdir
        beq +
        sta xdir
        lda #0
        sta npick
        ldx #63
-       lda FOLDER, x
        ldy FOLD2, x
        sta FOLD2, x
        tya
        sta FOLDER, x
        dex
        bpl -
+       rts
tlqlo   !byte <t_qdir, <t_qpro
tlqhi   !byte >t_qdir, >t_qpro
tlolo   !byte <tldir, <tlpro
tlohi   !byte >tldir, >tlpro
tlon    !byte 2, 8
tldir   !word t_xdown, t_xup
tlpro   !word t_pn0, t_pn1, t_pn2, t_pn3, t_pn4, t_pn5, t_pn6, t_pn7

; xgo: F1, or RETURN on Start
xgo     lda xdir
        beq +
        lda npick               ; upload: something picked
        bne ++
        lda #<t_xpickf
        ldy #>t_xpickf
        jmp tbad
+       jsr batch               ; download: a name, unless the board names
        bcs ++                  ; them
        lda XNAME
        bne ++
        lda #<t_xnamef
        ldy #>t_xnamef
        jmp tbad
++      jmp xstart

; tall: every field, and the hint
tall    lda #0
        sta tfx
-       jsr tfield
        inc tfx
        lda tfx
        cmp #TFN
        bne -
; the hint
        ldx tfld
        lda thlo, x
        ldy thhi, x
        cpx #1
        bne +
        ldx xproto
        lda phelplo, x
        ldy phelphi, x
        jmp ++
+       cpx #3
        bne ++
        ldx xdir
        beq ++
        lda #<t_hpick
        ldy #>t_hpick
++      ldx #22
        jmp hint

; tfield: field tfx
tfield  lda tfx                 ; its row: 3, 5, 7, 9, 11 (Save To left out:
        ldx xdir                ; two less after it)
        beq +
        cmp #2
        bne *+3
        rts
        bcc +
        sbc #1
+       asl
        adc #3
        tax
        jsr shclr               ; (the next row's, or the hint, shows it)
        lda #3
        sta pcolm
        lda #0
        sta tsel
        ldx tfx
        cpx tfld
        bne +
        lda #$80
        sta tsel
+       cpx #TFN - 1
        bne tfrow
        lda #TFV                ; [Start]
        sta pcolm
        lda #LGREY
        jsr ttcol
        +rev $80
        lda #<t_xbtn
        ldy #>t_xbtn
        jsr pstr
        +rev 0
        rts
tfrow   lda #0
        sta tgray
        lda #LGREY
        cpx tfld
        bne +
        lda #WHITE
+       sta pcl
        txa
        jsr tskip
        bcc +
        lda #DGREY
        sta pcl
        inc tgray
+       ldx tfx
        lda tnamelo, x
        ldy tnamehi, x
        jsr pstr
        lda tgray
        beq +
        lda #TFV + 1            ; (gray: the words alone)
        sta pcolm
        lda #<t_xnamed
        ldy #>t_xnamed
        ldx tfx
        cpx #2
        bne *+6
        lda #<t_sbnonet         ; ("Drive 8")
        ldy #>t_sbnonet
        jmp pstr
+       ldx tfx
        lda #TFV
        sta pcolm
        lda #MGREY              ; [
        jsr ttcol
        lda #$1b
        ora tsel
        jsr putc
        lda #32
        ora tsel
        ldy tfx
        ldx #13                 ; (12 and a space, or 21 and a space)
        cpy #2
        bcc +
        ldx #22
+       stx twid
        jsr fillrow
        lda #DGREY              ; its arrow (none on a name to type)
        jsr ttcol
        lda #$60
        ldy tfx
        cpy #2
        bcc +
        lda #$5b
        cpy #3
        bne +
        ldx xdir
        bne +
        lda #32
+       ora tsel
        jsr putc
        lda #MGREY
        jsr ttcol
        lda #$1d
        ora tsel
        jsr putc
        lda #TFV + 1
        sta pcolm
        lda #LGREY
        jsr ttcol
        lda tsel
        sta prev
        jsr tvalue
        jsr pstr
        +rev 0
        rts
; ttcol: color A, or cyan with the cursor on it
ttcol    ldy tsel
        beq +
        lda #CYAN
+       sta pcl
        rts

; tvalue: A/Y = field tfx's value
tvalue  ldx tfx
        bne +
        lda #<t_xdown
        ldy #>t_xdown
        ldx xdir
        beq ++
        lda #<t_xup
        ldy #>t_xup
++      rts
+       dex
        bne +
        ldx xproto
        lda pnamelo, x
        ldy pnamehi, x
        rts
+       dex
        bne tvfile
        jsr xb0                 ; the folder and a /, its last 21
        lda #<FOLDER
        ldy #>FOLDER
        jsr xbs
        ldx xbx
        beq +
        lda XTEMP - 1, x
        cmp #'/'
        beq +
        lda #'/'
        sta XTEMP, x
        inx
        lda #0
        sta XTEMP, x
+       txa
tvtail  sec
        sbc #21
        bcs +
        lda #0
+       clc
        adc #<XTEMP
        ldy #>XTEMP
        rts
tvfile  lda xdir
        bne +
        ldy #$ff                ; the name to save it as, its last 21
-       iny
        lda XNAME, y
        sta XTEMP, y
        bne -
        tya
        jmp tvtail
+       lda npick
        bne +
        lda #<t_xnone
        ldy #>t_xnone
        rts
+       cmp #1
        bne +
        lda #0
        sta PICKS + 21
        lda #<PICKS
        ldy #>PICKS
        rts
+       pha                     ; "3 Files, 28,236 Bytes"
        jsr xb0
        pla
        jsr xbn8
        lda #<t_xfilc
        ldy #>t_xfilc
        jsr xbs
        ldx #2
-       lda ptot, x
        sta num, x
        dex
        bpl -
        jsr xbn
        lda xbx
        cmp #16                 ; (no room for the word)
        bcs +
        lda #<t_xbytes
        ldy #>t_xbytes
        jsr xbs
+       lda #<XTEMP
        ldy #>XTEMP
        rts

; tedit: the name typed (63 at most), on its field; RETURN keeps it, <- puts
; it back as it was
tedit   lda #9                  ; (its row)
        sta prow
        ldy #$ff                ; a copy, for <-
-       iny
        lda XNAME, y
        sta tsave, y
        bne -
        sty tlen
        lda #<t_hname
        ldy #>t_hname
        ldx #22
        jsr hint
tedraw  ldx #9
        stx prow
        jsr shbeg
        lda #TFV + 1
        sta pcolm
        lda #32
        ldx #22
        jsr fillrow
        lda #TFV + 1
        sta pcolm
        lda #WHITE
        sta pcl
        lda tlen                ; the end of it, 21 characters at most
        sec
        sbc #21
        bcs +
        lda #0
+       clc
        adc #<XNAME
        ldy #>XNAME
        jsr pstr
        lda #CYAN               ; the cursor
        sta pcl
        lda #$a0
        jsr putc
        jsr shend
-       jsr GETINT
        beq -
        cmp #$0d
        beq tedone
        cmp #$5f                ; <-, RUN/STOP: as it was
        beq +
        cmp #$03
        bne ++
+       ldy #$ff
-       iny
        lda tsave, y
        sta XNAME, y
        bne -
tedone  rts
++      cmp #$14                ; DEL
        bne +
        ldy tlen
        beq tedraw
        dey
        jmp tedend
+       jsr xp2a
        bcs tedraw
        ldy tlen
        cpy #62
        bcs tedraw
        sta XNAME, y
        iny
tedend  sty tlen
        lda #0
        sta XNAME, y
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

tfx     !byte 0
tsel    !byte 0
tgray   !byte 0
twid    !byte 0
tlen    !byte 0

k_page  !raw 1 + $80, "1Start", 0, 11 + $80, "3Back", 0, 21 + $80, "2Browse", 0
        !raw 31 + $80, "7Help", 0, 0
t_xtitle !raw "Files", 0
t_xbtn  !raw "      Start      ", 0
t_tdir  !raw "Direction", 0
t_tpro  !raw "Protocol", 0
t_tsave !raw "Save To", 0
t_tfile !raw "File", 0
tnamelo !byte <t_tdir, <t_tpro, <t_tsave, <t_tfile
tnamehi !byte >t_tdir, >t_tpro, >t_tsave, >t_tfile
t_qdir  !raw "Get files, or send them?", 0
t_qpro  !raw "Pick the protocol.", 0
t_xdown !raw "Download", 0
t_xup   !raw "Upload", 0
t_xnamed !raw "Named by the board", 0
t_xnone !raw "None Picked", 0
t_xfilc !raw " Files, ", 0
t_xbytes !raw " Bytes", 0
t_hdir  !raw "Get files from the board, or send.", 0
t_hsave !raw "RETURN picks another folder.", 0
t_hname !raw "16 Letters, then .prg, .seq or .usr", 0
t_hfile !raw "RETURN: the name to save it as.", 0
t_hpick !raw "RETURN picks what to send.", 0
t_hstart !raw "RETURN starts it.", 0
thlo    !byte <t_hdir, 0, <t_hsave, <t_hfile, <t_hstart
thhi    !byte >t_hdir, 0, >t_hsave, >t_hfile, >t_hstart
t_xpickf !raw "Pick a File First", 0
t_xnamef !raw "Name the File First", 0
t_xfold !raw "Can't Use That Folder", 0
t_ph0   !raw "C64 boards. One file.", 0
t_ph1   !raw "C64 boards. One file or many.", 0
t_ph2   !raw "One file, no name or size.", 0
t_ph3   !raw "One file, better checked.", 0
t_ph4   !raw "One file, in 1K blocks.", 0
t_ph5   !raw "Names and sizes, one file or many.", 0
t_ph7   !raw "Slow but sure, one file or many.", 0
phelplo !byte <t_ph0, <t_ph1, <t_ph2, <t_ph3, <t_ph4, <t_ph5, <t_ph5, <t_ph7
phelphi !byte >t_ph0, >t_ph1, >t_ph2, >t_ph3, >t_ph4, >t_ph5, >t_ph5, >t_ph7
tsave   !fill 64, 0
        !if * > XPROT + XPSIZE { !error "the Files page is over 4K" }
        !fill XPROT + XPSIZE - *, 0
