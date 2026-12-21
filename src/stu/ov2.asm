; ov2.asm: overlay 2 (Quick Connect, and the settings file's writer): run
; at OVL, kept under the KERNAL (ovload brings it out)
; ------------------------------------------------------------------ F5: any address
address_ jsr askhang             ; (a call open: hang it up? Yes / No)
        bcc +
        jmp boardlist
+       jsr cls
        jsr header
        lda #<t_addrt
        sta dp
        lda #>t_addrt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +put 5, 2, LGREY, t_addr1
        +put 6, 2, DGREY, t_addr2
        +put 9, 2, MGREY, t_addrp
        lda #<t_addrb
        sta dp
        lda #>t_addrb
        sta dp + 1
        ldx #23
        lda #LBLUE
        jsr bar
        +fkeyw 24, 0, t_return, t_dial, 1, 7
        +fkey 24, 33, t_f8, t_backw, 1
        lda #0
        sta ilen
--      jsr showinput
-       jsr GETIN
        beq -
        cmp #$0d
        beq adone
        cmp #$8c                ; F8 (or <-): back
        beq ++
        cmp #$5f
        bne +
++
        jmp boardlist
+       cmp #$14                ; DEL
        bne +
        lda ilen
        beq --
        dec ilen
        jmp --
+       jsr pet2asc
        beq --
        ldx ilen
        cpx #36
        bcs --
        sta ibuf, x
        inc ilen
        jmp --
adone   lda ilen
        beq --
        lda #0                  ; a C64 board, 40 columns, the network
        sta bmodem
        sta bcset
        sta btype
        lda #40
        sta bcols
        ldx ilen                ; host[:port]
        lda #0
        sta ibuf, x
        lda #23                 ; telnet's port unless one is given
        sta port
        lda #0
        sta port + 1
        ldx #0
-       lda ibuf, x
        beq ++
        cmp #':'
        beq +
        inx
        bne -
+       lda #0
        sta ibuf, x             ; host ends here
        sta port
        sta port + 1
        inx
-       lda ibuf, x             ; decimal port
        beq ++
        sec
        sbc #$30
        cmp #10
        bcs ++
        pha
        lda port                ; port = port * 10 + digit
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
+       inx
        bne -
++      ldx #0
-       lda ibuf, x
        sta bhost, x
        sta bname, x
        beq +
        inx
        cpx #31
        bcc -
        lda #0
        sta bname + 31
-       lda ibuf, x
        sta bhost, x
        beq +
        inx
        bne -
+       jsr bxclr               ; (no notes or hotkeys)
        jmp connect

showinput
        lda #10
        sta prow
        lda #2
        sta pcolm
        lda #WHITE
        sta pcl
        lda #32
        ldx #37
        jsr fillrow
        ldx ilen
        lda #0
        sta ibuf, x
        +put 10, 2, WHITE, ibuf
        lda #2
        clc
        adc ilen
        sta pcolm
        lda #$a0                ; cursor
        jmp putc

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
t_addrt !raw "Quick Connect", 0
t_addr1 !raw "Type the board's address and port,", 0
t_addr2 !raw "like bbs.example.com:6400", 0
t_addrp !raw "Address:", 0
t_addrb !raw "Port 23 if none is given", 0
t_dial  !raw "Connect", 0

; ------------------------------------------------------------------ the settings file's writer
; (esaved brings overlay 2 out first)
; inisave: the boards to boardlist.ini in inidir, or (wsset 1: CONFIG's
; F1, or quitting) the settings to st-ultimate.ini; carry set on an
; error (STAT has it)
inisave lda wsset
        beq wsboard
        lda #0
        sta wsset
        lda #<s_ini
        ldx #>s_ini
        jsr wsopen
        bcs wsdone
        jsr cwrite              ; [config]
        jmp wsfin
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
        lda #0                  ; the settings: in use = saved now
        sta cfdirty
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
        !raw "; (the settings: st-ultimate.ini; see readme.txt)", $0a, 0
s_hset  !raw "; StrikeTerm Ultimate settings - by Chris Kewl", $0a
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
        lda wsi                 ; (favorite=yes: favorites only)
        jsr recptr
        ldy #R_FAV
        lda (dp), y
        beq +
        lda #<s_wfav
        ldy #>s_wfav
        jsr wadd
        jsr wnl
+       lda wsi                 ; (modem=yes: called by modem)
        jsr recptr
        ldy #R_MODEM
        lda (dp), y
        beq +
        lda #<s_wmdm
        ldy #>s_wmdm
        jsr wadd
        jsr wnl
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

; cwrite (inisave): the [config] section (moved here from config.asm:
; only the writer uses it)
cwrite  jsr wstart
        lda #<s_cfsec
        ldy #>s_cfsec
        jsr wadd
        lda #<s_cfcur
        ldy #>s_cfcur
        jsr wadd
        ldx cfcur
        lda cwcurlo, x
        ldy cwcurhi, x
        jsr wadd
        jsr wnl
        lda #<s_cfview
        ldy #>s_cfview
        jsr wadd
        ldx cfview
        lda cwviewlo, x
        ldy cwviewhi, x
        jsr wadd
        jsr wnl
        lda #<s_cfbar
        ldy #>s_cfbar
        jsr wadd
        ldx cfbar
        lda cwbarlo, x
        ldy cwbarhi, x
        jsr wadd
        jsr wnl
        lda #<s_cfspd
        ldy #>s_cfspd
        jsr wadd
        ldx cfspd
        lda cwspdlo, x
        ldy cwspdhi, x
        jsr wadd
        jsr wnl
        lda #<s_cfpal
        ldy #>s_cfpal
        jsr wadd
        lda #<s_cpc
        ldy #>s_cpc
        ldx cfpal
        beq +
        lda #<s_cc64
        ldy #>s_cc64
+       jsr wadd
        jsr wnl
        lda #<s_cflist
        ldy #>s_cflist
        jsr wadd
        lda #<s_all
        ldy #>s_all
        ldx cflist
        beq +
        lda #<s_favs
        ldy #>s_favs
+       jsr wadd
        jsr wnl
        lda #<s_cfsav
        ldy #>s_cfsav
        jsr wadd
        ldx cfsav
        lda svinilo, x
        ldy svinihi, x
        jsr wadd
        jsr wnl
        lda #<s_cfdel
        ldy #>s_cfdel
        jsr wadd
        ldx cfdel
        lda cwdello, x
        ldy cwdelhi, x
        jsr wadd
        jsr wnl
        lda #<s_cfaft
        ldy #>s_cfaft
        jsr wadd
        lda #<s_aboard
        ldy #>s_aboard
        ldx cfaft
        beq +
        lda #<s_results
        ldy #>s_results
+       jsr wadd
        jsr wnl
        lda #<s_cfauto
        ldy #>s_cfauto
        jsr wadd
        ldx cfauto
        lda cwbarlo, x          ; (on / off)
        ldy cwbarhi, x
        jsr wadd
        jsr wnl
        lda #<s_cfmdm
        ldy #>s_cfmdm
        jsr wadd
        ldx cfmodem
        lda cwmdmlo, x
        ldy cwmdmhi, x
        jsr wadd
        jsr wnl
        lda #<s_cfmsp
        ldy #>s_cfmsp
        jsr wadd
        ldx cfmbaud
        lda cwspdlo + 1, x      ; (the baud rates' texts, from 38400)
        ldy cwspdhi + 1, x
        jsr wadd
        jsr wnl
        lda #<s_cfmfl
        ldy #>s_cfmfl
        jsr wadd
        lda #<s_rts
        ldy #>s_rts
        ldx cfmflow
        beq +
        lda #<s_none
        ldy #>s_none
+       jsr wadd
        jsr wnl
        ldx cfmnoc              ; (nocarrier: only when shown; hidden's
        beq +                   ; the default)
        lda #<s_cfnoc
        ldy #>s_cfnoc
        jsr wadd
        jsr wnl
+       jmp wsend
cwmdmlo !byte <s_off, <s_de00, <s_df80
cwmdmhi !byte >s_off, >s_de00, >s_df80
s_cfmdm !raw "modem=", 0
s_cfmsp !raw "portspeed=", 0
s_cfmfl !raw "flowcontrol=", 0
s_rts   !raw "rtscts", 0
s_cfnoc !raw "nocarrier=show", 0
s_de00  !raw "de00", 0
s_df80  !raw "df80", 0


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
s_wmdm  !raw "modem=yes", 0
s_utf8  !raw "UTF-8", 0
s_vt102 !raw "VT102", 0
s_vt52  !raw "VT52", 0
s_cp437 !raw "CP437", 0
s_ansi  !raw "ANSI", 0
s_c64   !raw "C64", 0

