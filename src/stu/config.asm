; StrikeTerm Ultimate - CONFIG (F7 on the board list)
; by Chris Kewl
;
; Three settings for every board, kept in striketerm-ultimate.ini as a
; [config] section:
;   cursor=off | steady | blink     the terminal's cursor (off: the default)
;   view=c64u | standard            C64U: the turbo at 64 MHz; standard: 1 MHz
;   statusbar=on | off              the sprite bar in the bottom border
; All three default to 0, which is how 0.3 ran.

CFN     = 3                     ; fields
CFROW0  = 4                     ; on rows 4, 6, 8
CFVAL   = 14                    ; values from column 14

cfcur   !byte 0                 ; 0 off, 1 steady, 2 blinking
cfview  !byte 0                 ; 0 C64U, 1 standard
cfbar   !byte 0                 ; 0 on, 1 off

; capply: the settings put to work
capply  lda cfcur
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
        +put 23, 11, MGREY, t_crsrf
        +put 23, 24, MGREY, t_cret
        +fkey 24, 0, t_larr, t_backw, 1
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
+       cmp #$5f                ; <- : back, nothing changed
        bne +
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
cset    ldy cfld                ; (no turbo: the view stays standard)
        cpy #1
        bne +
        ldy ok_turbo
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
+       cmp #'v'                ; view: c64u / standard
        bne +
        ldy #0
        lda cval1
        cmp #'s'
        bne ++
        iny
++      sty cfview
        rts
+       cmp #'s'                ; statusbar: on / off
        bne cfret
        ldy #0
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
cfld    !byte 0
cfx     !byte 0
clast   !byte 0

cfcount !byte 3, 2, 2           ; values a field has
cfbase  !byte 0, 3, 5           ; its first in cvallo / cvalhi
cvallo  !byte <t_coff, <t_csteady, <t_cblink, <t_cv64, <t_cvstd, <t_con, <t_coff
cvalhi  !byte >t_coff, >t_csteady, >t_cblink, >t_cv64, >t_cvstd, >t_con, >t_coff
cnamelo !byte <t_cfcur, <t_cfview, <t_cfbar
cnamehi !byte >t_cfcur, >t_cfview, >t_cfbar
chelplo !byte <t_chcur, <t_chview, <t_chbar
chelphi !byte >t_chcur, >t_chview, >t_chbar
cwcurlo !byte <s_off, <s_steady, <s_blink
cwcurhi !byte >s_off, >s_steady, >s_blink
cwviewlo !byte <s_c64u, <s_std
cwviewhi !byte >s_c64u, >s_std
cwbarlo !byte <s_on, <s_off
cwbarhi !byte >s_on, >s_off

t_cfgt  !raw "Config", 0
t_cret  !raw "RETURN: change", 0
t_cfall !raw "For every board", 0
t_cfcur !raw "Cursor", 0
t_cfview !raw "View", 0
t_cfbar !raw "Status bar", 0
t_coff  !raw "Off", 0
t_con   !raw "On", 0
t_csteady !raw "Steady", 0
t_cblink !raw "Blinking", 0
t_cv64  !raw "C64U, 64 MHz", 0
t_cvstd !raw "Standard, 1 MHz", 0
t_cvnone !raw "Standard (no turbo here)", 0
t_chcur !raw "The terminal's cursor. Off by default.", 0
t_chview !raw "C64U: the turbo on. Standard: 1 MHz.", 0
t_chbar !raw "The board and time, under the screen.", 0

s_cfsec !raw $0a, "[config]", $0a, 0
s_cfcur !raw "cursor=", 0
s_cfview !raw "view=", 0
s_cfbar !raw "statusbar=", 0
s_off   !raw "off", 0
s_on    !raw "on", 0
s_steady !raw "steady", 0
s_blink !raw "blink", 0
s_c64u  !raw "C64U", 0
s_std   !raw "standard", 0
