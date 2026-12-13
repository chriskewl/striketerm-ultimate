; StrikeTerm Ultimate - border test (C64U turbo)
; by Chris Kewl
;
; Paints text into the bottom border one pixel at a time (the turbo CPU
; writes the border color 384 times a raster line, 8 cycles a pixel at
; 64 MHz), and changes the background every 4 pixels behind one text row.
; The keys move it until it sits right; the numbers on screen are what
; StrikeTerm will use.
;
; Keys: CRSR up/down  the border text up/down a raster line
;       CRSR left/right  2 cycles (a quarter pixel) left/right
;       + / -  a whole pixel (8 cycles) right/left
;       M  sync: every line / counted from the first line
;       B  badline timing on/off
;       RUN/STOP  quit

        !source "consts.asm"

CHROUT  = $ffd2
GETIN   = $ffe4
SCNKEY  = $ff9f
SLED    = $b000                 ; 700 NOPs, then RTS
SLEDN   = 700
ROWB    = 15                    ; the text row with raced backgrounds
sp      = $fb                   ; pointer

        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start

start   lda #$36                ; BASIC out: code runs at $a000+
        sta $01
        lda #0
        sta $d020
        sta $d021
        lda #$0e                ; lower/upper case
        jsr CHROUT
        ldx #0
-       lda intro, x
        beq +
        jsr CHROUT
        inx
        bne -
+       ldx #0
-       lda intro2, x
        beq +
        jsr CHROUT
        inx
        bne -
+       sei
        lda #$7f                ; no CIA interrupts: the frame is ours
        sta $dc0d
        lda $dc0d
        lda $d031
        !ifdef FAKETURBO { lda #0 }
        cmp #$ff
        bne +
        jmp noturbo
+       sta oldturbo
        lda #$8f                ; 64 MHz, badline timing off
        sta $d031
        jsr makesled
        jsr measure
        jsr setdelays
        jsr shownums

; ------------------------------------------------------------------ the frame
frame   lda #36                 ; top border: StrikeTerm 0.3's way (the
        sta nextl               ; colors read from a table)
        lda #0
        sta nextl + 1
        sta trow
-       jsr FIRSTSYNC
        ldx trow
        jsr TDRAW
        inc trow
        lda trow
        cmp #8
        bne -
        lda #0
        sta $d020
        lda #<(51 + ROWB * 8)   ; per-character backgrounds behind row 15
        sta nextl
        lda #0
        sta nextl + 1
        lda #8
        sta bcnt
        jsr FIRSTSYNC
        jmp bl
bl      jsr LINEB
        dec bcnt
        beq +
        jsr FIRSTSYNC           ; (these lines always synced)
        jmp bl
+       lda linea               ; the border text
        sta nextl
        lda linea + 1
        sta nextl + 1
        jsr FIRSTSYNC
        jsr BLOCKA
        lda #0
        sta $d020
        jsr keys
        jmp frame

; ------------------------------------------------------------------ line timing
; firstsync: wait for raster line nextl, then the offset; nextl + 1
firstsync
        jsr coarse
        jsr fine
        jmp (offvec)

; lineend: the next line: synced to the raster (M off), or counted
lineend lda mode
        bne +
        jsr coarse              ; (already on the line before: no wait)
        jsr fine
        jmp (offvec)
+       jmp (cntvec)

; coarse: wait until the raster is on the line before nextl
coarse  lda nextl
        sec
        sbc #1
        sta tl
        lda nextl + 1
        sbc #0
        sta th
-       lda $d011
        asl                     ; carry = raster bit 8
        lda #0
        rol
        cmp th
        bne -
        lda $d012
        cmp tl
        bne -
        rts
tl      !byte 0
th      !byte 0

; fine: the moment the raster moves on to nextl (within 6 cycles), and
; nextl + 1. Every exit takes the same time
fine    lda tl
        cmp $d012
        bne f0
        cmp $d012
        bne f1
        cmp $d012
        bne f2
        cmp $d012
        bne f3
        cmp $d012
        bne f4
        cmp $d012
        bne f5
        cmp $d012
        bne f6
        cmp $d012
        beq fine
        jmp fx
f0      jmp fx
f1      jmp fx
f2      jmp fx
f3      jmp fx
f4      jmp fx
f5      jmp fx
f6      jmp fx
fx      inc nextl
        bne +
        inc nextl + 1
+       rts

; delays: a 2-byte slot (NOP NOP: 4 cycles, or BIT $02: 3), then a jump
; into the sled of NOPs (2 cycles each) that ends in RTS
offvec  !word offslot
cntvec  !word cntslot
offslot nop
        nop
        jmp (offsled)
cntslot nop
        nop
        jmp (cntsled)
offsled !word SLED
cntsled !word SLED

; setdelays: the offset (offs) and the counted line's padding (N - KFIX -
; 11) into slots and sled entries. Counted padding: block A's (the border
; is where it counts)
setdelays
        lda offs
        sta dv
        lda offs + 1
        sta dv + 1
        lda #<offslot
        sta sp
        lda #>offslot
        sta sp + 1
        jsr setslot
        sta offsled
        sty offsled + 1
        lda ncyc                ; padding = N - KFIXA - 11
        sec
        sbc #<(KFIXA + 11)
        sta dv
        lda ncyc + 1
        sbc #>(KFIXA + 11)
        sta dv + 1
        bcs +
        lda #4                  ; (N too small: the least)
        sta dv
        lda #0
        sta dv + 1
+       lda #<cntslot
        sta sp
        lda #>cntslot
        sta sp + 1
        jsr setslot
        sta cntsled
        sty cntsled + 1
        rts

; setslot: dv cycles: odd -> BIT $02 (3) in the slot at sp, else NOP NOP
; (4); A/Y = the sled entry for the rest (SLED + SLEDN - rest / 2)
setslot ldy #0
        lda dv
        and #1
        beq +
        lda #$24                ; BIT $02
        sta (sp), y
        iny
        lda #$02
        sta (sp), y
        lda #3
        bne ++
+       lda #$ea
        sta (sp), y
        iny
        sta (sp), y
        lda #4
++      sta tmp
        lda dv                  ; rest / 2
        sec
        sbc tmp
        sta dv
        lda dv + 1
        sbc #0
        lsr
        sta dv + 1
        lda dv
        ror
        sta dv
        lda #<(SLED + SLEDN)    ; entry = end - rest/2
        sec
        sbc dv
        tax
        lda #>(SLED + SLEDN)
        sbc dv + 1
        tay
        txa
        rts
dv      !word 0
tmp     !byte 0

; makesled: SLEDN NOPs and an RTS at SLED
makesled
        lda #<SLED
        sta sp
        lda #>SLED
        sta sp + 1
        ldx #>(SLEDN + 255)
        ldy #0
-       lda #$ea
        sta (sp), y
        iny
        bne -
        inc sp + 1
        dex
        bne -
        lda #$60
        sta SLED + SLEDN
        rts

; measure: cycles per raster line (ncyc): a 33-cycle loop counted over 128
; lines, * 33 / 128
measure lda #0
        sta mc
        sta mc + 1
        lda #100
-       cmp $d012
        bne -
-       cmp $d012
        beq -
ml      lda $d012               ; 4
        cmp #228                ; 2
        beq md                  ; 2
        lda mc                  ; 4
        clc                     ; 2
        adc #1                  ; 2
        sta mc                  ; 4
        lda mc + 1              ; 4
        adc #0                  ; 2
        sta mc + 1              ; 4
        jmp ml                  ; 3  = 33
md      lda #0                  ; mc * 33 = mc * 32 + mc (24 bits)
        sta m2
        lda mc
        sta m0
        lda mc + 1
        sta m1
        ldx #5
-       asl m0
        rol m1
        rol m2
        dex
        bne -
        lda m0
        clc
        adc mc
        sta m0
        lda m1
        adc mc + 1
        sta m1
        lda m2
        adc #0
        sta m2
        ldx #7                  ; / 128
-       lsr m2
        ror m1
        ror m0
        dex
        bne -
        lda m0
        sta ncyc
        lda m1
        sta ncyc + 1
        rts
mc      !word 0
m0      !byte 0
m1      !byte 0
m2      !byte 0

; ------------------------------------------------------------------ keys
keys    jsr SCNKEY
        jsr GETIN
        bne +
        rts
+       cmp #$11                ; CRSR down: a line lower
        bne +
        inc linea
        bne ++
        inc linea + 1
++      jmp kdone
+       cmp #$91
        bne +
        lda linea
        bne ++
        dec linea + 1
++      dec linea
        jmp kdone
+       cmp #$1d                ; CRSR right: 2 cycles later
        bne +
        lda #2
        jmp kadd
+       cmp #'+'
        bne +
        lda #8
kadd    clc
        adc offs
        sta offs
        bcc kdone
        inc offs + 1
        jmp kdone
+       cmp #$9d                ; CRSR left: 2 cycles sooner
        bne +
        lda #2
        jmp ksub
+       cmp #'-'
        bne +
        lda #8
ksub    sta tmp
        lda offs
        sec
        sbc tmp
        sta offs
        lda offs + 1
        sbc #0
        sta offs + 1
        jmp kdone
+       cmp #$4d                ; M
        bne +
        lda mode
        eor #1
        sta mode
        jmp kdone
+       cmp #$42                ; B
        bne +
        lda $d031
        eor #$80
        sta $d031
        jmp kdone
+       cmp #$49                ; I: StrikeTerm's way (drawn in a raster
        bne +                   ; interrupt, the KERNAL's timer running)
        jmp irqmode
+       cmp #$56                ; V: the video chip's bank, 0 <-> 3
        bne +
        lda $dd00
        eor #$03
        sta $dd00
        jmp kdone
+       cmp #$03                ; RUN/STOP: quit
        bne +
        lda oldturbo
        sta $d031
        jmp $fce2
+       rts
kdone   lda offs + 1            ; offset kept to 40 - 1100
        bne +
        lda offs
        cmp #40
        bcs +
        lda #40
        sta offs
+       lda offs + 1
        cmp #>1100
        bcc +
        lda offs
        cmp #<1100
        bcc +
        lda #<1100
        sta offs
        lda #>1100
        sta offs + 1
+       jsr setdelays
        jmp shownums

; ------------------------------------------------------------------ numbers
; shownums: cycles a line, border text line, offset, sync, badline timing
shownums
        lda ncyc
        ldy ncyc + 1
        ldx #<($0400 + 2 * 40 + 22)
        jsr num4
        lda linea
        ldy linea + 1
        ldx #<($0400 + 3 * 40 + 22)
        jsr num4
        lda offs
        ldy offs + 1
        ldx #<($0400 + 4 * 40 + 22)
        jsr num4
        ldx #0                  ; sync
        lda mode
        beq +
        ldx #8
        cmp #2
        bne +
        ldx #16
+       ldy #0
-       lda t_modes, x
        sta $0400 + 5 * 40 + 22, y
        inx
        iny
        cpy #8
        bne -
        ldx #3                  ; badline timing: bit 7 set = off
        lda $d031
        bmi +
        ldx #0
+       ldy #0
-       lda t_onoff, x
        sta $0400 + 6 * 40 + 22, y
        inx
        iny
        cpy #3
        bne -
        rts

; num4: A/Y in decimal, 4 digits, at $0400 + X (page 0 of the screen: rows
; 0-6 only)
num4    sta nv
        sty nv + 1
        stx nx
        ldy #3
-       lda #0                  ; nv /= 10, remainder in A
        ldx #16
--      asl nv
        rol nv + 1
        rol
        cmp #10
        bcc +
        sbc #10
        inc nv
+       dex
        bne --
        ora #$30
        ldx nx
        pha
        tya
        clc
        adc nx
        tax
        pla
        sta $0400, x
        dey
        bpl -
        rts
nv      !word 0
nx      !byte 0

; ------------------------------------------------------------------ I: StrikeTerm's way
; the table-way bar drawn from a raster interrupt at line 251, at lines
; 271-278 (as StrikeTerm 0.3), with the KERNAL's timer interrupt running
; (keys, clock) and the main program waiting for keys, as StrikeTerm does
irqmode sei
        lda #<tirq
        sta $0314
        lda #>tirq
        sta $0315
        lda #251
        sta $d012
        lda $d011
        and #$7f
        sta $d011
        lda #1
        sta $d01a
        sta $d019
        lda #$81                ; the KERNAL's timer interrupt back on
        sta $dc0d
        lda #2                  ; (shown as mode 2)
        sta mode
        jsr shownums
        cli
-       jsr GETIN               ; (the KERNAL scans the keys)
        beq -
        cmp #$03
        bne +
        lda oldturbo
        sta $d031
        jmp $fce2
+       cmp #$56                ; V
        bne -
        lda $dd00
        eor #$03
        sta $dd00
        jmp -

tirq    lda $d019
        and #$01
        bne +
        lda $dc0d               ; the timer: the KERNAL's handler
        bmi ++
        jmp $ea81
++      cli
        jmp $ea31
+       sta $d019
        lda #<271
        sta nextl
        lda #>271
        sta nextl + 1
        lda #0
        sta trow
-       jsr FIRSTSYNC
        ldx trow
        jsr TDRAW
        inc trow
        lda trow
        cmp #8
        bne -
        lda #0
        sta $d020
        jmp $ea81

noturbo ldx #0
-       lda t_noturbo, x
        beq +
        jsr CHROUT
        inx
        bne -
+       cli
-       jmp -

mode    !byte 0                 ; 0 every line synced, 1 counted
oldturbo !byte $ff
ncyc    !word 0
nextl   !word 0
bcnt    !byte 0
trow    !byte 0
linea   !word 262               ; the border text's first raster line
offs    !word 728               ; cycles from the line's start to pixel 0

; screen codes: "every   counted " / "on off"
t_modes !scr "every   counted irq     "
t_onoff !scr "on off"

intro   !byte $93, $05
        !pet "StrikeTerm Ultimate - border test 3", $0d, $0d
        !pet "Cycles a line:", $0d
        !pet "Border text line:", $0d
        !pet "Offset (cycles):", $0d
        !pet "Sync (M):", $0d
        !pet "Badline timing (B):", $0d, $0d, 0
intro2  !byte $9b
        !pet "CRSR up/down: the border text up/down.", $0d
        !pet "CRSR left/right: 1/4 pixel, +/- 1 pixel", $0d
        !pet "I: StrikeTerm's way. V: video bank.", $0d, $0d
        !pet "This row's backgrounds change every", $0d
        !pet "4 pixels (one ANSI character each):", $0d, $0d
        !byte $05
        !pet "The quick brown fox jumps over the lazy", 0

t_noturbo
        !byte $0d
        !pet "No turbo registers: set Turbo Control", $0d
        !pet "to C64U Turbo Registers in the C64U", $0d
        !pet "menu (F2).", 0

end_of_program
        !if end_of_program > LINEEND { !error "program runs into the line code" }

; FIRSTSYNC / LINEEND, at fixed addresses (the made code calls them)
        * = LINEEND
        jmp lineend
        jmp firstsync

        * = BLOCKA
        !binary "blocka.bin"
        * = LINEB
        !binary "lineb.bin"
        * = TDRAW
        !binary "tdraw.bin"
        * = TPIX
        !binary "tpix.bin"
