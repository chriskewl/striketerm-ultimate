; StrikeTerm Ultimate - file transfers: the list of files and the done page
; (part 7 of stu.xfr, run at $8000 while no protocol is there), to Chris
; Kewl's GUI Standard
; by Chris Kewl
;
; The list is in the REU (the parts' bank, $a000), 40 bytes a name: 0 $10 a
; folder, $80 checked, $01 its size is known; 1-3 the size; 4 the name.

        * = XPROT
        jmp picker              ; A 0 what to send, 1 only to look, 2 a folder;
                                ; carry set: send now
        jmp dpage
        !raw "FP"               ; (the crash screen knows it by this)

DRVSIZE = XTEMP + 124           ; (drv.asm puts a file's size there)
KREU    = $a0                   ; (its page)
KMAX    = 250
KROWS   = 16                    ; rows 5 to 20
KNAMEL  = 35                    ; a name's room, with its 0

picker  sta kview
        ldx #63                 ; (<-: the folder as it was)
-       lda FOLDER, x
        sta kold, x
        dex
        bpl -
        lda #0                  ; the whole page first (GUI Standard: draw the
        sta kn                  ; screen, then load what goes in it)
        lda #<t_kread
        ldy #>t_kread
        jsr kpage
        !ifndef UPTEST {
        jsr fcd
        bcc +
        jsr cdhome
+
        }
        jsr kpath
        lda #1                  ; what's picked already is checked
        sta kremark
kfill   lda #0
        sta kcur
        sta kn                  ; (no files yet: the rows blank)
        jsr krows
        jsr kpathl
        jsr kreadm
        jsr kwstart
        jsr klist
        lda kn                  ; (nothing there? A network folder's first
        cmp #2                  ; answer can be empty: asked once more)
        bcs +
        lda kcan
        bne +
        lda ok_uci
        beq +
        jsr klist
+       jsr kwend
        lda kremark
        beq +
        jsr kmarks
        lda #0
        sta kremark
+       lda kn                  ; (on the first after UP)
        cmp #2
        bcc +
        inc kcur
+       lda kwbox               ; (the box was up: the page under it again)
        beq kredraw
        lda #0
        jsr kpage
kredraw jsr krows
        jsr kbar
        lda kcan
        beq kkeys
        lda #0
        sta kcan
        lda #<t_kcand
        ldy #>t_kcand
        ldx #YELLOW
        jsr cmsg
        inc kmsg
kkeys   jsr GETIN
        beq kkeys
        ldx kmsg
        beq +
        pha
        jsr kbar
        pla
+       ldx kcur
        cmp #$11
        bne +
        inx
        bne kgoto
+       cmp #$91
        bne +
        dex
        cpx #$ff
        beq kkeys
        bne kgoto
+       cmp #$1d                ; right, left: a page
        bne +
        txa
        clc
        adc #KROWS
        tax
        cmp kn
        bcc kgoto
        ldx kn                  ; (the last page: its end)
        dex
        jmp kgoto
+       cmp #$9d
        bne +
        txa
        sec
        sbc #KROWS
        tax
        bcs kgoto
        ldx #0
        beq kgoto
+       cmp #$0d
        beq kret
        cmp #' '                ; (SPACE checks too)
        beq kret
        cmp #$85                ; F1: Send, or Use This Folder
        bne +
        ldx kview
        bne *+5
        jmp ksend
        dex
        beq kkeys
        clc                     ; (FOLDER: here)
        rts
+       cmp #$88                ; F7 Help
        bne +
        lda #2
        sta xterm
        jmp xexit
+       cmp #$5f                ; <-, RUN/STOP: back
        beq +
        cmp #$03
        bne kkeys
+       lda kview               ; (what's checked stays picked)
        bne +
        jsr kmarked
        clc
        rts
+       ldx #63
-       lda kold, x
        sta FOLDER, x
        dex
        bpl -
        clc
        rts

kgoto   cpx kn
        bcs kkeys2
        lda kcur                ; the same page? those two rows
        stx kcur
        tay
        eor kcur
        and #$100 - KROWS
        bne +
        tya
        jsr krowof
        lda kcur
        jsr krowof
kkeys2  jmp kkeys
+       jmp kredraw

; kret: RETURN: into a folder, or a file checked or not
kret    lda kcur
        jsr kfetch
        lda KENT
        and #$10
        beq +
        jsr kreadm
        lda #<(KENT + 4)        ; a folder: there
        sta zs
        lda #>(KENT + 4)
        sta zs + 1
        !ifndef UPTEST {
        jsr cdstr
        }
        jsr kpath
        jmp kfill
+       lda kview               ; (looking only: a file stays)
        bne kkeys2
        lda KENT
        bmi kunch
        jsr batch
        bcs +
        jsr kclear              ; (one file: this one, not another)
        lda kcur
        jsr kfetch
        jmp ++
+       jsr kcount
        cmp #NPICK
        bcc ++
        lda #<t_kmany
        ldy #>t_kmany
        ldx #YELLOW
        jsr cmsg
        inc kmsg
        jmp kkeys
++      lda kcur
        jsr kfetch
kunch   lda KENT
        eor #$80
        sta KENT
        lda kcur
        jsr kstore
        jsr batch
        bcs +
        jmp kredraw
+       lda kcur
        jsr krowof
        jsr kbar
        jmp kkeys

; ksend: F1: what's checked (or, with nothing checked, this file)
ksend   jsr kmarked
        lda npick
        bne +
        lda kcur
        jsr kfetch
        lda KENT
        and #$10
        bne ++
        jsr kstat
        jsr kadd
+       sec
        rts
++      lda #<t_knone
        ldy #>t_knone
        ldx #YELLOW
        jsr cmsg
        inc kmsg
        jmp kkeys

; kclear: none checked; kcount: A = how many are, ptot their bytes together
kclear  lda #$7f
        !byte $2c
kcount  lda #$ff
        sta kand
        lda #0
        sta ptot
        sta ptot + 1
        sta ptot + 2
        sta km
        sta kx
-       lda kx
        cmp kn
        bcs ++
        jsr kfetch
        lda KENT
        bpl +
        and kand
        sta KENT
        lda kx
        jsr kstore
        inc km
        jsr kaddsz
+       inc kx
        bne -
++      lda km
        rts
kaddsz  lda KENT + 1
        clc
        adc ptot
        sta ptot
        lda KENT + 2
        adc ptot + 1
        sta ptot + 1
        lda KENT + 3
        adc ptot + 2
        sta ptot + 2
        rts

; kmarked: PICKS = what's checked (npick of them)
kmarked lda #0
        sta npick
        sta ptot
        sta ptot + 1
        sta ptot + 2
        sta kx
-       lda kx
        cmp kn
        bcs ++
        jsr kfetch
        lda KENT
        bpl +
        jsr kadd
+       inc kx
        bne -
++      rts
; kadd: KENT to PICKS (8 at most)
kadd    lda npick
        cmp #NPICK
        bcs ++
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #4
-       lda KENT, y
        sta PICKS, x
        beq +
        inx
        iny
        cpy #35
        bne -
        lda #0
        sta PICKS, x
+       inc npick
        jmp kaddsz
++      rts

; kmarks: the files in PICKS checked again
kmarks  lda npick
        beq ++
        lda kview
        bne ++
        lda #0
        sta kx
--      lda kx
        cmp kn
        bcs ++
        jsr kfetch
        ldx #0
        stx km
-       lda km
        cmp npick
        beq +
        asl
        asl
        asl
        asl
        asl
        tax
        ldy #4
kmcmp   lda KENT, y
        cmp PICKS, x
        bne kmnext
        cmp #0
        beq kmhit
        inx
        iny
        bne kmcmp
kmnext  inc km
        bne -
kmhit   jsr kstat
        lda KENT
        ora #$80
        sta KENT
        lda kx
        jsr kstore
+       inc kx
        bne --
++      rts

; kpath: FOLDER = where we are now (GET_PATH)
kpath
        !ifdef UPTEST {
        rts
        }
        lda #<kpbuf
        sta zd
        lda #>kpbuf
        sta zd + 1
        jsr getpath
        ldx #0                  ; (63 at most)
-       lda kpbuf, x
        sta FOLDER, x
        beq +
        inx
        cpx #63
        bne -
        lda #0
        sta FOLDER, x
+       rts

; ------------------------------------------------------------------ the page
; kpage: the page without its files; A/Y a message for the bar (A 0: none)
kpage   pha
        tya
        pha
        jsr cls
        jsr xb0
        ldx kview
        lda ktlo, x
        ldy kthi, x
        jsr xbs
        jsr xhead
        jsr kpathl
        ldx kview
        lda kklo, x
        ldy kkhi, x
        jsr gkeys
        ldx kview
        lda khlo, x
        ldy khhi, x
        ldx #22
        jsr hint
        pla
        tay
        pla
        beq +
        ldx #LBLUE
        jmp cmsg
+       rts
kreadm  lda #<t_kread
        ldy #>t_kread
        ldx #YELLOW
        jmp cmsg
kpathl  lda #3                  ; the path, its last 38
        sta prow
        lda #1
        sta pcolm
        lda #32
        ldx #38
        jsr fillrow
        lda #1
        sta pcolm
        lda #LGREY
        sta pcl
        ldx #$ff
-       inx
        lda FOLDER, x
        bne -
        txa
        sec
        sbc #38
        bcs +
        lda #0
+       clc
        adc #<FOLDER
        ldy #>FOLDER
        jmp pstr

; krows: the page the cursor's on
krows   lda kcur
        and #$100 - KROWS
        sta kx
-       lda kx
        jsr krowof
        inc kx
        lda kx
        and #KROWS - 1
        bne -
        rts
; krowof: entry A on its row (blank if there's none)
krowof  jsr krow1
        jmp shend
krow1   sta kent0
        and #KROWS - 1
        clc
        adc #5
        tax
        jsr shclr
        lda kent0
        cmp kn
        bcc +
        rts
+       jsr kfetch
        lda KENT
        and #$11
        bne +
        jsr kstat               ; (its size: asked for when it's shown)
        lda kent0
        jsr kstore
+       lda KENT
        and #$10
        sta kisdir
        ldx #0                  ; ksel: $80 with the cursor on it
        lda kent0
        cmp kcur
        bne +
        ldx #$80
+       stx ksel
        lda #1
        sta pcolm
        lda kview               ; a file to send: [ ] before it
        ora kisdir
        bne kline
        ldx #MGREY
        lda ksel
        beq +
        ldx #CYAN
+       stx pcl
        lda #$1b
        ora ksel
        jsr putc
        ldy #32
        lda KENT
        bpl +
        ldy #$7a
        lda ksel
        bne +
        lda #LGREEN
        sta pcl
+       tya
        ora ksel
        jsr putc
        lda ksel
        bne +
        lda #MGREY
        sta pcl
+       lda #$1d
        ora ksel
        jsr putc
        ldx #LGREY
        ldy #MGREY
        lda ksel
        beq +
        ldx #WHITE
        ldy #WHITE
+       lda #0
        sta ksel
        beq kname
; kline: a folder, or a list that isn't to send from: the whole row lit
kline   lda ksel
        beq +
        lda #CYAN
        sta pcl
        lda #$a0
        ldx #38
        jsr fillrow
        ldx #CYAN
        ldy #CYAN
        bne kname
+       ldx #DGREY
        ldy #DGREY
        lda kisdir
        beq +
        ldx #LBLUE
        lda kent0
        bne kname
        ldx #YELLOW
        bne kname
+       lda kview
        cmp #1
        bne kname
        ldx #LGREY
        ldy #MGREY
kname   stx pcl                 ; X the name's color, Y the size's
        sty kszc
        lda ksel
        sta prev
        lda #5
        sta pcolm
        lda #<(KENT + 4)
        ldy #>(KENT + 4)
        ldx kent0
        bne +
        lda #<t_kup
        ldy #>t_kup
+       jsr pstr
        lda kisdir
        bne ++
        lda KENT + 1            ; a file: its size, a space before it
        sta num
        lda KENT + 2
        sta num + 1
        lda KENT + 3
        sta num + 2
        lda kszc
        sta pcl
        jsr ncomma
        lda #36
        sec
        sbc nlen
        sta pcolm
        lda #32
        ora prev
        jsr putc
        lda #<(XTEMP + 64)
        ldy #>(XTEMP + 64)
        jsr pstr
        lda #32                 ; (a long name's end after it)
        ora prev
        jsr putc
        lda #32
        ora prev
        jsr putc
++      +rev 0
        rts

; kbar: "Checked: 3 (28,236)" or "10 Items", and the page
kbar    lda #0
        sta kmsg
        sta cmon
        lda kview
        bne +
        jsr kcount              ; (it draws nothing)
        pha
        jsr xb0
        lda #<t_kchk
        ldy #>t_kchk
        jsr xbs
        pla
        pha
        jsr xbn8
        pla
        beq ++
        lda #<t_kpar
        ldy #>t_kpar
        jsr xbs
        ldx #2
-       lda ptot, x
        sta num, x
        dex
        bpl -
        jsr xbn
        lda #<t_kpar2
        ldy #>t_kpar2
        jsr xbs
        jmp ++
+       jsr xb0
        ldx kn
        dex
        txa
        pha
        jsr xbn8
        pla
        tax
        lda #<t_kitems
        ldy #>t_kitems
        dex
        bne +
        lda #<t_kitem
        ldy #>t_kitem
+       jsr xbs
++      ldx #23
        jsr barbeg
        ldx #LBLUE
        ldy #0
        jsr xbitem
        jsr xb0
        lda #<t_kpg
        ldy #>t_kpg
        jsr xbs
        lda kcur
        jsr kpgn
        lda #<t_ksl
        ldy #>t_ksl
        jsr xbs
        ldx kn
        dex
        txa
        jsr kpgn
        ldx #LBLUE
        ldy #2
        jsr xbitem
        jmp barend
kpgn    lsr
        lsr
        lsr
        lsr
        clc
        adc #1
        jmp xbn8

; ------------------------------------------------------------------ the list
; kfetch: entry A to KENT; kstore: KENT back as entry A
kstore    ldy #$90
        !byte $2c
kfetch    ldy #$91
        sty kcmd
        tax                     ; (line A of the list: where it's kept)
        lda kord, x
        ldy #0                  ; * 40
        sty kadr + 1
        asl
        rol kadr + 1
        asl
        rol kadr + 1
        asl
        rol kadr + 1
        sta kadr
        ldy kadr + 1
        asl
        rol kadr + 1
        asl
        rol kadr + 1
        clc
        adc kadr
        sta REUADR
        tya
        adc kadr + 1
        adc #KREU
        sta REUADR + 1
        lda rph
        sta REUADR + 2
        lda #<KENT
        sta REUC64
        lda #>KENT
        sta REUC64 + 1
        lda #40
        sta REULEN
        lda #0
        sta REULEN + 1
        sta REUCTL
        lda kcmd
        sta REUCMD
        rts
kadr    !word 0
kcmd    !byte 0

; klist: the folder: UP, the folders, then the files
klist   lda #1
        sta kn
        lda #$11
        sta KENT
        lda #'.'
        sta KENT + 4
        sta KENT + 5
        lda #0
        sta KENT + 6
        sta kord
        jsr kstore                ; (A 0)
        !ifdef UPTEST {
        ldx #0                  ; (the tests' own: no Ultimate there)
ktent   lda ktest, x
        beq ktdone
        ldy #$01
        cmp #0
        bpl +
        ldy #$11
+       sty KENT
        ldy #4
ktch    lda ktest, x
        and #$7f
        cmp #1
        bne +
        lda #0
+       sta KENT, y
        iny
        inx
        cmp #0
        bne ktch
        stx kx
        lda kn
        sta KENT + 1
        sta KENT + 2
        lda #0
        sta KENT + 3
        lda kn
        jsr kstore
        inc kn
        ldx kx
        jmp ktent
ktdone  rts
ktest   !byte $80 + 'a'
        !raw "rt", 1
        !byte $80 + 'm'
        !raw "usic", 1, "odd.seq", 1, "ride.sid", 1, "archer64.prg", 1
        !raw "starlight intro.prg", 1, "sidamp-readme.txt", 1, "picture one.koa", 1
        !raw "c64u-notes.seq", 1, "a very long file name of 34 letter", 1
        !raw "file1", 1, "file2", 1, "file3", 1, "file4", 1, "file5", 1, "file6", 1
        !raw "file7", 1, "file8", 1, "file9", 1, "file10", 1, 0
        }
        jmp klgo
kpd1    rts
klgo    lda ok_uci              ; (a disk drive has no folders)
        beq +
        lda #$10
        jsr kpass
        lda kcan
        bne kpd1
+       lda #$00
; kpass: READ_DIR, the entries whose folder bit ($10) is A
kpass   sta kwant
        lda kn                  ; (its first line)
        sta kfrst
        lda #$13                ; OPEN_DIR
        jsr dos
        jsr kucmd
        bcs kpd1
        lda #<RXBUF
        sta dp
        lda #>RXBUF
        sta dp + 1
        jsr uread
        jsr uack
        jsr statcode
        bne kpd1
        lda #$14                ; READ_DIR: a packet a name
        jsr dos
        jsr kucmd
        bcs kpd1
kpnext  lda #<kpbuf
        sta dp
        lda #>kpbuf
        sta dp + 1
        lda #0
        sta cnt
        sta cnt + 1
        jsr uread
        lda cnt
        cmp #2
        bcc kpack
        lda kpbuf
        and #$10
        cmp kwant
        bne kpack
        lda kpbuf + 1           ; (no . / .. / hidden)
        cmp #'.'
        beq kpack
        lda kn
        cmp #KMAX
        bcs kpack
        lda kwant
        sta KENT
        ldx #1
-       cpx cnt
        beq +
        cpx #KNAMEL
        beq +
        lda kpbuf, x
        sta KENT + 3, x
        inx
        bne -
+       lda #0
        sta KENT + 3, x
        sta KENT + 1
        sta KENT + 2
        sta KENT + 3
        sta kpbuf, x            ; (the name ended, for ksort)
        jsr kdsize
        ldx kn
        txa
        sta kord, x
        jsr kstore
        jsr ksort
kpack   jsr uack
        cmp #$30                ; more?
        bne kpdone
        jsr kunext
        bcs kpdone
        jmp kpnext
kpdone  rts
; ksort: the entry just kept (kn; its name still at kpbuf + 1) to its place in
; ABC order among this pass's, kfrst on: kord, and kn one more
ksort   lda kfrst
        sta klo
        lda kn
        sta khi
--      lda klo                 ; halfway between
        cmp khi
        beq ++
        clc
        adc khi
        ror
        sta kmid
        jsr kfetch
        ldx #0
-       lda KENT + 4, x
        jsr kfold
        sta kcut
        lda kpbuf + 1, x
        jsr kfold
        cmp kcut
        bne +
        inx
        tay
        bne -
+       ldx kmid
        bcc +                   ; (the new one's before it)
        inx
        stx klo
        bcs --
+       stx khi
        bcc --
++      ldx kn
-       cpx klo
        beq +
        lda kord - 1, x
        sta kord, x
        dex
        bcs -                   ; (always)
+       lda kn
        sta kord, x
        inc kn
        rts
; kfold: A, a letter, as its capital (ASCII's or PETSCII's)
kfold   cmp #$61
        bcc +
        cmp #$7b
        bcc ++
        cmp #$c1
        bcc +
        cmp #$db
        bcs +
++      and #$5f
+       rts
; kucmd: ucmd, with the box kept going (and Cancel looked for) while the
; Ultimate thinks; kunext: another packet waited for. Carry set: canceled, or
; no answer
kucmd   lda ok_uci
        bne +
        jsr ucmd                ; (a drive's: it's all done in there)
        jmp kwork
+       lda $a1
        sta ut0
        lda UCTL
        and #$08
        beq +
        lda #$08                ; (as ucmd does it)
        sta UCTL
+       lda UCTL
        and #$30
        beq +
        lda #$04
        sta UCTL
-       lda UCTL
        and #$34
        bne -
+       ldx #0
-       lda CMDBUF, x
        sta UCMD
        inx
        cpx cmdlen
        bne -
        lda #$01
        sta UCTL
-       lda UCTL
        and #$01
        beq kunext
        jsr kwork
        bcs ++
        jsr ulate
        bcc -
++      rts
kunext  lda ok_uci
        beq kwork
-       jsr kwork
        bcs ++
        lda UCTL
        bmi +
        and #$30
        beq +
        cmp #$20
        beq +
        jsr ulate
        bcc -
        rts
+       clc
++      rts

; the Working box: kwstart before reading, kwork now and then, kwend after. On
; an Ultimate it comes up after a second; a C64's own drive is never quick, so
; at once. kwork: carry set: Cancel
kwstart lda #0
        sta kwbox
        sta kcan
        sta kwph
        lda $a2
        sta kwt0
        sta kwtk
        lda $a1
        sta kwt0 + 1
        lda ok_uci
        beq kwdraw
        rts
kwork   lda $a2
        cmp kwtk
        bne +
        lda kcan                ; (once a frame)
        cmp #1
        rts
+       sta kwtk
        lda kwbox
        bne +
        lda $a2
        sec
        sbc kwt0
        tax
        lda $a1
        sbc kwt0 + 1
        bne ++
        cpx #60
        bcs ++
        rts                     ; (carry clear)
++      jsr kwdraw
+       inc kwph                ; the bar: a step
        jsr kwglyph
        jsr kwcount
        jsr GETIN
        cmp #$0d
        beq +
        cmp #$5f
        beq +
        cmp #$03
        beq +
        clc
        rts
+       inc kcan
        sec
        rts
kwend   lda #0                  ; (the checkerboard as it was)
        sta kwph
        jsr kwglyph
        lda bmode               ; (the bars, off for the drive: drv.asm)
        cmp #$80 | B_OFF
        bne +
        lda #0
        sta bmode
        inc sdirty
+       rts
; kwglyph: the checkerboard (only in text not reversed), kwph dots along
kwglyph lda kwph
        and #$03
        tax
        lda kwck, x
        ldx #7
-       sta FONT_UI + G_CHECK * 8, x
        dex
        sta FONT_UI + G_CHECK * 8, x
        eor #$ff
        dex
        bpl -
        rts
kwck    !byte $33, $66, $cc, $99
kwdraw  inc kwbox
        jsr gddim
        lda #7
        sta gdr
        lda #10
        sta gdh
        lda #YELLOW
        sta gdk
        jsr gdbox
        lda #<t_kwt
        sta dp
        lda #>t_kwt
        sta dp + 1
        jsr gdttl
        lda #1
        sta gdn
        lda #0
        sta gdsel
        lda #<t_kwc
        sta gdb
        lda #>t_kwc
        sta gdb + 1
        jsr gdbut
        lda #9                  ; the folder, its last 30
        sta prow
        lda #5
        sta pcolm
        lda #WHITE
        sta pcl
        ldx #$ff
-       inx
        lda FOLDER, x
        bne -
        txa
        sec
        sbc #30
        bcs +
        lda #0
+       clc
        adc #<FOLDER
        ldy #>FOLDER
        jsr pstr
        lda #10
        sta prow
        lda #5
        sta pcolm
        lda #LGREEN
        sta pcl
        lda #G_CHECK
        ldx #30
        jsr fillrow
        lda #$ff
        sta kwn
kwcount lda kn                  ; "Entries 24"
        cmp kwn
        beq +
        sta kwn
        jsr xb0
        lda #<t_kwe
        ldy #>t_kwe
        jsr xbs
        ldx kn
        beq *+3
        dex
        txa
        jsr xbn8
        lda #11
        sta prow
        lda #5
        sta pcolm
        lda #LGREEN
        sta pcl
        lda #<XTEMP
        ldy #>XTEMP
        jmp pstr
+       rts

; kdsize: a disk drive's: its directory has the sizes (drv.asm)
kdsize  ldx ok_uci
        bne +
        ldx #2
-       lda DRVSIZE, x
        sta KENT + 1, x
        dex
        bpl -
        inc KENT
+       rts

; kstat: KENT's size (FILE_STAT), once
kstat   lda KENT
        and #$01
        bne ++
        inc KENT
        lda #$08
        jsr dos
        lda #<(KENT + 4)
        sta zs
        lda #>(KENT + 4)
        sta zs + 1
        jsr addstr
        lda #0                  ; (the name ended: see xuniq)
        jsr addch
        jsr udo
        jsr statcode
        bne ++
        ldx #2
-       lda RXBUF, x
        sta KENT + 1, x
        dex
        bpl -
++      rts

; ------------------------------------------------------------------ the done page
dpage   jsr cls
        ldx xfail               ; canceled only after every file came
        beq dpg0                ; through (the goodbye cut short): done
        lda xabort
        cmp #1
        bne dpg0
        lda nbad
        bne dpg0
        lda nres
        beq dpg0
        lda #0
        sta xfail
dpg0    ldx #0                  ; the title: 0 done, 1 failed, 2 canceled
        lda nbad
        ora xfail
        beq +
        inx
        lda xabort
        cmp #1
        bne +
        inx
+       stx dkind
        jsr xb0
        ldx dkind
        lda dtlo, x
        ldy dthi, x
        jsr xbs
        jsr xhead
        lda #0                  ; the files
        sta pli
        lda #3
        sta prow
-       lda pli
        cmp nres
        bcs +
        jsr presrow
        inc pli
        inc prow
        bne -
+       lda nres                ; (none: no gap)
        beq +
        inc prow
        inc prow
+       lda prow
        sta drow
        lda dkind
        beq dpfacts
        lda #3
        sta pcolm
        lda #WHITE
        sta pcl
        ldx xabort              ; why
        lda dfaillo, x
        ldy dfailhi, x
        jsr pstr
        inc drow
        lda xdir                ; "What came of ride.sid was deleted."
        ora #0
        bne ++
        lda nbad
        beq ++
        jsr dlastbad
        jsr xb0
        lda #<t_dwhat
        ldy #>t_dwhat
        jsr xbs
        lda dp2
        ldy #>RESULTS
        jsr xbs
        lda #0                  ; (a long name: cut, for the rest's sake)
        sta XTEMP + 36 - 13
        lda xbx
        cmp #36 - 13
        bcc +
        lda #36 - 13
        sta xbx
+       lda #<t_dgone
        ldy #>t_dgone
        jsr xbs
        lda drow
        sta prow
        lda #3
        sta pcolm
        lda #LGREY
        sta pcl
        lda #<XTEMP
        ldy #>XTEMP
        jsr pstr
        inc drow
++      inc drow

dpfacts ldx #0                  ; Saved In, Time, Speed, Errors
dfloop  stx pli
        cpx #0
        bne +
        lda xdir                ; (only what came down is anywhere)
        bne dfnext
        lda nres
        cmp nbad
        beq dfnext
+       lda drow
        sta prow
        inc drow
        lda #3
        sta pcolm
        lda #LGREY
        sta pcl
        ldx pli
        lda dllo, x
        ldy dlhi, x
        jsr pstr
        lda #14
        sta pcolm
        lda #WHITE
        sta pcl
        ldx pli
        beq dfsaved
        dex
        beq dftime
        dex
        bne *+5
        jmp dfspeed
        lda terrs
        sta num
        lda terrs + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr printc
dfnext  ldx pli
        inx
        cpx #4
        beq *+5
        jmp dfloop
        jmp dpbar
dfsaved ldx #$ff                ; the folder, its last 24
-       inx
        lda FOLDER, x
        bne -
        txa
        sec
        sbc #24
        bcs +
        lda #0
+       clc
        adc #<FOLDER
        ldy #>FOLDER
        jsr pstr
        ldx #$ff                ; (and a /, unless it has it)
-       inx
        lda FOLDER, x
        bne -
        lda FOLDER - 1, x
        cmp #'/'
        beq +
        lda #'/'
        jsr pch
+       jmp dfnext
dftime  lda $a2
        sec
        sbc tstart0
        sta dv
        lda $a1
        sbc tstart0 + 1
        sta dv + 1
        lda #0
        sta dv + 2
        ldx $02a6
        lda sfps, x
        ldy #0
        jsr xdiv
        lda dv
        sta xsecs
        ldy dv + 1
        sty xsecs + 1
        jsr pmmss
        jmp dfnext
dfspeed ldx #2
-       lda tot, x
        sta dv, x
        dex
        bpl -
        lda xsecs
        ldy xsecs + 1
        bne +
        cmp #0
        bne +
        lda #1
+       jsr xdiv
        ldx #2
-       lda dv, x
        sta num, x
        dex
        bpl -
        jsr printc
        lda #<t_bps
        ldy #>t_bps
        jsr pstr
        jmp dfnext

; dlastbad: dp2 = where the last failed file's name is in RESULTS
dlastbad
        ldx nres
-       dex
        bmi +
        txa
        asl
        asl
        asl
        asl
        asl
        tay
        lda RESULTS + 29, y
        beq -
        sty dp2
+       rts

dpbar   jsr xb0                 ; "Done: 3 Files, 83,769 Bytes"
        ldx dkind
        lda dblo, x
        ldy dbhi, x
        jsr xbs
        lda dkind
        bne ++
        lda nfin
        jsr xbn8
        lda #<t_dfiles
        ldy #>t_dfiles
        ldx nfin
        dex
        bne +
        lda #<t_dfile
        ldy #>t_dfile
+       jsr xbs
        ldx #2
-       lda tot, x
        sta num, x
        dex
        bpl -
        jsr xbn
        lda #<t_dbytes
        ldy #>t_dbytes
        jsr xbs
        jmp +++
++      lda nbad                ; "Failed: 1 of 3 Files"
        beq +++
        lda #<t_dcol
        ldy #>t_dcol
        jsr xbs
        lda nbad
        jsr xbn8
        lda #<t_xof
        ldy #>t_xof
        jsr xbs
        lda nfin
        ldx xdir
        beq +
        lda npick
+       pha
        jsr xbn8
        pla
        tax
        lda #<t_dfls
        ldy #>t_dfls
        dex
        bne +
        lda #<t_dfl
        ldy #>t_dfl
+       jsr xbs
+++     ldx #23
        jsr barbeg
        ldx #LGREEN
        lda dkind
        beq +
        ldx #LRED
+       ldy #0
        jsr xbitem
        jsr barend
        lda #<k_done
        ldy #>k_done
        jsr gkeys
        lda #0                  ; (the <- that canceled it)
        sta $c6
dkeys   lda xclr                ; (a canceled file, still coming: let go)
        beq +
        jsr lqstep
        bcc +
        dec xclr
+       jsr GETIN
        beq dkeys
        cmp #$86                ; F3, RETURN, <-, RUN/STOP: Files
        beq +
        cmp #$0d
        beq +
        cmp #$5f
        beq +
        cmp #$03
        beq +
        ldx #1
        cmp #$85                ; F1 Term
        beq ++
        inx
        cmp #$88                ; F7 Help
        bne dkeys
++      stx xterm
        jsr dclear
        jmp xexit
+
; dclear: the rest of a canceled file, before anything else (a key: enough)
dclear  lda xclr
        beq +
        lda #<t_dclr
        ldy #>t_dclr
        ldx #YELLOW
        jsr cmsg
-       jsr GETIN
        bne +
        jsr lqstep
        bcc -
+       lda #0
        sta xclr
        rts
t_dclr  !raw "Clearing the Line", 0

ktlo    !byte <t_ksend, <t_kbrow, <t_kfold
kthi    !byte >t_ksend, >t_kbrow, >t_kfold
kklo    !byte <k_ksend, <k_kbrow, <k_kfold
kkhi    !byte >k_ksend, >k_kbrow, >k_kfold
khlo    !byte <t_khchk, <t_khopn, <t_khopn
khhi    !byte >t_khchk, >t_khopn, >t_khopn
t_ksend !raw "Files to Send", 0
t_kbrow !raw "Browse", 0
t_kfold !raw "Save To", 0
k_ksend !raw 1 + $80, "1Send", 0
k_kbrow !raw 21 + $80, "7Help", 0, 31 + $80, "_Back", 0, 0
k_kfold !raw 1 + $80, "1Use This Folder", 0, 21 + $80, "7Help", 0, 31 + $80, "_Back", 0, 0
t_khchk !raw "RETURN Checks or Unchecks.", 0
t_khopn !raw "RETURN opens a folder.", 0
t_kread !raw "Reading: Folder", 0
t_kcand !raw "Reading Canceled", 0
t_kwt   !raw "Reading Folder", 0
t_kwc   !raw "Cancel", 0
t_kwe   !raw "Entries ", 0
t_kmany !raw "8 Files at a Time", 0
t_knone !raw "Check a File First", 0
t_kup   !raw "_ UP", 0
t_kchk  !raw "Checked: ", 0
t_kpar  !raw " (", 0
t_kpar2 !raw ")", 0
t_kitems !raw " Items", 0
t_kitem !raw " Item", 0
t_kpg   !raw "Page ", 0
t_ksl   !raw "/", 0

k_done  !raw 1 + $80, "1Term", 0, 11 + $80, "3Files", 0, 31 + $80, "7Help", 0, 0
dtlo    !byte <t_dt0, <t_dt1, <t_dt2
dthi    !byte >t_dt0, >t_dt1, >t_dt2
t_dt0   !raw "Transfer Done", 0
t_dt1   !raw "Transfer Failed", 0
t_dt2   !raw "Transfer Canceled", 0
dblo    !byte <t_db0, <t_xfail, <t_db2
dbhi    !byte >t_db0, >t_xfail, >t_db2
t_db0   !raw "Done: ", 0
t_db2   !raw "Canceled", 0
t_dcol  !raw ": ", 0
t_dfiles !raw " Files, ", 0
t_dfile !raw " File, ", 0
t_dbytes !raw " Bytes", 0
t_dfls  !raw " Files", 0
t_dfl   !raw " File", 0
dllo    !byte <t_dl0, <t_dl1, <t_dl2, <t_dl3
dlhi    !byte >t_dl0, >t_dl1, >t_dl2, >t_dl3
t_dl0   !raw "Saved In", 0
t_dl1   !raw "Time", 0
t_dl2   !raw "Speed", 0
t_dl3   !raw "Errors", 0
t_dwhat !raw "What came of ", 0
t_dgone !raw " was deleted.", 0
t_df0   !raw "The board gave up.", 0
t_df1   !raw "You canceled it.", 0
t_df2   !raw "The line dropped.", 0
dfaillo !byte <t_df0, <t_df1, <t_df2
dfailhi !byte >t_df0, >t_df1, >t_df2
dkind   !byte 0
drow    !byte 0
dp2     !byte 0

kview   !byte 0
kcur    !byte 0
kn      !byte 0
kx      !byte 0
km      !byte 0
kand    !byte 0
kfrst   !byte 0
klo     !byte 0
khi     !byte 0
kmid    !byte 0
kcut    !byte 0
kord    !fill KMAX, 0           ; the list's lines: where each is kept in the REU
kent0   !byte 0
ksel    !byte 0
kszc    !byte 0
kisdir  !byte 0
kwant   !byte 0
kmsg    !byte 0
kremark !byte 0
kcan    !byte 0                 ; 1: the reading was canceled
kwbox   !byte 0                 ; 1: its box is up
kwph    !byte 0
kwtk    !byte 0
kwt0    !word 0
kwn     !byte 0
kpend
KENT    = $9400                 ; (RBUF's: no file is open here) the entry (40)
kold    = $9440                 ; FOLDER as it was (64)
kpbuf   = $9300                 ; a directory answer, a path (WBUF's)
        !if * > XPROT + XPSIZE { !error "the list of files is over 4K: ", * - XPROT }
        !fill XPROT + XPSIZE - *, 0
