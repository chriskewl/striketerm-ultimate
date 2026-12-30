; StrikeTerm Ultimate - CONFIG (F7 on the board list)
; by Chris Kewl
;
; Settings for every board, kept in stu.ini as a [config]
; section:
;   cursor=off | steady | blink     the terminal's cursor (off: the default)
;   view=ultimate | standard        the turbo at its top speed (64 MHz on a
;                                   C64U, 48 on a U64 Elite), or 1 MHz
;   statusbar=on | horizontal | vertical | rows | off   where the bars are:
;                                   the top and bottom borders, the side
;                                   ones (read across, or turned), or the
;                                   screen's first and last rows
;   bargap=none | half | full       how far border bars are from the text
;   barstart=show | hide            the bars, as a call starts (CTRL + F1
;                                   after that)
;   speed=full | 38400 ... 300      how fast a board's text is shown, so art
;                                   drawn for a modem plays as it did
;   colors=pc | c64                 ANSI boards in the PC's 16 colors (the
;                                   palette: Ultimate 64 family, C64U) or
;                                   the C64's
;   list=all | favorites            the board list StrikeTerm starts on
;   saver=stu | rainbow64 | clock | none    the screen saver
;   delay=1 | 2 | 5 | 10 | 30       minutes idle before it starts
;   terminalsaver=on                on a live call's own screen too
;   after=board | results          after a good transfer: back to the
;                                   board, or the results page
;   modem=off | de00 | df80 | up9600   the modem's ACIA (6551): the Ultimate's
;                                   modem emulation, a SwiftLink or Turbo232;
;                                   or a UP9600 on the user port
;   portspeed=38400 ... 2400         the ACIA's speed (a real one's)
;   flowcontrol=rtscts | none        RTS/CTS: the modem waits when STU's full
;   nocarrier=hide | show            the modem's NO CARRIER at a call's end
; All default to 0, which is how 0.3 ran, but the delay: 5 minutes.

CFN     = 16                    ; fields
CF_BAR  = 1                     ; (the Status Bar Editor: a page, no value)
CF_SPD  = 3                     ; (the speeds: CRSR right goes up)
CF_MBAUD = 7
CF_VIEW = 4                     ; (the Ultimate's: grey without its turbo,
CF_PAL  = 5                     ; its palette)
CF_SAV  = 13                    ; the saver, its delay (the delay grey and
CF_DEL  = 14                    ; skipped with no saver)
CF_SVT  = 15                    ; the saver on a live call's own screen (so too)
CFROW0  = 2                     ; (cfgpage's cfrow: 2, 4 ... 20; tooltip 21)
CFVAL   = 15                    ; values from column 15

cfbar   !byte 0                 ; 0 top and bottom, 1 the sides (across), 2
                                ; (turned), 3 first and last rows, 4 off
cfgap   !byte 1                 ; Border Gap: 0 none, 1 half, 2 full (these
                                ; two: the editor's; below, CONFIG's list)
cfcur   !byte 0                 ; 0 off, 1 steady, 2 blinking
        !byte 0                 ; (Status Bar: the editor)
cfbst   !byte 0                 ; the bars as a call starts: 0 shown, 1 not
cfspd   !byte 0                 ; 0 full, 1-6 38400 19200 9600 2400 1200 300
cfview  !byte 0                 ; 0 C64U, 1 standard
cfpal   !byte 0                 ; 0 the PC's colors, 1 the C64's
!ifdef UPTEST { UPDEF = 3 } else { UPDEF = 0 }
cfmodem !byte UPDEF               ; 0 no modem, 1 an ACIA at $DE00, 2 at $DF80,
                                ; 3 a UP9600
cfmbaud !byte 0                 ; its speed: 0 38400, 1 19200, 2 9600, 3 2400
cfmflow !byte 0                 ; its flow control: 0 RTS/CTS, 1 none
cfmnoc  !byte 0                 ; its NO CARRIER: 0 hidden, 1 shown
cfaft   !byte 0                 ; 0 back to the board, 1 the results
cfauto  !byte 0                 ; 0 on: Zmodem/Kermit/Multi-Punter start alone
cflist  !byte 0                 ; 0 all the boards at start, 1 favorites
cfsav   !byte 0                 ; 0 Logo, 1 Rainbow 64, 2 Clock, 3 none
cfdel   !byte 2                 ; 1, 2, 5, 10, 30 minutes
cfsvt   !byte 0                 ; 1: on a live call's own screen too
!ifndef UPCOLS { UPCOLS = 0 }
cfcols  !byte UPCOLS                 ; List Columns: 0 one, 1 two
cfaskr  !byte 0                 ; Ask to Remove: 0 asks, 1 not
cfdirty !byte 0                 ; 1: settings in use (CONFIG's F8) not saved
wsset   !byte 0                 ; 1: the next save (inisave) is the settings
                                ; file (resident: overlays share OVL)

; capply: the settings put to work
capply  jsr palmap               ; (ANSI's colors: palette.asm)
        inc sdirty              ; (the bar's sprites: sdraw)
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
        cmp #'a'                ; after: board / results
        bne +
        lda ckey2               ; (autostart: on / off)
        cmp #'u'
        bne cfaftk
        ldy #0
        lda cval2
        cmp #'f'
        bne ++
        iny
++      sty cfauto
        rts
cfaftk  ldy #0
        lda cval1
        cmp #'r'
        bne ++
        iny
++      sty cfaft
        rts
+       cmp #'c'                ; cursor: off / steady / blink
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
+       cmp #'m'                ; modem: off / de00 / df80
        bne +
        ldy #0
        lda cval1
        cmp #'u'
        bne *+4
        ldy #3
        cmp #'d'
        bne ++
        iny
        lda cval2
        cmp #'e'
        beq ++
        iny
++      sty cfmodem
        rts
+       cmp #'f'                ; flowcontrol: rtscts / none
        bne +
        jmp cfflow              ; (stu.asm's: nocarrier too)
+       cmp #'b'                ; bargap, barstart
        bne +
        jmp cfbars
+       cmp #'t'                ; terminalsaver: off / on
        bne +
        ldy #0
        lda cval2
        cmp #'n'
        bne ++
        iny
++      sty cfsvt
        rts
+       cmp #'n'                ; nocarrier: hide / show
        bne +
        jmp cfnoc
+       cmp #'p'                ; portspeed: 38400 / 19200 / 9600 / 2400
        bne +
        ldy #3
-       lda cval1
        cmp cpsp, y
        beq ++
        dey
        bne -
++      sty cfmbaud             ; (anything else: 38400)
        rts
cpsp    !raw "3192"
+       cmp #'v'                ; view: c64u / standard
        bne +
        ldy #0
        lda cval1
        cmp #'s'
        bne ++
        iny
++      sty cfview
        rts
+       cmp #'d'                ; delay: 1 2 5 10 30 (minutes)
        bne +
        ldy #4
-       lda cval1
        cmp cdel1, y
        bne ++
        lda cval2
        cmp cdel2, y
        beq +++
++      dey
        bpl -
        ldy #2                  ; (anything else: 5)
+++     sty cfdel
        rts
+       cmp #'s'                ; speed / statusbar / saver
        beq *+5
        jmp cfret
        lda ckey2
        cmp #'a'
        bne +
        ldy #0                  ; saver: stu / rainbow64 / clock / none
        lda cval1
        cmp #'r'
        bne ++
        ldy #1
++      cmp #'c'
        bne ++
        ldy #2
++      cmp #'n'
        bne ++
        ldy #3
++      sty cfsav
        rts
+       cmp #'p'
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
cfsbar  ldy #B_OFF              ; by a letter: On, Horizontal, Vertical,
-       lda cbarc, y            ; Rows, oFf
        cmp cval1
        beq +
        cmp cval2
        beq +
        dey
        bpl -
        iny                     ; (anything else: on)
+       sty cfbar
        rts
ckey1   !byte 0
ckey2   !byte 0
cval1   !byte 0
cval2   !byte 0

cspd1   !raw "f319213"          ; speed= in the ini: its first two letters
cspd2   !raw "u896420"          ; (full 38400 19200 9600 2400 1200 300)
cwcurlo !byte <s_off, <s_steady, <s_blink
cwcurhi !byte >s_off, >s_steady, >s_blink
cwviewlo !byte <s_c64u, <s_std
cwviewhi !byte >s_c64u, >s_std
cbarc   !raw "nhvrf"            ; statusbar= in the ini
cwspdlo !byte <s_full, <t_s384, <t_s192, <t_s96, <t_s24, <t_s12, <t_s3
cwspdhi !byte >s_full, >t_s384, >t_s192, >t_s96, >t_s24, >t_s12, >t_s3

s_cfpal !raw "colors=", 0
s_cpc   !raw "pc", 0
s_cc64  !raw "c64", 0
t_s384  !raw "38400", 0
t_s192  !raw "19200", 0
t_s96   !raw "9600", 0
t_s24   !raw "2400", 0
t_s12   !raw "1200", 0
t_s3    !raw "300", 0
s_cflist !raw "list=", 0
s_cfsav !raw "saver=", 0
s_stu   !raw "stu", 0
svinilo !byte <s_stu, <s_rb64, <s_clock, <s_none
svinihi !byte >s_stu, >s_rb64, >s_clock, >s_none
s_clock !raw "clock", 0
s_rb64  !raw "rainbow64", 0
s_none  !raw "none", 0
s_cfdel !raw "delay=", 0
s_d1    !raw "1", 0
s_d2    !raw "2", 0
s_d5    !raw "5", 0
s_d10   !raw "10", 0
s_d30   !raw "30", 0
cwdello !byte <s_d1, <s_d2, <s_d5, <s_d10, <s_d30
cwdelhi !byte >s_d1, >s_d2, >s_d5, >s_d10, >s_d30
cdel1   !raw "12513"            ; delay= in the ini: its first two characters
cdel2   !byte 0, 0, 0, '0', '0'
s_all   !raw "all", 0
s_cfaft !raw "after=", 0
s_cfauto !raw "autostart=", 0
s_aboard !raw "board", 0
s_results !raw "results", 0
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
