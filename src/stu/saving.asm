; StrikeTerm Ultimate - where the settings are kept, to the GUI Standard
; (Where settings are saved): part 25 of stu.ovl, at OVL
; by Chris Kewl
;
; /Flash/saves/stu.ini is this Ultimate's own; stu.ini in STU's folder is the
; backup, which several machines can share. Both have when they were saved
; (saved=), so the newer one is known; kept= is the newer backup turned down,
; asked=1: the first save has asked. wsset says what to do:
;   0 start-up: is there something to ask (the list gets the key $01 then)
;   1 save (F1)      2 that question, over the board list
;   3 Save Backup    4 Load Backup    5 save, and back (Quit)
; With no Ultimate (drv.asm): one place, stu.ini on the disk; 1 and 5 only
!source "cfgsyms.asm"
sggo_   ldx wsset
        lda #0
        sta wsset
        lda ok_uci
        bne +
        stx sgop                ; (no Ultimate: this disk's stu.ini only)
        txa
        and #3
        cmp #1                  ; (1 or 5)
        bne sgret
        lda #0                  ; (only what the file says of itself)
        jsr sghd1a
        jsr sgwl
        lda #0
        jsr sgsave
        bcc *+5
        jmp sgbad
        ldx #m_set - sgm        ; "Saved: Settings"
        jmp sgok
+       stx sgop
        txa
        asl
        tax
        lda sgops + 1, x
        pha
        lda sgops, x
        pha
sgret   rts
sgops   !word sgstrt - 1, sgst1 - 1, sgofr - 1, sgbk1 - 1, sgld1 - 1, sgst1 - 1

; ------------------------------------------------------------------ the start
sgstrt  lda #1                  ; what Flash's says of itself
        jsr sghd1
        cmp #2
        beq sgret
        sta sgf
        cmp #1
        bne +
        lda cfaskn              ; (Ask If Newer)
        beq sgret
+       jsr sgwl
        jsr sgbkl
        cmp #1
        bne sgret
        lda sgf
        beq +
        ldx #0                  ; later than Flash's, and not turned down?
        jsr sgcmp
        bcc sgret
        beq sgret
        ldx #sgwk - sgws
        jsr sgcmp
        beq sgret
+       lda #1
        sta $0277
        sta $c6
        rts
sgofr   lda #1
        jsr sghd1
        sta sgf
        jsr sgwl
        lda #0
        jsr sgbkh
        cmp #1
        bne sgofx
        ldx #2                  ; "A newer save has been found."
        lda sgf
        bne +
        inx                     ; "Saved settings were found."
+       jsr sgask
        bcs +
        jsr sgtake
        lda cflist              ; (as at the start)
        sta favon
        lda #0
        sta sel
        sta ltop
        beq sgofx
+       jsr sgback              ; no: not asked again for this one
        ldx #19
-       lda sgis, x
        sta sgwk, x
        dex
        bpl -
        jsr sgwa
sgofx   jmp boardlist

; sgcmp: the backup's date (sgis) against Flash's own (sgws, X 0) or the one
; it turned down (sgwk): carry and Z as a cmp
sgcmp   ldy #0
-       lda sgis, y
        cmp sgws, x
        bne +
        inx
        iny
        cpy #20
        bne -
+       rts

; ------------------------------------------------------------------ saving
sgbk1   lda #1                  ; Save Backup: sure, if there's one?
        sta sgboth
        jsr sgbkl
        tax
        beq sgst2
        ldx #1
        jsr sgask
        bcc sgst2
sgcncl  lda #0                  ; (Cancel: Config as it was)
        sta cfmsg
        jmp config
sgst1   lda #0
        sta sgboth
sgst2   lda #1
        jsr sghd1
        jsr sgwl
        lda sgboth
        ora cfsto
        ora sgwa1
        bne +
        jsr sgbkl               ; the first save: a backup too?
        tax
        bne +
        ldx #0
        jsr sgask
        lda #0
        rol
        eor #1
        sta sgboth
+       jsr sgnow
        jsr sgwa                ; Flash
        ror sgf                 ; (bit 7: it didn't work)
        bit sgwhy               ; (a newer program's: the backup stays too)
        bmi sgbad
        lda sgboth
        ora cfsto
        bne +
        bit sgf
        bpl sgfl                ; "Saved: Flash"
+       jsr sgfgt               ; the folder (as it is now)
        lda #0
        jsr sgsave
        bcs +
        ldx #m_both - sgm       ; "Saved: Flash and Disk"
        bit sgf
        bpl sgok
        ldx #m_disk - sgm       ; "Saved: Disk, Not in Flash"
        bne sgok
+       bit sgf
        bmi sgbad
        jsr cfkeepd
        ldx #m_nodk - sgm       ; "Saved: Flash, Not on Disk"
        ldy #6
        bne sgmsg
sgfl    ldx #m_fl - sgm
sgok    txa
        pha
        jsr cfkeepd             ; (in use = saved)
        pla
        tax
        ldy #5
        bne sgmsg
sgbad   ldx #m_newr - sgm       ; "Can't Save: ...": why
        lda sgwhy
        bmi +
        ldx #m_full - sgm
        ldy #0                  ; (by a word of the Ultimate's own)
-       lda sgst, y
        beq sgdrv
        iny
        cpy #16
        beq sgdrv
        cmp #'F'                ; FULL
        bne ++
        lda sgst, y
        cmp #'U'
        beq +
++      cmp #'P'                ; PROTECTED
        bne -
        lda sgst, y
        cmp #'R'
        bne -
        ldx #m_prot - sgm
+       ldy #6
        bne sgmsg
sgdrv   lda sgst
        sta m_err1
        lda sgst + 1
        sta m_err1 + 1
        ldx #m_err - sgm
        ldy #6
; sgmsg: message X (sgm) for Config, cfmsg Y
sgmsg   sty cfmsg
        lda sgop
        cmp #5                  ; (Quit: nobody reads it)
        bne *+3
        rts
        ldy #0
        sty sgn
        stx sgi
        ldy sgm, x              ; (its start: Saved: or Can't Save:)
        beq +
        ldx #m_svd - sgm
        dey
        beq *+4
        ldx #m_cant - sgm
        jsr sgadd
+       ldx sgi
        inx
        jsr sgadd
        jmp config
sgadd   ldy sgn
-       lda sgm, x
        sta t_csvm, y
        beq +
        inx
        iny
        bne -
+       sty sgn
        rts
sgm                             ; (0 as it is, 1 after "Saved: ", 2 after
m_svd   !raw "Saved: ", 0       ; "Can't Save: ")
m_cant  !raw "Can't Save: ", 0
m_set   !byte 1
        !raw "Settings", 0
m_fl    !byte 1
        !raw "Flash", 0
m_both  !byte 1
        !raw "Flash and Disk", 0
m_disk  !byte 1
        !raw "Disk, Not in Flash", 0
m_nodk  !byte 1
        !raw "Flash, Not on Disk", 0
m_newr  !byte 2
        !raw "File Is Newer", 0
m_full  !byte 2
        !raw "Disk Full", 0
m_prot  !byte 2
        !raw "Write Protected", 0
m_err   !byte 2
        !raw "Drive Error "
m_err1  !raw "00", 0
m_load  !byte 0
        !raw "Backup Loaded", 0
m_none  !byte 0
        !raw "No Backup Found", 0
m_ldnw  !byte 0
        !raw "Can't Load: File Is Newer", 0

; ------------------------------------------------------------------ Load Backup
sgld1   jsr sgbkl
        tax
        bne +
        ldx #m_none - sgm
        ldy #6
        jmp sgmsg
+       dex
        beq +
        ldx #m_ldnw - sgm
        ldy #6
        jmp sgmsg
+       ldx #4
        jsr sgask
        bcc *+5
        jmp sgcncl
        lda #0
        jsr sgbkh
        jsr sgtake
        ldx #m_load - sgm
        ldy #5
        jmp sgmsg
; sgtake: what was just loaded is at work, and Flash's too (saved when the
; backup was, so that's not newer)
sgtake  jsr capply
        jsr sgwl
        lda #0
        sta sgwk
        jsr sgwa
        bcs +
        jmp cfkeepd
+       rts
; sgwa: asked from now on, and to Flash
sgwa    lda #1
        sta sgwa1
        jmp sgsave

; ------------------------------------------------------------------ the files
; sgbkl: the backup's own lines only (A: as sgload); sgbkh: A 0 all of it
sgbkl   lda #1
sgbkh   pha
        jsr sgfgt
        pla
        ldx #0
        beq +
sghd1   ldx #1
+       sta sghead
        txa
; sgload: the file A (1 Flash's, 0 the folder's), sghead 1: only what it says
; of itself (sgis); else its settings too, in cfset. A (and Z) 0 no file or no good,
; 1 loaded, 2 a newer program's
sgload  sta sgpl
        ldx #40
        lda #0
-       sta sgis, x
        dex
        bpl -
        sta sggot
        sta sgnew
        sta cfnew
        sta lpos
        sta sglp
        sta ilsec
        stx cur
        jsr sgcd
        bcs sglx2
        ldx #<s_ini
        ldy #>s_ini
        stx inifn
        sty inifn + 1
        jsr iniopen
        bcs sglx
        lda sghead
        bne sgrd1
        jsr sgkeep              ; (in case it's no good)
        ldx #CFN                ; from the defaults on: an old file doesn't
-       lda sgdefs, x           ; have them all
        sta cfset, x
        dex
        bpl -
        bmi sgrd1
sglx2   jmp sglx
sgrd1   lda #$04                ; READ_DATA, 200
        jsr dos
        lda #200
        jsr addch
        lda #0
        jsr addch
        jsr udo
        lda cnt
        beq sgrd2
        sta sgn
        lda #0
        sta sgi
-       ldx sgi
        lda RXBUF, x
        jsr sgch
        inc sgi
        lda sgi
        cmp sgn
        bne -
        lda sghead
        beq sgrd1
        lda sggot               ; (that's all of what it says of itself)
        beq sgrd1
sgrd2    lda #$0a                ; the last line
        jsr sgch
        jsr fclose
        lda #0
        sta cfnew
        lda sgnew
        ora sghead
        bne +
        lda sggot
        bne +
        jsr sgback              ; (not a settings file: as they were)
+       lda sgnew
        beq sglx
        lda #2
        bne sgly
sglx    lda sggot
sgly    tax
        rts
sglx1   jmp sglx
sgkeep  ldx #CFN
-       lda cfset, x
        sta sgold, x
        dex
        bpl -
        rts
sgback  ldx #CFN
-       lda sgold, x
        sta cfset, x
        dex
        bpl -
        rts
; sgch: a letter of the file: its own lines looked at, and on to the settings
sgch    ldx sghead
        bne +
        pha
        jsr inich
        pla
+       cmp #$0d
        beq +
        cmp #$0a
        beq +
        ldx sglp
        cpx #39
        bcs ++
        sta sgln, x
        inc sglp
++      rts
+       ldx sglp
        lda #0
        sta sglp
        sta sgln, x
        lda sgln
        cmp #'['
        bne +
        lda sgln + 1            ; [config]
        jsr lower
        cmp #'c'
        bne ++
        lda #1
        sta sggot
++      rts
+       ldx #0                  ; which one?
sgkn    ldy #$ff
--      iny
        lda sgkw, x
        beq sgchy
        lda sgln, y
        jsr lower
        inx
        cmp sgkw - 1, x
        beq --
-       inx                     ; (on to the next word)
        lda sgkw - 1, x
        bne -
        lda sgkw, x
        bne sgkn
        rts
sgchy   cpx #sgk1 - sgkw - 1    ; format=
        bne +
        lda sgln + 7            ; (1 is ours)
        cmp #'1' + 1
        bcs *+7
        lda sgln + 8
        beq ++
        sta sgnew
++      rts
+       cpx #sgk3 - sgkw - 1    ; asked=
        bne +
        lda sgln + 6
        and #1
        sta sgia
        rts
+       lda sgln + 18, y        ; (Y: 6 saved=, 5 kept=. 19 letters, or
        beq ++                  ; it's no date)
        lda sgln + 19, y
        bne ++
        ldx #0                  ; (saved's place, or kept's)
        cpy #6
        beq +
        ldx #sgik - sgis
+
-       lda sgln, y
        sta sgis, x
        beq ++
        inx
        iny
        bne -
++      rts
sgkw    !raw "format=", 0
sgk1    !raw "saved=", 0
sgk2    !raw "asked=", 0
sgk3    !raw "kept=", 0, 0
        !if >sgk1 != >sgk3 { !error "saved= and kept=: over a page" }

; sgwl: what's to be written of itself: as the file just looked at has it
sgwl    ldx #40
-       lda sgis, x
        sta sgws, x
        dex
        bpl -
        rts

; sgnow: saved= the Ultimate's clock: 2026-12-31 21:35:40; none if nobody set it
sgnow   lda #0
        sta sgws
        lda #$26                ; GET_TIME
        jsr dos
        jsr udo
        jsr statcode
        bne ++
        lda cnt
        cmp #19
        bne ++
        lda RXBUF + 2           ; (2015: not set)
        cmp #'1'
        bne +
        lda RXBUF + 3
        cmp #'6'
        bcc ++
+       ldx #18
-       lda RXBUF, x
        sta sgws, x
        dex
        bpl -
        lda #'-'
        sta sgws + 4
        sta sgws + 7
        lda #0
        sta sgws + 19
++      rts

; sgsave: the settings to the file A (1 Flash's, 0 the folder's), read back
; and compared (Flash's: a network folder can answer with an older copy);
; carry set if it didn't work (sgwhy $80: a newer program's is there)
sgsx1   jsr sgstc               ; (why)
        sec
        rts
; sgstc: what the Ultimate said, kept (its next words are about the close)
sgstc   ldx #15
-       lda STAT, x
        sta sgst, x
        dex
        bpl -
        rts
sgsave  pha
        jsr sghd1a
        pla
        sta sgpl
        lda #0
        cpx #2
        bne *+4
        lda #$80
        sta sgwhy
        asl
        bcs sgsx1
        lda sgpl
        beq +
        lda #$16                ; CREATE_DIR (it may be there), and to it
        jsr dos
        jsr sgfdir
        jsr addstr
        jsr udo
+       jsr sgcd
        bcs sgsx1
        jsr iniopenw
        bcs sgsx1
        jsr wstart
        lda #<s_hset
        ldy #>s_hset
        jsr wadd
        lda sgws
        beq +
        lda #<sgk1
        ldx #<sgws
        jsr sgline
+       lda sgwk
        beq +
        lda #<sgk3
        ldx #<sgwk
        jsr sgline
+       lda sgwa1
        beq +
        lda #<s_askd
        ldy #>s_askd
        jsr wadd
+       jsr wsend
        bcs +
        jsr cwrite              ; [config]
+       php
        jsr sgstc
        jsr fclose
        plp
        bcs sgtmp
        lda #$09                ; the old one away (none is fine), and the
        jsr dos                 ; .tmp is the .ini
        jsr sgini
        jsr udo
        lda #$0a
        jsr dos
        jsr sgtmpn
        lda #0
        jsr addch
        jsr sgini
        jsr dosok
        bcs sgsx
        lda sgpl
        beq sgsx
        jsr sgkeep              ; read back
        lda #0
        jsr sghd1
        ldx #CFN
-       lda cfset, x
        cmp sgold, x
        bne +
        dex
        bpl -
        clc
        rts
+       jsr sgback
        sec
sgsx    rts
sgtmp   lda #$09                ; it failed: the .tmp away
        jsr dos
        jsr sgtmpn
        jsr udo
        sec
        rts
sghd1a  ldx #1
        stx sghead
        jmp sgload
; sgcd: to the file's folder (sgpl)
sgcd    lda sgpl
        beq +
        jsr sgfdir
        jmp cdstr
+       jmp cdhome
sgfdir  lda #<s_fdir
        sta zs
        lda #>s_fdir
        sta zs + 1
        rts
sgini   lda #<s_ini
        ldy #>s_ini
        jmp wadd
sgtmpn  lda #<s_initmp
        ldy #>s_initmp
        jmp wadd
; sgline: the word at A, the text at X (both in here), a new line
sgline  pha
        txa
        pha
        tsx
        lda $0102, x
        ldy #>sgk1
        jsr wadd
        pla
        ldy #>sgws
        jsr wadd
        pla
        lda #$0a
        jmp addch

; cwrite: the [config] section, by cfgini.asm's table; carry set on an error
cwrite  jsr wstart
        lda #<s_cfsec
        ldy #>s_cfsec
        jsr wadd
        lda #<cfitab
        sta cwp
        lda #>cfitab
        sta cwp + 1
cw1     jsr cwget               ; its place in cfset
        bmi wsend
        tax
        lda cfset, x
        sta cwv
        jsr cwinc
        jsr cwnx                ; its key
        jsr wadd
        lda #'='
        jsr addch
-       jsr cwnx                ; its value's word
        dec cwv
        bpl -
        jsr wadd
        lda #$0a
        jsr addch
-       jsr cwget               ; on past the rest
        beq +
        jsr cwnx
        jmp -
+       jsr cwinc
        lda cmdlen              ; (a command holds 255 bytes at most)
        cmp #180
        bcc cw1
        jsr wsend
        bcs +
        jsr wstart
        jmp cw1
+       rts
wsend   jmp dosok
cwget   lda cwp                 ; A = the table's byte here
        sta zs
        lda cwp + 1
        sta zs + 1
        ldy #0
        lda (zs), y
        rts
cwnx    jsr cwget               ; A/Y = the word here, cwp past it
        ldy #$ff
-       iny
        lda (zs), y
        bne -
        tya
        ldx zs
        ldy zs + 1
        sec
        adc cwp
        sta cwp
        bcc +
        inc cwp + 1
+       txa
        rts
cwinc   inc cwp
        bne +
        inc cwp + 1
+       rts
wstart  lda #$05                ; WRITE_DATA
        jsr dos
        lda #0
        jsr addch
        jmp addch
wadd    sta zs
        sty zs + 1
        jmp addstr

sgfrt   rts
; sgfgt: an Ultimate keeps its own copies of a network folder's files, and
; never looks again: stu.ini's away, so the backup is read as it is now.
; By the second DOS channel, which has a folder of its own
sgfgt   lda #9                  ; (there can be a few)
        sta sgft
sgf1    lda #$11                ; CHANGE_DIR
        jsr dos2
        lda #<s_cach
        ldy #>s_cach
        jsr wadd
        jsr dosok
        bcs sgfrt
        lda #$13                ; OPEN_DIR
        jsr dos2
        jsr dosok
        bcs sgfrt
        lda #$14                ; READ_DIR: a packet a name
        jsr dos2
        jsr ucmd
        lda #0
        sta sgfn
sgf2    lda #<RXBUF
        sta dp
        lda #>RXBUF
        sta dp + 1
        lda #0
        sta cnt
        jsr uread
        lda sgfn
        bne sgf4
        lda cnt
        cmp #9
        bcc sgf4
        cmp #71
        bcs sgf4
        tay
        lda #0
        sta RXBUF, y
        sta sgi
-       inc sgi                 ; "_stu.ini" somewhere in it?
        ldy sgi
        ldx #0
--      lda RXBUF, y
        beq sgf4
        jsr lower
        cmp s_cini, x
        bne -
        iny
        inx
        cpx #8
        bne --
        ldx #0
-       lda RXBUF + 1, x
        sta sgfn, x
        beq sgf4
        inx
        bne -
sgf4    jsr uack
        cmp #$30
        bne +
        jsr unext
        jmp sgf2
+       lda sgfn
        beq sgfx
        lda #$09                ; DELETE_FILE
        jsr dos2
        lda #<sgfn
        ldy #>sgfn
        jsr wadd
        jsr dosok
        bcs sgfx
        dec sgft
        beq sgfx
        jmp sgf1
sgfx    rts
dos2    ldx #2
        jmp cmd3

; sgask: question X (savewrd.asm, part 0: 128 bytes each, from the REU): carry
; clear: its first button
sgask   lda sgqlo, x
        sta REUADR
        lda sgqhi, x
        sta REUADR + 1
        lda #<sgqb
        sta REUC64
        lda #>sgqb
        sta REUC64 + 1
        ldx #0
        stx REUADR + 2
        stx REULEN + 1
        stx REUCTL
        lda #128
        sta REULEN
        lda #$91
        sta REUCMD
        lda #<sgqb
        ldy #>sgqb
        jmp gdlg
s_fdir  !raw "/Flash/saves", 0
s_cach  !raw "/Temp/cache/ftp", 0
s_cini  !raw "_stu.ini"
s_cfsec !raw $0a, "[config]", $0a, 0
s_hset  !raw "format=1", $0a, "; StrikeTerm Ultimate settings - by Chris Kewl", $0a
        !raw "; (the boards: boardlist.ini; see readme.txt)", $0a, 0
s_askd  !raw "asked=1", $0a, 0
sgdefs  +cfdefs
sgqlo   !byte <$8008, <$8088, <$8108, <$8188, <$8208
sgqhi   !byte >$8008, >$8088, >$8108, >$8188, >$8208
sgop    !byte 0
sgboth  !byte 0
sgf     !byte 0
sghead  !byte 0                 ; 1: only what the file says of itself
sgpl    !byte 0
sggot   !byte 0
sgnew   !byte 0
sgwhy   !byte 0
sgn     !byte 0
sgi     !byte 0
sglp    !byte 0
sgft    !byte 0
cwp     !word 0
cwv     !byte 0
sgqb    !fill 128, 0
sgend
; (not in the file: RXBUF's second page, past the most a call's bytes take)
sgis    = RXBUF + $108          ; the file just read: saved, kept, asked
sgik    = sgis + 20
sgia    = sgis + 40
sgws    = sgis + 41             ; the one to write
sgwk    = sgws + 20
sgwa1   = sgws + 40
sgold   = sgws + 41             ; (the settings as they were)
sgln    = sgold + CFN + 1       ; a line of it
sgfn    = sgln + 48             ; a name in the cache
sgst    = sgfn + 72
        !if sgst + 16 > CMDBUF { !error "saving.asm's working bytes are over RXBUF" }
