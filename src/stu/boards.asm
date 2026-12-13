; StrikeTerm Ultimate - the boards: records, the settings file
; (striketerm-ultimate.ini), finding StrikeTerm's folder, the edit screen
; by Chris Kewl

; ------------------------------------------------------------------ records
        !if NOCHECK = 1 {       ; (the VICE test build carries pretend boards
BOARDS  = $7000                 ; and needs the room: 16 boards, $7000-$77ff,
MAXB    = 16                    ; loaded over the program's tail)
        } else {
BOARDS  = $6800                 ; MAXB records of 128 bytes ($6800-$77ff)
MAXB    = 32
        }
R_NAME  = 0                     ; 24: 23 + 0
R_HOST  = 24                    ; 64: 63 + 0
R_PORT  = 88                    ; 2
R_TYPE  = 90                    ; 0 C64, 1 ANSI
R_COLS  = 91                    ; 40 / 80
R_SAVE  = 92                    ; 35: 34 + 0 (a folder; empty: the default)
R_CSET  = 127                   ; ANSI boards: 0 CP437, 1 UTF-8
NAMEMAX = 23
HOSTMAX = 63
SAVEMAX = 34

LISTS   = $a000                 ; folder search at start-up: 4 x $400 (in
FILEBUF = $a000                 ; ANSI's screen, not in use yet); settings
                                ; file reads, afterwards (512)

; recptr: dp = record A
recptr  pha
        lsr
        clc
        adc #>BOARDS
        sta dp + 1
        pla
        and #1
        beq +
        lda #$80
+       sta dp
        rts

; recclear: record A empty: no name, telnet's port, C64, 40 columns
recclear
        jsr recptr
        ldy #127
        lda #0
-       sta (dp), y
        dey
        bpl -
        ldy #R_PORT
        lda #23
        sta (dp), y
        ldy #R_COLS
        lda #40
        sta (dp), y
        rts

; builtin: the boards built into the program, when there is no settings file
builtin lda #0
        sta nboards
bnext   lda nboards
        cmp #NBLOAD
        bne +
        rts
+       jsr recclear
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

; ------------------------------------------------------------------ DOS
; dos: start a DOS command A
dos     ldx #1
        jmp cmd3

; addstr: the 0-terminated ASCII text at zs to the command
addstr  ldy #0
-       lda (zs), y
        beq +
        sty dosy
        jsr addch
        ldy dosy
        iny
        bne -
+       rts
dosy    !byte 0

; dosok: send, read the answer to RXBUF; carry clear if the status is 00
dosok   jsr udo
        jsr statcode
        cmp #1
        rts

; cdstr: CHANGE_DIR to the text at zs; carry clear if it worked
cdstr   lda #$11
        jsr dos
        jsr addstr
        jmp dosok

; getpath: GET_PATH -> the 0-terminated text at zd (95 at most)
getpath lda #$12
        jsr dos
        jsr udo
        ldy #0
-       cpy cnt
        beq +
        cpy #95
        beq +
        lda RXBUF, y
        sta (zd), y
        iny
        bne -
+       lda #0
        sta (zd), y
        rts

; fclose: CLOSE_FILE
fclose  lda #$03
        jsr dos
        jmp udo

; ------------------------------------------------------------------ StrikeTerm's folder
; findhome: inidir = the folder of striketerm-ultimate.ini. Where it starts
; (if the file is there), else its striketerm-ultimate folder, else a
; search of the drives (3 folders deep) for that folder; if none, where it
; started (the file is made there on the first save)
findhome
        lda #<startp
        sta zd
        lda #>startp
        sta zd + 1
        jsr getpath
        jsr iniopen             ; here?
        bcs +
        jsr fclose
        jmp homeis
+       lda #<s_folder          ; its folder, here?
        sta zs
        lda #>s_folder
        sta zs + 1
        jsr cdstr
        bcc homeis
        jsr walk                ; the drives
        bcc homeis
        ldy #0                  ; none: where it started
-       lda startp, y
        sta inidir, y
        beq +
        iny
        bne -
+       rts
homeis  lda #<inidir            ; the current folder is the one
        sta zd
        lda #>inidir
        sta zd + 1
        jmp getpath

; cdhome: CHANGE_DIR inidir; carry clear if it worked
cdhome  lda #<inidir
        sta zs
        lda #>inidir
        sta zs + 1
        jmp cdstr

; walk: (c64u-2600's search) look for the striketerm-ultimate folder on
; the drives, 3 folders deep; carry clear with it the current folder
MAXD    = 4                     ; / , drive, 2 folders
NAMEL   = 32
MAXN    = 32
walk    lda #0
        sta depth
wvisit  jsr cdto                ; to the folder on the path stack
        bcs wback
        lda depth
        beq +                   ; (/ holds drives)
        lda #<s_folder
        sta zs
        lda #>s_folder
        sta zs + 1
        jsr cdstr
        bcs +
        rts                     ; found
+       lda depth
        cmp #MAXD
        bcs wback
        jsr cdto                ; (a failed CHANGE_DIR may have moved)
        bcs wback
        jsr dirlist
        ldy depth
        txa
        sta lvln, y
        lda #0
        sta lvli, y
wnext   ldy depth
        lda lvli, y
        cmp lvln, y
        bcs wback
        pha
        clc
        adc #1
        sta lvli, y
        pla
        jsr lvlname             ; zs = that name
        lda depth               ; -> path stack
        jsr stkname             ; zd = its slot
        ldy #0
-       lda (zs), y
        sta (zd), y
        beq +
        iny
        cpy #NAMEL
        bne -
+       inc depth
        jmp wvisit
wback   lda depth
        bne +
        sec
        rts
+       dec depth
        jmp wnext

; lvlname: zs = name A of this depth's list (LISTS + depth * $400 + A * 32)
lvlname jsr times32
        clc
        adc #<LISTS
        sta zs
        tya
        adc #>LISTS
        sta zs + 1
        lda depth
        asl
        asl
        clc
        adc zs + 1
        sta zs + 1
        rts

; stkname: zd = path stack slot A
stkname jsr times32
        clc
        adc #<pstack
        sta zd
        tya
        adc #>pstack
        sta zd + 1
        rts

; times32: A = index -> A/Y = index * 32
times32 ldy #0
        sty t32
        asl
        rol t32
        asl
        rol t32
        asl
        rol t32
        asl
        rol t32
        asl
        rol t32
        ldy t32
        rts
t32     !byte 0

; cdto: CHANGE_DIR /, then each name on the path stack; carry set on error
cdto    lda #<s_root
        sta zs
        lda #>s_root
        sta zs + 1
        jsr cdstr
        bcs ++
        lda #0
        sta pi
-       lda pi
        cmp depth
        bcs +
        jsr stkname
        lda zd
        sta zs
        lda zd + 1
        sta zs + 1
        jsr cdstr
        bcs ++
        inc pi
        jmp -
+       clc
++      rts
pi      !byte 0

; dirlist: the folders in the current folder -> this depth's list; X = count
dirlist lda #0
        sta nlist
        lda #$13                ; OPEN_DIR
        jsr dos
        jsr dosok
        bcs dlend
        lda #$14                ; READ_DIR: one packet a name
        jsr dos
        jsr ucmd
dlnext  lda #<entry
        sta dp
        lda #>entry
        sta dp + 1
        lda #0
        sta cnt
        sta cnt + 1
        jsr uread
        lda cnt
        cmp #2
        bcc +
        lda entry
        and #$10                ; a folder?
        beq +
        lda entry + 1           ; not . or ..
        cmp #'.'
        beq +
        lda nlist
        cmp #MAXN
        bcs +
        jsr lvlname             ; zs = slot nlist
        ldy #0
-       iny
        cpy cnt
        beq ++
        cpy #NAMEL
        beq ++
        lda entry, y
        dey
        sta (zs), y
        iny
        bne -
++      dey
        lda #0
        sta (zs), y
        inc nlist
+       jsr uack
        cmp #$30
        bne dlend
        jsr unext
        jmp dlnext
dlend   ldx nlist
        rts
nlist   !byte 0

depth   !byte 0
lvln    !fill MAXD + 1, 0
lvli    !fill MAXD + 1, 0
pstack  !fill MAXD * NAMEL, 0
entry   !fill 72, 0
startp  !fill 96, 0
inidir  !fill 96, 0

; ------------------------------------------------------------------ the settings file
; iniopen: OPEN_FILE striketerm-ultimate.ini to read, here; carry clear if
; it opened
iniopen lda #$02
        jsr dos
        lda #$01                ; read
        jsr addch
        lda #<s_ini
        sta zs
        lda #>s_ini
        sta zs + 1
        jsr addstr
        jmp dosok
; iniopenw: striketerm-ultimate.tmp, new, to write (the .ini is only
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

; iniload: the boards from striketerm-ultimate.ini in inidir; the built-in
; ones if there is no file. inifile = 1 when it was read
iniload lda #0
        sta inifile
        sta iniwhy
        jsr cdhome
        bcs +
        inc iniwhy              ; (1: the folder was there; 2: the file
        jsr iniopen             ; opened, but held no boards)
        bcc ++
+       jmp builtin
++      lda #0
        sta nboards
        sta lpos
        lda #$ff
        sta cur
        lda #64                 ; at most 32K of settings
        sta rcount
        lda #0
        sta rtotal
        sta rtotal + 1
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
        lda nboards             ; no boards in it (empty, or cut short):
        bne +                   ; the built-in ones
        lda #2
        sta iniwhy
        jmp builtin
+       jsr bnorm
        lda #1
        sta inifile
        rts

; bnorm: each board's columns as its type gives them for now (C64 40,
; ANSI 80), and no charset on C64 boards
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
        ldy #R_COLS
        lda #40
        sta (dp), y
+++     ldx bni
        inx
        bne -
++      rts
bni     !byte 0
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
        bne ilkey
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
        lda nboards
        cmp #MAXB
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
ilret2  rts
ilkey   ldy cur
        cpy #$ff
        beq ilret2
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
+       cmp #2
        bne +
        ldx vpos                ; type: ANSI or C64
        lda lbuf, x
        jsr lower
        ldy #R_TYPE
        cmp #'a'
        beq ++
        lda #0
        sta (dp), y
        rts
++      lda #1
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
        !byte 0

; vnum: the decimal number at lbuf + vpos -> port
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
        inx
        bne -
+       rts

; port10: port = port * 10 + A
port10  pha
        lda port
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
        pla
        clc
        adc port
        sta port
        bcc +
        inc port + 1
+       rts

; lower: A in lower case (ASCII)
lower   cmp #'A'
        bcc +
        cmp #'Z' + 1
        bcs +
        ora #$20
+       rts

; inisave: the boards to striketerm-ultimate.ini in inidir; carry set on
; an error (STAT has it)
inisave jsr cdhome
        bcc +
        rts
+       jsr iniopenw
        bcc +
        rts
+       lda #<s_inihead
        ldy #>s_inihead
        jsr wtext
        bcs wsdone
        jsr cwrite              ; [config]
        bcs wsdone
        lda #0
        sta wsi
-       lda wsi
        cmp nboards
        beq +
        jsr wboard
        bcs wsdone
        inc wsi
        jmp -
+       clc
wsdone  php                     ; (an error: its text kept, not the
        bcc +                   ; close's "00,OK")
        ldx #63
-       lda STAT, x
        sta stat2, x
        dex
        bpl -
+       jsr fclose
        plp
        bcc +
        lda #$09                ; it failed: the .tmp away, the .ini as it
        jsr dos                 ; was
        lda #<s_initmp
        sta zs
        lda #>s_initmp
        sta zs + 1
        jsr addstr
        jsr udo
        ldx #63
-       lda stat2, x
        sta STAT, x
        dex
        bpl -
        sec
        rts
+       lda #$09                ; written: the old .ini away (none is fine)
        jsr dos
        lda #<s_ini
        sta zs
        lda #>s_ini
        sta zs + 1
        jsr addstr
        jsr udo
        lda #$0a                ; and the .tmp becomes the .ini
        jsr dos
        lda #<s_initmp
        sta zs
        lda #>s_initmp
        sta zs + 1
        jsr addstr
        lda #0
        jsr addch
        lda #<s_ini
        sta zs
        lda #>s_ini
        sta zs + 1
        jsr addstr
        jsr dosok
        bcs +
        lda #1
        sta inifile
        clc
+       rts
wsi     !byte 0
stat2   !fill 64, 0

; wboard: board wsi as a [board] section
wboard  jsr wstart
        lda #<s_wboard
        ldy #>s_wboard
        jsr wadd
        lda #<s_wname
        ldy #>s_wname
        jsr wadd
        lda #R_NAME
        jsr wfield
        jsr wnl
        lda #<s_whost
        ldy #>s_whost
        jsr wadd
        lda #R_HOST
        jsr wfield
        jsr wnl
        lda #<s_wport
        ldy #>s_wport
        jsr wadd
        lda wsi
        jsr recptr
        ldy #R_PORT
        lda (dp), y
        sta num
        iny
        lda (dp), y
        sta num + 1
        lda #0
        sta num + 2
        jsr numstr
        lda #<numtxt
        ldy #>numtxt
        jsr wadd
        jsr wnl
        jsr wsend
        bcc +
        rts
+       jsr wstart
        lda #<s_wtype
        ldy #>s_wtype
        jsr wadd
        lda wsi
        jsr recptr
        ldy #R_TYPE
        lda (dp), y
        beq ++
        lda #<s_ansi
        ldy #>s_ansi
        jmp +++
++      lda #<s_c64
        ldy #>s_c64
+++     jsr wadd
        jsr wnl
        lda #<s_wcols
        ldy #>s_wcols
        jsr wadd
        lda wsi
        jsr recptr
        ldy #R_COLS
        lda (dp), y
        sta num
        lda #0
        sta num + 1
        sta num + 2
        jsr numstr
        lda #<numtxt
        ldy #>numtxt
        jsr wadd
        jsr wnl
        lda wsi                 ; (charset: ANSI boards only)
        jsr recptr
        ldy #R_TYPE
        lda (dp), y
        beq wnocs
        lda #<s_wcset
        ldy #>s_wcset
        jsr wadd
        lda wsi
        jsr recptr
        ldy #R_CSET
        lda (dp), y
        beq ++
        lda #<s_utf8
        ldy #>s_utf8
        jmp +++
++      lda #<s_cp437
        ldy #>s_cp437
+++     jsr wadd
        jsr wnl
wnocs   lda #<s_wsave
        ldy #>s_wsave
        jsr wadd
        lda #R_SAVE
        jsr wfield
        jsr wnl
        jsr wsend
+       rts

; wstart: start a WRITE_DATA; wadd: the 0-terminated text at A/Y; wfield:
; record wsi's text at offset A; wnl: a new line; wsend: send it (carry set
; on an error); wtext: all four for the text at A/Y
; (wtext sends a line at a time: a command holds 255 bytes at most)
wtext   sta zd
        sty zd + 1
wtline  jsr wstart
        ldy #0
-       lda (zd), y            ; to the end of the line, or of the text
        beq +
        sty dosy
        jsr addch
        ldy dosy
        iny
        cmp #$0a
        bne -
+       sty wtn
        jsr wsend
        bcs +
        lda wtn                 ; the next line
        clc
        adc zd
        sta zd
        bcc ++
        inc zd + 1
++      ldy #0
        lda (zd), y
        bne wtline
        clc
+       rts
wtn     !byte 0
wstart  lda #$05
        jsr dos
        lda #0
        jsr addch
        jmp addch
wadd    sta zs
        sty zs + 1
        jmp addstr
wfield  pha
        lda wsi
        jsr recptr
        pla
        clc
        adc dp
        sta zs
        lda dp + 1
        adc #0
        sta zs + 1
        jmp addstr
wnl     lda #$0a
        jmp addch
wsend
        !ifdef WTEST {          ; (test: what would be written, kept at
        ldx #4                  ; wlog from $9c00)
-       cpx cmdlen
        beq +
        lda CMDBUF, x
        ldy #0
        sta (wlog), y
        inc wlog
        bne ++
        inc wlog + 1
++      inx
        bne -
+       clc
        rts
        }
        jmp dosok

s_root  !raw "/", 0
s_folder !raw "striketerm-ultimate", 0
s_ini   !raw "striketerm-ultimate.ini", 0
s_initmp !raw "striketerm-ultimate.tmp", 0
s_board !raw "board]"
s_inihead
        !raw "; StrikeTerm Ultimate settings - by Chris Kewl", $0a
        !raw "; One [board] section a board. type: C64 or ANSI. columns: 40 or 80.", $0a
        !raw "; charset (ANSI boards): CP437 (the PC's) or UTF-8 (Linux boards).", $0a
        !raw "; saveto: the folder for that board's downloads (empty: the default).", $0a
        !raw "; [config]: cursor=off, steady or blink. view=C64U (64 MHz) or", $0a
        !raw "; standard (1 MHz). statusbar=on or off.", $0a
        !raw "; StrikeTerm writes this file when you save a board or CONFIG.", $0a, 0
s_wboard !raw $0a, "[board]", $0a, 0
s_wname !raw "name=", 0
s_whost !raw "host=", 0
s_wport !raw "port=", 0
s_wtype !raw "type=", 0
s_wcols !raw "columns=", 0
s_wsave !raw "saveto=", 0
s_wcset !raw "charset=", 0
s_utf8  !raw "UTF-8", 0
s_cp437 !raw "CP437", 0
s_ansi  !raw "ANSI", 0
s_c64   !raw "C64", 0

; ------------------------------------------------------------------ the edit screen (F2)
; edits a copy of the board (ebuf); F1 saves it to striketerm-ultimate.ini,
; F7 twice takes it away, <- goes back without saving. The last line of the
; list (Add a board) makes a new one.
NFIELDS = 6
EROW0   = 4                     ; fields on rows 4, 6, ... 14
EVAL    = 11                    ; values from column 11
EWIDE   = 27                    ; columns a value shows in

edit    lda sel
        sta eidx
        cmp nboards
        bne +
        lda nboards             ; a new board: room for one?
        cmp #MAXB
        bcc ++
        jmp boardlist
++      lda #1
        sta enew
        lda #0                  ; empty, telnet's port, C64, 40
        ldy #127
-       sta ebuf, y
        dey
        bpl -
        lda #23
        sta ebuf + R_PORT
        lda #40
        sta ebuf + R_COLS
        jmp +++
+       lda #0
        sta enew
        lda eidx
        jsr recptr
        ldy #127
-       lda (dp), y
        sta ebuf, y
        dey
        bpl -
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
        +put 23, 11, MGREY, t_crsrf
        lda enew
        bne +
        +fkey 23, 25, t_f7, t_delete, 1
+       +fkey 24, 0, t_larr, t_backw, 1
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
+       cmp #$5f                ; <- : back, nothing saved
        bne +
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
        bcc etext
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
        cmp #2
        beq +
        jmp ekeys               ; (columns: set by the type)
+       lda ebuf + R_TYPE       ; C64 -> ANSI -> ANSI UTF-8 -> C64
        beq ++
        lda ebuf + R_CSET
        bne +
        inc ebuf + R_CSET       ; ANSI -> ANSI UTF-8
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
eshowc  lda #4                  ; (the columns line too)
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
efield  lda efx
        asl
        clc
        adc #EROW0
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
        bcc eftext
        bne +
        lda ebuf + R_TYPE       ; type: the kind's name
        beq ++
        lda ebuf + R_CSET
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
++      jsr prints
        ldx efx
        cpx efld
        bne +
        lda ekind, x            ; (the hint: on the type only)
        cmp #2
        bne +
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

; csettxt: dp = "CP437" or "UTF-8" for A
csettxt cmp #0
        beq +
        lda #<s_utf8
        sta dp
        lda #>s_utf8
        sta dp + 1
        rts
+       lda #<s_cp437
        sta dp
        lda #>s_cp437
        sta dp + 1
        rts

; esave: the copy back into the list, and the list into the file
esave   lda ebuf + R_NAME       ; a name and a host are needed
        bne +
        jsr eclr
        +put 20, 2, YELLOW, t_needname
        jmp ekeys
+       lda ebuf + R_HOST
        bne +
        jsr eclr
        +put 20, 2, YELLOW, t_needhost
        jmp ekeys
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
        iny
        bne -
+       lda port
        ora port + 1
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
+       lda eidx
        sta sel
        jsr recptr
        ldy #127
-       lda ebuf, y
        sta (dp), y
        dey
        bpl -
esaved  lda ok_uci              ; to the file
        beq +
        jsr eclr
        +put 20, 2, LGREY, t_saving
        jsr inisave
        bcc +
        jsr eclr
        +put 19, 2, YELLOW, t_savefail
        +put 20, 2, LGREY, STAT
        +put 21, 2, DGREY, t_anykey
-       jsr GETIN
        beq -
+       jmp boardlist

; eclr: the help and message lines empty
eclr    lda #19                 ; (the lines for help and messages, 19-21)
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #120
        jmp fillrow

; edelete: board eidx taken out of the list (the ones after it move up)
edelete lda eidx
        sta ei
-       lda ei
        clc
        adc #1
        cmp nboards
        bcs +
        jsr recptr              ; record ei + 1 -> record ei
        lda dp
        sta zs
        lda dp + 1
        sta zs + 1
        lda ei
        jsr recptr
        ldy #127
--      lda (zs), y
        sta (dp), y
        dey
        bpl --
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
ebuf    !fill 128, 0
eport   !fill 8, 0

; the fields: name, host, port, type, columns, save to
; (0 text, 1 digits, 2 type: C64 / ANSI / ANSI UTF-8, 3 columns: shown,
; set by the type)
ekind   !byte 0, 0, 1, 2, 3, 0
emax    !byte NAMEMAX, HOSTMAX, 5, 0, 0, SAVEMAX
eofs    !byte R_NAME, R_HOST, $ff, R_TYPE, R_COLS, R_SAVE
enamelo !byte <t_fname, <t_fhost, <t_fport, <t_ftype, <t_fcols, <t_fsave
enamehi !byte >t_fname, >t_fhost, >t_fport, >t_ftype, >t_fcols, >t_fsave
ehelplo !byte <t_hlname, <t_hlhost, <t_hlport, <t_hltype, <t_hlcols, <t_hlsave
ehelphi !byte >t_hlname, >t_hlhost, >t_hlport, >t_hltype, >t_hlcols, >t_hlsave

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
t_save  !raw "Save", 0
t_crsrf !raw "CRSR: field", 0
t_delete !raw "Delete", 0
t_change !raw "(RETURN changes)", 0
t_fname !raw "Name", 0
t_fhost !raw "Host", 0
t_fport !raw "Port", 0
t_ftype !raw "Type", 0
t_fcols !raw "Columns", 0

t_fsave !raw "Save to", 0
t_hlname !raw "What the list calls it.", 0
t_hlhost !raw "Its address, as bbs.example.com.", 0
t_hlport !raw "Telnet's is 23; C64 boards often 6400.", 0
t_hltype !raw "C64: PETSCII. ANSI: PC. UTF-8: Linux.", 0
t_hlcols !raw "Set by the type, for now.", 0
t_hlsave !raw "Where its downloads go.", 0
t_dfdef !raw "downloads/ (default)", 0
t_delask !raw "Press F7 again to take it away.", 0
t_needname !raw "It needs a name.", 0
t_needhost !raw "It needs a host.", 0
t_saving !raw "Saving...", 0
t_savefail !raw "Couldn't save the settings file:", 0
