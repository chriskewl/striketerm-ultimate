; StrikeTerm Ultimate - the CONFIG page: part 3 of st-ultimate.ovl (run at
; OVL from the REU). The settings themselves, capply, the ini's [config]
; reading (cfkey) and writing (cwrite) stay in config.asm (resident)
; by Chris Kewl

; ------------------------------------------------------------------ the screen
cfgpage lda cfcur               ; a copy to change: <- leaves it as it was
        sta ccur
        lda cfview
        sta cview2
        lda cfbar
        sta cbar
        lda cfspd
        sta cspd
        lda cfpal
        sta cpal
        lda cflist
        sta clist
        lda cfsav
        sta csav
        lda cfdel
        sta cdel
        lda cfaft
        sta caft
        lda cfauto
        sta cauto
        lda #0
        sta cfld
        sta cgo
        jsr cls
        jsr header
        lda #<t_cfgt
        sta dp
        lda #>t_cfgt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #0
        sta ctop
        jsr cfall
        jsr chelp
        lda #<t_cfall           ; (or "Unsaved Changes", when so)
        ldy #>t_cfall
        ldx cfdirty
        beq +
        lda #<t_cunsv
        ldy #>t_cunsv
+       sta dp
        sty dp + 1
        ldx #22
        lda #LBLUE
        jsr bar
        lda #<cfcaps
        ldy #>cfcaps
        jsr keycaps
ckeys   jsr GETIN
        beq ckeys
        cmp #$11                ; CRSR down / up: the next field
        bne +
        lda cfld
        cmp #CFN - 1
        beq ckeys
        sta clast
        inc cfld
        cmp #CF_SAV             ; (the delay: skipped with no saver)
        beq *+5
        jmp cmoved
        ldx csav
        cpx #3
        beq *+5
        jmp cmoved
        inc cfld
        jmp cmoved
+       cmp #$91
        bne +
        lda cfld
        beq ckeys
        sta clast
        dec cfld
        cmp #CF_DEL + 1
        beq *+5
        jmp cmoved
        ldx csav
        cpx #3
        beq *+5
        jmp cmoved
        dec cfld
        jmp cmoved
+       cmp #$8c                ; F8 (or <-): back, the changes used for
        beq ++                  ; now (not written: F1 does that)
        cmp #$5f
        bne +
++
cleave  ldx #CFN - 1            ; anything changed? (then unsaved: F7's red *)
cdiff   lda ccur, x
        cmp cfcur, x
        beq csame
        lda #1
        sta cfdirty
csame   dex
        bpl cdiff
        jsr cuse
        lda cgo
        beq cgolist
        jmp modcfg
cgolist jmp boardlist
+       cmp #'+'                ; +: page 2, Modules (the changes used,
        bne +                   ; as F8)
        sta cgo
        jmp cleave
+       cmp #$85                ; F1: save, and use
        bne +
        jmp csave
+       cmp #$0d                ; RETURN, space, CRSR right: the next
        beq cnext               ; value; CRSR left: the one before
        cmp #' '
        beq cnext
        cmp #$1d
        beq cnext
        cmp #$9d
        beq cprev
        jmp ckeys
cnext   ldx cfld
        lda ccur, x
        clc
        adc #1
        cmp cfcount, x
        bcc +
        lda #0
+       jmp cset
cprev   ldx cfld
        lda ccur, x
        sec
        sbc #1
        bcs cset
        lda cfcount, x
        sec
        sbc #1
cset    ldy cfld                ; (no turbo: the view stays standard;
        cpy #1                  ; no palette: the C64's colors)
        bne +
        ldy ok_turbo
        bne +
        jmp ckeys
+       cpy #4
        bne +
        ldy palok
        bne +
        jmp ckeys
+       sta ccur, x
        lda cfld
        sta cfx
        jsr cfield
        lda cfld                ; the saver: its delay grey or not
        cmp #CF_SAV
        bne +
        lda #CF_DEL
        sta cfx
        jsr cfield
        jsr chelp
+       jmp ckeys
cmoved  jsr cseen               ; (scrolled: everything again)
        bcc +
        jsr cfall
        jmp ++
+       lda clast
        sta cfx
        jsr cfield
        lda cfld
        sta cfx
        jsr cfield
++      jsr chelp
        jmp ckeys

; ------------------------------------------------------------------ the list
; SIDAmp-CBM's way: the settings in groups (a name, its settings under it,
; a line between), a window of CWIN rows over CVROWS; "+ More Above/Below"
; and the scroll bar when it's longer than the window
CWTOP   = 3                     ; the window: rows 3-19
CWIN    = 17
CVROWS  = 17                    ; the list's rows (groups and lines)
CFNAME  = 3                     ; settings' names from column 3 (the groups'
                                ; names at 1, on rows of their own)
CFV2    = 16                    ; values from column 16 (< at 15)

; cvis: virtual row A on the screen? carry clear and A the screen's row
cvis    sec
        sbc ctop
        bcc +
        cmp #CWIN
        bcs ++
        adc #CWTOP
        clc
        rts
+       sec
++      rts

; cseen: the window moved so field cfld shows (its group's name too, when
; it's the group's first); carry set if it moved
cseen   ldx cfld
        lda cfrow, x
        cmp ctop
        bcs +
        sec                     ; above: the line before it at the top
        sbc #1
        bcs cstop
        lda #0
cstop   sta ctop
        sec
        rts
+       sec
        sbc ctop
        cmp #CWIN
        bcc +
        lda cfrow, x            ; below: it on the window's last row
        sec
        sbc #CWIN - 1
        jmp cstop
+       clc
        rts

; cfall: the window: the groups' names, the settings, the markers, the bar
cfall   lda #2                  ; (rows 2-20 cleared)
        sta prow
-       lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        inc prow
        lda prow
        cmp #21
        bne -
        ldx #0                  ; the groups' names
-       stx cgx
        lda cgrow, x
        jsr cvis
        bcs +
        sta prow
        lda #1
        sta pcolm
        lda #WHITE
        sta pcl
        ldx cgx
        lda cgnlo, x
        sta dp
        lda cgnhi, x
        sta dp + 1
        jsr prints
+       ldx cgx
        inx
        cpx #4
        bne -
        lda #0                  ; the settings
        sta cfx
-       jsr cfield
        inc cfx
        lda cfx
        cmp #CFN
        bne -
        !if CVROWS > CWIN {     ; (only when the list is longer than the
                                ; window; NB: then this part needs ~120
                                ; bytes freed to fit OVL)
        lda #MGREY
        sta pcl
        lda ctop                ; + More Above
        beq +
        +put 2, CFNAME, MGREY, t_cmab
+       lda ctop                ; + More Below
        cmp #CVROWS - CWIN
        bcc *+5
        jmp csbar
        +put 20, CFNAME, MGREY, t_cmbe
csbar   lda #CVROWS             ; the scroll bar (only when it's longer)
        cmp #CWIN + 1
        bcc cfb9
        lda #CWTOP
        sta prow
-       lda #39
        sta pcolm
        lda #DGREY
        sta pcl
        lda #$66                ; (the track)
        jsr putc
        inc prow
        lda prow
        cmp #CWTOP + CWIN
        bne -
        lda ctop                ; the marker: ctop * (CWIN - 1) /
        ldx #0                  ; (CVROWS - CWIN), as a count
        stx cgx
        tay
        beq ++
-       lda cgx
        clc
        adc #CWIN - 1
        sta cgx
        dey
        bne -
++      lda cgx
        ldx #CWTOP
-       cmp #CVROWS - CWIN
        bcc +
        sbc #CVROWS - CWIN
        inx
        bne -
+       cpx #CWTOP + CWIN
        bcc +
        ldx #CWTOP + CWIN - 1
+       stx prow
        lda #39
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$a0                ; (the marker)
        jsr putc
        }                       ; window: assembled then, and then only)
cfb9    rts

ctop    !byte 0
cgo     !byte 0                 ; '+': page 2 next (F8's way out)
cgx     !byte 0
cgrow   !byte 0, 7, 10, 14      ; the groups' rows
cgnlo   !byte <t_cgterm, <t_cglist, <t_cgsav, <t_cgxfr
cgnhi   !byte >t_cgterm, >t_cglist, >t_cgsav, >t_cgxfr
t_cgterm !raw "Terminal", 0
t_cglist !raw "Board List", 0
t_cgsav !raw "Screen Saver", 0
t_cgxfr !raw "Transfers", 0
t_cmab  !raw "+ More Above: CRSR Up", 0
t_cmbe  !raw "+ More Below: CRSR Down", 0

; cfield: field cfx's line (SIDAmp-CBM's look: the one on has its name in a
; cyan bar up to its value, the value reversed in pink between < >)
cfield  ldx cfx
        lda cfrow, x
        jsr cvis                ; (scrolled off: not drawn)
        bcc +
        rts
+       sta prow
        lda #CFNAME - 1         ; (the group's name left as it is)
        sta pcolm
        lda #32
        ldx #39 - CFNAME + 1
        jsr fillrow
        ldx cfx
        lda cnamelo, x
        sta dp
        lda cnamehi, x
        sta dp + 1
        cpx cfld
        bne cfnl
        lda #CFNAME             ; the one on: the cyan bar to the value
        sta pcolm
        lda #CYAN
        sta pcl
        lda #$a0
        ldx #CFV2 - 1 - CFNAME
        jsr fillrow
        lda #$80
        sta prev
        lda #CFNAME
        sta pcolm
        jsr prints
        lda #0
        sta prev
        jmp cfval
cfnl    lda #LGREY
        jsr cgrey
        sta pcl
        lda #CFNAME
        sta pcolm
        jsr prints
cfval   jsr cvalue              ; the value (carry set: grey, can't change)
        ldx cfx
        bcs cfgv
        cpx cfld
        bne cfnv
        lda #CFV2 - 1           ; the one on: <value> reversed in pink
        sta pcolm
        lda #LRED
        sta pcl
        lda #$80
        sta prev
        lda #'<' | $80
        jsr putc
        jsr prints
        lda plen
        clc
        adc #CFV2
        sta pcolm
        lda #'>' | $80
        jsr putc
        lda #0
        sta prev
        rts
cfnv    lda #WHITE
        !byte $2c
cfgv    lda #DGREY
        sta pcl
        lda #CFV2
        sta pcolm
        jmp prints

; cvalue: dp = field cfx's value's text; carry set when it's grey (no
; turbo, no palette, the delay with no saver)
cvalue  ldx cfx
        cpx #1                  ; the view, on a machine without the turbo
        bne +
        lda ok_turbo
        bne +
        lda #<t_cvnone
        ldy #>t_cvnone
        bne cvgrey
+       cpx #4                  ; the colors, without the palette
        bne +
        lda palok
        bne +
        lda #<t_cpnone
        ldy #>t_cpnone
cvgrey  sta dp
        sty dp + 1
        sec
        rts
+       lda cfbase, x           ; the value's text: table cfbase + value
        clc
        adc ccur, x
        tay
        lda cvallo, y
        sta dp
        lda cvalhi, y
        sta dp + 1
        cpx #CF_DEL             ; (the delay, with no saver: grey)
        bne +
        ldy csav
        cpy #3
        bne +
        sec
        rts
+       clc
        rts

; cgrey (cfield): the delay, with no saver: dark grey (A: the color)
cgrey   cpx #CF_DEL
        bne +
        ldy csav
        cpy #3
        bne +
        lda #DGREY
+       rts

; chelp: a line about the field
chelp   lda #21                 ; the tooltip: row 21, reversed medium grey
        sta prow                ; (SIDAmp-CBM's look), the band under it
        lda #1
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$a0
        ldx #38
        jsr fillrow
        ldx cfld
        lda chelplo, x
        sta dp
        lda chelphi, x
        sta dp + 1
        cpx #CF_SAV             ; the saver: a line for each choice
        bne +
        ldy csav
        lda chsvlo, y
        sta dp
        lda chsvhi, y
        sta dp + 1
+
        lda #21
        sta prow
        lda #2
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$80
        sta prev
        jsr prints
        lda #0
        sta prev
        rts

; csave: the copy becomes the settings, put to work, and written to the file
csave   jsr cuse
        inc wsset               ; (esaved: the settings file, st-ultimate.ini)
        jmp esaved              ; (the edit screen's: saving, or its error)

; cuse: the copy becomes the settings, put to work
cuse    lda ccur
        sta cfcur
        lda cview2
        sta cfview
        lda cbar
        sta cfbar
        lda cspd
        sta cfspd
        lda cpal
        sta cfpal
        lda clist
        sta cflist
        lda csav
        sta cfsav
        lda cdel
        sta cfdel
        lda caft
        sta cfaft
        lda cauto
        sta cfauto
        jmp capply

; cwrite (inisave): the [config] section

ccur    !byte 0                 ; the copy being changed (cursor, view,
cview2  !byte 0                 ; bar: in the fields' order)
cbar    !byte 0
cspd    !byte 0
cpal    !byte 0
clist   !byte 0
csav    !byte 0
cdel    !byte 0
caft    !byte 0
cauto   !byte 0
cfld    !byte 0
cfx     !byte 0
clast   !byte 0

cfrow   !byte 1, 2, 3, 4, 5, 8, 11, 12, 15, 16 ; (the list's rows: cgrow,
                                ; the groups' names)
cfcount !byte 3, 2, 2, 7, 2, 2, 4, 5, 2, 2 ; values a field has
cfbase  !byte 0, 3, 5, 7, 14, 16, 18, 22, 27, 5 ; its first in cvallo / cvalhi
cvallo  !byte <t_coff, <t_csteady, <t_cblink, <t_cv64, <t_cvstd, <t_con, <t_coff
        !byte <t_sfull, <t_s384, <t_s192, <t_s96, <t_s24, <t_s12, <t_s3
        !byte <t_cpc, <t_cc64, <t_call, <t_cfavs, <t_cstu, <t_crb64, <t_cclock, <t_cnone
        !byte <t_cd1, <t_cd2, <t_cd5, <t_cd10, <t_cd30, <t_cbtb, <t_cres
cvalhi  !byte >t_coff, >t_csteady, >t_cblink, >t_cv64, >t_cvstd, >t_con, >t_coff
        !byte >t_sfull, >t_s384, >t_s192, >t_s96, >t_s24, >t_s12, >t_s3
        !byte >t_cpc, >t_cc64, >t_call, >t_cfavs, >t_cstu, >t_crb64, >t_cclock, >t_cnone
        !byte >t_cd1, >t_cd2, >t_cd5, >t_cd10, >t_cd30, >t_cbtb, >t_cres
cnamelo !byte <t_cfcur, <t_cfview, <t_cfbar, <t_cfspd, <t_cfpal, <t_cflist, <t_cfsav, <t_cfdel, <t_cfaft, <t_cfauto
cnamehi !byte >t_cfcur, >t_cfview, >t_cfbar, >t_cfspd, >t_cfpal, >t_cflist, >t_cfsav, >t_cfdel, >t_cfaft, >t_cfauto
chelplo !byte <t_chcur, <t_chview, <t_chbar, <t_chspd, <t_chpal, <t_chlist, <t_chsav, <t_chdel, <t_chaft, <t_chauto
chelphi !byte >t_chcur, >t_chview, >t_chbar, >t_chspd, >t_chpal, >t_chlist, >t_chsav, >t_chdel, >t_chaft, >t_chauto

cfcaps  !byte 23, 0, 3
        !word t_f1, t_save
        !byte 23, 15, 3
        !word t_plus, t_cfmods
        !byte 24, 0, 5
        !word t_crsr, t_fieldw
        !byte 24, 15, 7
        !word t_return, t_changw
        !byte 24, 32, 3
        !word t_f8, t_backw
        !byte 0
t_plus  !raw "+", 0
t_cfmods !raw "Modules", 0
t_cfgt  !raw "Config", 0
t_changw !raw "Change", 0
t_cfall !raw "Terminal Defaults", 0
t_cunsv !raw "Unsaved Changes", 0
t_cfcur !raw "Cursor", 0
t_cfview !raw "View", 0
t_cfbar !raw "Status Bar", 0
t_coff  !raw "Off", 0
t_con   !raw "On", 0
t_csteady !raw "Steady", 0
t_cblink !raw "Blinking", 0
t_cv64  !raw "Ultimate, Max Speed", 0
t_cvstd !raw "Standard, 1 MHz", 0
t_cvnone !raw "Standard (No Turbo)", 0
t_chcur !raw "The terminal's cursor: Off by default", 0
t_chview !raw "Ultimate: the turbo at full speed.", 0
t_cfspd !raw "Baud Rate", 0
t_cfpal !raw "ANSI Colors", 0
t_cpc   !raw "PC Colors", 0
t_cc64  !raw "C64 Colors", 0
t_cpnone !raw "C64 (Default Palette)", 0
t_chpal !raw "PC: ANSI's 16 exact, via the palette.", 0
t_chspd !raw "Slower: art plays as on a modem.", 0
t_sfull !raw "Full", 0
t_chbar !raw "The board and time, under the screen.", 0
t_cflist !raw "Start List", 0
t_call  !raw "All", 0
t_cfavs !raw "Favorites", 0
t_chlist !raw "The list shown at start.", 0
t_cfsav !raw "Style", 0
t_cfdel !raw "Delay", 0
t_cstu  !raw "Logo", 0
t_crb64 !raw "Rainbow 64", 0
t_cclock !raw "Clock", 0
t_cnone !raw "None", 0
t_cd1   !raw "1 Minute", 0
t_cd2   !raw "2 Minutes", 0
t_cd5   !raw "5 Minutes", 0
t_cd10  !raw "10 Minutes", 0
t_cd30  !raw "30 Minutes", 0
t_chsav !raw "Rainbow 64 when no call is on.", 0
t_chstu !raw "The STU logo when no call is on.", 0
t_chclk !raw "The time and date, from the clock.", 0
chsvlo  !byte <t_chstu, <t_chsav, <t_chclk, <t_chnone
chsvhi  !byte >t_chstu, >t_chsav, >t_chclk, >t_chnone
t_chnone !raw "No screen saver.", 0
t_chdel !raw "How long idle before it starts.", 0
t_cfaft !raw "When Done", 0
t_cbtb  !raw "Back to Board", 0
t_cres  !raw "Show Results", 0
t_chaft !raw "After a good transfer, back to board.", 0
t_cfauto !raw "Auto-Start", 0
t_chauto !raw "Starts Zmodem, Kermit, Multi-Punter.", 0

!source "keycaps.asm"
