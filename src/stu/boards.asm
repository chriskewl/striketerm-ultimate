; StrikeTerm Ultimate - the boards: records, the settings file
; (st-ultimate.ini), finding StrikeTerm's folder, the edit screen
; by Chris Kewl

; ------------------------------------------------------------------ records
BOARDS  = $7700                 ; the boards live in the REU (it's needed:
MAXB    = MAXBR                 ; every Ultimate has one), MAXBR in its
                                ; first bank; one record (256) comes out at
                                ; a time to RECBUF ($7700-$77ff)
        !if <BOARDS != 0 { !error "BOARDS must start a page (recptr adds only to its high byte)" }
MAXBR   = 128                   ; with an REU: 256 each, bank 0 below $8000
                                ; (st-ultimate.ovl's parts are at $8000)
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
        sta REUCMD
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
; findhome: inidir = StrikeTerm's folder. First the folder the menu
; started it from (COPY_UI_PATH, $15; firmware without it answers with an
; error and nothing moves): there if st-ultimate.ini or our own
; st-ultimate.ovl is; else its st-ultimate folder, else a search of the
; drives (3 folders deep) for that folder; if none, where it started (the
; ini is made there on the first save)
findhome
        lda #$15                ; COPY_UI_PATH: 00,OK and the launch folder
        jsr dos                 ; (issue 1185); then there
        jsr udo
        jsr statcode
        cmp #1
        bcs fhnoui
        ldy #0
-       cpy cnt
        beq +
        cpy #95
        beq +
        lda RXBUF, y
        sta startp, y
        iny
        bne -
+       lda #0
        sta startp, y
        cpy #0
        beq fhnoui
        lda #<startp
        sta zs
        lda #>startp
        sta zs + 1
        jsr cdstr
fhnoui
        !ifdef HOMEHINT {       ; (a test build: a folder to try first)
        lda #<s_hint
        sta zs
        lda #>s_hint
        sta zs + 1
        jsr cdstr
        bcs +
        jsr ovlmine
        bcs +
        jmp homeis
s_hint  +hintraw
        !byte 0
+
        }
        lda #<startp
        sta zd
        lda #>startp
        sta zd + 1
        jsr getpath
        jsr iniopen             ; here?
        bcs +
        jsr fclose
        jmp homeis
+
        jsr ovlmine             ; our own files here (no ini yet)?
        bcs +
        jmp homeis
+
        jsr locload             ; where it was last (st-ultimate.loc)?
        bcs +
        inc fhloc
        jmp homeis
+
        lda #<s_folder          ; its folder, here (with our own .ovl)?
        sta zs
        lda #>s_folder
        sta zs + 1
        jsr cdstr
        bcs +
        jsr ovlmine
        bcc homeis
+       lda #0
        sta fbset
        jsr walk                ; the drives
        bcc homeis
        lda fbset               ; none of this build's: a folder with
        beq +                   ; another version's .ovl, if one was seen
        lda #<fbpath            ; (the start-up screen then says so)
        sta zs
        lda #>fbpath
        sta zs + 1
        jsr cdstr
        bcc homeis
+       jsr wclear
        ldy #0                  ; none: where it started
-       lda startp, y
        sta inidir, y
        beq +
        iny
        bne -
+       rts
homeis  jsr wclear              ; (the step line blank again)
        lda #<inidir            ; the current folder is the one
        sta zd
        lda #>inidir
        sta zd + 1
        jsr getpath
        lda fhloc               ; found some other way: remembered
        bne +
        jsr locsave
+       rts
fhloc   !byte 0
fbset   !byte 0                 ; 1: fbpath holds a folder with another
fbpath  = OVL                   ; version's st-ultimate.ovl (OVL: unused
                                ; until partpre, after this)                 ; 1: found through st-ultimate.loc

; ------------------------------------------------------------------ st-ultimate.loc
; StrikeTerm's folder, remembered in the Ultimate's Home Directory (the
; menu's setting; COPY_HOME_PATH, $17), so it isn't searched for each start
; (until $15 tells it: issue 1185)

; lochome: to the Home Directory; carry clear if there is one
lochome lda #$17
        jsr dos
        jmp dosok

; locload: the folder st-ultimate.loc names, if it has our own .ovl;
; carry clear and that the current folder if so
locload jsr lochome
        bcs ++
        lda #$02                ; OPEN_FILE, to read
        jsr dos
        lda #$01
        jsr addch
        lda #<s_loc
        sta zs
        lda #>s_loc
        sta zs + 1
        jsr addstr
        jsr dosok
        bcs ++
        lda #$04                ; READ_DATA, 95 bytes at most
        jsr dos
        lda #95
        jsr addch
        lda #0
        jsr addch
        jsr udo
        ldy #0
-       cpy cnt
        beq +
        lda RXBUF, y
        cmp #$20                ; (up to an end of line)
        bcc +
        sta locp, y
        iny
        cpy #95
        bne -
+       lda #0
        sta locp, y
        sty locn
        jsr fclose
        lda locn
        beq +
        lda #<locp
        sta zs
        lda #>locp
        sta zs + 1
        jsr cdstr
        bcs ++
        jmp ovlmine
+       sec
++      rts

; locsave: inidir into st-ultimate.loc in the Home Directory (if any)
locsave jsr lochome
        bcs +
        lda #$02                ; OPEN_FILE, write, create always
        jsr dos
        lda #$0a
        jsr addch
        lda #<s_loc
        sta zs
        lda #>s_loc
        sta zs + 1
        jsr addstr
        jsr dosok
        bcs +
        lda #$05                ; WRITE_DATA: 2 bytes, then the path
        jsr dos
        lda #0
        jsr addch
        lda #0
        jsr addch
        lda #<inidir
        sta zs
        lda #>inidir
        sta zs + 1
        jsr addstr
        jsr udo
        jsr fclose
+       rts
locn    !byte 0
locp    !fill 96, 0
s_loc   !raw "st-ultimate.loc", 0

; cdhome: CHANGE_DIR inidir; carry clear if it worked
cdhome  lda #<inidir
        sta zs
        lda #>inidir
        sta zs + 1
        jmp cdstr

; walk: (c64u-2600's search) look for the st-ultimate folder on
; the drives, 3 folders deep; carry clear with it the current folder
MAXD    = 4                     ; / , drive, 2 folders
NAMEL   = 32
MAXN    = 32
walk    lda #0
        sta depth
wvisit  jsr wshow                ; (on the start-up screen: where)
        jsr cdto                ; to the folder on the path stack
        bcc *+5
        jmp wback
        lda depth
        beq +                   ; (/ holds drives)
        lda #<s_folder          ; an st-ultimate folder, with our own .ovl
        sta zs
        lda #>s_folder
        sta zs + 1
        jsr cdstr
        bcs +
        jsr ovlmine
        bcs +
        jmp wfound
+       lda depth
        cmp #MAXD
        bcs wback
        jsr cdto                ; (a failed CHANGE_DIR may have moved)
        bcs wback
        jsr dirlist
        lda hasovl              ; any folder with our own .ovl in it
        beq +
        lda depth
        beq +
        jsr cdto
        bcs wback
        jsr ovlmine
        bcs wnear
        jmp wfound
wnear   lda fbset               ; another version's .ovl: the first such
        bne +                   ; folder kept, in case there's no better
        lda #<fbpath
        sta zd
        lda #>fbpath
        sta zd + 1
        jsr getpath
        inc fbset
+       ldx nlist               ; (this depth's list: its count)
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
        jsr wclear
        sec
        rts
wfound  jsr wclear
        clc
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

; dirlist: the folders in the current folder -> this depth's list (nlist);
; hasovl: st-ultimate.ovl is among its files
dirlist lda #0
        sta dlcnt
        sta hasovl
        sta nlist
        lda #$13                ; OPEN_DIR
        jsr dos
        jsr dosok
        bcc *+5
        jmp dlend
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
        bne dlfold
        jsr isovl               ; (a file: is it st-ultimate.ovl?)
        jmp +
dlfold
        lda entry + 1           ; not . or ..
        cmp #'.'
        beq +
        jsr isimg               ; not a disk or archive image (the Ultimate
        bcc +                   ; shows them as folders)
        jsr isskip              ; and not IEC, Temp or Flash (at the top)
        bcc +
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
        inc dlcnt               ; (over 250 entries: a collection, not
        lda dlcnt               ; StrikeTerm's folder: not gone into; the
        cmp #250                ; next command ends the listing)
        bcs dlbig
        jsr unext
        jmp dlnext
dlbig   lda #0
        sta nlist
dlend   ldx nlist
        rts
dlcnt   !byte 0
nlist   !byte 0
hasovl  !byte 0

; isovl: entry (after its attribute byte, cnt long) is st-ultimate.ovl,
; any case: hasovl = 1
isovl   lda cnt
        cmp #16
        bne ++
        ldy #0
-       lda entry + 1, y
        cmp #'A'
        bcc +
        cmp #'Z' + 1
        bcs +
        ora #$20
+       cmp s_ovl, y
        bne ++
        iny
        cpy #15
        bne -
        lda #1
        sta hasovl
++      rts

; isimg: entry (attribute, then the name: cnt in all) ends in .d64, .d71,
; .d81, .g64, .g71, .dnp, .t64, .tap, .zip, .iso, .lnx, .crt or .sid (any
; case); carry clear if so
isimg   lda cnt
        cmp #6
        bcc +++
        tax
        lda entry - 4, x        ; (cnt - 4: the dot, the name being
        cmp #'.'                ; entry + 1 .. entry + cnt - 1)
        bne +++
        ldy #0
--      sty imgi
        ldx cnt
        ldy #0
-       lda entry - 3, x
        cmp #'A'
        bcc +
        cmp #'Z' + 1
        bcs +
        ora #$20
+       sty imgy
        pha
        lda imgi
        asl
        adc imgi                ; (3 letters an extension)
        adc imgy
        tay
        pla
        cmp imgext, y
        bne ++
        ldy imgy
        inx
        iny
        cpy #3
        bne -
        clc                     ; all 3: an image
        rts
++      ldy imgi
        iny
        cpy #IMGN
        bne --
+++     sec
        rts
imgi    !byte 0
imgy    !byte 0
imgext  !raw "d64d71d81g64g71dnpt64tapzipisolnxcrtsid"
IMGN    = 13

; isskip: at the top (depth 0), the drives that can't hold StrikeTerm: IEC,
; Temp, Flash (the name: entry + 1, cnt - 1 long); carry clear if so
isskip  lda depth
        bne skno
        ldy #0
sknext  lda skipn, y            ; (each: its length, then its letters)
        beq skno
        sta sklen
        iny
        sty skb
        lda cnt
        sec
        sbc #1
        cmp sklen
        bne skadv
        ldx #0
-       lda entry + 1, x
        cmp skipn, y
        bne skadv
        inx
        iny
        cpx sklen
        bne -
        clc
        rts
skadv   lda skb
        clc
        adc sklen
        tay
        jmp sknext
skno    sec
        rts
sklen   !byte 0
skb     !byte 0
skipn   !byte 3
        !raw "IEC"
        !byte 4
        !raw "Temp"
        !byte 5
        !raw "Flash"
        !byte 0

; ovlmine: st-ultimate.ovl here, and this build's (its stamp); carry clear
ovlmine jsr ovlopen
        bcs ++
        lda #$04                ; READ_DATA: its first 5 bytes
        jsr dos
        lda #5
        jsr addch
        lda #0
        jsr addch
        jsr udo
        lda RXBUF + 3
        cmp #<end_of_program
        bne +
        lda RXBUF + 4
        cmp #>end_of_program
        bne +
        jsr fclose
        clc
        rts
+       jsr fclose
        sec
++      rts

; wshow: "Searching: <the folder>" on the next start-up line
wshow   ldx #0
-       lda t_wsrch, x
        sta bdir, x
        beq +
        inx
        bne -
+       ldy depth
        beq ++
        dey
        tya
        jsr stkname             ; zd = the deepest name
        ldy #0
-       lda (zd), y
        beq ++
        sta bdir, x
        inx
        iny
        cpx #30
        bne -
++      lda #' '                ; (the rest of the line blank)
-       cpx #31
        bcs +
        sta bdir, x
        inx
        bne -
+       lda #0
        sta bdir, x
        jsr fhclr
        lda bootrow
        sta prow
        lda #9
        sta pcolm
        lda #LGREY
        sta pcl
        lda #<bdir
        ldy #>bdir
        jmp bprint
; wclear: that line blank again
wclear  ldx #30
        lda #' '
-       sta bdir, x
        dex
        bpl -
        lda #0
        sta bdir + 31
        jsr fhclr
        lda bootrow
        sta prow
        lda #9
        sta pcolm
        lda #<bdir
        ldy #>bdir
        jmp bprint
t_wsrch !raw "Searching: ", 0
; fhclr: the step line (bootrow, columns 9-39) blank, straight in screen memory
fhclr   lda #<(SCREEN + 9)
        sta zd
        lda #>(SCREEN + 9)
        sta zd + 1
        ldx bootrow
-       beq +
        lda zd
        clc
        adc #40
        sta zd
        bcc ++
        inc zd + 1
++      dex
        jmp -
+       ldy #30
        lda #' '
-       sta (zd), y
        dey
        bpl -
        rts

depth   !byte 0
lvln    !fill MAXD + 1, 0
lvli    !fill MAXD + 1, 0
pstack  !fill MAXD * NAMEL, 0
entry   !fill 72, 0
startp  !fill 96, 0
inidir  !fill 96, 0

; ------------------------------------------------------------------ the settings file
; iniopen: OPEN_FILE st-ultimate.ini to read, here; carry clear if
; it opened
iniopen lda #$02
        jsr dos
        lda #$01                ; read
        jsr addch
        lda inifn               ; (st-ultimate.ini, or boardlist.ini)
        sta zs
        lda inifn + 1
        sta zs + 1
        jsr addstr
        jmp dosok
inifn   !word s_ini
; ovlopen: st-ultimate.ovl, to read (is it here?)
ovlopen lda #$02
        jsr dos
        lda #$01
        jsr addch
        lda #<s_ovl
        sta zs
        lda #>s_ovl
        sta zs + 1
        jsr addstr
        jmp dosok
; iniopenw: st-ultimate.tmp, new, to write (the .ini is only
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

; iniload: the boards from st-ultimate.ini in inidir; the built-in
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
        lda #<s_ini             ; the settings: st-ultimate.ini
        ldx #>s_ini
        jsr iniread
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
ilret2  rts
ilkeyw  jsr ilkey                ; (the record back to the REU after)
        jmp recput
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

; the settings file's names (resident: iniopen reads it at start-up)
s_ini   !raw "st-ultimate.ini", 0
s_bini  !raw "boardlist.ini", 0
s_initmp !raw "st-ultimate.tmp", 0
s_board !raw "board]"
s_folder !raw "st-ultimate", 0
s_root  !raw "/", 0

eclr    lda #19                 ; (the lines for help and messages, 19-21)
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #120
        jmp fillrow

; esaved: the edit screen's and CONFIG's ending: saving, or its error
esaved  lda ok_uci              ; to the file
        beq +
        jsr eclr
        +put 20, 2, LGREY, t_saving
        jsr wrsave              ; (the writer: st-ultimate.ovl)
        bcc +
        jsr eclr
        +put 19, 2, YELLOW, t_savefail
        +put 20, 2, LGREY, STAT
        +put 21, 2, DGREY, t_anykey
-       jsr GETIN
        beq -
+       jmp boardlist
t_save  !raw "Save", 0
t_saving !raw "Saving...", 0
t_savefail !raw "Couldn't save the settings file:", 0
