; StrikeTerm Ultimate - the boards: records, the settings file
; (stu.ini), finding StrikeTerm's folder, the edit screen
; by Chris Kewl

; ------------------------------------------------------------------ records
BOARDS  = $7700                 ; the boards live in the REU (it's needed:
MAXB    = MAXBR                 ; every Ultimate has one), MAXBR in its
                                ; first bank; one record (256) comes out at
                                ; a time to RECBUF ($7700-$77ff)
        !if <BOARDS != 0 { !error "BOARDS must start a page (recptr adds only to its high byte)" }
MAXBR   = 128                   ; with an REU: 256 each, bank 0 below $8000
                                ; (stu.ovl's parts are at $8000)
RECBUF  = BOARDS                ; (the REU's record comes out here)
R_NAME  = 0                     ; 24: 23 + 0
R_HOST  = 24                    ; 64: 63 + 0
R_PORT  = 88                    ; 2
R_TYPE  = 90                    ; 0 C64, 1 ANSI, 2 VT102, 3 VT52
R_COLS  = 91                    ; 40 / 80
R_SAVE  = 92                    ; 33: 32 + 0 (a folder; empty: the default)
R_MODEM = 125                   ; 1: called by modem (0: the network)
R_FAV   = 126                   ; 1: a favorite (a heart in the list)
R_CSET  = 127                   ; ANSI boards: 0 CP437, 1 UTF-8
R_NOTE  = 128                   ; 64: 63 + 0 (the board's notes)
R_KEY1  = 192                   ; 4 x 16: hotkeys 1-4, 15 + 0 each
R_KEY2  = 208
R_KEY3  = 224
R_KEY4  = 240
NOTEMAX = 63
KEYMAX  = 15
NAMEMAX = 23
HOSTMAX = 63
SAVEMAX = 32

LISTS   = $a000                 ; folder search at start-up: 4 x $400 (in
FILEBUF = $a000                 ; ANSI's screen, not in use yet); settings
                                ; file reads, afterwards (512)

; recptr: dp = record A
recptr  pha                     ; (in the REU: fetched to RECBUF; X, Y
        lda brreu               ; kept)
        beq +
        pla
        jmp recfetch
+       pla
recram  clc                     ; (without an REU: a page each)
        adc #>BOARDS
        sta dp + 1
        lda #0
        sta dp
        rts
recfetch
        sta recidx
        lda #$91
        jsr recdma
        lda #<RECBUF
        sta dp
        lda #>RECBUF
        sta dp + 1
        rts
; recput: RECBUF back to its record in the REU (nothing without one)
recput  lda brreu
        beq +
        lda #$90
        jmp recdma
+       rts
; recto: the record at (dp) to record A (edelete's moves)
recto   ldx brreu
        beq +
        sta recidx              ; (RECBUF = dp: stashed to A)
        jmp recput
+       pha                     ; in memory: copied
        lda dp
        sta zs
        lda dp + 1
        sta zs + 1
        pla
        jsr recram
        ldy #0
-       lda (zs), y
        sta (dp), y
        iny
        bne -
        rts
; recdma: command A for record recidx: the REU's bank 0, 256 a record
recdma  pha
        lda recidx
        sta REUADR + 1
        lda #0
        sta REUADR
        sta REUADR + 2
        sta REULEN
        sta REUCTL
        lda #1
        sta REULEN + 1
        lda #<RECBUF
        sta REUC64
        lda #>RECBUF
        sta REUC64 + 1
        pla
        cmp #$90
        bne +
-       lda #$b0                ; (there? If not, again: an Ultimate II+
        sta REUCMD              ; turns its REU off for a moment after a
        lda #$b3                ; start: WORKAROUND W1, #1329)
        sta REUCMD
        lda $df00
        and #$20
        bne -
        rts
+       sta REUCMD
        rts
recidx  !byte 0
brreu   !byte 0                 ; 1: the boards are in the REU
maxb    !byte MAXBR             ; how many fit

; recclear: record A empty: no name, telnet's port, C64, 40 columns
recclear
        jsr recptr
        ldy #0
        tya
-       sta (dp), y
        iny
        bne -
        ldy #R_PORT
        lda #23
        sta (dp), y
        ldy #R_COLS
        lda #40
        sta (dp), y
        jmp recput

; builtin: the boards built into the program, when there is no settings file
builtin lda #<BIKEEP            ; the list out from under the I/O chips
        ldx #>BIKEEP
        ldy #>BIRUN
        jsr bicopy
        lda #0
        sta nboards
bnext   lda nboards
        cmp #NBUILT             ; all of them, or as many as fit
        beq +
        cmp maxb
        bne ++
+       rts
++
        jsr recclear
        lda nboards
        asl
        tax
        lda builtins, x
        sta zs
        lda builtins + 1, x
        sta zs + 1
        ldy #0                  ; name
-       lda (zs), y
        sta (dp), y
        beq +
        iny
        bne -
+       jsr zsskip
        ldy #0                  ; host
-       lda (zs), y
        pha
        tya
        clc
        adc #R_HOST
        tax
        pla
        jsr dpx
        beq +
        iny
        bne -
+       jsr zsskip
        ldy #0                  ; port, type, columns
        lda (zs), y
        ldy #R_PORT
        sta (dp), y
        ldy #1
        lda (zs), y
        ldy #R_PORT + 1
        sta (dp), y
        ldy #2
        lda (zs), y
        ldy #R_TYPE
        sta (dp), y
        ldy #3
        lda (zs), y
        ldy #R_COLS
        sta (dp), y
        ldy #4
        lda (zs), y
        ldy #R_CSET
        sta (dp), y
        jsr recput
        inc nboards
        jmp bnext

; dpx: A to (dp) + X (Y kept); Z from A
dpx     sty dpxy
        pha
        txa
        tay
        pla
        sta (dp), y
        ldy dpxy
        cmp #0
        rts
dpxy    !byte 0

; zsskip: zs past its 0-terminated string (Y = its 0)
zsskip  iny
        tya
        clc
        adc zs
        sta zs
        bcc +
        inc zs + 1
+       rts

!source "dosfn.asm"             ; (DOS: the loader has it too)

; cdhome: CHANGE_DIR inidir; carry clear if it worked
cdhome  lda #<inidir
        sta zs
        lda #>inidir
        sta zs + 1
        jmp cdstr

; (its folder: found by the loader, home.asm)
inidir  !fill 96, 0

; ------------------------------------------------------------------ the settings file
; iniopen: OPEN_FILE stu.ini to read, here; carry clear if
; it opened
iniopen lda #$02
        jsr dos
        lda #$01                ; read
        jsr addch
        lda inifn               ; (stu.ini, or boardlist.ini)
        sta zs
        lda inifn + 1
        sta zs + 1
        jsr addstr
        jmp dosok
inifn   !word s_ini
; iniopenw: stu.tmp, new, to write (the .ini is only
; replaced once all of it is written)
iniopenw
        lda #$02
        jsr dos
        lda #$0a                ; write, create always
        jsr addch
        lda #<s_initmp
        sta zs
        lda #>s_initmp
        sta zs + 1
        jsr addstr
        jmp dosok

; iniload: the boards from stu.ini in inidir; the built-in
; ones if there is no file. inifile = 1 when it was read
iniload lda #0
        sta inifile
        sta iniwhy
        sta nboards
        sta rtotal
        sta rtotal + 1
        jsr cdhome
        bcs ilbuilt
        inc iniwhy              ; (1: the folder was there; 2: a file
        lda #<s_bini            ; opened, but held no boards)
        ldx #>s_bini
        jsr iniread             ; the boards: boardlist.ini
        lda #<s_ini             ; (the name back for the start-up checks)
        sta inifn
        lda #>s_ini
        sta inifn + 1
        lda nboards             ; no boards in them (empty, or cut short):
        bne +                   ; the built-in ones
        lda #2
        sta iniwhy
ilbuilt jmp builtin
+       jsr bnorm
        lda #1
        sta inifile
        rts

; iniread: the file A/X (here, inidir) into the boards and settings;
; carry set if it isn't there
iniread sta inifn
        stx inifn + 1
        jsr iniopen
        bcc +
        rts
+       lda #0
        sta lpos
        lda #$ff
        sta cur
        lda #64                 ; at most 32K of settings
        sta rcount
-       lda #$04                ; READ_DATA, 512
        jsr dos
        lda #<512
        jsr addch
        lda #>512
        jsr addch
        lda #<FILEBUF
        sta dp
        lda #>FILEBUF
        sta dp + 1
        jsr udodp
        lda cnt                 ; (counted, for the start-up report)
        clc
        adc rtotal
        sta rtotal
        lda cnt + 1
        adc rtotal + 1
        sta rtotal + 1
        lda cnt
        ora cnt + 1
        beq +
        lda #<FILEBUF
        sta zs
        lda #>FILEBUF
        sta zs + 1
--      lda cnt
        ora cnt + 1
        beq ++
        ldy #0
        lda (zs), y
        jsr inich
        inc zs
        bne +++
        inc zs + 1
+++     lda cnt
        bne +++
        dec cnt + 1
+++     dec cnt
        jmp --
++      dec rcount
        bne -
+       lda #$0a                ; the last line
        jsr inich
        jsr fclose
        clc
        rts

; bnorm: each board's columns as its type allows (C64 40 or 80, ANSI 80),
; and no charset on C64 boards
bnorm   ldx #0
-       cpx nboards
        beq ++
        stx bni
        txa
        jsr recptr
        ldy #R_TYPE
        lda (dp), y
        beq +
        ldy #R_COLS
        lda #80
        sta (dp), y
        jmp +++
+       ldy #R_CSET
        sta (dp), y
        ldy #R_COLS             ; (C64: 40 or 80)
        lda (dp), y
        cmp #80
        beq +++
        lda #40
        sta (dp), y
+++     jsr recput
        ldx bni
        inx
        bne -
++      rts
bni     !byte 0
vt5     !byte 0
rcount  !byte 0
rtotal  !word 0
inifile !byte 0
iniwhy  !byte 0

; inich: one byte of the file: lines into lbuf
inich   cmp #$0d
        beq +
        cmp #$0a
        beq +
        ldx lpos
        cpx #127
        bcs ++
        sta lbuf, x
        inc lpos
++      rts
+       ldx lpos
        lda #0
        sta lbuf, x
        sta lpos
        lda zs                  ; (inline uses zs and zd)
        pha
        lda zs + 1
        pha
        jsr iniline
        pla
        sta zs + 1
        pla
        sta zs
        rts
lpos    !byte 0
cur     !byte 0
lbuf    !fill 128, 0

; iniline: one line: [board] starts a board; key=value fills it in
iniline ldx #0
-       lda lbuf, x             ; leading spaces
        cmp #' '
        bne +
        inx
        bne -
+       cmp #0
        beq ilret
        cmp #';'
        beq ilret
        cmp #'#'
        beq ilret
        cmp #'['
        bne ilkeyw
        inx                     ; [board]?
        stx ilsec
        ldy #0
-       lda lbuf, x
        jsr lower
        cmp s_board, y
        bne ilother
        inx
        iny
        cpy #6
        bne -
        lda inifn               ; (boards: only from boardlist.ini)
        cmp #<s_ini
        beq ilother
        lda nboards
        cmp maxb
        bcs ilother
        sta cur
        jsr recclear
        inc nboards
ilret   rts
ilother ldx ilsec               ; [config]: the settings (config.asm)
        ldy #0
-       lda lbuf, x
        jsr lower
        cmp s_cfgsec, y
        bne +
        inx
        iny
        cpy #7
        bne -
        lda #$fe
        sta cur
        rts
+       lda #$ff                ; another section: ignored
        sta cur
        rts
ilsec   !byte 0
s_cfgsec !raw "config]"
ilfmt   lda lbuf                ; (above the first [ ]: format=1; a higher number
        cmp #'f'                ; is a newer STU's)
        bne ilret2
        lda lbuf + 7
        cmp #'2'
        bcc ilret2
        inc cfnew
ilret2  rts
ilkeyw  jsr ilkey                ; (the record back to the REU after)
        jmp recput
ilkey   ldy cur
        cpy #$ff
        beq ilfmt
        cpy #$fe
        bne +
        jmp cfkey
+
        stx kpos
        ldy #0                  ; which key: each in the table, its word
knext   lda keys, y             ; (5 letters at most) against the line's
        bne +
        rts                     ; (none: an unknown key, ignored)
+       sty kidx
        lda #5
        sta kc
        ldx kpos
-       lda keys, y
        beq kmatch              ; its end
        lda lbuf, x
        jsr lower
        cmp keys, y
        bne +
        inx
        iny
        dec kc
        bne -
        beq kmatch
+       lda kidx                ; not this one: the next
        clc
        adc #8
        tay
        jmp knext
kmatch
-       lda lbuf, x             ; (the rest of a long word: "columns")
        jsr lower
        cmp #'a'
        bcc +
        cmp #'z' + 1
        bcs +
        inx
        bne -
+       lda lbuf, x
        cmp #'='
        beq +
        cmp #' '
        bne ilret2
-       inx                     ; spaces, then =
        lda lbuf, x
        cmp #' '
        beq -
        cmp #'='
        bne ilret2
+       inx
-       lda lbuf, x             ; spaces after =
        cmp #' '
        bne +
        inx
        bne -
+       stx vpos
        lda cur
        jsr recptr
        ldy kidx
        lda keys + 6, y         ; what kind
        sta kkind
        lda keys + 7, y         ; where / how long
        sta koff
        lda kkind
        bne +
        jmp iltext              ; text
+       cmp #1
        bne +
        jsr vnum                ; port
        ldy #R_PORT
        lda port
        sta (dp), y
        iny
        lda port + 1
        sta (dp), y
        rts
+       cmp #4
        bne +
        ldx vpos                ; charset: UTF-8 or CP437
        lda lbuf, x
        jsr lower
        ldy #R_CSET
        cmp #'u'
        beq ++
        lda #0
        sta (dp), y
        rts
++      lda #1
        sta (dp), y
        rts
+       cmp #5
        bne +
        ldx vpos                ; favorite, modem: yes (or 1) or no
        lda lbuf, x
        jsr lower
        ldy koff
        cmp #'y'
        beq ++
        cmp #'1'
        beq ++
        lda #0
        sta (dp), y
        rts
++      lda #1
        sta (dp), y
        rts
+       cmp #2
        bne +
        ldx vpos                ; type: ANSI, VT102, VT52 or C64
        lda lbuf + 2, x         ; (VT5x: VT52)
        sta vt5
        lda lbuf, x
        jsr lower
        ldy #R_TYPE
        ldx #1
        cmp #'a'
        beq ++
        inx
        cmp #'v'
        bne +++
        lda vt5
        cmp #'5'
        bne ++
        inx
        bne ++
+++     ldx #0
++      txa
        sta (dp), y
        rts
+       jsr vnum                ; columns: 80 or 40
        ldy #R_COLS
        lda port + 1
        bne +
        lda port
        cmp #80
        bne +
        sta (dp), y
        rts
+       lda #40
        sta (dp), y
        rts
kpos    !byte 0
kc      !byte 0
kfirst  !byte 0
kidx    !byte 0
kkind   !byte 0
koff    !byte 0
vpos    !byte 0

; iltext: the value at lbuf + vpos to the record at koff, kmax at most
iltext  ldy kidx
        lda keys + 5, y
        sta kmax
        ldx vpos
        ldy koff
-       lda lbuf, x
        beq +
        sta (dp), y
        inx
        iny
        dec kmax
        bne -
+       lda #0
        sta (dp), y
        rts
kmax    !byte 0

; keys: 8 bytes each: the word (5 at most, 0-padded), its longest value
; (text), kind (0 text, 1 port, 2 type, 3 columns), where in the record.
; columns and saveto match by their first letters: "colum", "savet"
keys    !raw "name", 0
        !byte NAMEMAX, 0, R_NAME
        !raw "host", 0
        !byte HOSTMAX, 0, R_HOST
        !raw "port", 0
        !byte 0, 1, R_PORT
        !raw "type", 0
        !byte 0, 2, R_TYPE
        !raw "colum"
        !byte 0, 3, R_COLS
        !raw "savet"
        !byte SAVEMAX, 0, R_SAVE
        !raw "chars"
        !byte 0, 4, R_CSET
        !raw "favor"
        !byte 0, 5, R_FAV
        !raw "modem"
        !byte 0, 5, R_MODEM
        !raw "note", 0
        !byte NOTEMAX, 0, R_NOTE
        !raw "key1", 0
        !byte KEYMAX, 0, R_KEY1
        !raw "key2", 0
        !byte KEYMAX, 0, R_KEY2
        !raw "key3", 0
        !byte KEYMAX, 0, R_KEY3
        !raw "key4", 0
        !byte KEYMAX, 0, R_KEY4
        !byte 0

; vnum: the decimal number at lbuf + vpos -> port (over 65535: telnet's)
vnum    lda #0
        sta port
        sta port + 1
        ldx vpos
-       lda lbuf, x
        sec
        sbc #$30
        cmp #10
        bcs +
        jsr port10
        bcs ++
        inx
        bne -
+       rts
++      lda #23
        sta port
        lda #0
        sta port + 1
        rts

; port10: port = port * 10 + A; carry set (and port left alone) when that
; is over 65535
port10  sta p10d
        lda port + 1            ; (6553 and 5 are the last to fit)
        cmp #>6553
        bcc ++
        bne +
        lda port
        cmp #<6553
        bcc ++
        bne +
        lda p10d
        cmp #6
        bcc ++
+       sec
        rts
++      lda port
        sta tmp
        lda port + 1
        sta tmp + 1
        asl port
        rol port + 1
        asl port
        rol port + 1
        lda port
        clc
        adc tmp
        sta port
        lda port + 1
        adc tmp + 1
        sta port + 1
        asl port
        rol port + 1
        lda p10d
        clc
        adc port
        sta port
        bcc +
        inc port + 1
        clc
+       rts

; hostport: a port typed in the address (host:6400) taken out of it: dp =
; the address; it ends at the colon and port is set. No colon, or not just
; digits after it: both left as they are. Carry set: the port is over 65535
; (the address left as it was)
hostport
        ldy #0
-       lda (dp), y
        beq hpno
        iny
        cmp #':'
        bne -
        sty hpos
-       lda (dp), y             ; digits to the end?
        beq +
        iny
        sec
        sbc #$30
        cmp #10
        bcc -
hpno    clc
        rts
+       cpy hpos                ; (nothing after it: just the colon goes)
        beq ++
        ldy hpos
        lda #0
        sta port
        sta port + 1
-       lda (dp), y
        beq ++
        sec
        sbc #$30
        jsr port10
        bcs +
        iny
        bne -
++      ldy hpos
        dey
        lda #0
        sta (dp), y
        clc
+       rts
hpos    !byte 0
p10d    !byte 0
t_porthi !raw "Ports go up to 65535.", 0

; lower: A in lower case (ASCII)
lower   cmp #'A'
        bcc +
        cmp #'Z' + 1
        bcs +
        ora #$20
+       rts

; the settings file's names (resident: iniopen reads it at start-up)
s_ini   !raw "stu.ini", 0
s_bini  !raw "boardlist.ini", 0
s_initmp !raw "stu.tmp", 0
s_board !raw "board]"
s_folder !raw "stu", 0
s_root  !raw "/", 0

eclr    lda #19                 ; (the lines for help and messages, 19-21)
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #120
        jmp fillrow

; esaved: the edit screen's and CONFIG's ending: saving, or its error
esaved  lda ok_dos              ; to the file
        beq +
        jsr wrsave              ; (the writer: stu.ovl)
        bcc +
        lda #<STAT              ; (what the Ultimate said)
        sta gtsrc
        lda #>STAT
        sta gtsrc + 1
        lda #<d_nsav
        ldy #>d_nsav
        jsr gdlg
        lda #<bname
        sta gtsrc
        lda #>bname
        sta gtsrc + 1
+       jmp boardlist
t_save  !raw "Save", 0
t_saving !raw "Saving...", 0
d_nsav  !byte 8, 9, LRED, 0, 0, 1
        !raw "Not Saved", 0, "OK", 0
        !byte 10, 5, WHITE
        !raw "The list couldn't be saved.", 0
        !byte 11, 5, LGREY, 3, 0
        !byte $ff
