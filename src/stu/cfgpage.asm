; StrikeTerm Ultimate - the CONFIG page: part 3 of st-ultimate.ovl (run at
; OVL from the REU). The settings themselves, capply, the ini's [config]
; reading (cfkey) and writing (cwrite) stay in config.asm (resident)
; by Chris Kewl

; cfgmods.asm's entries (st-ultimate.ovl's 10th part, at CFMODS)
MD_INIT = CFMODS
MD_ROW  = CFMODS + 3
MD_TOG  = CFMODS + 6
MD_HAS  = CFMODS + 9
MD_RUN  = CFMODS + 12
MD_TIP  = CFMODS + 15
MD_SAVE = CFMODS + 18
MD_HELP = CFMODS + $24          ; (after the module services)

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
        lda cfmodem
        sta cmodem
        lda cfmbaud
        sta cmbaud
        lda cfmflow
        sta cmflow
        lda #0
        sta ccol
        jsr MD_INIT             ; the modules (cfgmods.asm, at CFMODS): their
        sta cnmod               ; count, the field and top to show
        stx cfld
        sty ctop
        clc                     ; the last field: CFN - 1 + the count
        adc #CFN - 1
        sta cflast
        ldx #0                  ; not an Ultimate 64 / C64U (no turbo): its
        lda ok_turbo            ; group (View, ANSI Colors) not shown, the
        bne +                   ; rows after it CUROWS up
        ldx #CUROWS
+       stx cuh
        lda cnmod               ; the list's rows: CMROW + the count (1 at
        bne +                   ; least: "None" when there are none),
        lda #1                  ; less the window's: cvmax
+       clc
        adc #CMROW - CWIN
        sec
        sbc cuh
        sta cvmax
        jsr cls
        jsr header
        lda #<t_cfgt
        sta dp
        lda #>t_cfgt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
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
        cmp cflast
        beq ckeys
        sta clast
        inc cfld
        ldx cuh                 ; (no Ultimate: past its group)
        beq +++
        ldx cfld
        cpx #CF_VIEW
        bne +++
        ldx #CF_PAL + 1
        stx cfld
+++     cmp #CF_SAV             ; (the delay: skipped with no saver)
        beq *+5
        jmp cmoved
        ldx csav
        cpx #3
        beq *+5
        jmp cmoved
        inc cfld                ; (past the delay: unless nothing's after
        lda cflast              ; it, then staying on the saver)
        cmp cfld
        bcs *+7
        lda #CF_SAV
        sta cfld
        jmp cmoved
+       cmp #$91
        bne +
        lda cfld
        beq ckeys
        sta clast
        dec cfld
        ldx cuh                 ; (no Ultimate: past its group)
        beq +++
        ldx cfld
        cpx #CF_PAL
        bne +++
        ldx #CF_VIEW - 1
        stx cfld
+++     cmp #CF_DEL + 1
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
        lda #0                  ; (the modules' On / Off: kept, not written)
        jsr MD_SAVE
        jmp cfexit              ; (the board screen's keep back: stu.asm)
+       cmp #$85                ; F1: save, and use
        bne +
        jmp csave
+       ldx cfld                ; a module's row: its own keys
        cpx #CFN
        bcc +
        jmp cmodk
+       cmp #$0d                ; RETURN, space, CRSR right: the next
        beq cnext               ; value; CRSR left: the one before
        cmp #' '
        beq cnext
        cmp #$1d
        beq cnext
        cmp #$9d
        beq cprev
        jmp ckeys
cnext   ldx cfld                ; (the speeds: listed fast to slow, so
        cpx #CF_SPD             ; next is slower: RIGHT goes up)
        beq cprv
        cpx #CF_MBAUD
        beq cprv
cnxt    lda ccur, x
        clc
        adc #1
        cmp cfcount, x
        bcc +
        lda #0
+       jmp cset
cprev   ldx cfld
        cpx #CF_SPD
        beq cnxt
        cpx #CF_MBAUD
        beq cnxt
cprv    lda ccur, x
        sec
        sbc #1
        bcs cset
        lda cfcount, x
        sec
        sbc #1
cset    ldy cfld                ; (no turbo: the view stays standard;
        cpy #CF_BAR             ; no palette: the C64's colors; NTSC: no
        bne +                   ; status bar)
        ldy $02a6
        bne +
        jmp ckeys
+       ldy cfld
        cpy #CF_VIEW
        bne +
        ldy ok_turbo
        bne +
        jmp ckeys
+       cpy #CF_PAL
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
cmoved  lda #0                  ; (a module's button: off again)
        sta ccol
        jsr cseen               ; (scrolled: everything again)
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
; a line between), a window of CWIN rows over the list, and the scroll bar
CWTOP   = 3                     ; the window: rows 3-19 (20 blank, a break
CWIN    = 17                    ; before the tooltip)
CFNAME  = 3                     ; settings' names from column 3 (the groups'
                                ; names at 1, on rows of their own)
CFV2    = 17                    ; values from column 17 (< at 16)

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
        cpx cflast              ; the last field: the list's end shows
        bne +
        lda cvmax
        cmp ctop
        beq ++
        jmp cstop
+       jsr cfrowx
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
        jsr cfrowx              ; below: it on the window's last row
        sec
        sbc #CWIN - 1
        jmp cstop
+
++      clc
        rts

; cfall: the window: the groups' names, the settings, the scroll bar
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
        jsr cgrowx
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
        cpx #7
        bne -
        lda cnmod               ; no modules: a line saying so
        bne +
        lda #CMROW
        sec
        sbc cuh
        jsr cvis
        bcs +
        sta prow
        lda #CFNAME
        sta pcolm
        lda #MGREY
        sta pcl
        lda #<t_cnomod
        sta dp
        lda #>t_cnomod
        sta dp + 1
        jsr prints
+       lda #0                  ; the settings
        sta cfx
-       jsr cfield
        inc cfx
        lda cfx
        cmp cflast
        bcc -
        beq -
csbar   lda #CWTOP              ; the scroll bar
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
        lda ctop                ; the marker: ctop * (CWIN - 1) / cvmax,
        ldx #0                  ; as a count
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
-       cmp cvmax
        bcc +
        sbc cvmax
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
cfb9    rts

ctop    !byte 0
cnmod   !byte 0                 ; the modules (cfgmods.asm)
cflast  !byte 0                 ; the last field
cvmax   !byte 0                 ; the list's rows less the window's
ccol    !byte 0                 ; a module's row: 0 On / Off, 1 its button
cgx     !byte 0
cgrow   !byte 0, 5, 9, 14, 18, 21, 25 ; the groups' rows
CUROWS  = 4                     ; (the Ultimate's, its blank line: 5-8)
CMROW   = 26                    ; (the modules' first)
cgnlo   !byte <t_cgterm, <t_cgult, <t_cgmdm, <t_cgxfr, <t_cglist, <t_cgsav, <t_cgmods
cgnhi   !byte >t_cgterm, >t_cgult, >t_cgmdm, >t_cgxfr, >t_cglist, >t_cgsav, >t_cgmods
t_cgterm !raw "Terminal", 0
t_cglist !raw "Board List", 0
t_cgsav !raw "Screen Saver", 0
t_cgxfr !raw "Transfers", 0
t_cgult !raw "Ultimate", 0
t_cgmdm !raw "Modem", 0
t_cgmods !raw "Modules", 0
t_cnomod !raw "None (modules/)", 0

; cfield: field cfx's line (SIDAmp-CBM's look: the one on has its name in a
; cyan bar up to its value, the value reversed in pink between < >)
cfield  ldx cfx
        cpx #CFN
        bcc +
        txa                     ; a module's row: cfgmods.asm draws it
        jsr cfrowx
        jsr cvis
        bcs cfm9
        pha
        jsr cmodx2
        ldy #0
        lda cfx
        cmp cfld
        bne ++
        iny
        lda ccol
        beq ++
        ldy #3
++      pla
        jmp MD_ROW
cfm9    rts
+       jsr cfrowx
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
        beq *+5
        jmp cfnl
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
        cpx #CF_BAR             ; the status bar, on NTSC
        bne +
        lda $02a6
        bne +
        lda #<t_cbpal
        ldy #>t_cbpal
        bne cvgrey
+       cpx #CF_VIEW            ; the view, on a machine without the turbo
        bne +
        lda ok_turbo
        bne +
        lda #<t_cvnone
        ldy #>t_cvnone
        bne cvgrey
+       cpx #CF_PAL             ; the colors, without the palette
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
chelp   ldx cfld                ; a module's: its own line
        cpx #CFN
        bcc +
        jsr cmodx
        ldy ccol
        jmp MD_TIP
+       ldy csav                ; a setting's: cfgmods.asm has them
        jmp MD_HELP

; csave: the copy becomes the settings, put to work, and written to the file
csave   jsr cuse
        lda #1                  ; modules.ini, if a module changed
        jsr MD_SAVE
        jsr cfrest              ; (the board screen's keep back: stu.asm)
        inc wsset               ; (esaved: the settings file, st-ultimate.ini)
        jmp esaved              ; (the edit screen's: saving, or its error)

; cmodk: a module's row: CRSR right its button (if it has a page), left
; its On / Off; RETURN / space: On <-> Off, or its page (CONFIG's changes
; used first, as F8 does: its part goes while the page shows)
cmodk   cmp #$1d
        bne +
        jsr cmodx
        jsr MD_HAS
        beq cmk9
        lda #1
        bne cmset
+       cmp #$9d
        bne +
        lda #0
cmset   sta ccol
        jmp cmodd
+       cmp #$0d
        beq +
        cmp #' '
        bne cmk9
+       jsr cmodx
        lda ccol
        bne crun
        jsr MD_TOG
cmodd   lda cfld
        sta cfx
        jsr cfield
        jsr chelp
cmk9    jmp ckeys
crun    jsr cuse
        jsr cmodx
        lda cfld
        ldy ctop
        jmp MD_RUN
; cmodx: X = the module cfld is on; cmodx2: the one cfx is on
cmodx   lda cfld
        bne +
cmodx2  lda cfx
+       sec
        sbc #CFN
        tax
        rts
; cfrowx: field X's row in the list (the modules' from CMROW)
cfrowx  cpx #CFN
        bcs +++
        lda cfrow, x
        cpx #CF_VIEW            ; (no Ultimate: its own off the list, the
        bcc ++                  ; ones after it up)
        cpx #CF_PAL + 1
        bcs +
        ldy cuh
        beq ++
        lda #$f0
        rts
+       sec
        sbc cuh
++      rts
+++     txa
        clc
        adc #CMROW - CFN
        sec
        sbc cuh
        rts
; cgrowx: group X's row (the Ultimate's, not shown: off the list)
cgrowx  lda cgrow, x
        cpx #1
        bcc ++
        bne +
        ldy cuh
        beq ++
        lda #$f0
        rts
+       sec
        sbc cuh
++      rts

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
        lda cmodem
        sta cfmodem
        lda cmbaud
        sta cfmbaud
        lda cmflow
        sta cfmflow
        jmp capply

; cwrite (inisave): the [config] section

ccur    !byte 0                 ; the copy being changed (cursor, view,
cbar    !byte 0
cspd    !byte 0
cview2  !byte 0                 ; bar: in the fields' order)
cpal    !byte 0
cmodem  !byte 0
cmbaud  !byte 0
cmflow  !byte 0
caft    !byte 0
cauto   !byte 0
clist   !byte 0
csav    !byte 0
cdel    !byte 0
cfld    !byte 0
cuh     !byte 0                 ; 0, or CUROWS: no Ultimate group
cfx     !byte 0
clast   !byte 0

cfrow   !byte 1, 2, 3, 6, 7, 10, 11, 12, 15, 16, 19, 22, 23 ; (the list's rows:
                                ; cgrow, the groups' names)
cfcount !byte 3, 2, 7, 2, 2, 3, 4, 2, 2, 2, 2, 4, 5 ; values a field has
cfbase  !byte 0, 5, 7, 3, 14, 29, 8, 32, 27, 5, 16, 18, 22 ; its first in cvallo
                                ; / cvalhi (port speed: the baud rates')
cvallo  !byte <t_coff, <t_csteady, <t_cblink, <t_cv64, <t_cvstd, <t_con, <t_coff
        !byte <t_sfull, <t_s384, <t_s192, <t_s96, <t_s24, <t_s12, <t_s3
        !byte <t_cpc, <t_cc64, <t_call, <t_cfavs, <t_cstu, <t_crb64, <t_cclock, <t_cnone
        !byte <t_cd1, <t_cd2, <t_cd5, <t_cd10, <t_cd30, <t_cbtb, <t_cres
        !byte <t_coff, <t_cde00, <t_cdf80, <t_crts, <t_cnone
cvalhi  !byte >t_coff, >t_csteady, >t_cblink, >t_cv64, >t_cvstd, >t_con, >t_coff
        !byte >t_sfull, >t_s384, >t_s192, >t_s96, >t_s24, >t_s12, >t_s3
        !byte >t_cpc, >t_cc64, >t_call, >t_cfavs, >t_cstu, >t_crb64, >t_cclock, >t_cnone
        !byte >t_cd1, >t_cd2, >t_cd5, >t_cd10, >t_cd30, >t_cbtb, >t_cres
        !byte >t_coff, >t_cde00, >t_cdf80, >t_crts, >t_cnone
cnamelo !byte <t_cfcur, <t_cfbar, <t_cfspd, <t_cfview, <t_cfpal, <t_cfmdm, <t_cfmsp, <t_cfmfl, <t_cfaft, <t_cfauto, <t_cflist, <t_cfsav, <t_cfdel
cnamehi !byte >t_cfcur, >t_cfbar, >t_cfspd, >t_cfview, >t_cfpal, >t_cfmdm, >t_cfmsp, >t_cfmfl, >t_cfaft, >t_cfauto, >t_cflist, >t_cfsav, >t_cfdel

cfcaps  !byte 23, 0, 3
        !word t_f1, t_save
        !byte 24, 0, 5
        !word t_crsr, t_fieldw
        !byte 24, 15, 7
        !word t_return, t_changw
        !byte 24, 32, 3
        !word t_f8, t_backw
        !byte 0
t_cfgt  !raw "Config", 0
t_changw !raw "Change", 0
t_cfall !raw "Terminal Defaults", 0
t_cunsv !raw "Unsaved Changes", 0
t_cfcur !raw "Cursor", 0
t_cfview !raw "View", 0
t_cfbar !raw "Status Bar", 0
t_cbpal !raw "Off  [PAL Only]", 0
t_coff  !raw "Off", 0
t_con   !raw "On", 0
t_csteady !raw "Steady", 0
t_cblink !raw "Blinking", 0
t_cv64  !raw "Ultimate, Max Speed", 0
t_cvstd !raw "Standard, 1 MHz", 0
t_cvnone !raw "Standard (No Turbo)", 0
t_cfspd !raw "Display Speed", 0
t_cfpal !raw "ANSI Colors", 0
t_cpc   !raw "PC Colors", 0
t_cc64  !raw "C64 Colors", 0
t_cpnone !raw "C64 (Default Palette)", 0
t_sfull !raw "Full", 0
t_cflist !raw "Start List", 0
t_call  !raw "All", 0
t_cfavs !raw "Favorites", 0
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
t_cfaft !raw "When Done", 0
t_cbtb  !raw "Back to Board", 0
t_cres  !raw "Show Results", 0
t_cfauto !raw "Auto-Start", 0
t_cfmdm !raw "Interface", 0
t_cfmsp !raw "Baud Rate", 0
t_cfmfl !raw "Flow Control", 0
t_crts  !raw "RTS/CTS", 0
t_cde00 !raw "ACIA at $DE00", 0
t_cdf80 !raw "ACIA at $DF80", 0

!source "keycaps.asm"
