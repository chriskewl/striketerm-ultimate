; StrikeTerm Ultimate - CONFIG's Modules group (stu.ovl's part 9,
; run at CFMODS while CONFIG is open: the board screen's keep, which
; config saves in the REU first and cfexit puts back). Each module start-up
; found (modboot.asm's list, in the REU): its row (name, On / Off, the
; Config button for one with a settings page), its tooltip, On <-> Off,
; its settings page run at STMPAGE (= OVL: CONFIG's own part goes, and comes
; back after), modules/modules.ini written. The services for those pages
; (stmapi.asm's S_TEXT ...) are here too.
; by Chris Kewl

MDNAME  = 3                     ; (cfgpage.asm's CFNAME)
MDVAL   = 17                    ; (its CFV2)
MDCFG   = 22                    ; the Config button
MDTAB   = CFMODS + $700         ; the list (modboot's MODTAB: 5 x 32, the
MDHDR   = MDTAB + $a0           ; count at $f0); a module's first 72 bytes
                                ; in the room between

        jmp mdinit              ; MD_INIT: the list in; A its count, X / Y
                                ; the field and top to show (after a page)
        jmp mdrow               ; MD_ROW: module X's row at screen row A,
                                ; Y: 1 the cursor's on it, 3 on its button
        jmp mdtog               ; MD_TOG: module X On <-> Off
        jmp mdhas               ; MD_HAS: Z clear if module X has a page
        jmp mdrun               ; MD_RUN: module X's page (A the field, X
                                ; the top, to come back to); doesn't return
        jmp mdtip               ; MD_TIP: module X's tooltip (Y: 1 its button)
        jmp mdsave              ; MD_SAVE: the list kept (A 1: modules.ini
                                ; too, if something changed)
        ; the services (S_TEXT ... at CFMODS + $15: stmapi.asm)
        jmp mstext
        jmp mskey
        jmp msclear
        jmp mstip
        jmp msrev
        jmp mdhelp              ; MD_HELP: setting X's tooltip (Y: csav,
                                ; the saver's style: a line each)
        ; MD_BACK: CONFIG comes back at field A, top Y (Bar Demo)
        sta mdfld
        sty mdtop
        lda #1
        sta mdback
        rts

; mdinit: the list from the REU (fresh, or as it was after a page)
mdinit  lda mdback
        beq +
        lda #0                  ; back from a page: where it was
        sta mdback
        lda MDTAB + $f0
        ldx mdfld
        ldy mdtop
        rts
+       lda #<MDTAB
        sta REUC64
        lda #>MDTAB
        sta REUC64 + 1
        lda #0
        sta REUADR
        sta REULEN
        sta REUCTL
        sta mddirty
        lda #>MODTAB
        sta REUADR + 1
        lda #MODBANK
        sta REUADR + 2
        lda #1
        sta REULEN + 1
        lda #$91
        sta REUCMD
        lda MDTAB + $f0
        ldx #0
        ldy #0
        rts

; mdrow: module X's row at screen row A (Y: 1 the cursor's on it, 3 on its
; button): the name (a cyan bar to the value, when on it), On / Off (<On>
; reversed pink, when on it), the Config button (reversed grey, pink when
; on it)
mdrow   stx mdi
        sta prow
        sty mdst
        lda #MDNAME - 1         ; (the row's old text away)
        sta pcolm
        lda #32
        ldx #39 - MDNAME + 1
        jsr fillrow
        jsr mdhdr               ; its name: at 7 in its header
        lda dp
        clc
        adc #7
        sta dp
        lda mdst
        beq +
        lda #MDNAME             ; the one on: the cyan bar to the value
        sta pcolm
        lda #CYAN
        sta pcl
        lda #$a0
        ldx #MDVAL - 1 - MDNAME
        jsr fillrow
        lda #$80
        sta prev
        jmp ++
+       lda #LGREY
        sta pcl
++      lda #MDNAME
        sta pcolm
        jsr mdname
        lda #0
        sta prev
        jsr mdent               ; On / Off
        ldy #M_ON
        lda (zs), y
        tax
        lda mdonlo, x
        sta dp
        lda mdonhi, x
        sta dp + 1
        lda #WHITE
        sta pcl
        lda #MDVAL
        sta pcolm
        lda mdst
        cmp #1
        bne +
        lda #MDVAL - 1          ; on the value: <value>, reversed pink
        sta pcolm
        jsr mdsel
        jmp ++
+       jsr prints
++      jsr mdhas1              ; the Config button
        beq +
        lda #MDCFG
        sta pcolm
        lda #<t_mdcfg
        sta dp
        lda #>t_mdcfg
        sta dp + 1
        ldx #MGREY
        lda mdst
        cmp #3
        bne ++
        ldx #LRED
++      stx pcl
        lda #$80
        sta prev
        jsr prints
        lda #0
        sta prev
+       rts
; mdsel: <the text at dp>, reversed pink, at prow / pcolm
mdsel   lda #LRED
        sta pcl
        lda #$80
        sta prev
        lda #'<'
        jsr asc2scr
        ora #$80
        jsr putc
        jsr prints
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #'>'
        jsr asc2scr
        ora #$80
        jsr putc
        lda #0
        sta prev
        rts
; mdname: the header's name at dp (16 at most) at prow / pcolm
mdname  ldy #0
-       lda (dp), y
        beq +
        sty mdt
        jsr asc2scr
        ora prev
        jsr putc
        ldy mdt
        iny
        cpy #16
        bne -
+       rts

; mdtog: module X On <-> Off
mdtog   stx mdi
        jsr mdent
        ldy #M_ON
        lda (zs), y
        eor #1
        sta (zs), y
        lda #1
        sta mddirty
        rts

; mdhas: Z clear if module X has a page image (mdhas1: module mdi)
mdhas   stx mdi
mdhas1  jsr mdhdr
        ldy #4
        lda (dp), y
        and #2
        rts

; mdtip: module X's line (at 23 in its header) as the tooltip; Y 1: its
; button's
mdtip   stx mdi
        sty mdst
        jsr mdhdr
        lda dp
        clc
        adc #23
        sta $fb
        lda dp + 1
        sta $fc
        lda mdst
        beq +
        lda #<t_mdown
        sta $fb
        lda #>t_mdown
        sta $fc
+       jmp mstip

; mdrun: module X's own page: its page image to STMPAGE (OVL: CONFIG's part
; goes), its settings to STMSET, run; its settings back, CONFIG again,
; where it was (A the field, Y the top)
mdrun   sta mdfld
        sty mdtop
        stx mdi
        jsr mdhdr               ; (dp: its header, zs: its entry)
        ldy #63                 ; the page image's length
        lda (dp), y
        sta REULEN
        iny
        lda (dp), y
        sta REULEN + 1
        ldy #61                 ; it starts at 128 + the slot image's length
        lda (dp), y
        clc
        adc #128
        sta REUADR
        iny
        lda (dp), y
        adc #0
        sta mdt
        ldy #M_PAGE
        lda (zs), y
        clc
        adc mdt
        sta REUADR + 1
        lda #MODBANK
        sta REUADR + 2
        lda #<STMPAGE
        sta REUC64
        lda #>STMPAGE
        sta REUC64 + 1
        lda #0
        sta REUCTL
        lda #$91
        sta REUCMD
        lda #$ff                ; (OVL no longer holds a part)
        sta ovcur
        jsr mdent               ; its settings
        ldy #M_SET
        ldx #0
-       lda (zs), y
        sta STMSET, x
        iny
        inx
        cpx #8
        bne -
        jsr STMPAGE
        jsr mdent               ; and back
        ldy #M_SET
        ldx #0
-       lda STMSET, x
        cmp (zs), y
        beq +
        sta (zs), y
        lda #1
        sta mddirty
+       iny
        inx
        cpx #8
        bne -
        lda #1
        sta mdback
        jmp config              ; (CONFIG's part back, where it was)

; mdent: zs = list entry mdi; mdhdr: also dp = its header (72 bytes, from
; the REU)
mdent   lda mdi
        asl
        asl
        asl
        asl
        asl
        clc
        adc #<MDTAB
        sta zs
        lda #>MDTAB
        adc #0
        sta zs + 1
        rts
mdhdr   jsr mdent
        ldy #M_PAGE
        lda (zs), y
        sta REUADR + 1
        lda #<MDHDR
        sta REUC64
        sta dp
        lda #>MDHDR
        sta REUC64 + 1
        sta dp + 1
        lda #72
        sta REULEN
        lda #0
        sta REULEN + 1
        sta REUADR
        sta REUCTL
        lda #MODBANK
        sta REUADR + 2
        lda #$91
        sta REUCMD
        rts

; mdsave: the list back to the REU (it holds for this session), and, if
; something changed, modules/modules.ini: a line a module, name=on or
; name=off, then its 8 settings (,n each). Carry set if it couldn't be
mdsave  sta mdfile               ; (A: 1 the file too, 0 the REU only)
        lda #<MDTAB             ; (to the REU)
        sta REUC64
        lda #>MDTAB
        sta REUC64 + 1
        lda #0
        sta REUADR
        sta REULEN
        sta REUCTL
        lda #>MODTAB
        sta REUADR + 1
        lda #MODBANK
        sta REUADR + 2
        lda #1
        sta REULEN + 1
        lda #$90
        sta REUCMD
        lda mddirty
        and mdfile
        bne +
        clc
        rts
+       jsr cdhome
        bcs mdsfail
        lda #<s_mdmods
        sta zs
        lda #>s_mdmods
        sta zs + 1
        jsr cdstr
        bcs mdsfail
        lda #$02                ; OPEN_FILE: write, create always
        jsr dos
        lda #$0a
        jsr addch
        lda #<s_mdini
        sta zs
        lda #>s_mdini
        sta zs + 1
        jsr addstr
        jsr dosok
        bcs mdsfail
        lda #$05                ; the header lines
        jsr dos
        lda #0
        jsr addch
        jsr addch
        lda #<s_mdhead
        sta zs
        lda #>s_mdhead
        sta zs + 1
        jsr addstr
        jsr dosok
        lda #0
        sta mdi
-       lda mdi
        cmp MDTAB + $f0
        bcs +
        jsr mdline
        inc mdi
        bne -
+       jsr fclose
        lda #0
        sta mddirty
        jsr cdhome
        clc
        rts
mdsfail jsr cdhome
        sec
        rts
; mdline: module mdi's line, a WRITE_DATA
mdline  lda #$05
        jsr dos
        lda #0
        jsr addch
        jsr addch
        jsr mdent               ; name
        jsr addstr
        ldy #M_ON
        lda (zs), y
        tax
        lda mdwlo, x
        sta zs
        lda mdwhi, x
        sta zs + 1
        jsr addstr
        lda #M_SET
        sta mdt
-       lda #','
        jsr addch
        jsr mdent
        ldy mdt
        lda (zs), y
        jsr mdnum
        inc mdt
        lda mdt
        cmp #M_SET + 8
        bne -
        lda #$0a
        jsr addch
        jmp dosok
; mdnum: A (0-255) in digits, added to the command
mdnum   ldx #0
        stx mdnf
        ldy #100
        jsr mddig
        ldy #10
        jsr mddig
        ora #'0'
        jmp addch
mddig   sty mdd
        ldy #'0' - 1
        sec
-       iny
        sbc mdd
        bcs -
        adc mdd
        cpy #'0'
        bne +
        ldx mdnf                ; (no leading zeros)
        beq ++
+       pha
        tya
        jsr addch
        pla
        inc mdnf
++      rts

; ------------------------------------------------------------------ services
; (stmapi.asm: S_TEXT, S_KEY, S_CLEAR, S_TIP, S_REV)
msrev   pha
        lda #$80
        sta prev
        pla
mstext  stx prow
        sty pcolm
        sta pcl
        lda $fb
        sta dp
        lda $fc
        sta dp + 1
        jsr prints
        lda #0
        sta prev
        rts
mskey   jsr GETIN
        beq mskey
        rts
msclear lda #2
        sta prow
-       lda #0
        sta pcolm
        lda #LGREY
        sta pcl
        lda #32
        ldx #40
        jsr fillrow
        inc prow
        lda prow
        cmp #21
        bne -
        rts
mstip   lda #21                 ; row 21, reversed medium grey (CONFIG's)
        sta prow
        lda #1
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$a0
        ldx #38
        jsr fillrow
        ldx #21
        ldy #2
        lda #MGREY
        jmp msrev

; mdhelp: CONFIG's setting X's tooltip (Y: the saver's style, for its own
; line)
mdhelp  lda chelplo, x
        sta $fb
        lda chelphi, x
        sta $fc
        cpx #CF_SAV             ; the saver: a line for each choice
        bne +
        lda chsvlo, y
        sta $fb
        lda chsvhi, y
        sta $fc
+       jmp mstip
chelplo !byte <t_chcur, <t_chbar, <t_chgap, <t_chbst, <t_chdem, <t_chspd, <t_chview, <t_chpal, <t_chmdm, <t_chmsp, <t_chmfl, <t_chnoc, <t_chaft, <t_chauto, <t_chlist, <t_chsav, <t_chdel
chelphi !byte >t_chcur, >t_chbar, >t_chgap, >t_chbst, >t_chdem, >t_chspd, >t_chview, >t_chpal, >t_chmdm, >t_chmsp, >t_chmfl, >t_chnoc, >t_chaft, >t_chauto, >t_chlist, >t_chsav, >t_chdel
t_chcur !raw "The terminal's cursor.", 0
t_chview !raw "Ultimate: the turbo at full speed.", 0
t_chpal !raw "PC: ANSI's 16 exact, via the palette.", 0
t_chspd !raw "Slower: art plays as on a modem.", 0
t_chlist !raw "The list shown at start.", 0
t_chsav !raw "Rainbow 64 when no call is on.", 0
t_chstu !raw "The STU logo when no call is on.", 0
t_chclk !raw "The time and date, from the clock.", 0
chsvlo  !byte <t_chstu, <t_chsav, <t_chclk, <t_chnone
chsvhi  !byte >t_chstu, >t_chsav, >t_chclk, >t_chnone
t_chnone !raw "No screen saver.", 0
t_chdel !raw "How long idle before it starts.", 0
t_chaft !raw "After a good transfer: the board.", 0
t_chauto !raw "Starts Zmodem, Kermit, Multi-Punter.", 0
t_chmdm !raw "As in the Ultimate's menu.", 0
t_chmsp !raw "A real ACIA's speed: usually 38400.", 0
t_chmfl !raw "RTS/CTS lets the modem wait.", 0
t_chnoc !raw "Hides the modem's NO CARRIER.", 0

mdi     !byte 0
mdst    !byte 0
mdt     !byte 0
mdd     !byte 0
mdnf    !byte 0
mddirty !byte 0                 ; 1: modules.ini to be written
mdback  !byte 0                 ; 1: back from a module's page
mdfile  !byte 0
mdfld   !byte 0
mdtop   !byte 0
mdonlo  !byte <t_mdoff, <t_mdon
mdonhi  !byte >t_mdoff, >t_mdon
mdwlo   !byte <s_mdoff, <s_mdon
mdwhi   !byte >s_mdoff, >s_mdon
t_mdon  !raw "On", 0
t_mdoff !raw "Off", 0
t_mdcfg !raw " Config ", 0
t_mdown !raw "Its own settings.", 0
s_mdmods !raw "modules", 0
s_mdini !raw "modules.ini", 0
s_mdon  !raw "=on", 0
s_mdoff !raw "=off", 0
s_mdhead !raw "; StrikeTerm Ultimate modules - by Chris Kewl", $0a
        !raw "; name=on/off, then 8 settings", $0a, 0
