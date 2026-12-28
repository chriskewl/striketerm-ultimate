; StrikeTerm Modem Test - what's plugged into the C64's user port?
; Checks for a UP9600's extra wires, finds the modem's speed the normal way
; (PA2 out, PB0 in), then talks to it the way a UP9600 driver does (CIA 1's
; serial port out, CIA 2's in, clocked by PB7). Only AT and ATI are sent: no
; setting of the modem's is changed. Any C64; interrupts off and the screen
; blank while the line is timed.
; by Chris Kewl
; acme -f cbm -o modemtest.prg modemtest.asm

CHROUT = $ffd2
GETIN  = $ffe4
ptr    = $fb
bufp   = $fd                    ; where the next byte in goes
BUF    = $3000
BUFEND = $34

        * = $0801
        !word +, 2026
        !byte $9e
        !text "2061"
        !byte 0
+       !word 0

        * = 2061
        lda #<nmi               ; RESTORE does nothing
        sta $0318
        lda #>nmi
        sta $0319
        lda #0
        sta $d020
        sta $d021
        jsr machine
again   ldx #<t_top
        ldy #>t_top
        jsr print
        !ifndef AUTO { jsr anykey }    ; (AUTO: the emulator's tests)

        ldx #<t_go              ; a clean page
        ldy #>t_go
        jsr print
        ldx #<t_ntsc
        ldy #>t_ntsc
        lda pal
        beq +
        ldx #<t_pal
        ldy #>t_pal
+       jsr print

        ; 1: the extra wires
        ldx #<t_1
        ldy #>t_1
        jsr print
        jsr quiet
        jsr wires
        jsr loud
        ldx #<t_found
        ldy #>t_found
        lda wired
        bne +
        ldx #<t_nofound
        ldy #>t_nofound
+       jsr print

        ; 2: the normal way, each speed
        ldx #<t_2
        ldy #>t_2
        jsr print
        lda #0
        sta way
        jsr hunt
        lda okspd
        sta nspd
        jsr verdict1

        ; 3: the UP9600's way
        ldx #<t_3
        ldy #>t_3
        jsr print
        lda #$ff
        sta uspd
        lda wired
        bne +
        ldx #<t_skip
        ldy #>t_skip
        jsr print
        jmp +++
+       lda #1
        sta way
        jsr hunt
        lda okspd
        sta uspd
        jsr verdict1
+++
        ; its own words: ATI, whichever way it answered
        lda uspd
        bpl +
        lda nspd
        bmi nowords
        ldx #0
        stx way
+       sta speed
        jsr quiet
        ldx #cmdi - cmds
        jsr ask
        jsr loud
        ldx #<t_says
        ldy #>t_says
        jsr print
        jsr words
nowords
        ldx #<v_up
        ldy #>v_up
        lda uspd
        bpl vout
        ldx #<v_norm
        ldy #>v_norm
        lda nspd
        bpl +
        ldx #<v_none
        ldy #>v_none
        jmp vout
+       lda wired
        beq vout
        ldx #<v_half
        ldy #>v_half
vout    jsr print
        ldx #<t_again
        ldy #>t_again
        jsr print
        jsr anykey
        jmp again

nmi     rti                     ; (the KERNAL's jmp ($0318): nothing's pushed)

; ---------------------------------------------------------------- the pieces

machine lda #0                  ; PAL has lines past 263
        sta pal
        ldx #0
        ldy #0
-       lda $d011
        bpl +
        lda $d012
        cmp #$20
        bcc +
        lda #1
        sta pal
        rts
+       inx
        bne -
        iny
        bne -
        rts

anykey  jsr GETIN
        bne anykey
-       jsr GETIN
        beq -
        rts

print   stx ptr
        sty ptr + 1
        ldy #0
-       lda (ptr), y
        beq +
        jsr CHROUT
        iny
        bne -
        inc ptr + 1
        bne -
+       rts

; quiet: interrupts off, the screen blank, both CIAs' interrupts off
quiet   sei
        lda $d011
        and #$6f
        sta $d011
-       lda $d011               ; (two frames, so no badline is left)
        bpl -
-       lda $d011
        bmi -
-       lda $d011
        bpl -
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        rts

; loud: everything back, the KERNAL's interrupt with it
loud    lda #$00
        sta $dd0e
        sta $dd0f
        lda #$06
        sta $dd03
        sta $dd01
        lda $dd02
        ora #$04
        sta $dd02
        lda $dd00
        ora #$04
        sta $dd00
        lda #$08
        sta $dc0e
        lda $dc0d
        lda $dd0d
        lda #$7f
        sta $dc0d
        ldx pal
        lda klo, x
        sta $dc04
        lda khi, x
        sta $dc05
        lda #$81
        sta $dc0d
        lda #$11
        sta $dc0e
        lda $d011
        and #$7f
        ora #$10
        sta $d011
        cli
        rts
klo     !byte $95, $25
khi     !byte $42, $40

; wires: PB7 reaching CIA 2's CNT: 8 pulses on it fill the serial port.
; Looked at 4 times, each with a quiet look first (0 pulses: no flag)
wires   lda #0
        sta wired
        sta $dd0e
        sta $dd0f
        ldy #4
--      lda #$80
        sta $dd01
        sta $dd03
        lda $dd0d
        ldx #40
-       dex
        bne -
        lda $dd0d
        and #$08
        bne +                   ; something else clocks it
        ldx #8
-       lda #$00
        sta $dd01
        nop
        nop
        nop
        lda #$80
        sta $dd01
        nop
        nop
        dex
        bne -
        nop
        nop
        nop
        nop
        lda $dd0d
        and #$08
        beq +
        dey
        bne --
        inc wired
+       lda #$06
        sta $dd03
        sta $dd01
        rts

; hunt: AT at each speed, 9600 first, twice each; okspd: the one that
; answered, or $ff
hunt    lda #$ff
        sta okspd
        lda #0
        sta speed
--      lda #2
        sta tries
-       jsr quiet
        ldx #cmda - cmds
        jsr ask
        jsr loud
        jsr isok
        bcs +
        dec tries
        bne -
        inc speed
        lda speed
        cmp #SPEEDS
        bne --
        rts
+       lda speed
        sta okspd
        rts

verdict1
        lda okspd
        bmi +
        jsr prspeed
        ldx #<t_ok
        ldy #>t_ok
        jmp print
+       ldx #<t_noans
        ldy #>t_noans
        jmp print

prspeed asl
        tax
        lda t_spd + 1, x
        tay
        lda t_spd, x
        tax
        jmp print

; isok: OK (or 0 and a return: number answers) in what came in: carry set
isok    lda #<BUF
        sta ptr
        lda #>BUF
        sta ptr + 1
        ldy #0
        sty prev
-       lda ptr + 1
        cmp bufp + 1
        bne +
        lda ptr
        cmp bufp
        beq isno
+       lda (ptr), y
        and #$7f
        ldx prev
        sta prev
        cmp #$4b
        bne +
        cpx #$4f
        beq isyes
+       cmp #$0d
        bne +
        cpx #$30
        beq isyes
+       inc ptr
        bne -
        inc ptr + 1
        bne -
isno    clc
        rts
isyes   sec
        rts

; words: what came in, on the screen: 8 lines at most, controls left out
words   lda #<BUF
        sta ptr
        lda #>BUF
        sta ptr + 1
        lda #8
        sta lines
        lda #0
        sta col
        ldy #0                  ; its answer starts after the echoed line,
-       lda (ptr), y            ; whose first bytes can be cut off
        and #$7f
        cmp #$0d
        beq wdlp
        iny
        cpy #12
        bne -
        ldy #0
wdlp    tya                     ; (y: how much to skip, once)
        clc
        adc ptr
        sta ptr
wdlp2   lda ptr + 1
        cmp bufp + 1
        bne +
        lda ptr
        cmp bufp
        beq wdend
+       ldy #0
        lda (ptr), y
        and #$7f
        cmp #$0d
        beq wdcr
        cmp #$0a
        beq wdcr
        cmp #$20
        bcc wdnx
        cmp #$41                ; ASCII to PETSCII
        bcc wdput
        cmp #$5b
        bcs +
        ora #$80
        bne wdput
+       cmp #$61
        bcc wdput
        cmp #$7b
        bcs wdnx
        and #$5f
wdput   jsr CHROUT
        inc col
        lda col
        cmp #39
        bcc wdnx
wdcr    lda col
        beq wdnx
        lda #0
        sta col
        lda #13
        jsr CHROUT
        dec lines
        beq wdend2
wdnx    inc ptr
        bne wdlp2
        inc ptr + 1
        bne wdlp2
wdend   lda col
        beq wdend2
        lda #13
        jmp CHROUT
wdend2  rts

; ------------------------------------------------------------------ the line

; ask: a pause, command x of cmds sent, the answer into BUF: until half a
; second of nothing (about 1.5 s for the first byte). The bits' times:
; speed's, for this machine
ask     stx cmdx
        lda #<BUF
        sta bufp
        lda #>BUF
        sta bufp + 1
        lda speed
        asl
        ldx pal
        beq +
        clc
        adc #SPEEDS * 2
+       tax
        lda bits, x             ; a bit, less 1 (the timers')
        sta blo
        lda bits + 1, x
        sta bhi
        lsr                     ; half a bit
        sta hhi
        lda blo
        ror
        sta hlo
        clc                     ; one and a half
        adc blo
        sta xlo
        lda hhi
        adc bhi
        sta xhi
        ldx #40                 ; less what it takes to get going
        lda way
        beq +
        ldx #12
+       stx byte
        lda xlo
        sec
        sbc byte
        sta xlo
        bcs +
        dec xhi
+       lda #$06                ; RTS and DTR on
        sta $dd01
        ldx #$06
        lda way
        beq +
        ldx #$86                ; PB7 the clock
+       stx $dd03
        lda way
        bne upset
        lda $dd00               ; PA2 the line out, idle
        ora #$04
        sta $dd00
        lda $dd02
        ora #$04
        sta $dd02
        lda blo
        sta $dd04
        lda bhi
        sta $dd05
        lda #$11
        sta $dd0e
        jmp asend

upset   lda $dd02               ; PA2 let go: SP1 has the line
        and #$fb
        sta $dd02
        lda blo                 ; CIA 2's timer B: a clock a bit
        sta $dd06
        lda bhi
        sta $dd07
        lda #$00                ; its serial port in
        sta $dd0e
        lda #$12                ; stopped, loaded, pulses on PB7
        sta $dd0f
        lda hlo                 ; CIA 1's timer A: twice a bit
        sta $dc04
        lda hhi
        sta $dc05
        lda #$51                ; its serial port out
        sta $dc0e
        lda #$ff                ; the line idle
        jsr spout

asend   lda #30                 ; 0.3 s first
        jsr pause
        ldx cmdx
-       lda cmds, x
        beq alisten
        stx cmdx
        ldx way
        bne +
        jsr bbsend
        jmp ++
+       jsr upsend
++      ldx cmdx
        inx
        bne -

alisten lda way
        bne +
        jsr bbget
        jmp ++
+       jsr upget
++      lda #0
        sta $dd0f
        sta $dd0e
        lda #$06
        sta $dd03
        rts

; pause: a / 100 s
pause   tay
--      ldx #0
-       lda $d012
        lda $d012
        lda $d012
        lda $d012
        lda $d012
        lda $d012
        lda $d012
        dex
        bne -
        dey
        bne --
        rts

; bbsend: a out on PA2, a bit at a time, timer A counting; back in the
; middle of the stop bit, to hear an echo that's quick
bbsend  sta byte
        lda #10
        sta count
        lda #$11
        sta $dd0e
        lda $dd0d
        clc                     ; the start bit
bbs1    lda $dd00
        and #$fb
        bcc +
        ora #$04
+       tax
-       lda $dd0d
        lsr
        bcc -
        stx $dd00
        sec
        ror byte                ; the next one, ones behind them
        dec count
        bne bbs1
        lda hlo
        sta $dd04
        lda hhi
        sta $dd05
        lda #$11
        sta $dd0e
        lda blo
        sta $dd04
        lda bhi
        sta $dd05
-       lda $dd0d
        lsr
        bcc -
        rts

; bbget: the answer from PB0, until the line's been quiet. At 9600 there's
; a bit and a half (150 cycles) from a byte's last bit to the next byte, so
; it's kept short
bbget   ldy #3                  ; the first byte's wait
bbnew   sty wleft
        ldx #0
        ldy #0
        lda #$01
-       bit $dd01
        beq +
        inx
        bne -
        iny
        bne -
        dec wleft
        bne -
        rts
+       lda xlo                 ; to the middle of the first bit
        sta $dd04
        lda xhi
        sta $dd05
        lda #$11
        sta $dd0e
        lda blo                 ; then a bit each
        sta $dd04
        lda bhi
        sta $dd05
        lda $dd0d
        ldx #8
--
-       lda $dd0d
        lsr
        bcc -
        lda $dd01
        lsr
        ror byte
        dex
        bne --
-       lda $dd01               ; the stop bit (or, a broken one, until the
        lsr                     ; line's idle)
        bcs +
        dex
        bne -
+       lda byte
        ldy #0
        sta (bufp), y
        inc bufp
        bne +
        inc bufp + 1
        lda bufp + 1
        cmp #BUFEND
        beq ++
+       iny                     ; the next ones' wait: 1
        bne bbnew
++      rts

; spout: a into CIA 1's serial port, and gone
spout   ldx $dc0d
        sta $dc0c
-       lda $dc0d
        and #$08
        beq -
        rts

; upsend: a out of the serial port: its start bit and 7 bits, then the
; last and ones. It sends bit 7 first
upsend  ldx #8
-       lsr
        rol byte
        dex
        bne -
        lda byte
        lsr                     ; (the start bit's 0)
        tay
        lda #$ff
        ror                     ; carry: the last bit
        sta byte
        lda $dc0d
        ldx #4                  ; (2 bits of idle line after the last one)
-       lda $dc0d
        lsr
        bcc -
        dex
        bne -
        sty $dc0c
        ldy #4                  ; the second byte 2 bits later, while the
-       lda $dc0d               ; first one's going out: no gap between them
        lsr
        bcc -
        dey
        bne -
        lda byte
        sta $dc0c
        ldy #2                  ; both gone
-       lda $dc0d
        and #$08
        beq -
        dey
        bne -
        rts

; upget: the answer by CIA 2's serial port, until the line's been quiet:
; FLAG sees a start bit, timer B clocks the 8 bits in. The last one is in at
; its middle, so again 150 cycles to the next byte at 9600: kept backwards
; (the port takes bit 7 first), turned around at the end
upget   lda $dd0d
        ldy #3
upnew   sty wleft
        lda xlo                 ; the first clock in the middle of a bit
        sta $dd06
        lda xhi
        sta $dd07
        ldx #0
        ldy #0
-       lda $dd0d
        and #$10
        bne +
        inx
        bne -
        iny
        bne -
        dec wleft
        bne -
        beq upturn
+       lda #$13
        sta $dd0f
        lda blo                 ; then a bit each
        sta $dd06
        lda bhi
        sta $dd07
        ldx #0
        ldy #0
-       lda $dd0d
        and #$08
        bne +
        inx
        bne -
        iny
        cpy #40
        bne -
+       lda #$12                ; the clock stopped
        sta $dd0f
        lda $dd0c
        ldy #0
        sta (bufp), y
        inc bufp
        bne +
        inc bufp + 1
        lda bufp + 1
        cmp #BUFEND
        beq upturn
+       iny
        bne upnew

upturn  lda #<BUF
        sta ptr
        lda #>BUF
        sta ptr + 1
        ldy #0
--      lda ptr
        cmp bufp
        bne +
        lda ptr + 1
        cmp bufp + 1
        beq ++
+       lda (ptr), y
        ldx #8
-       lsr
        rol byte
        dex
        bne -
        lda byte
        sta (ptr), y
        inc ptr
        bne --
        inc ptr + 1
        bne --
++      rts

; --------------------------------------------------------------------- texts

cmds
cmda    !byte $0d, $41, $54, $0d, 0
cmdi    !byte $41, $54, $49, $0d, 0

SPEEDS  = 5
bits    !word 1022727 / 9600 - 1, 1022727 / 2400 - 1, 1022727 / 1200 - 1
        !word 1022727 / 4800 - 1, 1022727 / 300 - 1
        !word  985248 / 9600 - 1,  985248 / 2400 - 1,  985248 / 1200 - 1
        !word  985248 / 4800 - 1,  985248 / 300 - 1
t_spd   !word s1, s2, s3, s4, s5
s1      !pet "9600", 0
s2      !pet "2400", 0
s3      !pet "1200", 0
s4      !pet "4800", 0
s5      !pet "300", 0

t_top   !byte 147, 14, 8, 5
        !pet "StrikeTerm Modem Test   User Port", 13
        !byte 155
        !pet "by Chris Kewl", 13, 13
        !pet "Is it a UP9600? This finds out.", 13, 13
        !pet "1. With the C64 off, plug the modem", 13
        !pet "   into the user port. (A cartridge", 13
        !pet "   modem isn't tested here.)", 13
        !pet "2. Turn the C64 on and run this again.", 13
        !pet "   A WiFi modem needs about 10 seconds", 13
        !pet "   to wake up.", 13, 13
        !pet "It only sends AT and ATI. None of the", 13
        !pet "modem's settings are changed. The", 13
        !pet "screen goes blank while it's testing,", 13
        !pet "for up to a minute.", 13, 13
        !byte 158
        !pet "Press Any Key to Start", 0
t_go    !byte 147, 5
        !pet "StrikeTerm Modem Test", 13, 13, 155
        !pet "Machine:        ", 5, 0
t_pal   !pet "PAL", 13, 0
t_ntsc  !pet "NTSC", 13, 0
t_1     !byte 155
        !pet "UP9600 wiring:  ", 5, 0
t_2     !byte 155
        !pet "Normal way:     ", 5, 0
t_3     !byte 155
        !pet "UP9600 way:     ", 5, 0
t_found !pet "Found", 13, 0
t_nofound !pet "Not Found", 13, 0
t_skip  !pet "Skipped", 13, 0
t_ok    !pet " Baud, It Answered", 13, 0
t_noans !pet "No Answer", 13, 0
t_says  !byte 13, 155
        !pet "The modem says:", 13, 5, 0
v_up    !byte 13, 30
        !pet "Yes: this works as a UP9600.", 13, 0
v_norm  !byte 13, 158
        !pet "It works, but it isn't a UP9600: a", 13
        !pet "normal user port modem.", 13, 0
v_half  !byte 13, 158
        !pet "The UP9600 wires are there, but it only", 13
        !pet "answered the normal way.", 13, 0
v_none  !byte 13, 150
        !pet "The modem didn't answer. Is it on, and", 13
        !pet "plugged in all the way?", 13, 0
t_again !byte 13, 158
        !pet "Press Any Key to Test Again", 0

pal     !byte 0
wired   !byte 0
way     !byte 0                 ; 0: PA2 and PB0, 1: the serial ports
speed   !byte 0
okspd   !byte 0
nspd    !byte 0
uspd    !byte 0
tries   !byte 0
cmdx    !byte 0
blo     !byte 0
bhi     !byte 0
hlo     !byte 0
hhi     !byte 0
xlo     !byte 0
xhi     !byte 0
byte    !byte 0
count   !byte 0
wleft   !byte 0
prev    !byte 0
col     !byte 0
lines   !byte 0
        !if * > BUF { !error "into the buffer" }
