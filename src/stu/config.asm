; StrikeTerm Ultimate - CONFIG (F7 on the board list)
; by Chris Kewl
;
; Settings for every board, kept in stu.ini as a [config] section: its
; words are in cfgini.asm

CFN     = 31                    ; Config's settings, in the order it lists them
CF_CON  = 0
CF_SPD  = 1
CF_FALL = 4
CF_MSET = 6                     ; (a page and a button: nothing kept)
CF_MTST = 7
CF_BAR  = 9
CF_LAST = 14
CF_HPOS = 19
CF_HSTY = 20
CF_TOP  = 21
CF_SAV  = 22
CF_DEL  = 23
CF_STO  = 27
CF_LB   = 29                    ; (two buttons, on one row)
CF_SB   = 30

!ifdef UPTEST { UPDEF = 3 } else { UPDEF = 0 }
!ifndef UPCOLS { UPCOLS = 0 }
cfset
cfcon   !byte UPDEF             ; Connect With: 0 the network, 1 a SwiftLink at
                                ; $DE00, 2 at $DF80, 3 a UP9600, 4 a Zimodem,
                                ; 5 a normal modem (3-5: the user port)
cfspd   !byte 0                 ; Baud Rate: 0 auto, 1-6 38400 19200 9600 2400
                                ; 1200 300 (the network: how fast it's shown)
cfmflow !byte 0                 ; Flow Control: 0 RTS/CTS, 1 none
cfmnoc  !byte 0                 ; Show NO CARRIER: 1 shown
cffall  !byte 1                 ; Network Fallback: 1 on
cfstin  !byte 0                 ; Start In: 0 the board list, 1 the modem's terminal
        !byte 0                 ; (Modem Setup)
        !byte 0                 ; (Test Modem)
cfcur   !byte 0                 ; Cursor: 0 off, 1 steady, 2 blinking
cfbar   !byte 0                 ; Status Bar: 0 top and bottom, 1 the sides
                                ; (across), 2 (turned), 3 first and last rows,
                                ; 4 off
cfbst   !byte 0                 ; Bars at Start: 0 shown, 1 not
cf80f   !byte 0                 ; 80 Column Font: 0 StrikeTerm's, 1 CCGMS's
cfview  !byte 0                 ; View: 0 the turbo, 1 standard
cfpal   !byte 0                 ; ANSI Colors: 0 the PC's, 1 the C64's
cfaft   !byte 0                 ; When Done: 0 back to the board, 1 the results
cfauto  !byte 0                 ; Auto-Start: 0 on
cflist  !byte 0                 ; Start List: 0 all, 1 favorites
cfcols  !byte UPCOLS            ; List Columns: 0 one, 1 two
cfaskr  !byte 0                 ; Ask to Remove: 0 asks, 1 not
cfhpos  !byte 0                 ; Hint Position: 0 centered, 1 left
cfhsty  !byte 0                 ; Hint Style: 0 plain, 1 inverted
cftop   !byte 0                 ; CPU and REU: 1 on the top line
cfsav   !byte 0                 ; Screensaver: 0 Logo, 1 Rainbow 64, 2 Clock
cfdel   !byte 2                 ; Delay: 0 off, 1 2 5 10 30 minutes
cfsvt   !byte 0                 ; In Terminal: 1 on a call's own screen too
cftim   !byte 0                 ; Time Style: 0 12 hour, 1 24 hour
cfdat   !byte 0                 ; Date Style: 0 12-16-1978, 1 1978-12-16
cfsto   !byte 0                 ; Save To: 0 Flash only, 1 the folder too
cfaskn  !byte 1                 ; Ask If Newer: 1 on
        !byte 0                 ; (Load Backup)
        !byte 0                 ; (Save Backup)
cfgap   !byte 1                 ; Border Gap: 0 none, 1 half, 2 full (the
                                ; Status Bar Editor's)
cfsnap  !fill CFN + 1, 0        ; (all of them as they're saved)
cfthr   !byte 0                 ; (cfspd, when it's STU that slows a call down)
cfdirty !byte 0                 ; 1: settings changed, not saved
mdunsv  !byte 0                 ; 1: modules' too
cfnew   !byte 0                 ; 1: the settings file is a newer STU's (left alone)
cfmsg   !byte 0                 ; Config back from saving: 1 saved, 2 not, 3 and
                                ; 4 a test's, 5 and 6 what saving.asm says
                                ; (t_csvm: green, red)
wsset   !byte 0                 ; what saving.asm is to do (see there)

; cfkeepd: the settings are the ones saved; cfdif: cfdirty, by what's
; changed since. A lost
cfkeepd ldx #CFN
-       lda cfset, x
        sta cfsnap, x
        dex
        bpl -
cfdif   ldx #CFN
        ldy mdunsv
-       lda cfset, x
        cmp cfsnap, x
        beq +
        ldy #1
+       dex
        bpl -
        sty cfdirty
        rts

; cfdeflt: the settings as STU comes; cfdgap: no Border Gap without an
; Ultimate (its bars would hang off a real C64's screen)
cfdeflt ldx #CFN
-       lda cfdft, x
        sta cfset, x
        dex
        bpl -
cfdgap  lda ok_uci
        bne +
        sta cfgap
+       rts
cfdft   +cfdefs

; capply: the settings put to work
capply  jsr palmap               ; (ANSI's colors: palette.asm)
        inc sdirty              ; (the bar's sprites: sdraw)
        inc idirty              ; (the info line shows the baud rate)
        lda cfcur
        sta curon
        lda cfcon               ; (a modem's line has its own speed)
        bne +
        lda cfspd
        !byte $2c
+       lda #0
        sta cfthr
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
throt   ldx cfthr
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
        ldy cfthr               ; saved up while idle: a couple of frames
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
netsub  lda cfthr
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

; cfkey (iniline, in [config]): key=value, X at the key in lbuf: into cfset,
; by the table (cfitab)
cfkey   ldy cfnew
        bne cfkret
        stx cfkx
        lda #<cfitab
        sta zs
        lda #>cfitab
        sta zs + 1
cfk1    ldy #0
        lda (zs), y
        bmi cfkret              ; (a key it doesn't know: left out)
        sta cfko
        jsr cfkzs
        ldx cfkx
        jsr cfkw
        bcc cfkgot
-       ldy #0                  ; not this one: past its values
        lda (zs), y
        beq +
        jsr cfkw
        jmp -
+       jsr cfkzs
        jmp cfk1
cfkgot
-       lda lbuf, x             ; to the value: past the =, and spaces
        beq cfkret
        inx
        cmp #'='
        bne -
-       lda lbuf, x
        cmp #' '
        bne +
        inx
        bne -
+       stx cfkx
        lda #0
        sta cfkv
-       ldy #0
        lda (zs), y             ; (a value it doesn't know: left as it was)
        beq cfkret
        ldx cfkx
        jsr cfkw
        bcc +
        inc cfkv
        bne -
+       ldx cfko
        lda cfkv
        sta cfset, x
        cpx #CF_SAV             ; (0.45's saver=none)
        bne cfkret
        cmp #3
        bne cfkret
        lda #0
        sta cfsav
        sta cfsav0
cfkret  rts
; cfkw: the word at zs against lbuf + X (any case): carry clear if it's that
; word, X past it. zs past it either way
cfkw    ldy #0
        sty cfkm
-       lda (zs), y
        beq +
        lda lbuf, x
        jsr lower
        cmp (zs), y
        beq ++
        inc cfkm
++      inx
        iny
        bne -
+       lda lbuf, x             ; (and no more of it)
        cmp #'='
        beq +
        cmp #'0'
        bcc +
        inc cfkm
+       jsr cfkzy
        lda cfkm
        cmp #1
        rts
cfkzs   ldy #0
cfkzy   tya                     ; zs past Y more and one
        sec
        adc zs
        sta zs
        bcc +
        inc zs + 1
+       rts
cfkx    !byte 0
cfko    !byte 0
cfkv    !byte 0
cfkm    !byte 0
cfsav0  !byte 1                 ; 0: saver=none was there: its delay is Off
