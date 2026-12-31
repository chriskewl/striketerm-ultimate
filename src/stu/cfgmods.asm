; StrikeTerm Ultimate - CONFIG's Modules group (stu.ovl's part 9,
; run at CFMODS while CONFIG is open: the board screen's keep, which
; config saves in the REU first and cfexit puts back). Each module start-up
; found (modboot.asm's list, in the REU): its row (name, On / Off, the
; Config button for one with a settings page), its tooltip, On <-> Off,
; its settings page run at STMPAGE (= OVL: CONFIG's own part goes, and comes
; back after), modules/modules.ini written. The services for those pages
; (stmapi.asm's S_TEXT ...) are here too.
; by Chris Kewl

!source "cfgsyms.asm"           ; (some of the hints are with Config's words)
MDTAB   = CFMODS + $700         ; the list (modboot's MODTAB: 5 x 32, the
MDHDR   = MDTAB + $a0           ; count at $f0); a module's first 72 bytes
                                ; in the room between

        jmp mdinit              ; MD_INIT: the list in; A its count, X / Y
                                ; the field and top to show (after a page)
        jmp mdname              ; MD_NAME: module X's name in tbuf (A not 0:
                                ; and " Settings")
        jmp mdtog               ; MD_TOG: module X On <-> Off
        jmp mdhas               ; MD_HAS: Z clear if module X has a page
        jmp mdrun               ; MD_RUN: module X's page (A the field, Y
                                ; the top, to come back to); doesn't return
        jmp mdget               ; MD_GET: A = module X On (1) or not, Y not 0
                                ; if that's changed since it was saved
        jmp mdsave              ; MD_SAVE: the list kept (A 1: modules.ini
                                ; too, if something changed)
        ; the services (S_TEXT ... at CFMODS + $15: stmapi.asm)
        jmp mstext
        jmp mskey
        jmp msclear
        jmp mstip
        jmp msrev
        jmp mdhelp              ; MD_HELP: field X's hint
        ; MD_BACK: CONFIG comes back at field A, top Y (the Status Bar Editor)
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
        lda #>MODTAB
        sta REUADR + 1
        lda #MODBANK
        sta REUADR + 2
        lda #1
        sta REULEN + 1
        lda #$91
        sta REUCMD
        lda MDTAB + $f6         ; (the first time: On or Off as it's saved)
        cmp #$5a
        beq +
        jsr mdkeep
+       lda MDTAB + $f0
        ldx #0
        ldy #0
        rts
; mdkeep: On or Off now is what's saved ($f1-$f5; $f6 $5a: they're there;
; $f7 a module's own settings changed)
mdkeep  ldx #0
        stx mdunsv
        stx MDTAB + $f7
        lda #$5a
        sta MDTAB + $f6
-       stx mdi
        jsr mdent
        ldy #M_ON
        lda (zs), y
        ldx mdi
        sta MDTAB + $f1, x
        inx
        cpx MDTAB + $f0
        bcc -
        rts

; mdname: module X's name (16 at most) in tbuf; A not 0: " Settings" after
mdname  sta mdst
        stx mdi
        jsr mdhdr
        ldy #7
        ldx #0
-       lda (dp), y
        beq +
        sta tbuf, x
        iny
        inx
        cpx #16
        bne -
+       lda mdst
        beq +
        cpx #9                  ; (room for it: 17 columns)
        bcs +
        ldy #0
-       lda t_mdset, y
        sta tbuf, x
        beq ++
        iny
        inx
        bne -
+       lda #0
        sta tbuf, x
++      rts

; mdget: A = module X On, Y not 0 if that's changed
mdget   stx mdi
        jsr mdent
        ldy #M_ON
        lda (zs), y
        pha
        ldx mdi
        eor MDTAB + $f1, x
        tay
        pla
        rts

; mdtog: module X On <-> Off
mdtog   stx mdi
        jsr mdent
        ldy #M_ON
        lda (zs), y
        eor #1
        sta (zs), y
; mdunsav: anything changed since it was saved: mdunsv
mdunsav lda MDTAB + $f7
        sta mdunsv
        ldx MDTAB + $f0
        dex
        bmi +
-       jsr mdget
        ldx mdi
        tya
        ora mdunsv
        sta mdunsv
        dex
        bpl -
+       rts

; mdhas: Z clear if module X has a page image (mdhas1: module mdi)
mdhas   stx mdi
mdhas1  jsr mdhdr
        ldy #4
        lda (dp), y
        and #2
        rts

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
        sta MDTAB + $f7
+       iny
        inx
        cpx #8
        bne -
        jsr mdunsav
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
mdsave  and mdunsv               ; (A: 1 the file too, 0 the REU only)
        beq mdstash
        jsr mdwrite
        bcc +
        jsr mdstash
        sec
        rts
+       jsr mdkeep
mdstash lda #<MDTAB             ; (to the REU)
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
        clc
        rts
mdwrite jsr cdhome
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
        cmp #$87                ; (F5 and RUN/STOP: back, as <- is)
        beq +
        cmp #$03
        bne ++
+       lda #$5f
++      rts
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
mstip   lda $fb                 ; (a hint, as Config's)
        ldy $fc
        ldx #22
        jmp hint

; mdhelp: field X's hint
mdhelp  cpx #$80                ; ($80 on: a message's address, A/Y)
        bcs mdmsg
        cpx #CF_SPD             ; (the network has no modem line)
        bne +
        lda cfcon
        bne +
        ldx #CFN + 2
+       lda chelplo, x
        ldy chelphi, x
        ldx #22
        jmp hint
mdmsg   lda mdmlo - $80, x
        ldy mdmhi - $80, x
        rts
mdmlo   !byte <t_cs0, <t_cs1, <t_cs1, <t_csn, <t_cs4, <t_csn
mdmhi   !byte >t_cs0, >t_cs1, >t_cs1, >t_csn, >t_cs4, >t_csn
t_cs0   !raw "Saved: Flash, Backup in Folder", 0
t_cs1   !raw "Saved: Flash Only, No Backup", 0
t_csn   !raw "Can't Save: File Is Newer", 0
t_cs4   !raw "Saved: Flash, Backup Is Off", 0
t_chbk  !raw "Keeps a copy in STU's folder.", 0
t_chrs  !raw "Brings that copy back.", 0
t_ch9  !raw "Off: C= SHIFT F1 brings them in.", 0
t_ch10  !raw "Standard runs at 1 MHz.", 0
t_ch11  !raw "The PC's 16 colors, or the C64's.", 0
t_ch12  !raw "What shows after a transfer.", 0
t_ch13  !raw "Starts when the board does.", 0
t_ch14  !raw "The list STU opens on.", 0
t_ch15  !raw "1 shows details, 2 more boards.", 0
t_ch16  !raw "Ask before * removes a favorite.", 0
t_ch17  !raw "Where hints like this one go.", 0
t_ch18  !raw "Inverted puts this on a strip.", 0
t_ch19  !raw "Shows them on the top line.", 0
t_ch20  !raw "Shows when nobody types.", 0
t_ch21  !raw "Off, or 1 to 30 Min.", 0
t_ch22  !raw "Also during a call.", 0
t_ch23  !raw "RETURN opens the list.", 0
t_ch24  !raw "From the next start.", 0
t_ch25  !raw "The module's own settings.", 0
t_ch26  !raw "Draws at a modem's speed.", 0
chelplo !byte <t_ch0, <t_ch1, <t_ch2, <t_ch3, <t_ch4, <t_ch5, <t_ch6, <t_ch7, <t_ch8, <t_ch9, <t_ch10, <t_ch11, <t_ch12, <t_ch13, <t_ch14, <t_ch15, <t_ch16, <t_ch17, <t_ch18, <t_ch19, <t_ch20, <t_ch21, <t_ch22, <t_ch23, <t_ch23, <t_chbk, <t_chrs, <t_ch24, <t_ch25, <t_ch26
chelphi !byte >t_ch0, >t_ch1, >t_ch2, >t_ch3, >t_ch4, >t_ch5, >t_ch6, >t_ch7, >t_ch8, >t_ch9, >t_ch10, >t_ch11, >t_ch12, >t_ch13, >t_ch14, >t_ch15, >t_ch16, >t_ch17, >t_ch18, >t_ch19, >t_ch20, >t_ch21, >t_ch22, >t_ch23, >t_ch23, >t_chbk, >t_chrs, >t_ch24, >t_ch25, >t_ch26
mdi     !byte 0
mdst    !byte 0
mdt     !byte 0
mdd     !byte 0
mdnf    !byte 0
mdback  !byte 0                 ; 1: back from a module's page
mdfld   !byte 0
mdtop   !byte 0
mdwlo   !byte <s_mdoff, <s_mdon
mdwhi   !byte >s_mdoff, >s_mdon
t_mdset !raw " Settings", 0
s_mdmods !raw "modules", 0
s_mdini !raw "modules.ini", 0
s_mdon  !raw "=on", 0
s_mdoff !raw "=off", 0
s_mdhead !raw "; StrikeTerm Ultimate modules - by Chris Kewl", $0a
        !raw "; name=on/off, then 8 settings", $0a, 0
