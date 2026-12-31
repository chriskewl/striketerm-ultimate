; ov2.asm: overlay 2 (Quick Connect, and the settings file's writer): run
; at OVL, kept under the KERNAL (ovload brings it out)
; ------------------------------------------------------------------ F5: any address
address_ jsr askhang             ; (a call open: hang it up? Yes / No)
        bcc +
        jmp boardlist
+       lda #0
        sta ilen
        sta ibuf
        sta qk_type
        sta qk_at
qk_box    jsr gddim
        ldx #2
-       lda d_quick, x
        sta gdr, x
        dex
        bpl -
        jsr gdbox
        lda #<d_quick + 3
        sta zs
        lda #>d_quick + 3
        sta zs + 1
        jsr gdtxt
        jsr gdttl
        lda zs
        ldy zs + 1
        jsr gtext
        lda #<t_qbut
        sta gdb
        lda #>t_qbut
        sta gdb + 1
        lda #2
        sta gdn
qk_hint   lda #<t_qhint
        ldy #>t_qhint
        ldx #21
        jsr hint
qk_draw   ldx qk_at                 ; 0 the address, 1 Type, 2 Dial, 3 Cancel
        dex
        dex
        stx gdsel
        jsr gdbut
        jsr qk_typed
        jsr qk_line
qk_keys   jsr GETIN
        beq qk_keys
        cmp #$5f                ; <-, RUN/STOP
        beq qk_list
        cmp #$03
        beq qk_list
        ldx qk_at
        cmp #$0d
        beq qk_ret
        cmp #$11                ; down (and right, on the buttons)
        beq qk_dn
        cmp #$91
        beq qk_up
        cmp #$1d
        beq qk_right
        cmp #$9d
        beq qk_left
        cmp #$14                ; DEL
        beq qk_del
        jsr pet2asc             ; a letter: into the address
        beq qk_keys
        ldx ilen
        cpx #36
        bcs qk_keys
        sta ibuf, x
        inx
qk_len    stx ilen
        lda #0
        sta ibuf, x
        beq qk_set
qk_del    ldx ilen
        beq qk_keys
        dex
        jmp qk_len
qk_list   jmp boardlist
qk_right  cpx #1
        beq qk_next
        cpx #2
        bne qk_keys
qk_dn     inx
        cpx #4
        bcs qk_keys
        bcc qk_go
qk_left   cpx #1
        beq qk_prev
        cpx #3
        bne qk_keys
qk_up     dex
        bmi qk_keys
qk_go     stx qk_at
        jmp qk_draw
qk_set    ldx #0
        beq qk_go
qk_next   lda qk_type
        cmp #4
        beq qk_keys
        inc qk_type
        jmp qk_draw
qk_prev   lda qk_type
        beq qk_keysj
        dec qk_type
        jmp qk_draw
qk_keysj  jmp qk_keys
qk_ret    dex
        beq qk_pick
        dex
        beq qk_dial
        bpl qk_list               ; (Cancel)
qk_dial   lda ilen
        beq qk_set
        jmp adone
qk_pick   lda #<t_qtyp            ; the kinds, to pick from
        sta gpt
        lda #>t_qtyp
        sta gpt + 1
        lda #<t_qask
        sta gpq
        lda #>t_qask
        sta gpq + 1
        lda #<qk_kinds
        sta gpo
        lda #>qk_kinds
        sta gpo + 1
        lda #5
        sta gpn
        dec gphr
        lda qk_type
        jsr gpick
        inc gphr
        bcs +
        sta qk_type
+       jmp qk_box
; qk_typed: "Type  [C64          v]"
qk_typed  lda #0
        ldx qk_at
        dex
        bne +
        lda #$80
+       sta qk_rev
        ldx #11
        stx prow
        ldx #12
        stx pcolm
        lda #$1b
        ldx #MGREY
        jsr qk_put
        lda #32
        ora qk_rev
        ldx #13
        jsr fillrow
        lda #$60
        ldx #DGREY
        jsr qk_put
        lda #$1d
        ldx #MGREY
        jsr qk_put
        lda #13
        sta pcolm
        lda #LGREY
        jsr qk_col
        lda qk_type
        jsr typetxt
        lda qk_rev
        sta prev
        jsr prints
        +rev 0
        rts
qk_put    pha
        txa
        jsr qk_col
        pla
        ora qk_rev
        jmp putc
qk_col    ldy qk_rev
        beq +
        lda #CYAN
+       sta pcl
        rts
; qk_line: the address, its last 29, and the cursor
qk_line   ldx #9
        stx prow
        jsr shbeg
        jsr +
        jmp shend
+
        lda #5
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$64
        ldx #30
        jsr fillrow
        lda #5
        sta pcolm
        lda #LGREY
        ldx qk_at
        bne +
        lda #WHITE
+       sta pcl
        lda ilen
        sec
        sbc #29
        bcs +
        lda #0
+       clc
        adc #<ibuf
        sta dp
        lda #>ibuf
        adc #0
        sta dp + 1
        jsr prints
        lda qk_at
        bne +
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #$a0
        jmp putc
+       rts

adone   lda cfcon               ; what it speaks
        sta bmodem
        ldx qk_type
        lda qk_types, x
        sta btype
        lda qk_csets, x
        sta bcset
        lda qk_cols, x
        sta bcols
        lda #23                 ; telnet's port unless one is given
        sta port
        lda #0
        sta port + 1
        ldx #0                  ; host[:port] (a port too high: the call says)
-       lda ibuf, x
        sta bhost, x
        beq +
        inx
        bne -
+       lda #<bhost
        sta dp
        lda #>bhost
        sta dp + 1
        jsr hostport
        ldx #0
-       lda bhost, x
        sta bname, x
        beq +
        inx
        cpx #31
        bcc -
        lda #0
        sta bname + 31
+       jsr bxclr               ; (no notes or hotkeys)
        ldx #5                  ; the box's top gone: Dialing's is lower
        jsr +
        ldx #6
        jsr +
        jmp connect
+       stx prow
        lda #3
        sta pcolm
        lda #32
        ldx #34
        jmp fillrow
qk_types  !byte 0, 1, 1, 2, 3
qk_csets  !byte 0, 0, 1, 0, 0
qk_cols   !byte 40, 80, 80, 80, 80
qk_kinds  !word t_c64, t_ansi, t_ansiu, t_vt102, t_vt52
qk_type   !byte 0
qk_at     !byte 0
qk_rev    !byte 0

; pet2asc: the key in A as ASCII for a host name (0: not allowed)
pet2asc cmp #$41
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
        cmp #$40
        bcs +
        rts                     ; digits and . : - /
+       lda #0
        rts

ilen    !byte 0
ibuf    !fill 40, 0

; its texts
d_quick !byte 5, 13, WHITE
        !raw "Quick", 0
        !byte 7, 5, WHITE
        !raw "Type the board's address.", 0
        !byte 11, 5, LGREY
t_qtyp  !raw "Type", 0
        !byte $ff
t_qbut  !raw "Dial", 0, "Cancel", 0
t_qask  !raw "What the board speaks.", 0
t_qhint !raw "No port? It dials 23.", 0

; ------------------------------------------------------------------ the settings file's writer
; (esaved brings overlay 2 out first)
; inisave: the boards to boardlist.ini in inidir, or (wsset 1: CONFIG's
; F1, or quitting) the settings to stu.ini; carry set on an
; error (STAT has it)
inisave lda wsset
        bne *+5
        jmp wsboard
        ldx cfnew               ; (a newer STU's file: left alone)
        beq +
        ldx #12
        sec
        rts
+       stx wsset
        lsr                     ; the backup: none if Backup Saves is off, or
        ora cfbak               ; for wsset 2 (the folder's own, to Flash)
        sta wsbk
        lda #1                  ; in Flash first
        sta wsfl
        jsr wsset1
        lda #0
        sta wsfl
        rol
        sta wsf                 ; (1: it didn't work)
        lda wsbk
        bne +
        jsr wsset1              ; and STU's folder
        lda #0
        rol
        sta wsbk                ; (1: not there, or not wanted)
+       jsr cdhome
        lda wsf
        asl
        ora wsbk                ; 0 both, 1 Flash only, 2 the folder only, 3 none
        tax
        cpx #1
        bne +
        ldy cfbak
        beq +
        ldx #4                  ; (Backup Saves is off)
+       cpx #3
        bne +
        ldx #2                  ; (carry set)
        rts
+       cpx #2                  ; (the folder only: just Saved)
        bne +
        ldx #1 - 7
+       txa
        clc
        adc #7
        tax
        clc
        rts
wsset1  lda #<s_ini
        ldx #>s_ini
        jsr wsopen
        bcs wsdone
        jsr cwrite              ; [config]
        jmp wsfin
wsfl    !byte 0
wsf     !byte 0
wsbk    !byte 0
s_fdir  !raw "/Flash/saves", 0
wsflash lda #$16                ; CREATE_DIR (it may be there), and to it
        jsr dos
        lda #<s_fdir
        sta zs
        lda #>s_fdir
        sta zs + 1
        jsr addstr
        jsr udo
        jmp cdstr
wsboard lda #<s_bini
        ldx #>s_bini
        jsr wsopen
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
wsfin   bcs wsdone
        clc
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
+       lda #$09                ; written: the old file away (none is fine)
        jsr dos
        lda inifn
        sta zs
        lda inifn + 1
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
        lda inifn
        sta zs
        lda inifn + 1
        sta zs + 1
        jsr addstr
        jsr dosok
        bcs wsout
        lda inifn               ; which file?
        cmp #<s_ini
        bne wsbrd
        jsr cfkeepd             ; the settings: in use = saved now
        clc
        rts
wsbrd   lda #1                  ; the boards: from a file now
        sta inifile
        clc
wsout   rts
wsi     !byte 0

; wsopen: cdhome, the file A/X noted (inifn), the .tmp opened and the
; header written; carry set on an error
wsopen  sta inifn
        stx inifn + 1
        lda wsfl
        beq *+8
        jsr wsflash
        jmp *+6
        jsr cdhome
        bcs +
        jsr iniopenw
        bcs +
        lda #<s_hset            ; (its own header)
        ldy #>s_hset
        ldx inifn
        cpx #<s_ini
        beq ++
        lda #<s_hbrd
        ldy #>s_hbrd
++      jmp wtext
+       rts
s_hbrd  !raw "; StrikeTerm Ultimate boards - by Chris Kewl", $0a
        !raw "; (the settings: stu.ini; see readme.txt)", $0a, 0
s_hset  !raw "format=1", $0a, "; StrikeTerm Ultimate settings - by Chris Kewl", $0a
        !raw "; (the boards: boardlist.ini; see readme.txt)", $0a, 0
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
        jsr wline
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
        cmp #2
        bne ++++
        lda #<s_vt102
        ldy #>s_vt102
        jmp +++
++++    cmp #3
        bne +
        lda #<s_vt52
        ldy #>s_vt52
        jmp +++
+       lda #<s_ansi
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
        jsr wline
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
        lda wsi                 ; (favorite=yes: favorites only)
        jsr recptr
        ldy #R_FAV
        lda (dp), y
        beq +
        lda #<s_wfav
        ldy #>s_wfav
        jsr wline
+       jsr wsend
        bcs wbout
        jsr wstart              ; (its notes and hotkeys, the ones it has:
        ldx #0                  ; a command of their own)
wbx     stx wbi
        lda wbofs, x
        sta wbo
        lda wsi
        jsr recptr
        ldy wbo
        lda (dp), y
        beq wbskip
        ldx wbi
        lda wbklo, x
        ldy wbkhi, x
        jsr wadd
        lda wbo
        jsr wfield
        jsr wnl
wbskip  ldx wbi
        inx
        cpx #5
        bne wbx
        lda cmdlen              ; (none: nothing to send)
        cmp #5
        bcc wbout
        jmp wsend
wbout   rts
wbi     !byte 0
wbo     !byte 0
wbofs   !byte R_NOTE, R_KEY1, R_KEY2, R_KEY3, R_KEY4
wbklo   !byte <s_wnote, <s_wk1, <s_wk2, <s_wk3, <s_wk4
wbkhi   !byte >s_wnote, >s_wk1, >s_wk2, >s_wk3, >s_wk4
s_wnote !raw "note=", 0
s_wk1   !raw "key1=", 0
s_wk2   !raw "key2=", 0
s_wk3   !raw "key3=", 0
s_wk4   !raw "key4=", 0

; cwrite (inisave): the [config] section, by cfgini.asm's table; carry set on
; an error
cwrite  jsr wstart
        lda #<s_cfsec
        ldy #>s_cfsec
        jsr wadd
        lda #<cfitab
        sta cwp
        lda #>cfitab
        sta cwp + 1
cw1     jsr cwget               ; its place in cfset
        bmi cwend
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
        jsr wnl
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
cwend   jmp wsend
+       rts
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
        stx cwq
        ldx zs + 1
        stx cwq + 1
        sec
        adc cwp
        sta cwp
        bcc +
        inc cwp + 1
+       lda cwq
        ldy cwq + 1
        rts
cwinc   inc cwp
        bne +
        inc cwp + 1
+       rts
cwp     !word 0
cwq     !word 0
cwv     !byte 0
s_cfsec !raw $0a, "[config]", $0a, 0


; wline: the text at A/Y and a new line
wline   jsr wadd
        jmp wnl
; wstart: start a WRITE_DATA; wadd: the 0-terminated text at A/Y; wfield:
; record wsi's text at offset A; wnl: a new line; wsend: send it (carry set
; on an error); wtext: all four for the text at A/Y
; (wtext sends a line at a time: a command holds 255 bytes at most)
wtext   sta zd
        sty zd + 1
wtline  jsr wstart
        ldy #0
-       jsr rdio                ; to the end of the line, or of the text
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
        jsr rdio
        bne wtline
        clc
+       rts
wtn     !byte 0
; rdio: (zd), y with all RAM showing (the header lives under the I/O chips)
rdio    php
        sei
        lda $01
        pha
        lda #$34
        sta $01
        lda (zd), y
        sta rdv
        pla
        sta $01
        plp
        lda rdv
        rts
rdv     !byte 0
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

s_wboard !raw $0a, "[board]", $0a, 0
s_wname !raw "name=", 0
s_whost !raw "host=", 0
s_wport !raw "port=", 0
s_wtype !raw "type=", 0
s_wcols !raw "columns=", 0
s_wsave !raw "saveto=", 0
s_wcset !raw "charset=", 0
s_wfav  !raw "favorite=yes", 0
s_utf8  !raw "UTF-8", 0
s_vt102 !raw "VT102", 0
s_vt52  !raw "VT52", 0
s_cp437 !raw "CP437", 0
s_ansi  !raw "ANSI", 0
s_c64   !raw "C64", 0

