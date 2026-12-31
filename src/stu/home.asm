; StrikeTerm Ultimate - finding StrikeTerm's folder (the loader, stu.prg:
; only needed to start)
; by Chris Kewl

; ------------------------------------------------------------------ StrikeTerm's folder
; findhome: inidir = StrikeTerm's folder. First the folder the menu
; started it from (COPY_UI_PATH, $15; firmware without it answers with an
; error and nothing moves): there if stu.ini or our own
; stu.ovl is; else its stu folder, else a search of the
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
        lda #5                  ; (5 tries, a second between: the FTP share
        sta hinttry             ; may not answer at once)
hintlp  lda #<s_hint
        sta zs
        lda #>s_hint
        sta zs + 1
        jsr cdstr
        bcs ++
        jsr ovlmine
        bcs ++
        jmp homeis
++      dec hinttry
        beq +
        lda $a2
        clc
        adc #60
-       cmp $a2
        bne -
        jmp hintlp
hinttry !byte 0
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
        jsr locload             ; where it was last (stu.loc)?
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
        lda #2                  ; the drives: each one's own folders first (a
        sta wmax                ; share's stu folder is there, and a USB stick
        jsr walk                ; full of folders takes minutes), then deeper
        bcc homeis
        lda #MAXD
        sta wmax
        jsr walk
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
fbpath  = OVL                   ; version's stu.ovl (OVL: unused
                                ; until partpre, after this)                 ; 1: found through stu.loc

; ------------------------------------------------------------------ stu.loc
; StrikeTerm's folder, remembered in the Ultimate's Home Directory (the
; menu's setting; COPY_HOME_PATH, $17), so it isn't searched for each start
; (until $15 tells it: issue 1185)

; lochome: to the Home Directory; carry clear if there is one
lochome lda #$17
        jsr dos
        jmp dosok

; locload: the folder stu.loc names, if it has our own .ovl;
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

; locsave: inidir into stu.loc in the Home Directory (if any)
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
s_loc   !raw "stu.loc", 0

; walk: (c64u-2600's search) look for the stu folder on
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
        lda #<s_folder          ; an stu folder, with our own .ovl
        sta zs
        lda #>s_folder
        sta zs + 1
        jsr cdstr
        bcs +
        jsr ovlmine
        bcs +
        jmp wfound
+       lda depth
        cmp wmax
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
; hasovl: stu.ovl is among its files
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
        jsr isovl               ; (a file: is it stu.ovl?)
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

; isovl: entry (after its attribute byte, cnt long) is stu.ovl,
; any case: hasovl = 1
isovl   lda cnt
        cmp #S_OVLLEN + 1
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
        cpy #S_OVLLEN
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

; ovlmine: stu.ovl here, and this build's (its stamp); carry clear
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
        cmp #<STAMP
        bne +
        lda RXBUF + 4
        cmp #>STAMP
        bne +
        jsr fclose
        clc
        rts
+       jsr fclose
        sec
++      rts

depth   !byte 0
wmax    !byte 0                 ; how deep this look goes
lvln    = $b000                 ; (RAM under BASIC, cleared by the loader)
lvli    = $b010
startp  = $b020
locp    = $b080
pstack  = $b100
entry   = $b180


; ovlopen: stu.ovl, to read (is it here?)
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
