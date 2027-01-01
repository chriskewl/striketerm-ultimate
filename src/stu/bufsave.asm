; StrikeTerm Ultimate - Save Whole Call (from the Session page, still on the
; screen): part 19 of stu.ovl, run at OVL. How it went is on its status bar
; till a key, which that page gets
; by Chris Kewl

sespag_ lda sysf                ; (About's System button: sysprop.asm)
        beq +
        jmp asys
+       jsr bufsave
-       jsr GETIN
        beq -
        sta $0277
        lda #1
        sta $c6
        rts
; smsg: the text at A/Y on the status bar, in color X
smsg    sta dp
        sty dp + 1
        txa
        pha
        ldx #22
        jsr barbeg
        pla
        ldy #0
        jsr baritem
        jmp barend

; bufsave: Save Whole Call: everything kept, oldest first, to
; downloads/<board>-MMDD-HHMM.ans (.seq for PETSCII boards, C64 80's too)
bufsave lda ok_dos              ; (no command interface: no file)
        beq +
        lda rbn
        beq +
        lda rfull
        ora rawn
        ora rawn + 1
        ora rawn + 2
        bne ++
+       lda #<t_bufempty
        ldy #>t_bufempty
        ldx #YELLOW
        jmp smsg
++      ldx #0                  ; the name: the board's letters and digits
        ldy #0
-       lda bname, y
        beq ++
        iny
        cmp #'0'
        bcc -
        cmp #'9' + 1
        bcc +
        and #$df
        cmp #'A'
        bcc -
        cmp #'Z' + 1
        bcs -
        lda bname - 1, y        ; (its own case)
+       sta fname, x
        inx
        cpx #16
        bne -
++      cpx #0
        bne +
        lda #'c'                ; (none: "call")
        sta fname
        lda #'a'
        sta fname + 1
        lda #'l'
        sta fname + 2
        sta fname + 3
        ldx #4
+       stx fnx
        lda ok_uci              ; the date and time: -MMDD-HHMM
        beq +++
        lda #$26
        jsr dos
        jsr udo
        jsr statcode
        bne +++
        ldx fnx
        ldy #0
-       lda fnpos, y
        bmi ++
        beq +
        stx fnx
        tax
        lda RXBUF, x
        ldx fnx
+       bne +
        lda #'-'
+       sta fname, x
        inx
        iny
        bne -
++      stx fnx
+++     lda #<t_saving2
        ldy #>t_saving2
        ldx #YELLOW
        jsr smsg
        lda ok_uci
        bne ++++
        ldx fnx                 ; a disk drive's: no clock. -1, or the first
        cpx #10                 ; number that isn't there (16 letters in all)
        bcc +
        ldx #9
+       stx fnb
-       ldx fnb
        lda #'-'
        sta fname, x
        inx
        inc fnn
        lda fnn
        cmp #10
        bcc ++
        ldy #'0'
+       iny
        sbc #10
        cmp #10
        bcs +
        pha
        tya
        sta fname, x
        inx
        pla
++      ora #'0'
        sta fname, x
        inx
        stx fnx
        jsr bsex
        lda #$01                ; (there? To read)
        jsr bsopen
        bcs bsgo
        jsr fclose
        lda fnn
        cmp #99
        bne -
        beq bsgo
++++    jsr bsex
bsgo    jsr cdhome              ; downloads/
        lda #<s_dl
        sta zs
        lda #>s_dl
        sta zs + 1
        jsr cdstr
        lda #$0a                ; to write, create always
        jsr bsopen
        bcc +
        jmp bsfail
+       ldx #2                  ; from the oldest: rawp when full, else 0
-       lda #0
        sta rq, x
        sta brem, x
        lda rfull
        beq +
        lda rawp, x
        sta rq, x
        jmp ++
+       lda rawn, x
        sta brem, x
++      dex
        bpl -
        lda rfull
        beq bsloop
        lda rbn                 ; (full: the half's size)
        sta brem + 2
bsloop  lda brem
        ora brem + 1
        ora brem + 2
        bne +
        jsr fclose
        ldx #6                  ; "Saved: WORDBBS-1230-1259.seq"
        ldy #$ff
-       iny
        inx
        lda fname, y
        sta t_saved2, x
        cpx #34
        bcs +++
        cmp #0
        bne -
+++     lda #0
        sta t_saved2, x
        lda #<t_saved2
        ldy #>t_saved2
        ldx #LGREEN
        jmp smsg
+       lda #240                ; 240 at a time, or what's left
        ldx brem + 1
        bne +
        ldx brem + 2
        bne +
        lda brem
        cmp #240
        bcc +
        lda #240
+       sta bn
        lda #$05                ; WRITE_DATA, its bytes fetched straight
        jsr dos                 ; into the command
        lda #0
        jsr addch
        jsr addch
        lda #<(CMDBUF + 4)
        sta rqsrc
        lda #>(CMDBUF + 4)
        sta rqsrc + 1
        lda bn
        sta rqlen
        clc
        adc #4
        sta cmdlen
        lda #$91
        sta rqcmd
        jsr rqop
        jsr dosok
        bcs bsfail2
        lda brem                ; left: - bn
        sec
        sbc bn
        sta brem
        bcs +
        lda brem + 1
        bne ++
        dec brem + 2
++      dec brem + 1
+       jmp bsloop
bsfail2 jsr fclose
bsfail  lda #<t_bsfail
        ldy #>t_bsfail
        ldx #LRED
        jmp smsg
; bsex: .ans or .seq at the name's end (fnx)
bsex    ldx fnx
        ldy #0
        lda amode
        beq bsext
        lda p80                 ; (C64 80: PETSCII too)
        bne bsext
        ldy #5
bsext   lda t_extseq, y
        sta fname, x
        beq +
        inx
        iny
        bne bsext
+       rts
; bsopen: OPEN_FILE fname, attribute A: carry set if it can't be
bsopen  pha
        lda #$02
        jsr dos
        pla
        jsr addch
        lda #<fname
        sta zs
        lda #>fname
        sta zs + 1
        jsr addstr
        jmp dosok
fnb     !byte 0
fnn     !byte 0
brem    !byte 0, 0, 0
bn      !byte 0
fnx     !byte 0
fname   !fill 32, 0
; the date's characters at RXBUF ("2026/12/13 20:05:22"): 0 a dash, $ff
; the end
fnpos   !byte 0, 5, 6, 8, 9, 0, 11, 12, 14, 15, $ff
t_extseq !raw ".seq", 0, ".ans", 0
t_bufempty !raw "Nothing to Save Yet", 0
t_saving2 !raw "Saving", 0
t_saved2 !raw "Saved: "
        !fill 28, 0
t_bsfail !raw "Couldn't Save", 0
