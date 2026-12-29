; StrikeTerm Modem Lab, the normal way - a user port modem with no UP9600
; wires (PA2 out, PB0 and FLAG in), run from another computer by the
; Ultimate's REST API (labn.py): bytes put in memory are sent, what comes in
; is kept. The bits come in by interrupt: FLAG, then timer A for each.
; by Chris Kewl
; acme -f cbm -o labn.prg labn.asm

FLG     = $4000                 ; 1: send LEN bytes at TXT; 2: BITS, FIRST set;
                                ; 3: SCR into $d011, TRB into $d031
LEN     = $4001
MCR     = $4002                 ; what goes in $dd01 (bit 1 RTS, bit 2 DTR)
SCR     = $4003
PTR     = $4004                 ; where the next byte in goes
BITS    = $4006                 ; a bit, in cycles, less 1
FIRST   = $4008                 ; from the interrupt to the first bit's middle
TRB     = $400a
FRM     = $400b                 ; bytes with a wrong stop bit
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
        lda #0
        sta $d021
        sei
        lda #$36
        sta $01
        lda #$7f
        sta $dc0d
        lda $dc0d
        lda #0
        sta FLG
        sta FRM
        sta PTR
        sta $d020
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
+       cmp #3
        bne +
        lda SCR
        sta $d011
        lda TRB
        cmp #$ff
        beq done
        sta $d031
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

setup   lda #$7f
        sta $dd0d
        lda $dd0d
        lda #0
        sta $dd0e
        lda BITS
        sta $dc04
        lda BITS + 1
        sta $dc05
        lda #$11
        sta $dc0e
        lda $dd00
        ora #$04
        sta $dd00
        lda $dd02
        ora #$04
        sta $dd02
        lda #$06
        sta $dd03
        lda MCR
        sta $dd01
        lda #<nmi
        sta $0318
        lda #>nmi
        sta $0319
        lda #$90
        sta $dd0d
        rts

nmi     pha
        lda $dd0d
        lsr
        bcc nstart
        lda $dd01               ; a bit
        lsr
        ror byt
        dec cnt
        beq nstop
        pla
        rti
nstop   lda #0                  ; (the last: the next start bit can come a bit
                                ; and a half on, so no look at the stop bit)
        sta $dd0e
        lda PTR
        sta st + 1
        lda PTR + 1
        sta st + 2
        lda byt
st      sta BUF
        inc PTR
        bne +
        inc PTR + 1
        lda PTR + 1
        cmp #$d0
        bne +
        lda #>BUF
        sta PTR + 1
+       lda #$01
        sta $dd0d
        lda $dd0d
        lda #$90
        sta $dd0d
        pla
        rti
nstart  lda FIRST
        sta $dd04
        lda FIRST + 1
        sta $dd05
        lda #$11
        sta $dd0e
        lda BITS
        sta $dd04
        lda BITS + 1
        sta $dd05
        lda #8
        sta cnt
        lda #$10
        sta $dd0d
        lda $dd0d
        lda #$81
        sta $dd0d
        pla
        rti
cnt     !byte 0
!source "labmsg.asm"
byt     !byte 0

; put: A out, a bit at each of CIA 1's timer A; then a byte's time and a bit
; of nothing (its echo comes in)
put     sta tb
        lda #$11
        sta $dc0e
        lda $dc0d
        ldy #10
        clc
--      lda $dd00
        and #$fb
        bcc +
        ora #$04
+       sta tv
-       lda $dc0d
        lsr
        bcc -
        lda tv
        sta $dd00
        sec
        ror tb
        dey
        bne --
        ldy #30
-       lda $dc0d
        lsr
        bcc -
        dey
        bne -
        rts
tb      !byte 0
tv      !byte 0
