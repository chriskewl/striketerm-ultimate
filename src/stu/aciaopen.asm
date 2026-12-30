; StrikeTerm Ultimate - a SwiftLink (or the Ultimate's own modem, an ACIA)
; opened for a call (dial.asm) or a test (mdmtest.asm): X the one, 1 at
; $DE00, 2 at $DF80. Carry set: there's none there
; by Chris Kewl

acopen  lda #$09                ; (as they are for an ACIA)
        sta mrc - 1
        lda #$02
        sta mfc - 1
        lda dbaselo - 1, x      ; zd: the ACIA
        sta zd
        lda dbasehi - 1, x
        sta zd + 1
        ldx #NSITE - 1          ; modem.asm's register addresses: at it
-       lda dsitelo, x
        sta zs
        lda dsitehi, x
        sta zs + 1
        lda zd
        clc
        adc dsreg, x
        ldy #1
        sta (zs), y
        iny
        lda zd + 1
        sta (zs), y
        dex
        bpl -
        lda #0                  ; the ACIA: reset, its speed (8 bits, one
        ldy #1                  ; stop bit), the ring empty
        sta (zd), y
        sta mrp
        sta mwp
        sta mcar
        sta mmi
        sta mnh
        lda #$20                ; (no carrier yet: the NMI's status)
        sta mst
        ldx cfspd
        lda dbaud, x
        ldy #3
        sta (zd), y
        sei                     ; its NMI to cvnmi (with the KERNAL in:
        lda #<cvnmi             ; $0318; out: $fffa is already)
        sta $0318
        lda #>cvnmi
        sta $0319
        lda #$80
        sta mon
        cli
        lda #$01                ; flow control: RTS off when the ring's
        ldx cfmflow             ; nearly full (cvnmi), or (none) left on
        beq +
        lda #$09
+       sta mnc - 1
        lda #$09                ; DTR on, its NMI on, RTS on
        ldy #2
        sta (zd), y
        cmp (zd), y             ; (nothing there to keep it: no cartridge)
        bne acnone
        dey                     ; its status read, and a byte waiting: an
        lda (zd), y             ; interrupt left from before (a hang-up's
        dey                     ; OK, DSR going) let go, or the NMI line
        lda (zd), y             ; stays low and no byte in starts one
        iny
        lda (zd), y
        clc
        rts
acnone  jsr moff
        sec
        rts

; modem.asm's places the ACIA's addresses go, and which register each is
dsitelo !byte <mns, <mnd, <mnc, <mps, <mpd, <mrc, <mfc, <mfs
dsitehi !byte >mns, >mnd, >mnc, >mps, >mpd, >mrc, >mfc, >mfs
dsreg   !byte 1, 0, 2, 1, 0, 2, 2, 1
NSITE   = 8
dbaselo !byte $00, $80          ; $DE00, $DF80
dbasehi !byte $de, $df
; its speeds (the control register: the internal clock, 8 bits, one stop;
; a SwiftLink's crystal runs twice the 6551's usual)
dbaud   !byte $1f, $1f, $1e, $1c, $18, $17, $15 ; auto (38400), 38400 ... 300
