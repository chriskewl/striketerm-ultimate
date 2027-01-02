; StrikeTerm Ultimate - the board list (stu.ovl's part 13), to the GUI
; Standard: one column with each board's port, type and columns, or two
; columns of names (CONFIG); hearts before the favorites' names. What goes
; on from here runs in the main program (this part's place is taken then)
; by Chris Kewl

L1TOP   = 4                     ; one column: rows 4-19
L1ROWS  = 16
L2TOP   = 2                     ; two: rows 2-19, 36 a page
L2PAGE  = 36
LHINT   = 21
LBAR    = 22

blist_  jsr cls
        jsr header
        jsr favmap
        lda favon               ; (favorites, none left: all of them)
        beq +
        lda nfav
        bne +
        sta favon
+       lda #<t_ltitle
        ldy #>t_ltitle
        ldx favon
        beq +
        lda #<t_lfavt
        ldy #>t_lfavt
+       sta dp
        sty dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #0
        sta lfind
        ldx nfav                ; lboards: how many boards; lsn: the lines,
        lda favon               ; Add a Board too, if there's room
        bne +
        ldx nboards
+       stx lboards
        lda favon
        bne +
        cpx maxb
        bcs +
        inx
+       stx lsn
        dex
        cpx sel
        bcs +
        stx sel                 ; (a board taken away: the list is shorter)
+
        lda #<k_lkeys
        ldy #>k_lkeys
        jsr gkeys
        lda #<k_lquick         ; F3: Quick, or the call that's open
        ldy #>k_lquick
        ldx online
        beq +
        lda #<k_lterm
        ldy #>k_lterm
+       jsr gkeys
        lda #<k_lfavs          ; F4: the other list (dark: no favorites)
        ldy #>k_lfavs
        ldx favon
        beq +
        lda #<k_llist
        ldy #>k_llist
        bne ++
+       ldx #0                  ; (favmap counts only on their own list)
        stx fmx
-       ldx fmx
        cpx nboards
        beq +
        txa
        jsr recptr
        ldy #R_FAV
        lda (dp), y
        bne lsomefav
        inc fmx
        bne -
lsomefav
        lda #<k_lfavs
        ldy #>k_lfavs
        ldx #1
        bne +++
+       lda #<k_lnofav
        ldy #>k_lnofav
        ldx #0
+++     stx lanyfav
++      jsr gkeys
        lda cfdirty             ; settings not saved: a * before Config
        beq +
        lda #<gt_lstar
        ldy #>gt_lstar
        jsr gtext
+       lda cfcols
        bne +
        lda #<gt_lhead
        ldy #>gt_lhead
        jsr gtext
+       jsr lsee
        jsr lrows
        jsr linfo
        lda $a2
        sta lmst
        jsr lstat

lkeys   jsr GETIN
        ldx lmsg                ; (Favorited: 3 seconds, or a key)
        beq ++
        cmp #0
        bne +
        lda $a2
        sec
        sbc lmst
        cmp #170
        bcc lkeys
        lda #0
+       pha
        lda #0
        sta lmsg
        jsr lstat
        pla
++      cmp #0
        beq lkeys
        ldx #lktabe - lktab - 1 ; the keys with a job
-       cmp lktab, x
        beq +
        dex
        bpl -
        !ifdef TESTKEY {        ; (test builds: @ shows the crash screen; with
        cmp #'@'                ; X $ff it knows this one: crash.asm, where)
        bne *+3
        brk
        }
        jmp lletter
+       txa
        asl
        tax
        lda lkgo + 1, x
        pha
        lda lkgo, x
        pha
        lda lfind               ; (what was looked for is done with)
        beq +
        cpx #(lkdel - lktab) * 2
        beq +
        lda #0
        sta lfind
        jsr lstat
+       rts
lktab   !byte $0d, $85, $89, $86, $8a, $87, $8b, $88, $8c, '*'
lkdel   !byte $14
lkmove  !byte $11, $91, $1d, $9d, '+', '-', $13, $01
lktabe
lkgo    !word ldial - 1, ldial - 1, ledit - 1, lquick - 1, lfavs - 1, lconf - 1
        !word labout - 1, lhelp - 1, lquit - 1, lfav - 1, ldel - 1
        !word ldown - 1, lup - 1, lright - 1, lleft - 1, lpgdn - 1, lpgup - 1, lhome - 1, svofk - 1

ldial   jsr lonadd
        bcs +
        jmp bldial
+
ledit   lda $028d               ; (C= F1, Menu: the last call's Session page)
        and #2
        beq +
        lda haveterm
        beq lkeysj
        jmp sessin
+       jmp edit
lquick  lda online              ; F3: Quick, or Term (the board's own screen)
        bne +
        jmp address
+       jmp backterm
lconf   jmp config
labout  jmp about
lhelp   jmp help
lquit   jmp quit
lfavs   lda favon
        bne +
        lda lanyfav
        beq lkeysj
+       lda favon
        eor #1
        sta favon
        lda #0
        sta sel
        sta ltop
        jmp blist_
lkeysj  jmp lkeys
; lonadd: carry set on Add a Board (or no board at all)
lonadd  lda sel
        cmp lboards
        rts

; *: a favorite, or not any more (favs.asm, with the call's part)
lfav    jsr lonadd
        bcs lkeysj
        jmp favtog
lagain  jmp blist_
; DEL: the last letter looked for; or the board, taken out (asked first)
ldel    lda lfind
        beq +
        dec lfind
        jsr lsearch
        jmp lkeys
+       jsr lonadd
        bcs lkeysj
        lda #<d_del
        ldy #>d_del
        jsr laskn
        bcs lagain
        jmp bldel
; laskn: the box at A/Y about the board the cursor's on (its name: 3)
laskn   pha
        tya
        pha
        lda sel
        jsr bmapr
        lda dp
        sta gtsrc
        lda dp + 1
        sta gtsrc + 1
        pla
        tay
        pla
        jsr gdlg
        lda #<bname
        sta gtsrc
        lda #>bname
        sta gtsrc + 1
        rts

; moving
ldown   lda #1
        ldx cfcols
        beq lby
        lda #2
lby     clc                     ; on by A
        adc sel
        cmp lsn
        bcc lgo
        lda cfcols              ; (past the end: the last, in one column)
        bne lkeysk
        ldx lsn
        dex
        txa
lgo     cmp sel
        beq lkeysk
        jsr lmoved
        jmp lkeys
; lmoved: the cursor to line A: only what changes is drawn
lmoved  ldx sel
        stx lold
        sta sel
        jsr lsee
        bcc +
        jsr lscrol
        bcc +
        jsr lrows
        jmp ++
+       ldx lold
        jsr lrow
        ldx sel
        jsr lrow
++      jsr linfo
        jsr lstat
        clc
        rts
lright  lda cfcols
        beq lkeysk
        lda #1
        bne lby
lup     lda #1
        ldx cfcols
        beq +
        lda #2
+
lbyup   sta lold                ; back by A
        lda sel
        sec
        sbc lold
        bcs lgo
        lda cfcols
        bne lkeysk
        lda #0
        beq lgo
lleft   lda cfcols
        beq lkeysk
        lda #1
        bne lbyup
lkeysk  jmp lkeys
lpgdn   jsr lpage
        clc
        adc sel
        bcs +
        cmp lsn
        bcc lgo
+       ldx lsn
        dex
        txa
        jmp lgo
lpgup   jsr lpage
        sta lold
        lda sel
        sec
        sbc lold
        bcs lgoj
lhome   lda #0
lgoj    jmp lgo
lpage   lda #L1ROWS
        ldx cfcols
        beq +
        lda #L2PAGE
+       rts

; a letter or a digit: the first name that starts with what was typed
lletter cmp #$c1
        bcc +
        cmp #$db
        bcs lkeysk
        and #$7f
+       cmp #$41
        bcc +
        cmp #$5b
        bcs lkeysk
        ora #$20
        bne ++
+       cmp #$20
        bcc lkeysk
        bne ++
        ldx lfind               ; (a space: not the first)
        beq lkeysk
++      ldx lfind
        cpx #12
        bcs lkeysk
        sta lfbuf, x
        inc lfind
        jsr lsearch
        bcc +
        dec lfind               ; (none: not taken)
+       jmp lkeys
; lsearch: to the first board whose name starts with lfbuf; carry set if
; there's none
lsearch lda #0
        sta lfx
lsnext  ldx lfx
        cpx lboards
        bcs lsret
        txa
        jsr bmapr
        ldy #0
-       cpy lfind
        beq +
        lda (dp), y
        jsr lower
        cmp lfbuf, y
        bne ++
        iny
        bne -
++      inc lfx
        bne lsnext
+       lda lfx
        jmp lmoved
lsret   rts

; lsee: ltop so that sel shows; carry set if it changed
lsee    lda ltop
        sta lot
        lda cfcols
        bne lsee2
        lda lsn                 ; (a shorter list: no blank lines under it)
        sec
        sbc #L1ROWS
        bcs +
        lda #0
+       cmp ltop
        bcs +
        sta ltop
+       lda sel
        cmp ltop
        bcc ++
        sec
        sbc #L1ROWS - 1
        bcc +
        cmp ltop
        bcc +
++      sta ltop
+       jmp lsee9
lsee2   lda #0                  ; two columns: whole pages
        sta lpgn
-       sta ltop
        clc
        adc #L2PAGE
        bcs lsee9
        cmp sel
        beq +
        bcs lsee9
+       inc lpgn
        bne -
lsee9   lda ltop
        cmp lot
        beq +
        sec
        rts
+       clc
        rts

; lscrol: one line on, or back: the rows moved, not all drawn again (carry
; set: more than that)
lscrol  lda cfcols
        bne lscno
        ldx #L1TOP + 1
        ldy #L1TOP
        lda ltop
        sbc lot                 ; (carry: set by lsee)
        cmp #1
        beq lscdn
        cmp #$ff
        bne lscno
        ldx #L1TOP + L1ROWS - 2
        ldy #L1TOP + L1ROWS - 1
-       jsr shmov
        dey
        dex
        cpx #L1TOP
        bcs -
        bcc lscbar
lscdn   jsr shmov
        iny
        inx
        cpx #L1TOP + L1ROWS
        bne lscdn
lscbar  jsr lrbar
        clc
        rts
lscno   sec
        rts

; lrows: every line on the screen, and the scroll bar
lrows   lda ltop
        sta lcur
        jsr lpage
        sta lleftn
-       ldx lcur
        jsr lrow
        inc lcur
        dec lleftn
        bne -
        lda cfcols
        bne lsnone
lrbar   lda ltop                ; (one column: the scroll bar)
        ldx lsn
        ldy #L1TOP
        jmp scrlbar
lsnone  rts

; lrow: line X, if it's on the screen: blank past the end, the cursor's in
; a cyan bar, a favorite's heart before it
lrow    stx lent
        lda cfcols
        bne lrow2
        txa
        sec
        sbc ltop
        clc
        adc #L1TOP
        sta prow
        lda #2
        sta lxcol
        lda #37
        bne lrowb
lrow2   txa
        sec
        sbc ltop
        lsr
        php
        clc
        adc #L2TOP
        sta prow
        plp
        lda #2
        ldx #18
        bcc +
        lda #21
+       sta lxcol
        txa
lrowb   sta lwid
        tax                     ; its text in tbuf
        lda #0
        sta tbuf, x
        lda #' '
-       sta tbuf - 1, x
        dex
        bne -
        lda #' '
        sta lheart
        lda lent
        cmp lsn
        bcs lrput
        cmp lboards
        bcs lradd
        jsr bmapr
        ldy #R_FAV
        lda (dp), y
        beq +
        lda favon               ; (their own list: no hearts)
        bne +
        lda #G_HEART
        sta lheart
+       ldy #0
-       lda (dp), y
        beq +
        sta tbuf, y
        iny
        cpy #22
        beq +
        cpy lwid
        bne -
+       lda cfcols
        bne lrput
        jsr lport               ; the port, its last digit at 26
        lda #27
        sec
        sbc llen
        tay
        ldx #0
-       lda numtxt, x
        beq +
        sta tbuf, y
        inx
        iny
        bne -
+       jsr lkind
        ldy #0
-       lda (zd), y
        beq +
        sta tbuf + 28, y
        iny
        bne -
+       jsr lcols
        sta tbuf + 34
        lda #'0'
        sta tbuf + 35
        bne lrput
lradd   ldx #0
-       lda t_ladd, x
        beq lrput
        sta tbuf, x
        inx
        bne -
lrput   ldx prow                ; (out of sight, then on the screen at once)
        jsr shbeg
        lda #RED
        sta pcl
        ldx lxcol
        dex
        stx pcolm
        lda lheart
        jsr putc
        ldx #LGREY
        ldy #0
        lda lent
        cmp lboards
        bcc +
        ldx #LBLUE
+       cmp sel
        bne +
        ldx #CYAN
        ldy #$80
+       stx pcl
        sty prev
        jsr tbprint
        lda #0
        sta prev
        jmp shend
; lport: numtxt = the port of the record at dp (dp kept), llen its length
lport   lda dp
        pha
        lda dp + 1
        pha
        ldy #R_PORT
        lda (dp), y
        sta num
        iny
        lda (dp), y
        sta num + 1
        lda #0
        sta num + 2
        jsr numstr
        ldx #$ff
-       inx
        lda numtxt, x
        bne -
        stx llen
        pla
        sta dp + 1
        pla
        sta dp
        rts
; lcols: A = the first digit of its columns (40, 80)
lcols   ldy #R_COLS
        lda (dp), y
        ldx #'4'
        cmp #80
        bne +
        ldx #'8'
+       txa
        rts

; linfo: the hint line: where the board is, and how it's called (two
; columns: its port, type and columns)
linfo   jsr lonadd
        bcc +
        lda #<t_lhadd
        ldy #>t_lhadd
        ldx #LHINT
        jmp hint
+       lda sel
        jsr bmapr
        lda cfcols
        bne linfo2
        ldy cfcon               ; how it's called: Config's Connect With
        ldx lmdlo, y
        lda lmdhi, y
        jmp lifact
linfo2  jsr lkind               ; "C64, 40 Col"
        ldx #0
        ldy #0
-       lda (zd), y
        beq +
        sta lfact, x
        inx
        iny
        bne -
+       stx lcur
        jsr lcols
        ldx lcur
        pha
        ldy #0
-       lda t_lcol, y
        sta lfact, x
        beq +
        inx
        iny
        bne -
+       pla
        sta lfact - 6, x
        ldx #<lfact
        lda #>lfact
lifact  stx zs                  ; the fact, ending in column 37
        sta zs + 1
        ldx #0                  ; the address, all of it: a long one takes
        ldy #R_HOST             ; the fact's place
-       lda (dp), y
        beq +
        sta tbuf, x
        iny
        inx
        cpx #36
        bne -
+       lda cfcols
        beq +
        stx lcur                ; and :port
        jsr lport
        ldx lcur
        lda #':'
        ldy #0
-       cpx #36
        bcs +
        sta tbuf, x
        inx
        lda numtxt, y
        iny
        cmp #0
        bne -
+       lda #0
        sta tbuf, x
        ldx #LHINT
        jmp hintnf
lmdlo   !byte <t_lnet, <t_lswde, <t_lswdf, <t_lup96, <t_lzimo, <t_lnorm
lmdhi   !byte >t_lnet, >t_lswde, >t_lswdf, >t_lup96, >t_lzimo, >t_lnorm

; lstat: the status bar: which list, or the call that's open, or what's
; typed to look for; and where in the list this is
lstat   ldx #LBAR
        jsr barbeg
        ldx #0                  ; lfact: "Board 10/25", "Page 1/2"
        jsr lonadd
        lda cfcols
        bne lsp
        bcs lsadd
        lda #<t_lboard
        ldy #>t_lboard
        jsr lput
        lda sel
        clc
        adc #1
        jsr lputn
        lda lboards
lsof    pha
        lda #'/'
        sta lfact, x
        inx
        pla
        jsr lputn
        jmp lsleft
lsp     lda #<t_lpage
        ldy #>t_lpage
        jsr lput
        lda lpgn
        clc
        adc #1
        jsr lputn
        ldy #0                  ; how many pages
        lda lsn
-       iny
        sec
        sbc #L2PAGE
        beq +
        bcs -
+       tya
        jmp lsof
lsadd   lda lboards
        jsr lputn
        lda #<t_lboards
        ldy #>t_lboards
        jsr lput
lsleft  stx lrlen
        ldy lmsg                ; the left one, to tbuf: what * did
        beq +
        lda t_lmlo - 1, y
        ldy #>t_lfved
        jsr lputt
        stx lcur
        lda lmsgb
        jsr recptr
        ldx lcur
        ldy #R_NAME
-       lda (dp), y
        sta tbuf, x
        beq lsgrn
        inx
        iny
        bne -
+       ldx #0
        lda lfind
        beq +
-       lda t_lfind, x
        beq ++
        sta tbuf, x
        inx
        bne -
++      ldy #0
-       lda lfbuf, y
        sta tbuf, x
        inx
        iny
        cpy lfind
        bne -
        lda #YELLOW
        bne lsl9
+       lda online
        ora haveterm
        beq ++
        lda #<t_lonl
        ldy #>t_lonl
        ldx online
        bne +
        lda #<t_loffl
        ldy #>t_loffl
+       jsr lputt
        ldy #0
-       lda bname, y
        beq +
        sta tbuf, x
        inx
        iny
        cpx #32
        bne -
+       ldy online
        bne lsgrn
        lda #LRED
        bne lsl9
lsgrn   lda #LGREEN
        bne lsl9
++      lda #<t_lall
        ldy #>t_lall
        ldx favon
        beq +
        lda #<t_lfavw
        ldy #>t_lfavw
+       jsr lputt
        lda #LBLUE
lsl9    pha
        lda #0
        sta tbuf, x
        txa                     ; both, if there's room: 3 + left + 2 + 1
        clc                     ; + right + 2 at most 38
        adc lrlen
        cmp #31
        bcs +
        lda #<lfact
        sta dp
        lda #>lfact
        sta dp + 1
        lda #LBLUE
        ldy #2
        jsr baritem
+       lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        pla
        ldy #0
        jsr baritem
        jmp barend
; lput: the text at A/Y to lfact from X on; lputn: the number A; lputt: the
; text at A/Y to tbuf from the start (X past it)
lput    sta zs
        sty zs + 1
        ldy #0
-       lda (zs), y
        sta lfact, x
        beq +
        inx
        iny
        bne -
+       rts
lputn   stx lcur
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        ldx lcur
        lda #<numtxt
        ldy #>numtxt
        bne lput                ; (always)
lputt   sta zs
        sty zs + 1
        ldy #0
-       lda (zs), y
        beq +
        sta tbuf, y
        iny
        bne -
+       tya
        tax
        rts

lmst    !byte 0                 ; (when what * did went up)
lboards !byte 0
lsn     !byte 0
lanyfav !byte 0
lfind   !byte 0                 ; how many letters are looked for
lfbuf   !fill 12, 0
lfx     !byte 0
lold    !byte 0
lot     !byte 0
lpgn    !byte 0
lcur    !byte 0
lleftn  !byte 0
lent    !byte 0
lxcol    !byte 0
lwid    !byte 0
lheart  !byte 0
llen    !byte 0
lrlen   !byte 0
lfact   !fill 20, 0

; its texts
t_ltitle !raw "Board List", 0
t_lfavt !raw "Board List: Favorites", 0
t_ladd  !raw "+ Add a Board", 0
t_lhadd !raw "RETURN adds a board to the list.", 0
t_lnet  !raw "Network", 0
t_lswde !raw "SwiftLink $DE00", 0
t_lswdf !raw "SwiftLink $DF80", 0
t_lzimo !raw "Zimodem", 0
t_lnorm !raw "Normal Modem", 0
t_lup96 !raw "UP9600", 0
t_lcol  !raw ", ?0 Col", 0
t_lboard !raw "Board ", 0
t_lboards !raw " Boards", 0
t_lpage !raw "Page ", 0
t_lfind !raw "Find: ", 0
t_lmlo  !byte <t_lfved, <t_lrmvd
t_lfved !raw "Favorited: ", 0
t_lrmvd !raw "Removed: ", 0
        !if >t_lfved != >t_lrmvd { !error "list.asm: * 's words cross a page" }
t_lonl  !raw "Online: ", 0
t_loffl !raw "Offline: ", 0
t_lall  !raw "All Boards", 0
t_lfavw !raw "Favorites", 0
gt_lhead !byte 2, 2, DGREY
        !raw "Name", 0
        !byte 2, 25, DGREY
        !raw "Port Type Col", 0
        !byte $ff
k_lkeys !raw 1, "1Dial", 0, 21, "5Config", 0, 31, "7Help", 0
        !raw $81, "2Edit", 0, $95, "6About", 0, $9f, "8Quit", 0, 0
k_lquick !raw 11, "3Quick", 0, 0
k_lterm !raw 11, "3Term", 0, 0
k_lfavs !raw $8b, "4Favs", 0, 0
k_llist !raw $8b, "4List", 0, 0
k_lnofav !raw $cb, "4Favs", 0, 0
gt_lstar !byte 23, 23, YELLOW
        !raw "*", 0
        !byte $ff
