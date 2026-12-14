; StrikeTerm Ultimate - CONFIG (F7 on the board list)
; by Chris Kewl
;
; Settings for every board, kept in st-ultimate.ini as a [config]
; section:
;   cursor=off | steady | blink     the terminal's cursor (off: the default)
;   view=ultimate | standard        the turbo at its top speed (64 MHz on a
;                                   C64U, 48 on a U64 Elite), or 1 MHz
;   statusbar=on | off              the sprite bar in the bottom border
;   speed=full | 38400 ... 300      how fast a board's text is shown, so art
;                                   drawn for a modem plays as it did
;   colors=pc | c64                 ANSI boards in the PC's 16 colors (the
;                                   palette: Ultimate 64 family, C64U) or
;                                   the C64's
;   list=all | favorites            the board list StrikeTerm starts on
; All default to 0, which is how 0.3 ran.

CFN     = 6                     ; fields
CFROW0  = 4                     ; on rows 4, 6, 8
CFVAL   = 14                    ; values from column 14

cfcur   !byte 0                 ; 0 off, 1 steady, 2 blinking
cfview  !byte 0                 ; 0 C64U, 1 standard
cfbar   !byte 0                 ; 0 on, 1 off
cfspd   !byte 0                 ; 0 full, 1-6 38400 19200 9600 2400 1200 300
cfpal   !byte 0                 ; 0 the PC's colors, 1 the C64's
cflist  !byte 0                 ; 0 all the boards at start, 1 favorites

; capply: the settings put to work
capply  jsr palmap               ; (ANSI's colors: palette.asm)
        inc idirty              ; (the info line shows the baud rate)
        lda cfcur
        sta curon
        lda ok_turbo            ; the view: only with a turbo to turn
        beq ++
        lda cfview
        bne +
        jsr turboon             ; C64U: 64 MHz, watched for again
        lda #0
        sta cview
        lda #1
        sta cvready
        sta cvcount
        rts
+       lda #$00                ; standard: 1 MHz, badline timing as usual
        sta $d031
++      lda #0
        sta cview
        sta cvready
        rts

; throt (the raster interrupt, once a frame): the baud rate's bytes for this
; frame added to allow (8.8, capped by ratecap: netread asks the Ultimate for
; no more than that, so the rest waits in its socket buffer, nothing lost)
throt   ldx cfspd
        beq thrret
        lda $02a6               ; PAL (1) or NTSC (0): 50 or 60 frames
        bne +
        txa
        ora #8
        tax
+       lda allowf
        clc
        adc ratelo, x
        sta allowf
        lda allow
        adc ratehi, x
        ldy cfspd               ; saved up while idle: a couple of frames
        bcs +                   ; worth at most, so text after a pause
        cmp ratecap, y          ; doesn't come in a burst
        bcc ++
+       lda #0                  ; (whole bytes only)
        sta allowf
        lda ratecap, y
++      sta allow
thrret  rts
ratecap !byte 0, 160, 80, 40, 10, 5, 2
allow   !byte 0
allowf  !byte 0
; bytes a frame, 8.8: (baud / 10) / 50 for PAL, then / 60 for NTSC
ratelo  !byte 0, $cd, $66, $33, $cd, $66, $9a, 0
        !byte 0, $00, $00, $00, $00, $00, $80, 0
ratehi  !byte 0, $4c, $26, $13, $04, $02, $00, 0
        !byte 0, $40, $20, $10, $04, $02, $00, 0

; netsub (netread): what came in taken off the allowance
netsub  lda cfspd
        beq +
        sei
        lda allow
        sec
        sbc rxlen
        bcs ++
        lda #0
++      sta allow
        cli
+       rts

; ablink (the terminal, waiting): a blinking cursor shown and taken away
; every 16 jiffies (the clock runs in the raster interrupt)
ablink  lda curon
        cmp #2
        bne +
        lda $a2
        and #$10
        cmp bphase
        beq +
        sta bphase
        cmp #0
        bne ++
        jmp ashow
++      jmp ahide
+       rts
bphase  !byte 0

; ------------------------------------------------------------------ the screen
config  lda cfcur               ; a copy to change: <- leaves it as it was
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
        lda #0
        sta cfld
        jsr cls
        jsr header
        lda #<t_cfgt
        sta dp
        lda #>t_cfgt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #0
        sta cfx
-       jsr cfield
        inc cfx
        lda cfx
        cmp #CFN
        bne -
        jsr chelp
        lda #<t_cfall
        sta dp
        lda #>t_cfall
        sta dp + 1
        ldx #22
        lda #LBLUE
        jsr bar
        +fkey 23, 0, t_f1, t_save, 1
        +fkeyw 23, 15, t_crsr, t_fieldw, 1, 5
        +fkeyw 23, 27, t_return, t_changw, 1, 7
        +fkey 24, 33, t_f8, t_backw, 1
ckeys   jsr GETIN
        beq ckeys
        cmp #$11                ; CRSR down / up: the next field
        bne +
        lda cfld
        cmp #CFN - 1
        beq ckeys
        sta clast
        inc cfld
        jmp cmoved
+       cmp #$91
        bne +
        lda cfld
        beq ckeys
        sta clast
        dec cfld
        jmp cmoved
+       cmp #$8c                ; F8 (or <-): back, nothing changed
        beq ++
        cmp #$5f
        bne +
++
        jmp boardlist
+       cmp #$85                ; F1: save, and use
        bne +
        jmp csave
+       cmp #$0d                ; RETURN, space, CRSR right: the next
        beq cnext               ; value; CRSR left: the one before
        cmp #' '
        beq cnext
        cmp #$1d
        beq cnext
        cmp #$9d
        beq cprev
        jmp ckeys
cnext   ldx cfld
        lda ccur, x
        clc
        adc #1
        cmp cfcount, x
        bcc +
        lda #0
+       jmp cset
cprev   ldx cfld
        lda ccur, x
        sec
        sbc #1
        bcs cset
        lda cfcount, x
        sec
        sbc #1
cset    ldy cfld                ; (no turbo: the view stays standard;
        cpy #1                  ; no palette: the C64's colors)
        bne +
        ldy ok_turbo
        bne +
        jmp ckeys
+       cpy #4
        bne +
        ldy palok
        bne +
        jmp ckeys
+       sta ccur, x
        lda cfld
        sta cfx
        jsr cfield
        jmp ckeys
cmoved  lda clast
        sta cfx
        jsr cfield
        lda cfld
        sta cfx
        jsr cfield
        jsr chelp
        jmp ckeys

; cfield: field cfx's line, its name and its value (white: the one on)
cfield  lda cfx
        asl
        clc
        adc #CFROW0
        sta prow
        lda #0
        sta pcolm
        lda #32
        ldx #40
        jsr fillrow
        ldx cfx
        lda #2
        sta pcolm
        lda #MGREY
        cpx cfld
        bne +
        lda #WHITE
+       sta pcl
        lda cnamelo, x
        sta dp
        lda cnamehi, x
        sta dp + 1
        jsr prints
        lda #CFVAL
        sta pcolm
        ldx cfx
        lda #LGREY
        cpx cfld
        bne +
        lda #WHITE
+       sta pcl
        cpx #1                  ; the view, on a machine without the turbo
        bne +
        lda ok_turbo
        bne +
        lda #DGREY
        sta pcl
        lda #<t_cvnone
        sta dp
        lda #>t_cvnone
        sta dp + 1
        jmp prints
+       cpx #4                  ; the colors, without the palette
        bne +
        lda palok
        bne +
        lda #DGREY
        sta pcl
        lda #<t_cpnone
        sta dp
        lda #>t_cpnone
        sta dp + 1
        jmp prints
+       lda cfbase, x           ; the value's text: table cfbase + value
        clc
        adc ccur, x
        tay
        lda cvallo, y
        sta dp
        lda cvalhi, y
        sta dp + 1
        jmp prints

; chelp: a line about the field
chelp   jsr eclr
        ldx cfld
        lda chelplo, x
        sta dp
        lda chelphi, x
        sta dp + 1
        lda #20
        sta prow
        lda #2
        sta pcolm
        lda #MGREY
        sta pcl
        jmp prints

; csave: the copy becomes the settings, put to work, and written to the file
csave   lda ccur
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
        jsr capply
        jmp esaved              ; (the edit screen's: saving, or its error)

; cwrite (inisave): the [config] section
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
        jmp wsend

; cfkey (iniline, in [config]): key=value, X at the key in lbuf
cfkey   lda lbuf, x
        jsr lower
        sta ckey1
        lda lbuf + 1, x
        jsr lower
        sta ckey2
-       lda lbuf, x             ; to the value: past the =, and spaces
        beq cfret
        inx
        cmp #'='
        bne -
-       lda lbuf, x
        cmp #' '
        bne +
        inx
        bne -
+       lda lbuf, x
        jsr lower
        sta cval1
        lda lbuf + 1, x
        jsr lower
        sta cval2
        lda ckey1
        cmp #'c'                ; cursor: off / steady / blink
        bne +
        lda ckey2               ; (colors: pc / c64)
        cmp #'o'
        bne cfcurs
        ldy #0
        lda cval1
        cmp #'c'
        bne ++
        iny
++      sty cfpal
        rts
cfcurs
        ldy #0
        lda cval1
        cmp #'s'
        bne ++
        ldy #1
++      cmp #'b'
        bne ++
        ldy #2
++      sty cfcur
cfret   rts
+       cmp #'l'                ; list: all / favorites
        bne +
        ldy #0
        lda cval1
        cmp #'f'
        bne ++
        iny
++      sty cflist
        rts
+       cmp #'v'                ; view: c64u / standard
        bne +
        ldy #0
        lda cval1
        cmp #'s'
        bne ++
        iny
++      sty cfview
        rts
+       cmp #'s'                ; speed / statusbar
        bne cfret
        lda ckey2
        cmp #'p'
        bne cfsbar
        ldy #6                  ; speed: by its first two letters
-       lda cval1
        cmp cspd1, y
        bne +
        lda cval2
        cmp cspd2, y
        beq ++
+       dey
        bne -
++      sty cfspd               ; (anything else: full)
        rts
cfsbar  ldy #0
        lda cval1
        cmp #'o'
        bne ++
        lda cval2
        cmp #'f'
        bne ++
        iny
++      sty cfbar
        rts
ckey1   !byte 0
ckey2   !byte 0
cval1   !byte 0
cval2   !byte 0

ccur    !byte 0                 ; the copy being changed (cursor, view,
cview2  !byte 0                 ; bar: in the fields' order)
cbar    !byte 0
cspd    !byte 0
cpal    !byte 0
clist   !byte 0
cfld    !byte 0
cfx     !byte 0
clast   !byte 0

cfcount !byte 3, 2, 2, 7, 2, 2  ; values a field has
cfbase  !byte 0, 3, 5, 7, 14, 16 ; its first in cvallo / cvalhi
cvallo  !byte <t_coff, <t_csteady, <t_cblink, <t_cv64, <t_cvstd, <t_con, <t_coff
        !byte <t_sfull, <t_s384, <t_s192, <t_s96, <t_s24, <t_s12, <t_s3
        !byte <t_cpc, <t_cc64, <t_call, <t_cfavs
cvalhi  !byte >t_coff, >t_csteady, >t_cblink, >t_cv64, >t_cvstd, >t_con, >t_coff
        !byte >t_sfull, >t_s384, >t_s192, >t_s96, >t_s24, >t_s12, >t_s3
        !byte >t_cpc, >t_cc64, >t_call, >t_cfavs
cnamelo !byte <t_cfcur, <t_cfview, <t_cfbar, <t_cfspd, <t_cfpal, <t_cflist
cnamehi !byte >t_cfcur, >t_cfview, >t_cfbar, >t_cfspd, >t_cfpal, >t_cflist
chelplo !byte <t_chcur, <t_chview, <t_chbar, <t_chspd, <t_chpal, <t_chlist
chelphi !byte >t_chcur, >t_chview, >t_chbar, >t_chspd, >t_chpal, >t_chlist
cspd1   !raw "f319213"          ; speed= in the ini: its first two letters
cspd2   !raw "u896420"          ; (full 38400 19200 9600 2400 1200 300)
cwcurlo !byte <s_off, <s_steady, <s_blink
cwcurhi !byte >s_off, >s_steady, >s_blink
cwviewlo !byte <s_c64u, <s_std
cwviewhi !byte >s_c64u, >s_std
cwbarlo !byte <s_on, <s_off
cwbarhi !byte >s_on, >s_off
cwspdlo !byte <s_full, <t_s384, <t_s192, <t_s96, <t_s24, <t_s12, <t_s3
cwspdhi !byte >s_full, >t_s384, >t_s192, >t_s96, >t_s24, >t_s12, >t_s3

t_cfgt  !raw "Config", 0
t_changw !raw "Change", 0
t_cfall !raw "Terminal Defaults", 0
t_cfcur !raw "Cursor", 0
t_cfview !raw "View", 0
t_cfbar !raw "Status bar", 0
t_coff  !raw "Off", 0
t_con   !raw "On", 0
t_csteady !raw "Steady", 0
t_cblink !raw "Blinking", 0
t_cv64  !raw "Ultimate, max speed", 0
t_cvstd !raw "Standard, 1 MHz", 0
t_cvnone !raw "Standard (no turbo here)", 0
t_chcur !raw "The terminal's cursor. Off by default.", 0
t_chview !raw "Ultimate: the turbo at full speed.", 0
t_cfspd !raw "Baud rate", 0
t_cfpal !raw "ANSI colors", 0
t_cpc   !raw "PC colors", 0
t_cc64  !raw "C64 colors", 0
t_cpnone !raw "C64 (no palette here)", 0
t_chpal !raw "PC: ANSI's 16 exact, via the palette.", 0
s_cfpal !raw "colors=", 0
s_cpc   !raw "pc", 0
s_cc64  !raw "c64", 0
t_chspd !raw "Slower: art plays as on a modem.", 0
t_sfull !raw "Full", 0
t_s384  !raw "38400", 0
t_s192  !raw "19200", 0
t_s96   !raw "9600", 0
t_s24   !raw "2400", 0
t_s12   !raw "1200", 0
t_s3    !raw "300", 0
t_chbar !raw "The board and time, under the screen.", 0
t_cflist !raw "Start list", 0
t_call  !raw "All", 0
t_cfavs !raw "Favorites", 0
t_chlist !raw "The list shown at start.", 0
s_cflist !raw "list=", 0
s_all   !raw "all", 0
s_favs  !raw "favorites", 0

s_cfsec !raw $0a, "[config]", $0a, 0
s_cfcur !raw "cursor=", 0
s_cfview !raw "view=", 0
s_cfbar !raw "statusbar=", 0
s_cfspd !raw "speed=", 0
s_full  !raw "full", 0
s_off   !raw "off", 0
s_on    !raw "on", 0
s_steady !raw "steady", 0
s_blink !raw "blink", 0
s_c64u  !raw "ultimate", 0
s_std   !raw "standard", 0
