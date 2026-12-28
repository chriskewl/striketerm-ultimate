; edit.asm: the edit screen (F2): part 4 of stu.ovl (PART 3), run
; at OVL from the REU (partload 3; ovlparts.asm's OVL + 5 deletes board A)
; ------------------------------------------------------------------ the edit screen (F2)
; edits the board's record in RECBUF (ebuf); F1 saves it to the file,
; F7 twice takes it away, <- goes back without saving. The last line of the
; list (Add a board) makes a new one.
NFIELDS = 12                    ; rows: erow (the board 3-9, notes 11,
                                ; hotkeys 13-16)
EVAL    = 11                    ; values from column 11
EWIDE   = 27                    ; columns a value shows in

edit_   lda sel             ; (Add a board, after Quick Connect: a new
        jsr bmap                ; board, at the end; favorites: its board)
        cmp nboards
        bcc edold
        lda nboards
edold   sta eidx
        cmp nboards
        bne +
        lda nboards             ; a new board: room for one?
        cmp maxb
        bcc ++
        jmp boardlist
++      lda #1
        sta enew
        lda #0                  ; empty, telnet's port, C64, 40
        tay
-       sta ebuf, y
        iny
        bne -
        lda #23
        sta ebuf + R_PORT
        lda #40
        sta ebuf + R_COLS
        jmp +++
+       lda #0
        sta enew
        lda eidx
        jsr recptr              ; (to RECBUF: edited there)
+++     lda ebuf + R_PORT       ; the port as text
        sta num
        lda ebuf + R_PORT + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr numstr
        ldy #0
-       lda numtxt, y
        sta eport, y
        beq +
        iny
        bne -
+       lda #0
        sta efld
        sta edel
        jsr cls
        jsr header
        lda #<t_editt
        sta dp
        lda #>t_editt
        sta dp + 1
        ldy enew
        beq +
        lda #<t_newt
        sta dp
        lda #>t_newt
        sta dp + 1
+       ldx #1
        lda #WHITE
        jsr bar
        lda #0                  ; every field once
        sta efx
-       jsr efield
        inc efx
        lda efx
        cmp #NFIELDS
        bne -
        jsr ehelp
        lda enew                ; "Board 3 of 10" / "New board"
        beq +
        lda #<t_newb
        sta dp
        lda #>t_newb
        sta dp + 1
        ldx #22
        lda #LBLUE
        jsr bar
        jmp ++
+       ldx eidx
        inx
        stx num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        jsr tbstart
        lda #<t_of
        ldy #>t_of
        jsr tbadd
        ldx tblen               ; (numstr writes over numtxt)
        stx tbkeep
        lda nboards
        sta num
        jsr numstr
        lda #<numtxt
        ldy #>numtxt
        jsr tbadd
        lda #<t_boardw          ; "Board " in front
        sta zs
        lda #>t_boardw
        sta zs + 1
        jsr tbfront
        jsr tbbar
++
        +fkey 23, 0, t_f1, t_save, 1
        +fkeyw 23, 15, t_crsr, t_fieldw, 1, 5
        lda enew
        bne +
        +fkey 23, 31, t_f7, t_delete, 1
+       +fkey 24, 33, t_f8, t_backw, 1
ekeys   jsr GETIN
        beq ekeys
        sta ekey
        cmp #$11                ; CRSR down / up: the next field
        bne +
        lda efld
        cmp #NFIELDS - 1
        beq ekeys
        sta elast
        inc efld
        jmp emoved
+       cmp #$91
        bne +
        lda efld
        beq ekeys
        sta elast
        dec efld
        jmp emoved
+       cmp #$8c                ; F8 (or <-): back, nothing saved
        beq ++
        cmp #$5f
        bne +
++
        jmp boardlist
+       cmp #$85                ; F1: save
        bne +
        jmp esave
+       cmp #$88                ; F7 (twice): take the board away
        bne +
        lda enew
        bne ekeys
        lda edel
        bne ++
        inc edel
        jsr eclr
        +put 20, 2, YELLOW, t_delask
        jmp ekeys
++      jmp edelete
+       lda edel                ; any other key: no deleting
        beq +
        lda #0
        sta edel
        jsr ehelp
+       ldx efld
        lda ekind, x
        cmp #2
        bcs *+5
        jmp etext
        lda ekey                ; type / columns: RETURN, space, CRSR
        cmp #$0d                ; left or right changes it
        beq +
        cmp #' '
        beq +
        cmp #$1d
        beq +
        cmp #$9d
        beq +
        jmp ekeys
+       ldx efld
        lda ekind, x
        cmp #4                  ; connect: the network <-> the modem
        bne +
        lda ebuf + R_MODEM
        eor #1
        sta ebuf + R_MODEM
        jmp eshow
+       cmp #2
        beq +
        lda ebuf + R_TYPE       ; columns: 40 or 80 on a C64 board (ANSI's
        bne ++++                ; are 80)
        lda ebuf + R_COLS
        eor #40 XOR 80          ; (40 <-> 80)
        sta ebuf + R_COLS
        jmp eshow
++++    jmp ekeys
+       lda ebuf + R_TYPE       ; C64 -> ANSI -> ANSI UTF-8 -> VT102 -> VT52
        beq ++                  ; -> C64
        cmp #2
        bne +++++
        inc ebuf + R_TYPE       ; VT102 -> VT52
        jmp eshow
+++++   bcs +
        lda ebuf + R_CSET
        bne +++
        inc ebuf + R_CSET       ; ANSI -> ANSI UTF-8
        jmp eshow
+++     lda #2                  ; ANSI UTF-8 -> VT102 (UTF-8, 80 columns)
        sta ebuf + R_TYPE
        jmp eshow
+       lda #0                  ; -> C64, 40 columns
        sta ebuf + R_TYPE
        sta ebuf + R_CSET
        lda #40
        sta ebuf + R_COLS
        jmp eshowc
++      lda #1                  ; -> ANSI, 80 columns
        sta ebuf + R_TYPE
        lda #0
        sta ebuf + R_CSET
        lda #80
        sta ebuf + R_COLS
eshowc  lda #5                  ; (the columns line too)
        sta efx
        jsr efield
eshow   lda efld
        sta efx
        jsr efield
        jmp ekeys
etext   lda ekey                ; text: DEL takes the last character away
        cmp #$14
        bne +
        jsr eptr
        ldy elen
        beq ekeys2
        dey
        lda #0
        sta (zd), y
        jmp eshow
+       cmp #$0d                ; RETURN: the next field
        bne +
        lda efld
        cmp #NFIELDS - 1
        beq ekeys2
        sta elast
        inc efld
        jmp emoved
+       ldx efld
        lda ekind, x
        beq +
        lda ekey                ; port: digits
        cmp #'0'
        bcc ekeys2
        cmp #'9' + 1
        bcs ekeys2
        jmp ++
+       lda ekey
        jsr pet2txt
        beq ekeys2
++      sta ekey
        jsr eptr
        ldx efld
        lda elen
        cmp emax, x
        bcs ekeys2
        tay
        lda ekey
        sta (zd), y
        iny
        lda #0
        sta (zd), y
        jmp eshow
ekeys2  jmp ekeys
emoved  lda elast                ; redraw the field left and the one now on
        sta efx
        jsr efield
        lda efld
        sta efx
        jsr efield
        jsr ehelp
        jmp ekeys

; eptr: zd = the text of field efld, elen = its length
eptr    ldx efld
        lda eofs, x
        cmp #$ff
        bne +
        lda #<eport
        sta zd
        lda #>eport
        sta zd + 1
        jmp ++
+       clc
        adc #<ebuf
        sta zd
        lda #>ebuf
        adc #0
        sta zd + 1
++      ldy #0
-       lda (zd), y
        beq +
        iny
        bne -
+       sty elen
        rts

; efield: field efx's line: its name, and its value (the field being edited
; in white, with a cursor on text)
efield  ldx efx
        lda erow, x
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        ldx efx
        lda #2
        sta pcolm
        lda #MGREY
        cpx efld
        bne +
        lda #WHITE
+       sta pcl
        lda enamelo, x
        sta dp
        lda enamehi, x
        sta dp + 1
        jsr prints
        lda #EVAL
        sta pcolm
        lda #LGREY
        ldx efx
        cpx efld
        bne +
        lda #WHITE
+       sta pcl
        lda ekind, x
        cmp #2
        bcs *+5
        jmp eftext
        cmp #4                  ; connect: Network / Modem
        bne ++++
        lda #<t_cnet
        ldy #>t_cnet
        ldx ebuf + R_MODEM
        beq +
        lda #<t_cmdm
        ldy #>t_cmdm
+       sta dp
        sty dp + 1
        jmp efvp
++++    cmp #2
        bne +
        lda ebuf + R_TYPE       ; type: the kind's name
        beq ++
        cmp #2                  ; (VT102: kind 3, VT52: 4)
        bcc +++
        adc #0
        bne ++
+++     lda ebuf + R_CSET
        clc
        adc #1
++      jsr typetxt
        jmp ++
+       lda ebuf + R_COLS       ; columns
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
++
efvp    jsr prints
        ldx efx
        cpx efld
        bne +
        lda ekind, x            ; (the hint: on the type, connect, and a
        cmp #2                  ; C64 board's columns)
        beq ++++
        cmp #4
        beq ++++
        cmp #3
        bne +
        lda ebuf + R_TYPE
        bne +
++++
        lda pcolm
        clc
        adc plen
        adc #2
        sta pcolm
        lda #DGREY
        sta pcl
        lda #<t_change
        sta dp
        lda #>t_change
        sta dp + 1
        jsr prints
+       rts
eftext  lda efld                ; the text, its end if it's too long
        pha
        lda efx
        sta efld
        jsr eptr
        pla
        sta efld
        lda zd
        sta dp
        lda zd + 1
        sta dp + 1
        lda elen
        sec
        sbc #EWIDE - 1
        bcc +
        beq +
        clc
        adc dp
        sta dp
        bcc +
        inc dp + 1
+       jsr prints
        ldx efx
        cpx efld
        bne +
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #$a0                ; the cursor
        jsr putc
+       ldx efx                 ; an empty Save to: the default, in grey
        lda eofs, x
        cmp #R_SAVE
        bne +
        lda elen
        bne +
        lda #EVAL
        sta pcolm
        ldx efx
        cpx efld
        bne ++
        lda #EVAL + 2           ; (after the cursor)
        sta pcolm
++      lda #DGREY
        sta pcl
        lda #<t_dfdef
        sta dp
        lda #>t_dfdef
        sta dp + 1
        jsr prints
+       rts

; ehelp: a line about the field being edited
ehelp   jsr eclr
        ldx efld
        lda ehelplo, x
        sta dp
        lda ehelphi, x
        sta dp + 1
        lda #20                 ; (above the bar, a row apart from it)
        sta prow
        lda #2
        sta pcolm
        lda #MGREY
        sta pcl
        jmp prints

esave   lda ebuf + R_NAME       ; a name and a host are needed
        bne +
        lda #<t_needname
        ldx #>t_needname
        bne emsg
+       lda ebuf + R_HOST
        bne +
        lda #<t_needhost
        ldx #>t_needhost
        bne emsg
+       lda #<eport             ; the port from its text (none: telnet's)
        sta zs
        lda #0
        sta port
        sta port + 1
        ldy #0
-       lda eport, y
        beq +
        sec
        sbc #$30
        jsr port10
        bcs eporthi
        iny
        bne -
+       lda #<(ebuf + R_HOST)   ; (typed in the address: from there)
        sta dp
        lda #>(ebuf + R_HOST)
        sta dp + 1
        jsr hostport
        bcc +
eporthi lda #<t_porthi
        ldx #>t_porthi
emsg    pha                     ; a message under the fields: A/X
        txa
        pha
        jsr eclr
        lda #20
        sta prow
        lda #2
        sta pcolm
        lda #YELLOW
        sta pcl
        pla
        sta dp + 1
        pla
        sta dp
        jsr prints
        jmp ekeys
+       lda port
        ora port + 1
        bne +
        lda ebuf + R_MODEM      ; (a modem's: none, for a phone number)
        bne +
        lda #23
        sta port
+       lda port
        sta ebuf + R_PORT
        lda port + 1
        sta ebuf + R_PORT + 1
        lda enew                ; where it goes
        beq +
        lda nboards
        sta eidx
        inc nboards
+       lda favon               ; (the cursor on it, unless favorites:
        bne edfav               ; there it stays where it was)
        lda eidx
        sta sel
edfav   lda eidx            ; (RECBUF back to the REU, as record eidx)
        sta recidx
        jsr recput
        jmp esaved              ; (to the file: boards.asm, shared with CONFIG)

; edelete: board eidx taken out of the list (the ones after it move up)
edelete lda eidx
        sta ei
-       lda ei
        clc
        adc #1
        cmp nboards
        bcs +
        jsr recptr              ; record ei + 1 -> record ei
        lda ei
        jsr recto
        inc ei
        jmp -
+       dec nboards
        jmp esaved
ei      !byte 0

; pet2txt: a key as ASCII text for a name or a folder (0: not allowed)
pet2txt cmp #$41
        bcc +
        cmp #$5b
        bcs +
        ora #$20                ; letters, typed unshifted: lowercase
        rts
+       cmp #$c1
        bcc +
        cmp #$db
        bcs +
        and #$7f                ; shifted letters: capitals
        rts
+       cmp #$20
        bcc +
        cmp #$40                ; space, digits, punctuation
        bcc ++
        cmp #$40                ; @
        beq ++
        cmp #$5b                ; [ and ]
        beq ++
        cmp #$5d
        beq ++
+       lda #0
++      rts

eidx    !byte 0
enew    !byte 0
efld    !byte 0
efx     !byte 0
elast   !byte 0
edel    !byte 0
ekey    !byte 0
elen    !byte 0
ebuf    = RECBUF                ; (the record, fetched: F8 leaves the REU's
                                ; as it was, F1 puts this back)
eport   !fill 8, 0

; the fields: name, host, port, type, columns, save to, notes, hotkeys 1-4
; (0 text, 1 digits, 2 type: C64 / ANSI / ANSI UTF-8, 3 columns: shown,
; set by the type)
ekind   !byte 0, 0, 1, 4, 2, 3, 0, 0, 0, 0, 0, 0
emax    !byte NAMEMAX, HOSTMAX, 5, 0, 0, 0, SAVEMAX, NOTEMAX, KEYMAX, KEYMAX, KEYMAX, KEYMAX
eofs    !byte R_NAME, R_HOST, $ff, R_MODEM, R_TYPE, R_COLS, R_SAVE, R_NOTE, R_KEY1, R_KEY2, R_KEY3, R_KEY4
erow    !byte 3, 4, 5, 6, 7, 8, 9, 11, 13, 14, 15, 16
enamelo !byte <t_fname, <t_fhost, <t_fport, <t_fconn, <t_ftype, <t_fcols, <t_fsave, <t_fnote, <t_fk1, <t_fk2, <t_fk3, <t_fk4
enamehi !byte >t_fname, >t_fhost, >t_fport, >t_fconn, >t_ftype, >t_fcols, >t_fsave, >t_fnote, >t_fk1, >t_fk2, >t_fk3, >t_fk4
ehelplo !byte <t_hlname, <t_hlhost, <t_hlport, <t_hlconn, <t_hltype, <t_hlcols, <t_hlsave, <t_hlnote, <t_hlkey, <t_hlkey, <t_hlkey, <t_hlkey
ehelphi !byte >t_hlname, >t_hlhost, >t_hlport, >t_hlconn, >t_hltype, >t_hlcols, >t_hlsave, >t_hlnote, >t_hlkey, >t_hlkey, >t_hlkey, >t_hlkey

t_editt !raw "Edit Board", 0
t_newt  !raw "New Board", 0
t_newb  !raw "New board", 0
t_boardw !raw "Board ", 0
tbkeep  !byte 0

; tbfront: the text at zs (6 bytes: "Board ") put in front of tbuf
tbfront ldx tblen
-       lda tbuf, x             ; (from the end, with its 0)
        sta tbuf + 6, x
        dex
        bpl -
        ldy #5
-       lda (zs), y
        sta tbuf, y
        dey
        bpl -
        lda tblen
        clc
        adc #6
        sta tblen
        rts
t_delete !raw "Delete", 0
t_change !raw "(RETURN changes)", 0
t_fname !raw "Name", 0
t_fhost !raw "Host", 0
t_fport !raw "Port", 0
t_fconn !raw "Connect", 0
t_cnet  !raw "Network", 0
t_cmdm  !raw "Modem", 0
t_ftype !raw "Type", 0
t_fcols !raw "Columns", 0

t_fsave !raw "Save To", 0
t_fnote !raw "Notes", 0
t_fk1   !raw "Hotkey 1", 0
t_fk2   !raw "Hotkey 2", 0
t_fk3   !raw "Hotkey 3", 0
t_fk4   !raw "Hotkey 4", 0
t_hlnote !raw "Anything: shown on its Session page.", 0
t_hlkey !raw "Sent with RETURN: Session page, 1-4.", 0
t_hlname !raw "What the list calls it.", 0
t_hlhost !raw "Its address, as bbs.example.com.", 0
t_hlport !raw "Telnet's is 23; C64 boards often 6400.", 0
t_hltype !raw "C64 PETSCII, ANSI PC, VT UNIX.", 0
t_hlconn !raw "Modem: dials ATDT host:port.", 0
t_hlcols !raw "C64: 40, or 80 for C128 boards.", 0
t_hlsave !raw "Where its downloads go.", 0
t_dfdef !raw "downloads/ (default)", 0
t_delask !raw "Press F7 again to take it away.", 0
t_needname !raw "It needs a name.", 0
t_needhost !raw "It needs a host.", 0
t_of    !raw " of ", 0
