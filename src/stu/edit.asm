; StrikeTerm Ultimate - Edit Board and New Board (F2): part 3 of stu.ovl, run
; at OVL, to Chris Kewl's GUI Standard (OVL + 5: board A deleted, the list's)
; by Chris Kewl
;
; Edits the board's record in RECBUF (ebuf); eorig is how it was.
EVAL    = 13                    ; the values' column
NFIELDS = 13                    ; Name to Hotkey 4, then Delete Board

edit_   lda #$90                ; $7800 and $9000 kept, its words in
        jsr cfdma0
        lda #<(EDWREU + 5)
        sta REUADR
        lda #>(EDWREU + 5)
        sta REUADR + 1
        lda rph
        sta REUADR + 2
        lda #>CFTXT
        sta REUC64 + 1
        ldx #7
        stx REULEN + 1
        ldx #0
        stx REUC64
        stx REULEN
        stx REUCTL
        lda #$91
        sta REUCMD
        lda sel                 ; (+ Add a Board: a new one, at the end)
        jsr bmap
        cmp nboards
        bcc +
        lda nboards
+       sta eidx
        ldx #0
        cmp nboards
        bne ++
        cmp maxb                ; room for one?
        bcc +
        jmp eoutl
+       inx
++      stx enew
        txa
        beq +
        lda #0                  ; empty, telnet's port, C64, 40
        tay
-       sta ebuf, y
        iny
        bne -
        lda #23
        sta ebuf + R_PORT
        lda #40
        sta ebuf + R_COLS
        bne ++
+       lda eidx
        jsr recptr              ; (to RECBUF)
++      lda ebuf + R_PORT       ; the port as text
        sta num
        lda ebuf + R_PORT + 1
        sta num + 1
        lda #0
        sta num + 2
        sta efld
        jsr numstr
        ldy #5
-       lda numtxt, y
        sta eport, y
        sta eport0, y
        dey
        bpl -
        lda num                 ; (none: a phone number)
        ldy #0
-       lda ebuf, y
        sta eorig, y
        iny
        bne -
        lda ebuf + R_PORT
        ora ebuf + R_PORT + 1
        bne epage
        sta eport
        sta eport0

epage   jsr cls
        lda #<gt_head
        ldy #>gt_head
        jsr gtext
        ldx #0                  ; "Edit Board: WORD BBS"
        ldy #<t_newt
        lda enew
        bne +
        ldy #<t_editt
+       lda #>t_newt
        jsr eadd
        lda enew
        bne +
        ldy #<(eorig + R_NAME)
        lda #>(eorig + R_NAME)
        jsr eadd
+       lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        jsr eall
        jsr ebar
ekeys   jsr GETIN
        beq ekeys
        pha
        lda emon                ; (a message: till a key)
        beq +
        jsr ebar
+       pla
        ldx efld
        ldy ekind, x
        cmp #$11
        beq edown
        cmp #$91
        beq eup
        cmp #$0d
        bne *+5
        jmp epress
        cmp #$1d
        bne *+5
        jmp enext
        cmp #$9d
        bne *+5
        jmp eprev
        cmp #$85                ; F1 Save
        bne +
        jmp esave
+       cmp #$86                ; F3 Undo
        beq eundo
        cmp #$88                ; F7 Help
        bne +
        jsr eleave
        bcs epage2
        jsr eout
        jmp help
+       cmp #$89                ; F2, <-, RUN/STOP: back
        beq +
        cmp #$5f
        beq +
        cmp #$03
        beq +
        cpy #2                  ; a letter: typed in, from the start
        bcs ekeysb
        jsr eletter
        beq ekeys
        jmp etype
+       jsr eleave
        bcs epage2
        jmp eoutl
epage2  jmp epage
ekeysb  jmp ekeys

edown   inx
        lda #NFIELDS            ; (a new board: nothing to delete)
        sec
        sbc enew
        sta zd
        cpx zd
        bcs ekeysb
        jsr egray
        beq edown
        bne egoto
eup     dex
        bmi ekeysb
        jsr egray
        beq eup
egoto   lda efld
        stx efld
        jsr efield
eshow   lda efld
        jsr efield
        jsr ehint
        jmp ekeys

eundo   jsr echg                ; as it was
        beq ekeys2
        jsr eback
        jmp epage

epress  tya
        beq etyp0
        dey
        beq etyp0
        dey
        beq epickt
        dey
        beq epickc
        dey
        beq efav
        jmp edelask
etyp0   lda #0
        jmp etype
enext   lda #1
        !byte $2c
eprev   lda #$ff
        cpy #2
        beq estept
        cpy #3
        bne ekeys2
        cmp #1                  ; columns: 40, 80
        beq +
        lda #40
        bne ecols
+       lda #80
ecols   sta ebuf + R_COLS
        jmp eshow
estept  clc
        adc ekindn
        bmi ekeys2
        cmp #5
        bcs ekeys2
        jsr esett
        jmp eall2
efav    lda ebuf + R_FAV
        eor #1
        sta ebuf + R_FAV
        jmp eshow
ekeys2  jmp ekeys

epickt  jsr egetk               ; a box to pick from
        ldx #<t_ftype
        ldy #<t_qtype
        jsr epick
        !word knamw
        !byte 5
        bcs +
        jsr esett
+       jmp epage
epickc  lda #0
        ldx ebuf + R_COLS
        cpx #40
        beq +
        lda #1
+       ldx #<t_fcols
        ldy #<t_qcols
        jsr epick
        !word ecolw
        !byte 2
        bcs +
        tax
        lda ecoln, x
        sta ebuf + R_COLS
+       jmp epage
; epick: gpick with the title and question at X, Y; the choices' list and how
; many follow the jsr
epick   stx gpt
        sty gpq
        ldx #>t_ftype
        stx gpt + 1
        stx gpq + 1
        sta zd
        pla
        sta zs
        pla
        sta zs + 1
        ldy #3
        lda (zs), y
        sta gpn
        dey
        lda (zs), y
        sta gpo + 1
        dey
        lda (zs), y
        sta gpo
        lda zs
        clc
        adc #3
        tax
        lda zs + 1
        adc #0
        pha
        txa
        pha
        lda zd
        jmp gpick
ecoln   !byte 40, 80
ecolw   !word t_c40, t_c80
knamw   !word t_c64, t_ansi, t_ansiu, t_vt102, t_vt52

; egetk: A (and ekindn) = the record's kind, 0 to 4; esett: kind A into it
egetk   lda ebuf + R_TYPE
        beq ++
        cmp #2                  ; (VT102: 3, VT52: 4)
        bcs +
        lda ebuf + R_CSET
+       adc #1                  ; (C: 1 more for the VTs)
++      sta ekindn
        rts
esett   tax
        lda etypes, x
        sta ebuf + R_TYPE
        lda ecsets, x
        sta ebuf + R_CSET
        lda #80
        cpx #0
        bne +
        lda #40
+       sta ebuf + R_COLS
        rts
etypes  !byte 0, 1, 1, 2, 3
ecsets  !byte 0, 0, 1, 0, 0

; eleave: carry clear: go (nothing changed, or thrown away)
eleave  jsr ecany
        clc
        beq +
        lda #<d_edis
        ldy #>d_edis
        jmp gdlg
+       rts
edelask lda #<(eorig + R_NAME)
        sta gtsrc
        lda #>(eorig + R_NAME)
        sta gtsrc + 1
        lda #<d_del
        ldy #>d_del
        jsr gdlg
        ldx #<bname
        stx gtsrc
        ldx #>bname
        stx gtsrc + 1
        tax
        beq +
        jmp epage
+       jsr eout
        jmp edelete
eoutl   jsr eout
        jmp boardlist
eout    lda #$91                ; what was at $7800 and $9000 back
        jmp cfdma0

; egray: Z set if field X can't be picked (Columns: C64 only)
egray   cpx #4
        bne +
        lda ebuf + R_TYPE
        eor #$ff
        cmp #$ff
        beq +                   ; (C64: fine: Z clear below)
        lda #0
        rts
+       lda #1
        rts

; echg: Z clear if field efld (echgx: X) isn't as it was; ecany: any
echg    ldx efld
echgx   lda ekind, x
        cmp #1
        beq ecport
        bcs ecbyte
        ldy eofs, x
-       lda ebuf, y
        cmp eorig, y
        bne +
        iny
        cmp #0
        bne -
+       rts
ecport  ldy #$ff
-       iny
        lda eport, y
        cmp eport0, y
        bne +
        cmp #0
        bne -
+       rts
ecbyte  cmp #5
        beq ++
        cpx #3                  ; (Type: ANSI's two)
        bne +
        lda ebuf + R_CSET
        cmp eorig + R_CSET
        bne +++
+       ldy eofs, x
        lda ebuf, y
        cmp eorig, y
        rts
++      lda #0
+++     rts
ecany   ldx #NFIELDS - 1
-       jsr echgx
        bne +
        dex
        bpl -
        lda #0
+       rts
; eback: field efld as it was
eback   ldx efld
        lda ekind, x
        cmp #1
        beq ebport
        ldy eofs, x
        cmp #0
        bne ebbyte
-       lda eorig, y
        sta ebuf, y
        iny
        cmp #0
        bne -
        rts
ebport  ldy #5
-       lda eport0, y
        sta eport, y
        dey
        bpl -
        rts
ebbyte  lda eorig, y
        sta ebuf, y
        cpx #3
        bne +
        lda eorig + R_CSET
        sta ebuf + R_CSET
        lda eorig + R_COLS
        sta ebuf + R_COLS
+       rts

; eptr: zd = field efld's text
eptr    ldx efld
eptrx   lda ekind, x
        beq +
        lda #<eport
        sta zd
        lda #>eport
        sta zd + 1
        rts
+       lda eofs, x
        clc
        adc #<ebuf
        sta zd
        lda #>ebuf
        adc #0
        sta zd + 1
        rts

; ------------------------------------------------------------------ the page
eall2   jsr eall
        jmp ekeys
eall    lda #0
-       pha
        jsr efield
        pla
        clc
        adc #1
        cmp #NFIELDS
        bne -
ehint   ldx efld
        ldy ehelplo, x
        lda ehelphi, x
        tax
        tya
        stx zd
        ldy zd
        ldx #22
        jsr hint
        ldx #24
        jsr clrin
        lda #<k_ed
        ldy #>k_ed
        jsr gkeys
        jsr echg
        beq +
        lda #<k_edu
        ldy #>k_edu
        jmp gkeys
+       rts
; ebar: "Board 13/16"
ebar    ldx #0
        stx emon
        ldy #<t_boardw
        lda #>t_boardw
        jsr eadd
        ldy eidx
        iny
        jsr eaddn
        lda enew
        bne +
        lda #'/'
        sta tbuf, x
        inx
        ldy nboards
        jsr eaddn
+       lda #LBLUE
        ldy #1
; ebart: tbuf on the status bar in color A, Y where
ebart   pha
        tya
        pha
        ldx #23
        jsr barbeg
        lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        pla
        tay
        pla
        jsr baritem
        jmp barend
; eadd: the text at Y (low), A (high) to tbuf from X
eadd    sty zs
        sta zs + 1
        ldy #0
-       lda (zs), y
        sta tbuf, x
        beq +
        inx
        iny
        bne -
+       rts
eaddn   stx zd                  ; the number Y
        sty num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        ldx zd
        ldy #<numtxt
        lda #>numtxt
        jmp eadd

; efield: field A drawn
efield  jsr efld1
        jmp shend
efld1   sta efx
        cmp #NFIELDS - 1
        bne +
        ldx enew
        beq +
        rts
+       tax
        lda erow, x
        tax
        jsr shclr
        ldy #0
        ldx efx
        cpx efld
        bne +
        ldy #$80
+       sty esel
        jsr echgx
        beq +
        lda #1
        sta pcolm
        lda #YELLOW
        sta pcl
        lda #'*'
        jsr putc
+       ldx efx
        ldy #LGREY
        jsr egray
        sta egr
        bne +
        ldy #DGREY
+       lda esel
        beq +
        ldy #WHITE
+       sty pcl
        lda #3
        sta pcolm
        lda enamelo, x
        ldy enamehi, x
        jsr eput
        ldx efx
        lda ekind, x
        cmp #2
        bcs +
        jmp eftext
+       bne +
        jsr egetk               ; Type
        jsr typetxt
        lda dp
        ldy dp + 1
        jmp efbox
+       cmp #4
        beq efchk
        bcs efbtn
        ldy #>t_c40             ; Columns
        lda #<t_c40
        ldx ebuf + R_COLS
        cpx #40
        beq +
        lda #<t_c80
+       ldx egr
        bne efbox
        ldx #EVAL + 1           ; (gray: the number alone)
        stx pcolm
        jmp eput
efbtn   lda #LGREY
        jsr ecol
        lda #EVAL
        sta pcolm
        +rev $80
        lda #<t_edelb
        ldy #>t_edelb
        jsr eput
        +rev 0
        rts
efchk   ldy #32                 ; [ ]
        lda ebuf + R_FAV
        beq +
        ldy #$7a
+       sty zd
        lda #EVAL
        sta pcolm
        lda #$1b
        ldx #MGREY
        jsr ecput
        lda zd
        ldx #LGREEN
        jsr ecput
        lda #$1d
        ldx #MGREY
        jmp ecput
efbox   pha                     ; [the text at A/Y      v]
        tya
        pha
        lda #EVAL
        sta pcolm
        lda #$1b
        ldx #MGREY
        jsr ecput
        lda #32
        ora esel
        ldx #13
        jsr fillrow
        lda #$60
        ldx #DGREY
        jsr ecput
        lda #$1d
        ldx #MGREY
        jsr ecput
        lda #EVAL + 1
        sta pcolm
        lda #LGREY
        jsr ecol
        lda esel
        sta prev
        pla
        tay
        pla
        jsr eput
        +rev 0
        rts
ecput   pha                     ; character A in color X (lit: cyan)
        txa
        jsr ecol
        pla
        ora esel
        jmp putc
ecol    ldy esel
        beq +
        lda #CYAN
+       sta pcl
        rts
eput    sta dp
        sty dp + 1
        jsr prints
        lda pcolm
        clc
        adc plen
        sta pcolm
        rts
eftext  lda #LGREY              ; a text: its line lit
        jsr ecol
        lda #EVAL - 1
        sta pcolm
        lda #32
        ora esel
        ldx #27
        jsr fillrow
        ldx efx
        jsr eptrx
        ldy #$ff
-       iny
        lda (zd), y
        bne -
        lda #EVAL
        sta pcolm
        lda esel
        sta prev
        tya
        bne +
        cpx #6                  ; (Save To's own)
        bne ++
        lda #<t_dfdef
        ldy #>t_dfdef
        jsr eput
        jmp ++
+       sty elen                ; (its first 25: 22 and ..., if longer)
        ldy #0
-       lda (zd), y
        beq ++
        ldx elen
        cpx #26
        bcc +
        cpy #25
        bcs ++
        cpy #22
        bcc +
        lda #'.'
+       sty efx
        jsr asc2scr
        ora esel
        jsr putc
        ldy efx
        iny
        bne -
++      +rev 0
        rts

; ------------------------------------------------------------------ F1 Save
esave   ldx #0
        lda ebuf + R_NAME       ; a name and an address are needed
        beq ebad
        inx
        lda ebuf + R_HOST
        beq ebad
        lda #<eport             ; the port from its text (none: telnet's)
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
        bcs ebadp
        iny
        bne -
+       lda #<(ebuf + R_HOST)   ; (typed in the address: from there)
        sta dp
        lda #>(ebuf + R_HOST)
        sta dp + 1
        jsr hostport
        bcc +
ebadp   ldx #2
ebad    lda efld                ; what's wrong, and there
        stx efld
        jsr efield
        lda efld
        jsr efield
        jsr ehint
        ldx efld
        ldy ebmsg, x
        ldx #0
        lda #>t_needname
        jsr eadd
        lda #YELLOW
        ldy #0
        jsr ebart
        inc emon
        jmp ekeys
+       lda port
        ora port + 1
        bne +
        lda cfcon               ; (a modem's: none, for a phone number)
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
        bne +                   ; there it stays where it was)
        lda eidx
        sta sel
+       lda eidx                ; (RECBUF back to the REU, as record eidx)
        sta recidx
        jsr recput
        ldx #0
        ldy #<t_edsav
        lda #>t_edsav
        jsr eadd
        lda #YELLOW
        ldy #0
        jsr ebart
        jsr eout
        jmp esaved              ; (to the file: boards.asm)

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
esel    !byte 0
egr     !byte 0
elen    !byte 0
emon    !byte 0
ekindn  !byte 0
eport   !fill 6, 0
eport0  !fill 6, 0
ebuf    = RECBUF                ; (the record, fetched: leaving keeps the
                                ; REU's as it was, F1 puts this back)

; the fields: 0 a text, 1 the port, 2 Type, 3 Columns, 4 a checkbox, 5 a button
ekind   !byte 0, 0, 1, 2, 3, 4, 0, 0, 0, 0, 0, 0, 5
emax    !byte NAMEMAX, HOSTMAX, 5, 0, 0, 0, SAVEMAX, NOTEMAX, KEYMAX, KEYMAX, KEYMAX, KEYMAX
eofs    !byte R_NAME, R_HOST, 0, R_TYPE, R_COLS, R_FAV, R_SAVE, R_NOTE, R_KEY1, R_KEY2, R_KEY3, R_KEY4, 0
erow    !byte 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 17
enamelo !byte <t_fname, <t_fhost, <t_fport, <t_ftype, <t_fcols, <t_ffav, <t_fsave, <t_fnote, <t_fk1, <t_fk2, <t_fk3, <t_fk4, <t_none
enamehi !byte >t_fname, >t_fhost, >t_fport, >t_ftype, >t_fcols, >t_ffav, >t_fsave, >t_fnote, >t_fk1, >t_fk2, >t_fk3, >t_fk4, >t_none
ehelplo !byte <t_hlname, <t_hlhost, <t_hlport, <t_hltype, <t_hlcols, <t_hlfav, <t_hlsave, <t_hlnote, <t_hlkey, <t_hlkey, <t_hlkey, <t_hlkey, <t_hldel
ehelphi !byte >t_hlname, >t_hlhost, >t_hlport, >t_hltype, >t_hlcols, >t_hlfav, >t_hlsave, >t_hlnote, >t_hlkey, >t_hlkey, >t_hlkey, >t_hlkey, >t_hldel
ebmsg   !byte <t_needname, <t_needhost, <t_porthg
etx     = $9300                 ; (64: both kept by cfdma0)
eorig   = $9400
