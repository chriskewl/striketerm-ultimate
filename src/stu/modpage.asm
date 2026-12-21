; StrikeTerm Ultimate - CONFIG's page 2: Modules (st-ultimate.ovl's part
; 9, at OVL). Each module start-up found (modboot.asm's list, in the REU):
; On / Off (from the next start-up), and [Config] for one with its own
; settings page, which runs at STMPAGE (above this part) with this part's
; services (stmapi.asm). F1 writes modules/modules.ini; - goes back to
; page 1, F8 to the board list.
; by Chris Kewl

MPROW   = 4                     ; the first module's row
MPNAME  = 3
MPVAL   = 16
MPCFG   = 21
MPTAB   = OVLEND - $100         ; the list (modboot's MODTAB: 5 x 32, the
MPHDR   = MPTAB + $a0           ; count at $f0); a module's first 72 bytes
                                ; (mphdr) in the room between
MPKEEP  = $e8                   ; STMPAGE's 2K kept meanwhile: the REU's
                                ; bank 0 from $e800 (SVREU's after it)

        ; the services (S_TEXT ... at OVL + 5: stmapi.asm)
        jmp mstext
        jmp mskey
        jmp msclear
        jmp mstip
        jmp msrev

; modpage: the page
modpage lda #MODBANK            ; the list from the REU
        ldx #>MODTAB
        ldy #>MPTAB
        lda #1
        jsr mpget
        lda #0
        sta mpf
        sta mpcol
mpredraw
        jsr cls
        jsr header
        lda #<t_cfgt
        sta dp
        lda #>t_cfgt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +put 3, 1, WHITE, t_mpmods
        lda #0
        sta mpi
-       lda mpi
        cmp MPTAB + $f0
        bcs +
        jsr mprow
        inc mpi
        bne -
+       lda MPTAB + $f0         ; a line under the list
        clc
        adc #MPROW + 1
        sta prow
        lda #MPNAME
        sta pcolm
        lda #MGREY
        sta pcl
        lda #<t_mpnext
        ldx MPTAB + $f0
        bne +
        lda #<t_mpnone
+       sta dp
        lda #>t_mpnone
        sta dp + 1
        jsr prints
++      jsr mptip
        lda #<t_mpband
        sta dp
        lda #>t_mpband
        sta dp + 1
        ldx #22
        lda #LBLUE
        jsr bar
        lda #<mpcaps
        ldy #>mpcaps
        jsr keycaps

mpkeys  jsr GETIN
        beq mpkeys
        ldx MPTAB + $f0         ; (none: only F1, -, F8)
        beq mpfixed
        cmp #$11                ; CRSR down / up: the next module
        bne +
        ldx mpf
        inx
        cpx MPTAB + $f0
        bcs mpkeys
        stx mpf
        lda #0
        sta mpcol
        jmp mpredraw
+       cmp #$91
        bne +
        ldx mpf
        beq mpkeys
        dec mpf
        lda #0
        sta mpcol
        jmp mpredraw
+       cmp #$1d                ; CRSR right: [Config], if it has one
        bne +
        jsr mphascfg
        beq mpkeys
        lda #1
        sta mpcol
        jmp mpredraw
+       cmp #$9d                ; CRSR left: back to the value
        bne +
        lda #0
        sta mpcol
        jmp mpredraw
+       cmp #$0d                ; RETURN / space: On <-> Off, or its page
        beq +
        cmp #' '
        bne mpfixed
+       lda mpcol
        bne mprun
        lda mpf
        sta mpi
        jsr mpent
        ldy #M_ON
        lda (zs), y
        eor #1
        sta (zs), y
        lda #1
        sta mpdirty
        jsr mpput
        jmp mpredraw
mpfixed cmp #$85                ; F1: modules.ini written
        bne +
        jsr mpsave              ; (its note stays: no redraw)
        jmp mpkeys
+       cmp #'-'                ; -: page 1
        bne +
        jmp config
+       cmp #$8c                ; F8 / <-: the board list (what was
        beq +                   ; changed stays for F1, this session)
        cmp #$5f
        beq *+5
        jmp mpkeys
+       jmp boardlist

; mprun: module mpf's own page: its page image to STMPAGE, its settings
; to STMSET, run; its settings back
mprun   lda mpf
        sta mpi
        jsr mpent
        jsr mphdr               ; (dp: its header)
        ldy #63                 ; the page image's length (768 at most)
        lda (dp), y
        sta mpglen
        iny
        lda (dp), y
        sta mpglen + 1
        ldy #61                 ; it starts at 128 + the slot image's length
        lda (dp), y
        clc
        adc #128
        sta mpsrc
        iny
        lda (dp), y
        adc #0
        sta mpt
        ldy #M_PAGE
        lda (zs), y
        clc
        adc mpt
        sta mpsrc + 1
        lda #$90                ; what's at STMPAGE kept meanwhile
        jsr mpkeep
        ldy #M_SET              ; its settings
        ldx #0
-       lda (zs), y
        sta STMSET, x
        iny
        inx
        cpx #8
        bne -
        jsr mpfetch             ; (the REU's registers moved on: again)
        jsr STMPAGE
        lda #$91                ; STMPAGE's own back
        jsr mpkeep
        lda mpf                 ; and its settings back
        sta mpi
        jsr mpent
        ldy #M_SET
        ldx #0
-       lda STMSET, x
        cmp (zs), y
        beq +
        sta (zs), y
        lda #1
        sta mpdirty
+       iny
        inx
        cpx #8
        bne -
        jsr mpput
        jmp mpredraw

; mpfetch: the page image (mpsrc in bank MODBANK, mpglen long) to STMPAGE
mpfetch lda mpsrc
        sta REUADR
        lda mpsrc + 1
        sta REUADR + 1
        lda #MODBANK
        sta REUADR + 2
        lda #<STMPAGE
        sta REUC64
        lda #>STMPAGE
        sta REUC64 + 1
        lda mpglen
        sta REULEN
        lda mpglen + 1
        sta REULEN + 1
        lda #0
        sta REUCTL
        lda #$91
        sta REUCMD
        rts
; mpkeep: STMPAGE's 2K to ($90) or from ($91) the REU (bank 0, MPKEEP)
mpkeep  ldx #0
        stx REUC64
        stx REUADR
        stx REULEN
        stx REUCTL
        stx REUADR + 2
        ldx #>STMPAGE
        stx REUC64 + 1
        ldx #MPKEEP
        stx REUADR + 1
        ldx #8
        stx REULEN + 1
        sta REUCMD
        rts
mpsrc   !word 0

; mprow: module mpi's row: name, On / Off, [Config]
mprow   lda mpi
        clc
        adc #MPROW
        sta prow
        jsr mphdr
        lda dp                  ; its name: at 7 in the header
        clc
        adc #7
        sta dp
        lda mpi
        cmp mpf
        bne +
        lda #MPNAME             ; the one on: the cyan bar to the value
        sta pcolm
        lda #CYAN
        sta pcl
        lda #$a0
        ldx #MPVAL - 1 - MPNAME
        jsr fillrow
        lda #$80
        sta prev
        jmp ++
+       lda #LGREY
        sta pcl
++      lda #MPNAME
        sta pcolm
        jsr mpname
        lda #0
        sta prev
        jsr mpent               ; On / Off
        ldy #M_ON
        lda (zs), y
        tax
        lda mponlo, x
        sta dp
        lda mponhi, x
        sta dp + 1
        lda #WHITE
        sta pcl
        lda #MPVAL
        sta pcolm
        lda mpi
        cmp mpf
        bne +
        lda mpcol
        bne +
        lda #MPVAL - 1          ; the one on: <value>, reversed pink
        sta pcolm
        jsr mpsel
        jmp ++
+       jsr prints
++      jsr mphascfg            ; the Config button: reversed grey, pink
        beq +                   ; when the cursor's on it
        lda #MPCFG
        sta pcolm
        lda #<t_mpcfg
        sta dp
        lda #>t_mpcfg
        sta dp + 1
        ldx #MGREY
        lda mpi
        cmp mpf
        bne ++
        lda mpcol
        beq ++
        ldx #LRED
++      stx pcl
        lda #$80
        sta prev
        jsr prints
        lda #0
        sta prev
+       rts
; mpsel: <the text at dp>, reversed pink, at prow / pcolm
mpsel   lda #LRED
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
; mpname: the header's name at dp (16 at most) at prow / pcolm
mpname  ldy #0
-       lda (dp), y
        beq +
        sty mpt
        jsr asc2scr
        ora prev
        jsr putc
        ldy mpt
        iny
        cpy #16
        bne -
+       rts

; mptip: the tooltip: module mpf's line (at 23 in its header)
mptip   lda #21
        sta prow
        lda #1
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$a0
        ldx #38
        jsr fillrow
        lda MPTAB + $f0
        beq +
        lda mpf
        sta mpi
        jsr mphdr
        lda dp
        clc
        adc #23
        sta dp
        lda mpcol               ; (on [Config]: "Its own settings.")
        beq ++
        lda #<t_mpown
        sta dp
        lda #>t_mpown
        sta dp + 1
++      lda #21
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
+       rts

; mphascfg: Z clear if module mpf (mpi for mprow) has a page image
mphascfg
        jsr mphdr
        ldy #4
        lda (dp), y
        and #2
        rts

; mpent: zs = list entry mpi; mphdr: dp = module mpi's header
mpent   lda mpi
        asl
        asl
        asl
        asl
        asl
        clc
        adc #<MPTAB
        sta zs
        lda #>MPTAB
        adc #0
        sta zs + 1
        rts
mphdr   jsr mpent               ; (zs: its entry, kept)
        ldy #M_PAGE
        lda (zs), y
        tax
        ldy #>MPHDR
        lda #<MPHDR
        sta mpdst
        jsr mphalf
        lda #<MPHDR
        sta dp
        lda #>MPHDR
        sta dp + 1
        rts

; mpget: A pages from REU page X (bank MODBANK) to page Y; mphalf: 72
; bytes from REU page X to Y's page, mpdst its low byte
mpget   sta REULEN + 1
        lda #0
        sta REULEN
        sta REUC64
        beq +
mphalf  lda #72
        sta REULEN
        lda #0
        sta REULEN + 1
        lda mpdst
        sta REUC64
+       stx REUADR + 1
        sty REUC64 + 1
        lda #0
        sta REUADR
        sta REUCTL
        lda #MODBANK
        sta REUADR + 2
        lda #$91
        sta REUCMD
        rts
; mpput: the list back to the REU (what's changed kept this session)
mpput   lda #<MPTAB
        sta REUC64
        lda #>MPTAB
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
        rts

; mpsave: modules/modules.ini: a line a module, name=on or name=off, then
; its 8 settings (,n each)
mpsave  jsr cdhome
        bcs mpsfail
        lda #<s_mpmods
        sta zs
        lda #>s_mpmods
        sta zs + 1
        jsr cdstr
        bcs mpsfail
        lda #$02                ; OPEN_FILE: write, create always
        jsr dos
        lda #$0a
        jsr addch
        lda #<s_mpini
        sta zs
        lda #>s_mpini
        sta zs + 1
        jsr addstr
        jsr dosok
        bcs mpsfail
        jsr wsthead             ; the header line
        lda #0
        sta mpi
-       lda mpi
        cmp MPTAB + $f0
        bcs +
        jsr mpline
        inc mpi
        bne -
+       jsr fclose
        lda #0
        sta mpdirty
        +put 20, MPNAME, LGREEN, t_mpsaved
        jmp cdhome
mpsfail +put 20, MPNAME, LRED, t_mpfail
        jmp cdhome
; wsthead / mpline: a WRITE_DATA each
wsthead lda #$05
        jsr dos
        lda #0
        jsr addch
        jsr addch
        lda #<s_mphead
        sta zs
        lda #>s_mphead
        sta zs + 1
        jsr addstr
        jmp dosok
mpline  lda #$05                ; WRITE_DATA
        jsr dos
        lda #0
        jsr addch
        jsr addch
        jsr mpent               ; name
        jsr addstr
        ldy #M_ON
        lda (zs), y
        tax
        lda mpwlo, x
        sta zs
        lda mpwhi, x
        sta zs + 1
        jsr addstr
        lda #M_SET
        sta mpt
-       lda #','
        jsr addch
        jsr mpent
        ldy mpt
        lda (zs), y
        jsr mpnum
        inc mpt
        lda mpt
        cmp #M_SET + 8
        bne -
        lda #$0a
        jsr addch
        jmp dosok
; mpnum: A (0-255) in digits, added to the command
mpnum   ldx #0
        stx mpnf
        ldy #100
        jsr mpdig
        ldy #10
        jsr mpdig
        ora #'0'
        jmp addch
mpdig   sty mpd
        ldy #'0' - 1
        sec
-       iny
        sbc mpd
        bcs -
        adc mpd
        cpy #'0'
        bne +
        ldx mpnf                ; (no leading zeros)
        beq ++
+       pha
        tya
        jsr addch
        pla
        inc mpnf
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
mstip   lda $fb
        pha
        lda $fc
        pha
        lda #21
        sta prow
        lda #1
        sta pcolm
        lda #MGREY
        sta pcl
        lda #$a0
        ldx #38
        jsr fillrow
        pla
        sta $fc
        pla
        sta $fb
        ldx #21
        ldy #2
        lda #MGREY
        jmp msrev

mpi     !byte 0
mpf     !byte 0                 ; the module the cursor is on
mpcol   !byte 0                 ; 0 its value, 1 its [Config]
mpdirty !byte 0
mpdst   !byte 0
mpt     !byte 0
mpd     !byte 0
mpnf    !byte 0
mpglen   !word 0
mponlo  !byte <t_off, <t_on
mponhi  !byte >t_off, >t_on
mpwlo   !byte <s_mpoff, <s_mpon
mpwhi   !byte >s_mpoff, >s_mpon
t_on    !raw "On", 0
t_off   !raw "Off", 0
t_mpmods !raw "Modules", 0
t_mpcfg !raw " Config ", 0
t_mpnone !raw "No modules in modules/.", 0
t_mpnext !raw "On or Off: from the next start-up.", 0
t_mpown !raw "Its own settings.", 0
t_mpband !raw "Modules - Page 2/2", 0
t_mppg1 !raw "Page 1", 0
mpcaps  !byte 23, 0, 3
        !word t_f1, t_save
        !byte 23, 15, 3
        !word t_minus, t_mppg1
        !byte 24, 0, 5
        !word t_crsr, t_fieldw
        !byte 24, 15, 7
        !word t_return, t_changw
        !byte 24, 32, 3
        !word t_f8, t_backw
        !byte 0
t_minus !raw "-", 0
t_mpsaved !raw "Saved in modules/modules.ini.", 0
t_mpfail !raw "Not saved.", 0
t_cfgt  !raw "Config", 0
t_changw !raw "Change", 0
s_mpmods !raw "modules", 0
s_mpini !raw "modules.ini", 0
s_mpon  !raw "=on", 0
s_mpoff !raw "=off", 0
s_mphead !raw "; StrikeTerm Ultimate modules - by Chris Kewl", $0a
        !raw "; name=on or off, then its 8 settings", $0a, 0

!source "keycaps.asm"
