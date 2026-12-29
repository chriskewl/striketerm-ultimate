; StrikeTerm Modem Lab - a UP9600 on the user port, run from another computer
; by the Ultimate's REST API (tools/modemtest/lab.py): bytes put in memory
; are sent, what comes in is kept. PAL, screen off.
; by Chris Kewl
; acme -f cbm -o lab.prg lab.asm

FLG     = $4000                 ; 1: send LEN bytes at TXT; 2: speed SPD set
LEN     = $4001
MCR     = $4002                 ; what goes in $dd01 (bit 1 RTS, bit 2 DTR)
SPD     = $4003                 ; 0 9600, 1 2400, 2 1200, 3 300
PTR     = $4004                 ; where the next byte in goes
TXT     = $4100
BUF     = $5000                 ; to $cfff

        * = $0801
        !word +, 2026
        !byte $9e
        !text "2061"
        !byte 0
+       !word 0
        * = 2061
        jsr labmsg
        lda #$36                ; (BASIC out: RAM to $cfff)
        sta $01
        lda #0
        sta FLG
        sta SPD
        sta $d020
        sta $d021
        sta PTR
        lda #>BUF
        sta PTR + 1
        lda #6
        sta MCR
        jsr setup
loop    jsr labbeat
        lda MCR
        sta $dd01
        lda FLG
        beq loop
        cmp #2
        bne +
        jsr setup
        jmp done
+       ldx #0
-       cpx LEN
        beq done
        lda TXT, x
        jsr put
        inx
        bne -
done    lda #0
        sta FLG
        beq loop

setup   sei
        lda #$7f
        sta $dd0d
        lda $dd0d
        lda SPD
        asl
        tax
        lda bits, x
        sta bl + 1
        sta $fb
        lda bits + 1, x
        sta bh + 1
        sta $fc
        lsr
        sta $dc05
        tay
        lda $fb
        ror
        sta $dc04
        clc
        adc $fb
        sta $fd
        tya
        adc $fc
        sta $fe
        sec
        lda $fd
        sbc #69
        sta xl + 1
        sta $dd06
        lda $fe
        sbc #0
        sta xh + 1
        sta $dd07
        ldx SPD
        lda lin, x
        sta plin + 1
        lda lin4, x
        sta pl4 + 1
        lda $dd02
        and #$fb
        sta $dd02
        lda #$86
        sta $dd03
        lda MCR
        sta $dd01
        lda #$7f                ; (the KERNAL's clock on timer B)
        sta $dc0d
        lda #$25
        sta $dc06
        lda #$40
        sta $dc07
        lda #$11
        sta $dc0f
        lda #$82
        sta $dc0d
        lda #$00
        sta $dd0e
        lda #$12
        sta $dd0f
        lda #$51
        sta $dc0e
        lda #$ff
        sta $dc0c
        lda #<ustart
        sta $0318
        lda #>ustart
        sta $0319
        lda #$98
        sta $dd0d
        cli
        ldx #0
-       dex
        bne -
        rts

ustart  pha
        lda #$13
        sta $dd0f
bl      lda #0
        sta $dd06
bh      lda #0
        sta $dd07
        lda #<uin
        sta $0318
        lda #>uin
        sta $0319
        lda #$10
        sta $dd0d
        lda $dd0d
        pla
        rti
uin     pha
        lda #$12
        sta $dd0f
xl      lda #0
        sta $dd06
xh      lda #0
        sta $dd07
        lda PTR
        sta st + 1
        lda PTR + 1
        sta st + 2
        lda $dd0c
st      sta BUF
        inc PTR
        bne +
        inc PTR + 1
        lda PTR + 1
        cmp #$d0
        bne +
        lda #>BUF
        sta PTR + 1
+       lda #<ustart
        sta $0318
        lda #>ustart
        sta $0319
        lda $dd0d
        lda #$90
        sta $dd0d
        pla
        rti

put     stx px + 1
        ldy #8
-       lsr
        rol $02
        dey
        bne -
        lda $02
        lsr
        tax
        lda #$ff
        ror
        php
        sei
        stx $dc0c
        nop
        nop
        nop
        nop
        nop
        sta $dc0c
        plp
pl4     ldy #1
plin    ldx #30
--      lda $d012
-       cmp $d012
        beq -
        dex
        bne --
        dey
        bne plin
px      ldx #0
        rts

!source "labmsg.asm"
bits    !word 101, 410, 820, 3283
lin     !byte 30, 116, 232, 228
lin4    !byte 1, 1, 1, 4
