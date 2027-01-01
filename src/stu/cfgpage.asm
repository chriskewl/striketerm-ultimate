; StrikeTerm Ultimate - Config, to the GUI Standard: part 2 of stu.ovl (run
; at OVL from the REU). One list of settings in groups that scrolls; each
; works as soon as it's changed (cfset, config.asm), a yellow * by the ones
; not saved yet. Their names and choices are in cfgtab.asm (part 14, at
; CFTXT), their hints with the modules' code (cfgmods.asm, at CFMODS)
; by Chris Kewl

!source "cfgsyms.asm"
MD_INIT = CFMODS
MD_NAME = CFMODS + 3
MD_TOG  = CFMODS + 6
MD_HAS  = CFMODS + 9
MD_RUN  = CFMODS + 12
MD_GET  = CFMODS + 15
MD_SAVE = CFMODS + 18
MD_HELP = CFMODS + $24          ; (after the module services)
MD_BACK = CFMODS + $27

CWTOP   = 3                     ; the list: rows 3-20
CWIN    = 18
CFNAME  = 3                     ; names from column 3, values from 20
CFV     = 20
CDW     = 15                    ; a value's width, in its [ ]
K_DROP  = 0                     ; what a setting is (ckind; its high bits:
K_CHK   = 1                     ; what it needs: $08 no modem call on, $10 a
K_CHKI  = 2                     ; modem picked, $20 the turbo, $40 the
K_NUM   = 3                     ; palette, $80 a saver)
K_LINK  = 4
K_ACT   = 5

        !if (CWTOP != 3) or (CWIN != 18) { !error "gui.asm's barcfs has other rows" }
        !if (>t_cgrp) != (>t_cgrpx) { !error "Config's groups: over a page" }
        !if ((>t_csaved) != (>t_cpass)) or ((>t_csaved) != (>t_csvm)) { !error "Config's messages: over a page" }
cfgpage jsr MD_INIT             ; the modules: their count, the field and top
        sta cnmod               ; to show
        stx cfld
        sty ctop
        ldy #0                  ; their rows: On or Off, then its settings
        ldx #0                  ; ($80), if it has any
-       cpx cnmod
        beq +
        txa
        sta cmtab, y
        iny
        sty cft
        stx cfx
        jsr MD_HAS
        php
        ldx cfx
        ldy cft
        plp
        beq ++
        txa
        ora #$80
        sta cmtab, y
        iny
++      inx
        bne -
+       tya
        clc
        adc #CFN
        sta cfend
        lda cnmod
        bne +
        lda #1                  ; (none: a line saying so)
+       clc
        adc #CMROW
        sta clines
        sec
        sbc #CWIN
        sta cvmax
        jsr cls
        jsr header
credraw jsr ctitle
        jsr cfall
        jsr cinfo
        ldx cfmsg               ; back from saving, or a test: how it went
        beq ckeys
        lda #0
        sta cfmsg
        ldy cmlo - 1, x
        lda cmcl - 1, x
        tax
        lda #>t_csaved
        jsr cmsg
ckeys   lda cmson               ; (a message: 3 seconds, or a key)
        beq +
        lda $a2
        sec
        sbc cmst
        cmp #180
        bcc +
        jsr cbar
+       jsr GETIN
        beq ckeys
        ldx cmson
        beq +
        pha
        jsr cbar
        pla
+       ldx #ckte - cktab - 1
-       cmp cktab, x
        beq +
        dex
        bpl -
        bmi ckeys
+       txa
        asl
        tax
        lda ckgo + 1, x
        pha
        lda ckgo, x
        pha
        rts
cmlo    !byte <t_csaved, <t_cnsave, <t_cpass, <t_ctcan, <t_csvm, <t_csvm
cmcl    !byte LGREEN, LRED, LGREEN, LRED, LGREEN, LRED
cktab   !byte $11, $91, '+', '-', $85, $86, $87, $5f, $03, $88, $0d, $20, $1d, $9d
ckte
ckgo    !word cdown - 1, cup - 1, cgnext - 1, cgprev - 1, csave - 1, cundo - 1
        !word cleave - 1, cleave - 1, cleave - 1, chelpk - 1, cpress - 1, cpress - 1
        !word cright - 1, cleft - 1

; ------------------------------------------------------------------ moving
cdown   ldx cfld
-       jsr cnext
        bcs ckeysj
        jsr csame               ; (two on a row: past the other)
        beq -
        cpx #CF_LB              ; (the right one of those buttons)
        bne cgoto
        inx
cgoto   stx cfx                 ; to field X
        jsr ctopf
cgo     lda cfld
        sta clast
        lda cfx
        sta cfld
        cpy ctop                ; (Y: the top to show it with)
        beq +
        jsr cfscr
+       lda clast
        sta cfx
        jsr cfield
        lda cfld
        sta cfx
        jsr cfield
++      jsr cinfo
ckeysj  jmp ckeys
cup     ldx cfld
-       dex
        bmi ckeysj
        jsr cdis
        bcs -
        jsr csame
        beq -
        cpx #CFN                ; (a module's: its checkbox)
        bcc cgoto
        lda cmtab - CFN, x
        bpl cgoto
        dex
        bne cgoto
; csame: Z set if field X is on cfld's row. X kept
csame   jsr cfrowx
        sta cft
        txa
        pha
        ldx cfld
        jsr cfrowx
        tay
        pla
        tax
        cpy cft
        rts
; cnext: X = the next one after X that can be changed; carry set: none
cnext   inx
        cpx cfend
        bcs +
        jsr cdis
        bcs cnext
+       rts
cgprev  jsr cgof                ; (past a group that's all gray)
-       dey
        bmi ckeysj
        jsr cgfind
        bcs +
        cpy cgx
        beq cgset
+       ldy cgx
        jmp -
cgnext  jsr cgof
        iny
        jsr cgfind
        bcs ckeysj              ; (no modules)
; cgset: to field cfx, in group Y: its name at the top (or the list's end)
cgset   lda cgrow, y
        cmp cvmax
        bcc +
        lda cvmax
+       tay
        jmp cgo
; cgfind: cfx = the first field in group Y or after it, Y its group; carry
; set: none
cgfind  sty cgx
        ldx #$ff
-       jsr cnext
        bcs +
        stx cfx
        jsr cgofx
        cpy cgx
        bcc -
        clc
+       rts
; cgof: Y = the group of field cfld (cgofx: X)
cgof    ldx cfld
cgofx   ldy #CGN - 1
        cpx #CFN
        bcs +
        ldy cfgrp, x
+       rts
; ctopf: Y = the top to have so field X shows, its group's name too if it's
; the group's first (its last: all that's under it)
ctopf   jsr cfrowx
        sta cft
        ldy ctop
        sec
        sbc #CWIN - 1
        bcc +
        cmp ctop
        bcc +
        tay
+       txa
        pha
        jsr cnext
        pla
        tax
        bcc +
        ldy cvmax
        rts
+       sty cfy
        jsr cgofx
        lda cgrow, y
        clc
        adc #2
        cmp cft
        bne +
        sbc #2
        sta cft
+       ldy cfy
        lda cft
        cmp ctop
        bcs +
        tay
+       rts
; cfrowx: A = field X's row in the list
cfrowx  cpx #CFN
        bcs +
        lda cfrow, x
        rts
+       lda cmtab - CFN, x
        and #$7f
        clc
        adc #CMROW
        rts
; cdis: carry set if field X can't be changed now. X, Y kept
cdis    cpx #CFN
        bcc +
        lda cmtab - CFN, x      ; (a module's settings: while it's on)
        bpl cdno
        stx cdx
        sty cdx + 1
        and #$7f
        tax
        jsr MD_GET
        ldx cdx
        ldy cdx + 1
        cmp #0
        beq cdyes
        bne cdno
+
        cpx #CF_FALL
        bne +
        lda ok_uci              ; (no network to fall back on)
        beq cdyes
+       cpx #CF_STO             ; (nor a Flash Disk)
        bcc +
        lda ok_uci
        beq cdyes
+       lda ckind, x
        and #$10
        beq +
        lda cfcon
        beq cdyes
+       lda ckind, x
        and #$08
        beq +
        lda mon
        bne cdyes
+       lda ckind, x
        and #$20
        beq +
        lda ok_turbo
        beq cdyes
+       lda ckind, x
        and #$40
        beq +
        lda palok
        beq cdyes
+       lda ckind, x
        bpl cdno
        lda cfdel
        beq cdyes
cdno    clc
        rts
cdyes   sec
        rts

; ------------------------------------------------------------------ changing
cpress  ldx cfld
        cpx #CFN
        bcc *+5
        jmp cpmod
        lda ckind, x
        and #$07
        bne *+5
        jmp cpick
        cmp #K_NUM
        bcc cflip
        bne *+5
        jmp cright
        cpx #CF_MTST            ; Test Modem
        bne +
        jsr cback
        jmp cfmtst
+       cpx #CF_LB              ; Load Backup (4), Save Backup (3)
        bcc +
        txa
        eor #$1f
        jmp csaveb
+       cpx #CF_MSET            ; Modem Setup
        bne +
        jsr cback
        jmp cfmset
+       cpx #CF_BAR
        beq *+5
        jmp ckeys
        jsr cback               ; the Status Bar Editor
        jmp barcfg
cflip   lda cfset, x
        eor #1
cset    sta cfset, x            ; field X is A now: at work at once
        jsr capply
        jsr palc64              ; (the screen's own colors as they were)
        lda #1
        sta idirty
        ldx cfld
        cpx #CF_CON             ; (these gray others)
        beq cwhole
        cpx #CF_DEL
        beq cwhole
        cpx #CF_TOP
        bne +
        ldx #0
        jsr clrin
        jsr header
+       jmp cset2
cwhole  jsr cfall
        jsr cinfo
        jmp ckeys
cpick   lda cnamelo, x          ; a list: its box
        sta gpt
        lda cnamehi, x
        sta gpt + 1
        lda coptlo, x
        sta gpo
        lda copthi, x
        sta gpo + 1
        lda cfcount, x
        sta gpn
        cpx #CF_SPD             ; (the network's Auto: Full Speed)
        bne +
        lda cfcon
        bne +
        lda #<co_bnet
        sta gpo
        lda #>co_bnet
        sta gpo + 1
+       jsr cquest
        ldx cfld
        jsr cgpick              ; (cfgcon.asm)
        ldx cfld
        bcs +
        sta cfset, x
+       jsr capply
        jsr palc64
        lda #1
        sta idirty
        jsr header              ; (the box dimmed it all)
        jmp credraw
cpmod   jsr cmodx               ; a module's: On or Off, or its page
        bmi +
        jsr MD_TOG
        jmp cset2
+       and #$7f
        tax
        lda cfld
        ldy ctop
        jmp MD_RUN
cset2   lda cfld
        sta cfx
        jsr cfield
        jsr cinfo
        jmp ckeys
cright  ldx cfld                ; right and left: the other one on the row,
        inx                     ; or a list's or a number's next, or the one
        cpx cfend               ; before
        bcs crst
        jsr csame
        bne crst
        jsr cdis
        bcs crst
        jmp cgoto
crst    ldx cfld
        jsr cstep
        bcs +
        lda cfset, x
        adc #1
        cmp cfcount, x
        bcs +
        jmp cset
cleft   ldx cfld
        dex
        bmi clst
        jsr csame
        bne clst
        jmp cgoto
clst    ldx cfld
        jsr cstep
        bcs +
        lda cfset, x
        beq +
        jsr cgless              ; (A - 1)
        beq +                   ; (none)
        jmp cset
+       jmp ckeys
cstep   cpx #CFN
        bcs +
        lda ckind, x
        and #$07
        beq ++
        cmp #K_NUM
        beq ++
        sec
        rts
++      clc
+       rts
cundo   ldx cfld                ; F3: as it was saved
        jsr cchg
        bne *+5
        jmp ckeys
        cpx #CFN
        bcs +
        lda cfsnap, x
        cpx #CF_BAR
        bne *+8
        ldy cfsnap + CFN
        sty cfgap
        sta cfset, x
        jsr capply
        jsr palc64
        ldx #0
        jsr clrin
        jsr header
        jsr cfall
        jmp ++
+       jsr cmodx
        jsr MD_TOG
        lda cfld
        sta cfx
        jsr cfield
++      jsr cinfo
        ldx #LGREEN
        ldy #<t_cput
        lda #>t_cput
        jsr cmsg
        jmp ckeys
; cchg: Z clear if field X is changed since it was saved. X kept
cchg    cpx #CFN
        bcs +
        lda cfset, x
        eor cfsnap, x
        bne cchg9
        cpx #CF_BAR             ; (its gap too)
        bne cchg8
        lda cfgap
        eor cfsnap + CFN
        rts
+       stx cft
        lda cmtab - CFN, x
        bmi cchg8
        tax
        jsr MD_GET
        tya
        ldx cft
        cmp #0
        rts
cchg8   lda #0
cchg9   rts
; cmodx: A, X = the module field cfld is on (A, N: $80 its settings)
cmodx   ldx cfld
        lda cmtab - CFN, x
        tax
        rts

; ------------------------------------------------------------------ leaving
cback   lda cfld                ; (Config comes back here)
        ldy ctop
        jmp MD_BACK
csave   lda #1                  ; F1: saved, and stays
csaveb  pha                     ; (saving.asm: what)
        cmp #4
        beq +
        ldx #YELLOW
        ldy #<t_csving
        lda #>t_csving
        jsr cmsg
        lda #1
        jsr MD_SAVE
+       jsr cback
        pla
        jmp svgo                ; (saving.asm takes this place)
cleave  lda #0                  ; F5, <-, RUN/STOP: the changes stay on
        jsr MD_SAVE
        jmp cfexit
chelpk  lda #0
        jsr MD_SAVE
        jsr cfrest
        jmp helpc

; ------------------------------------------------------------------ the screen
ctitle  lda #<t_cfgt
        sta dp
        lda #>t_cfgt
        sta dp + 1
        ldx #1
        lda #WHITE
        jmp barcfs              ; (and the sides)

; cinfo: the hint, the status bar, the keys
cinfo   ldx cfld
        cpx #CFN
        bcc +
        jsr cmodx
        asl
        lda #0
        adc #CFN
        tax
+       jsr MD_HELP
        lda #<k_ckeys
        ldy #>k_ckeys
        jsr gkeys
        ldx cfld
        jsr cchg
        beq +
        lda #<k_cundo
        ldy #>k_cundo
        jsr gkeys
+
; cbar: the status bar: the group, and which
cbar    lda #0
        sta cmson
        jsr cgof
        lda cgnlo, y
        sta dp
        lda cgnhi, y
        sta dp + 1
        lda #LBLUE
cbarl   sta cft
        ldx #23
        jsr barbeg
        ldy #0
        lda cft
        jsr baritem
        lda plen                ; (a long message: the group left out)
        cmp #21
        bcs cbarx
        jsr cgof
        tya
        clc
        adc #'1'
        sta t_cgrpn
        ldx #<t_cgrp
        cpy #9
        bne *+4
        ldx #<t_cgrpx           ; (10/10)
        stx dp
        lda #>t_cgrp
        sta dp + 1
        ldy #2
        lda #LBLUE
        jsr baritem
cbarx   jmp barend
; cmsg: a message in the group's place: A/Y (high, low) its text, X its color
cmsg    sty dp
        sta dp + 1
        txa
        jsr cbarl
        lda #1
        sta cmson
        lda $a2
        sta cmst
        rts

; cfall: the whole list, and its scroll bar
cfall   lda ctop
        ldy #CWIN
; cfrng: Y rows of the list from A on, and the scroll bar
cfrng   sty cfrn
-       pha
        jsr cfrw
        pla
        clc
        adc #1
        dec cfrn
        bne -
        lda #CWIN
        sta gsbn
        lda ctop
        ldx clines
        ldy #CWTOP
        jsr scrlbar
        lda #16
        sta gsbn
        rts
; cfrw: row A of the list (on the screen): a setting, a group's name, blank
cfrw    sta cfrwn
        ldx #0
-       jsr cfrowx
        cmp cfrwn
        beq cfrwf
        inx
        cpx cfend
        bcc -
        lda cfrwn
        jsr cvis
        ldx prow
        jsr shclr
        ldx #CGN - 1
-       lda cgrow, x
        cmp cfrwn
        beq +
        dex
        bpl -
        lda cnmod
        bne ++
        lda cfrwn
        cmp #CMROW
        bne ++
        lda #<t_cnomod
        sta dp
        lda #>t_cnomod
        sta dp + 1
        lda #CFNAME
        ldy #DGREY
        bne +++
+       lda cgnlo, x
        sta dp
        lda cgnhi, x
        sta dp + 1
        lda #1
        ldy #WHITE
+++     sta pcolm
        sty pcl
        jsr prints
++      jmp shend
cfrwf   stx cfx
        jmp cfield
; cfscr: the list with row Y at its top: what still shows is moved, the rest
; drawn (at 1 MHz drawing it all takes a while)
cfscr   lda cfx                 ; (the field to go to, kept)
        pha
        tya
        ldx ctop
        stx cfot
        sta ctop
        sec
        sbc cfot
        bcc cfsup
        sta cfsd                ; on by so many
        cmp #CWIN
        bcs cfsal
        adc #CWTOP
        tax
        ldy #CWTOP
-       jsr shmov
        iny
        inx
        cpx #CWTOP + CWIN
        bne -
        lda ctop                ; the new ones, at the end
        clc
        adc #CWIN
        sec
        sbc cfsd
        ldy cfsd
        jsr cfrng
        jmp cfsx
cfsup   eor #$ff                ; back by so many
        adc #1
        sta cfsd
        cmp #CWIN
        bcs cfsal
        ldy #CWTOP + CWIN - 1
        tya
        sec
        sbc cfsd
        tax
-       jsr shmov
        dey
        dex
        cpx #CWTOP
        bcs -
        lda ctop
        ldy cfsd
        jsr cfrng
        jmp cfsx
cfsal   jsr cfall
cfsx    pla
        sta cfx
        rts
cfrn    !byte 0
cfrwn   !byte 0
cfot    !byte 0
cfsd    !byte 0
; cvis: row A of the list on the screen? carry clear, prow set
cvis    sec
        sbc ctop
        bcc +
        cmp #CWIN
        bcs ++
        adc #CWTOP
        sta prow
        clc
        rts
+       sec
++      rts

; cfield: field cfx's line, if it shows
cfield  jsr cfld1
        jmp shend
cfld1   ldx cfx                 ; (two on a row: from the first)
        jsr cfrowx
        sta cfrwn
        dex
        bmi +
        jsr cfrowx
        cmp cfrwn
        bne +
        stx cfx
+       lda cfrwn
        jsr cvis
        bcc +
cfrts   rts
+       ldx prow
        jsr shclr
        jsr cfone
        ldx cfx
        inx
        cpx cfend
        bcs cfrts
        jsr cfrowx
        cmp cfrwn
        bne cfrts
        stx cfx
cfone   ldy #0                  ; csel: 0, or $80 with the cursor on it
        ldx cfx
        cpx cfld
        bne +
        ldy #$80
+       sty csel
        jsr cdis
        lda #0
        rol
        sta coff                ; 1: gray
        jsr cchg
        beq +
        lda #1
        sta pcolm
        lda #YELLOW
        sta pcl
        lda #'*'
        jsr putc
+       ldx cfx
        cpx #CFN
        bcs cfmod
        lda cnamelo, x
        sta dp
        lda cnamehi, x
        sta dp + 1
        lda ckind, x
        and #$07
        sta ckd
        cmp #K_ACT
        beq cfact
        jsr cflab
        ldx cfx
        lda ckd
        bne *+5
        jmp cfdrop
        cmp #K_NUM
        bne *+5
        jmp cfnum
        cmp #K_LINK
        beq cflink
        ldy cfset, x            ; [ ] or [v] (Off is 1, for some)
        cmp #K_CHKI
        bne cfchk
        tya
        eor #1
        tay
cfchk   lda #32                 ; Y: on or not
        cpy #0
        beq +
        lda #$7a
+       pha
        lda #$1b
        ldx #MGREY
        jsr cput
        pla
        ldx #LGREEN
        jsr cput
        lda #$1d
        ldx #MGREY
        jmp cput
++      rts
cfmod   lda cmtab - CFN, x      ; a module's
        bpl *+5
        jmp cfmbtn
        pha
        tax
        jsr MD_NAME
        lda #<tbuf
        sta dp
        lda #>tbuf
        sta dp + 1
        jsr cflab
        pla
        tax
        jsr MD_GET
        tay
        jmp cfchk
cflink  cpx #CF_BAR
        beq cfdrop
        lda #<t_cconf
        sta dp
        lda #>t_cconf
        sta dp + 1
        lda #$5b
        bne cfframe
cfact   lda #CFV                ; a button: 17 wide, or the two on a row 15
        ldy #17
        cpx #CF_LB
        bcc +
        ldy #15
        cpx #CF_LB
        bne +
        lda #CFNAME
+       sta pcolm
        pha
        sty cft
        lda #LGREY
        jsr cpcl
        lda #$a0
        ldx cft
        jsr fillrow
        lda cft                 ; (its word in the middle)
        sec
        sbc #13
        sta cft
        pla
        clc
        adc cft
        sta pcolm
        +rev $80
        jsr prints
        +rev 0
        rts
cfdrop  jsr coptt
        lda #$60
        ldx cfx
        cpx #CF_BAR
        bne cfframe
        lda #$5b
cfframe pha                     ; [the text at dp, and arrow A]
        lda #$1b
        ldx #MGREY
        jsr cput
        lda #LGREY
        jsr cpcl
        lda csel
        ora #32
        ldx #CDW + 1
        jsr fillrow
        lda #CFV + 1
        sta pcolm
        lda csel
        sta prev
        jsr prints
        +rev 0
        lda #CFV + CDW + 2
        sta pcolm
        pla
        ldx #DGREY
        jsr cput
        lda #$1d
        ldx #MGREY
        jmp cput
cfnum   jsr coptt               ; < a number >
        lda #'<'
        ldx #MGREY
        jsr cput
        lda #32
        jsr cput
        lda #LGREY
        jsr cpcl
        lda csel
        sta prev
        jsr prints
        +rev 0
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #32
        jsr cput
        lda #'>'
        ldx #MGREY
        jmp cput
cfmbtn  lda #CFV + 6            ; [ Settings ]
        sta pcolm
        ldx #0
-       stx cft
        lda t_cset, x
        ldx #LGREY
        cmp #$20                ; (the brackets)
        bcs +
        cmp #$1b
        bcc +
        ldx #MGREY
+       jsr cput
        ldx cft
        inx
        cpx #12
        bne -
        rts
t_cset  !scr "[ "
        !byte $53
        !scr "ettings ]"
; coptt: dp = field X's value's text
coptt   lda coptlo, x
        sta zs
        lda copthi, x
        sta zs + 1
        lda cfset, x
        asl
        tay
        lda (zs), y
        sta dp
        iny
        lda (zs), y
        sta dp + 1
        rts
; cflab: the name at dp, and on to its value
cflab   lda #CFNAME
        sta pcolm
        ldx #WHITE
        lda csel
        bne +
        ldx #LGREY
        lda coff
        beq +
        ldx #DGREY
+       stx pcl
        jsr prints
        lda #CFV
        sta pcolm
        rts
; cput: screen code A in color X (lit or gray, if the field is)
cput    pha
        txa
        jsr cpcl
        pla
        ora csel
        jmp putc
cpcl    ldx csel
        beq +
        lda #CYAN
+       ldx coff
        beq +
        lda #DGREY
+       sta pcl
        rts

; cquest: gpq: "Pick the baud rate." (a few have their own)
cquest  ldx cfld
        ldy #<t_cqcon
        lda #>t_cqcon
        cpx #CF_CON
        beq +
        ldy #<t_cqaft
        cpx #CF_LAST
        beq +
        lda gpt
        sta dp
        lda gpt + 1
        sta dp + 1
        ldy #0
-       lda (dp), y
        beq ++
        iny                     ; (capitals of words go, not ANSI's)
        cmp #'A'
        bcc +++
        cmp #'Z' + 1
        bcs +++
        pha
        lda (dp), y
        cmp #'a'
        pla
        bcc +++
        ora #$20
+++     sta cqb + 8, y
        bne -
++      lda #'.'
        sta cqb + 9, y
        lda #0
        sta cqb + 10, y
        ldy #<cqb
        lda #>cqb
+       sty gpq
        sta gpq + 1
        rts

cfld    !byte 0
cfx     !byte 0
cft     !byte 0
cfy     !byte 0
clast   !byte 0
ctop    !byte 0
cnmod   !byte 0
cdx     !word 0
cfend   !byte 0                 ; how many fields
clines  !byte 0                 ; the list's rows
cvmax   !byte 0                 ; the last top
cgx     !byte 0
csel    !byte 0
coff    !byte 0
ckd     !byte 0
cmson   !byte 0
cmst    !byte 0
cmtab   !fill 10, 0
