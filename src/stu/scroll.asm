; StrikeTerm Ultimate - scrollback (C= F5): the lines that scroll off the
; top, and the screen before each clear, kept in the REU, 512 bytes a line
; (ANSI: its bitmap row, colors and papers; PETSCII: its characters and
; colors). Looking back, the screen stays still and the board waits: its
; bytes aren't read until you're back, so nothing is missed
; by Chris Kewl

REUCMD  = $df01                 ; REU: command
REUC64  = $df02                 ; C64 address (2)
REUADR  = $df04                 ; REU address (3)
REULEN  = $df07                 ; length (2)
REUCTL  = $df0a                 ; address control
SBLIVE  = 32                    ; the top 32 lines: the screen, while looking

; sbreset: a new call, no lines kept yet (and the REU's size, once)
sbreset lda #0
        sta rawp
        sta rawp + 1
        sta rawp + 2
        sta rawn
        sta rawn + 1
        sta rawn + 2
        sta rfull
        sta shead
        sta shead + 1
        sta scount
        sta scount + 1
        lda ok_reu
        beq +
        lda rsized              ; (once: start-up does it)
        bne +
        jmp reusize
+       rts

; reusize: smax = the lines the REU holds (128 a 64K bank), less SBLIVE.
; Each bank's first byte is written its number from the top down, then
; read from the bottom up: the first that isn't its own is past the end
reusize lda #1
        sta rsized
        ldx #0
        stx rbx
-       lda rbanks, x           ; (128, 64 ... 1, 0)
        sta rtag
        sta REUADR + 2
        lda #<rtag
        ldy #>rtag
        ldx #1
        jsr rlen
        lda #$90                ; stash
        jsr rgo0
        inc rbx
        ldx rbx
        cpx #9
        bne -
        ldx #7
-       stx rbx
        lda rbanks, x           ; 0, 1, 2 ... 128
        sta REUADR + 2
        lda #<rtag
        ldy #>rtag
        ldx #1
        jsr rlen
        lda #$91                ; fetch
        jsr rgo0
        ldx rbx
        lda rtag
        cmp rbanks, x
        bne +
        dex
        bpl -
        lda #128                ; all there: 256 banks, half 128
        bne ++
+       lda rbanks, x           ; the first not there: that many banks;
        lsr                     ; half of them
++      sta rb0                 ; the REU's second half: the call's bytes
        sta rbn                 ; (0: too small, all lines)
        bne +
        lda #1
+       ldx #0                  ; the first half: lines, 128 a bank, less
        stx smax                ; SBLIVE and banks 0 and 1 (the boards',
                                ; the transfers'; 4 banks or more: half
                                ; is 2 or more, so the call's bytes miss
                                ; bank 1)
        lsr
        ror smax
        sta smax + 1
        lda smax                ; (less SBLIVE and banks 0 and 1)
        sec
        sbc #SBLIVE
        sta smax
        lda smax + 1
        sbc #1
        sta smax + 1
        bpl +
        lda #0                  ; (too small: no scrollback)
        sta smax
        sta smax + 1
+       rts
rsized  !byte 0
rbanks  !byte 128, 64, 32, 16, 8, 4, 2, 1, 0
rbx     !byte 0
rtag    !byte 0

; rlen: C64 address A/Y, length X (less than 256)
rlen    sta REUC64
        sty REUC64 + 1
        stx REULEN
        lda #0
        sta REULEN + 1
        rts
; rgo0: command A at the REU address's start of bank
rgo0    ldx #0
        stx REUADR
        stx REUADR + 1
        stx REUCTL
        sta REUCMD
        rts

; rrec: the REU address of line X/Y (lo/hi) + offset A (under 512)
rrec    sta roff
        txa
        asl
        sta REUADR + 1
        tya
        rol
        sta REUADR + 2
        inc REUADR + 2          ; (lines from bank 2: bank 0 is the boards',
        inc REUADR + 2          ; bank 1 the transfers')
        lda roff
        sta REUADR
        lda REUADR + 1
        clc
        adc rofh
        sta REUADR + 1
        lda #0
        sta REUCTL
        rts
roff    !byte 0
rofh    !byte 0

; rrow: row X's parts to (stash, A = $90) or from (fetch, $91) line rl
rrow    sta rcmd
        stx rr
        lda amode
        beq rrpet
        ldx rr                  ; ANSI: the bitmap row, 320 bytes
        lda abrlo, x
        ldy abrhi, x
        jsr rlen320
        lda #0
        tay
        jsr rpart
        ldx rr                  ; its colors, 40
        lda amrlo, x
        ldy amrhi, x
        ldx #40
        jsr rlen
        lda #$40                ; (offset 320)
        ldy #1
        jsr rpart
        ldx rr                  ; its papers, 40
        lda rowlo, x
        pha
        lda rowhi, x
        sec
        sbc #>(SCREEN - ABG)
        tay
        pla
        ldx #40
        jsr rlen
        lda #$68                ; (offset 360)
        ldy #1
        jmp rpart
rrpet   ldx rr                  ; PETSCII: the characters, 40
        lda rowlo, x
        ldy rowhi, x
        ldx #40
        jsr rlen
        lda #0
        tay
        jsr rpart
        ldx rr                  ; the colors, 40
        lda rowlo, x
        pha
        lda rowhi, x
        clc
        adc #>(COLRAM - SCREEN)
        tay
        pla
        ldx #40
        jsr rlen
        lda #40
        ldy #0
        jsr rpart
        lda $d018               ; and its case, offset 80: the screen's
        ldx rlive               ; now, for the screen itself; a kept
        bne +                   ; line's, the one it was written in
        ldx rr
        lda rowcase, x
+       sta rcb
        lda #<rcb
        ldy #>rcb
        ldx #1
        jsr rlen
        lda #80
        ldy #0
        jsr rpart
        lda rcb                 ; (fetched: the row's case for sbdraw;
        and #2                  ; only the case bit is trusted)
        ora #D018_TERM
        ldx rr
        sta rcases, x
        rts
rcb     !byte 0
rlive   !byte 0                 ; 1: sblive's rows (the screen as it is)
rowcase !fill 25, D018_TERM     ; PETSCII: the case each row was written in
rcases  !fill 25, D018_TERM     ; the rows' cases, as drawn
; rpart: offset A + 256 * Y in line rl, then the command
rpart   sty rofh
        ldx rl
        ldy rl + 1
        jsr rrec
        lda rcmd
        sta REUCMD
        rts
rlen320 jsr rlen
        lda #<320
        sta REULEN
        lda #>320
        sta REULEN + 1
        rts
rcmd    !byte 0
rr      !byte 0
rl      !word 0

; sbkeep: row X goes into the scrollback as its newest line
sbkeep  lda smax + 1
        beq +++                 ; (no REU)
        lda sbon
        bne +++                 ; (not while looking back)
        lda shead
        sta rl
        lda shead + 1
        sta rl + 1
        lda #$90
        jsr rrow
        inc shead               ; the next, round at smax
        bne +
        inc shead + 1
+       lda shead
        cmp smax
        lda shead + 1
        sbc smax + 1
        bcc +
        lda #0
        sta shead
        sta shead + 1
+       lda scount              ; one more, up to smax
        cmp smax
        lda scount + 1
        sbc smax + 1
        bcs +++
        inc scount
        bne +++
        inc scount + 1
+++     rts

; sbrow0: the top row is about to scroll away (ascroll, or the KERNAL's);
; the rows' cases move up with them
sbrow0  ldx #0
        jsr sbkeep
        ldx #0
-       lda rowcase + 1, x
        sta rowcase, x
        inx
        cpx #24
        bne -
        lda $d018
        sta rowcase + 24
        rts

; rowsall: every row's case the screen's (a new or cleared screen)
rowsall lda $d018
        ldx #24
-       sta rowcase, x
        dex
        bpl -
        rts

; sbsnap: the screen is about to be cleared: its rows to the last one
; with something on it
sbsnap  lda smax + 1
        beq +++
        lda zs                  ; (zs kept: a caller may be reading
        pha                     ; through it)
        lda zs + 1
        pha
        jsr sbsnap2
        pla
        sta zs + 1
        pla
        sta zs
+++     rts
sbsnap2 ldx #24
-       stx rr2
        jsr rempty
        bne +
        ldx rr2
        dex
        bpl -
        rts                     ; (all empty)
+       ldx #0
-       stx rr3
        jsr sbkeep
        ldx rr3
        cpx rr2
        beq +++
        inx
        bne -
+++     rts
rr2     !byte 0
rr3     !byte 0

; rempty: Z set if row X is empty (ANSI: no pixels, no paper; PETSCII:
; spaces)
rempty  lda amode
        beq ++
        lda abrlo, x            ; ANSI: 320 bytes of bitmap
        sta zs
        lda abrhi, x
        sta zs + 1
        ldy #0
-       lda (zs), y
        bne +
        iny
        bne -
        inc zs + 1
        ldy #63
-       lda (zs), y
        bne +
        dey
        bpl -
        lda rowlo, x            ; and 40 of papers
        sta zs
        lda rowhi, x
        sec
        sbc #>(SCREEN - ABG)
        sta zs + 1
        ldy #39
-       lda (zs), y
        bne +
        dey
        bpl -
        lda #0                  ; (empty: Z set)
+       rts
++      lda rowlo, x            ; PETSCII: spaces
        sta zs
        lda rowhi, x
        sta zs + 1
        ldy #39
-       lda (zs), y
        cmp #$20
        bne +
        dey
        bpl -
        lda #0
+       rts

; sbpet: a byte to the KERNAL (PETSCII): keep what it would scroll away
; or clear. A, X kept
sbpet   pha
        cmp #$93                ; CLR
        bne +
        jsr sbsnap
        jsr rowsall
        jmp sbpret
+       cmp #$20                ; a character: its row's case is the
        bcc +                   ; screen's now
        cmp #$80
        bcc ++
        cmp #$a0
        bcc +
++      ldx $d6
        lda $d018
        sta rowcase, x
        pla
        pha
+       ldx $d6                 ; on the last row:
        cpx #24
        bne sbpret
        cmp #$0d                ; RETURN, shifted, CRSR down: a scroll
        beq ++
        cmp #$8d
        beq ++
        cmp #$11
        beq ++
        cmp #$20                ; a character in the last column: also
        bcc sbpret
        cmp #$80
        bcc +
        cmp #$a0
        bcc sbpret
+       lda $d3
        cmp #39
        bne sbpret
++      jsr sbrow0
sbpret  pla
        rts

; ------------------------------------------------------------------ looking back
; scrollb: C= F5. The screen to the REU's top lines; then CRSR up/down a
; line, F1/F7 a page, HOME the oldest; RUN/STOP, RETURN or C= F5 back
scrollb lda scount
        ora scount + 1
        bne +
        jmp tloop               ; (nothing kept yet)
+       jsr ahide
        lda $d018               ; (the board's case, back after)
        sta sblived
        lda #$90                ; the screen as it is, lines smax on
        jsr sblive
        lda #1
        sta sbon
        inc sdirty              ; (the bar: only Scroll lit)
        lda scount              ; at the bottom: the screen itself
        sta stop
        lda scount + 1
        sta stop + 1
        inc idirty
sbredraw
        jsr sbdraw
sbwait  jsr bgsync
        jsr GETIN
        beq sbwait
        cmp #$91                ; CRSR up: a line back
        bne +
        jsr sbup
        jmp sbredraw
+       cmp #$11                ; CRSR down: a line on
        bne +
        jsr sbdown
        jmp sbredraw
+       cmp #$85                ; F1: a page back
        bne +
        ldx #24
-       stx sbn
        jsr sbup
        ldx sbn
        dex
        bne -
        jmp sbredraw
+       cmp #$88                ; F7: a page on
        bne +
        ldx #24
-       stx sbn
        jsr sbdown
        ldx sbn
        dex
        bne -
        jmp sbredraw
+       cmp #$13                ; HOME: the oldest
        bne +
        lda #0
        sta stop
        sta stop + 1
        jmp sbredraw
+       cmp #$03                ; RUN/STOP, RETURN, C= F5: back
        beq +
        cmp #$0d
        beq +
        cmp #$8b
        beq +
        jmp sbwait
+       lda #0                  ; no font switches; the board's case
        sta sbsn
        lda sblived
        sta $d018
        lda #$91                ; the screen back as it was
        jsr sblive
        lda #0
        sta sbon
        inc idirty
        inc sdirty
        jsr bgall
        jsr ashow
        jmp tloop
sbn     !byte 0
sblived !byte D018_TERM

sbup    lda stop
        ora stop + 1
        beq +
        lda stop
        bne ++
        dec stop + 1
++      dec stop
+       rts
sbdown  lda stop
        cmp scount
        lda stop + 1
        sbc scount + 1
        bcs +
        inc stop
        bne +
        inc stop + 1
+       rts

; sblive: the screen's 25 rows to (A = $90) or from ($91) lines smax on
sblive  sta sbcmd
        lda #1
        sta rlive
        ldx #0
-       stx rr3
        txa
        clc
        adc smax
        sta rl
        lda smax + 1
        adc #0
        sta rl + 1
        lda sbcmd
        jsr rrow
        ldx rr3
        inx
        cpx #25
        bne -
        lda #0
        sta rlive
        rts
sbcmd   !byte 0

; sbdraw: rows 0-24 from line stop on: the kept lines (oldest first),
; then the screen's own
sbdraw  ldx #0
--      stx rr3
        txa                     ; v = stop + row
        clc
        adc stop
        sta rv
        lda stop + 1
        adc #0
        sta rv + 1
        lda rv                  ; past the kept ones: the screen's row
        sec
        sbc scount
        tax
        lda rv + 1
        sbc scount + 1
        bcc +
        txa
        clc
        adc smax
        sta rl
        lda smax + 1
        adc #0
        sta rl + 1
        jmp ++
+       lda shead               ; kept line: shead - scount + v, round smax
        sec
        sbc scount
        sta rl
        lda shead + 1
        sbc scount + 1
        sta rl + 1
        lda rl
        clc
        adc rv
        sta rl
        lda rl + 1
        adc rv + 1
        sta rl + 1
        bit rl + 1              ; (below 0: + smax)
        bpl +
        lda rl
        clc
        adc smax
        sta rl
        lda rl + 1
        adc smax + 1
        sta rl + 1
        jmp ++
+       lda rl                  ; (smax and past: - smax)
        cmp smax
        lda rl + 1
        sbc smax + 1
        bcc ++
        lda rl
        sbc smax
        sta rl
        lda rl + 1
        sbc smax + 1
        sta rl + 1
++      ldx rr3
        lda #$91
        jsr rrow
        ldx rr3
        inx
        cpx #25
        beq +
        jmp --
+       jsr sbcase              ; (PETSCII: each row in its own case)
        jsr bgall               ; (ANSI's papers drawn again)
        lda scount              ; how far back, on the info line
        sec
        sbc stop
        sta sback
        lda scount + 1
        sbc stop + 1
        sta sback + 1
        inc idirty
        rts
rv      !word 0

; sbcase: PETSCII rows kept in the other case: the top row's case for the
; screen, and a font switch (the raster interrupt) where it changes
sbcase  lda amode
        bne +++
        sei
        lda #0
        sta sbsn
        lda rcases
        sta sbtopd
        sta $d018
        ldx #1
-       lda rcases, x
        cmp rcases - 1, x
        beq +
        ldy sbsn
        sta sbsd, y
        txa                     ; row X's first line: 51 + 8 * X
        asl
        asl
        asl
        clc
        adc #51
        sta sbsl, y
        inc sbsn
+       inx
        cpx #25
        bne -
        cli
+++     rts
sbsn    !byte 0                 ; font switches (0: none, or not looking)
sbi     !byte 0                 ; the next one
sbtopd  !byte D018_TERM         ; the top row's
sbsl    !fill 24, 0             ; at the start of line
sbsd    !fill 24, 0             ; this $d018

shead   !word 0                 ; the next line to write
scount  !word 0                 ; lines kept
smax    !word 0                 ; lines the REU holds (0: no REU)
stop    !word 0                 ; looking back: the top row's line
sback   !word 0                 ; how far back that is
sbon    !byte 0                 ; 1: looking back

; ------------------------------------------------------------------ the call's bytes
; Everything the board sends, as it came (telnet's included), kept in the
; REU's second half from the call's start, the oldest giving way when it's
; full: the session page's F5 saves it to a file (bufsave)

; rqop: rqlen bytes between the C64 at rqsrc and the REU at rq (in the
; bytes' half, round at its end), command rqcmd ($90 keep, $91 fetch); rq
; and rqsrc move on. A 64K bank's end splits it
rqop    lda rqlen
        bne +
        rts
+       sta rqm
        lda rq                  ; past the bank's end? then to it only
        clc
        adc rqlen
        lda rq + 1
        adc #0
        bcc +
        lda #0
        sec
        sbc rq
        sta rqm
+       lda rq
        sta REUADR
        lda rq + 1
        sta REUADR + 1
        lda rq + 2
        clc
        adc rb0
        sta REUADR + 2
        lda rqsrc
        sta REUC64
        lda rqsrc + 1
        sta REUC64 + 1
        lda rqm
        sta REULEN
        lda #0
        sta REULEN + 1
        sta REUCTL
        lda rqcmd
        sta REUCMD
        lda rqsrc               ; on by rqm
        clc
        adc rqm
        sta rqsrc
        bcc +
        inc rqsrc + 1
+       lda rqlen
        sec
        sbc rqm
        sta rqlen
        lda rq
        clc
        adc rqm
        sta rq
        bcc rqnext
        inc rq + 1
        bne rqnext
        inc rq + 2              ; the next bank, round at the end
        lda rq + 2
        cmp rbn
        bcc rqnext
        lda #0
        sta rq + 2
rqnext  jmp rqop
rq      !byte 0, 0, 0
rqsrc   !word 0
rqlen   !byte 0
rqm     !byte 0
rqcmd   !byte 0

; rawadd: X bytes at A/Y kept (netread: what just came)
rawadd  sta rqsrc
        sty rqsrc + 1
        stx rqlen
        lda rbn
        bne +
        rts
+       lda rqlen
        clc                     ; kept: + n, up to the half's size
        adc rawn
        sta rawn
        bcc +
        inc rawn + 1
        bne +
        inc rawn + 2
        lda rawn + 2
        cmp rbn
        bcc +
        lda #1
        sta rfull
+       ldx #2
-       lda rawp, x
        sta rq, x
        dex
        bpl -
        lda #$90
        sta rqcmd
        jsr rqop
        ldx #2
-       lda rq, x
        sta rawp, x
        dex
        bpl -
        rts

rawp    !byte 0, 0, 0           ; where the next byte goes
rawn    !byte 0, 0, 0           ; how many kept (until rfull)
rfull   !byte 0                 ; 1: full, the oldest at rawp
rb0     !byte 0                 ; the half's first bank, and its banks
rbn     !byte 0

; bufline (the session page): row 12, what's kept
bufline +put 12, 2, MGREY, t_buf
        lda #12
        sta prow
        lda #13
        sta pcolm
        lda #LGREY
        sta pcl
        lda rbn
        bne +
        lda #<t_bufnone         ; (no REU)
        sta dp
        lda #>t_bufnone
        sta dp + 1
        jmp prints
+       lda rawn
        sta num
        lda rawn + 1
        sta num + 1
        lda rawn + 2
        sta num + 2
        lda rfull
        beq +
        lda #0                  ; full: the half's size
        sta num
        sta num + 1
        lda rbn
        sta num + 2
+       jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #<t_bytes2
        sta dp
        lda #>t_bytes2
        sta dp + 1
        jmp prints

; bufsave: F5 on the session page: everything kept, oldest first, to
; downloads/<board>-MMDD-HHMM.ans (.seq for PETSCII boards, C64 80's too)
bufsave lda ok_uci              ; (no command interface: no file)
        beq +
        lda rbn
        beq +
        lda rfull
        ora rawn
        ora rawn + 1
        ora rawn + 2
        bne ++
+       +put 15, 2, YELLOW, t_bufempty
        rts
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
+++     ldx fnx                 ; .ans or .seq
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
+       +put 15, 2, LGREY, t_saving2
        jsr cdhome              ; downloads/
        lda #<s_dl
        sta zs
        lda #>s_dl
        sta zs + 1
        jsr cdstr
        lda #$02                ; OPEN_FILE: write, create always
        jsr dos
        lda #$0a
        jsr addch
        lda #<fname
        sta zs
        lda #>fname
        sta zs + 1
        jsr addstr
        jsr dosok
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
        +put 15, 2, GREEN, t_saved2
        lda #<fname
        sta dp
        lda #>fname
        sta dp + 1
        lda #16                 ; (the name on the line under it)
        sta prow
        lda #2
        sta pcolm
        lda #WHITE
        sta pcl
        jmp prints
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
bsfail  +put 15, 2, LRED, t_bsfail
        rts
brem    !byte 0, 0, 0
bn      !byte 0
fnx     !byte 0
fname   !fill 32, 0
; the date's characters at RXBUF ("2026/12/13 20:05:22"): 0 a dash, $ff
; the end
fnpos   !byte 0, 5, 6, 8, 9, 0, 11, 12, 14, 15, $ff
t_extseq !raw ".seq", 0, ".ans", 0
t_buf   !raw "Buffer", 0
t_bufnone !raw "No REU", 0
t_bytes2 !raw " bytes", 0
t_bufempty !raw "Nothing kept yet.", 0
t_saving2 !raw "Saving...           ", 0
t_saved2 !raw "Saved in downloads/:", 0
t_bsfail !raw "Couldn't save it to downloads/", 0
t_bsave !raw "Save", 0
