; StrikeTerm Modem Lab, raw - a user port modem at any speed to 57600: a
; waveform sent on PA2, a cycle count a bit, then PB0 looked at every 8
; cycles, 4096 times, DLY * 1285 cycles after it. labraw.py works out the
; bytes. by Chris Kewl
; acme -f cbm -o raw.prg raw.asm
FLG     = $0c00                 ; 1: go
DLY     = $0c01
N       = $0c02                 ; bits to send (0: 256)
PAD     = $0c03                 ; a bit is 17 + PAD * 5 + (0-4) cycles: set in
                                ; the code by labraw.py (see twait)
MCR     = $0c04
WAVE    = $0d00                 ; $dd00 for each bit
WAVE2   = $0e00                 ; and 256 more (N2 of them)
N2      = $0c05
OUT     = $9000
CODE    = $2000
        * = $0801
        !word +, 2026
        !byte $9e
        !text "2061"
        !byte 0
+       !word 0
        * = 2061
        jsr labmsg
        lda #0
        sta $d021
        sei
        lda #$36
        sta $01
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        lda #0
        sta FLG
        sta $d020
        sta N2
        sta DLY
        lda #6
        sta MCR
        sta $dd03
        sta $dd01
        lda $dd00
        ora #$04
        sta $dd00
        lda $dd02
        ora #$04
        sta $dd02
        ; the looking code: 4096 times lda $dd01, sta OUT + n; rts
        lda #<CODE
        sta $fb
        lda #>CODE
        sta $fc
        lda #<OUT
        sta $fd
        lda #>OUT
        sta $fe
gen     ldy #0
        lda #$ad
        sta ($fb), y
        iny
        lda #$01
        sta ($fb), y
        iny
        lda #$dd
        sta ($fb), y
        iny
        lda #$8d
        sta ($fb), y
        iny
        lda $fd
        sta ($fb), y
        iny
        lda $fe
        sta ($fb), y
        lda $fb
        clc
        adc #6
        sta $fb
        bcc +
        inc $fc
+       inc $fd
        bne gen
        inc $fe
        lda $fe
        cmp #(>OUT) + 16
        bne gen
        ldy #0
        lda #$60
        sta ($fb), y
loop    jsr labbeat
        lda MCR
        sta $dd01
        lda FLG
        beq loop
        lda #$0b                ; (off for this only: two frames, so no
        sta $d011               ; badline is left)
        ldx #2
vb1     lda $d011
        bpl vb1
vb2     lda $d011
        bmi vb2
        dex
        bne vb1
        ldx #0
        jsr tx
        lda N2
        beq ++
        jsr tx2
++      ldy DLY
        beq +
        ldx #0
-       dex
        bne -
        dey
        bne -
+       jsr CODE
        lda #$1b
        sta $d011
        lda #0
        sta FLG
        beq loop
        !align 255, 0
tx      lda WAVE, x             ; 4 4 2 + 4 3 = 17, + the wait
        sta $dd00
        inx
        cpx N
twait   nop                     ; (labraw.py: more here)
        !fill 100, $ea
        bne tx
        rts
!source "labmsg.asm"
        !align 255, 0
tx2     rts
