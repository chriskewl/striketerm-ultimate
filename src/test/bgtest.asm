; StrikeTerm Ultimate - background test
; by Chris Kewl
;
; An 80x25 ANSI page (the hires bitmap, StrikeTerm's ANSI font) with its own
; paper color behind every character: 7 multicolor sprites, stretched both
; ways, sit behind the bitmap. Each sprite pixel is 4 x 2 screen pixels,
; exactly one character wide, so a sprite row of 12 pixels gives 12
; characters their papers (black, blue, green or red). The sprites are used
; again for each of 5 bands of 42 lines; between bands their pointers are
; changed on one raster line.
;
; Keys: S  sprites on/off (off: the plain bitmap, as StrikeTerm 0.4 shows)
;       T  turbo on/off (when there is one)
; The border: green turbo on, red off, grey no turbo registers.
; The data comes from tools/gen_bgtest.py.

        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        jmp start

zs      = $fb                   ; copy pointers
zd      = $fd
MAT     = $8000
SPRD    = $8400                 ; 35 blocks: pointer 16 on
BMP     = $a000
PTR     = MAT + $3f8
NSPR    = 7
FIRST   = 51                    ; the picture's first line
        !ifndef SP { SP = 42 }  ; lines a band
        !ifndef YOFF { YOFF = 0 }  ; (sprite y: the line before it shows)
        !ifndef DELAY { DELAY = 16 }  ; 1 MHz cycles into the line

start   sei
        lda #$7f                ; no CIA interrupts: the frame is ours
        sta $dc0d
        lda $dc0d
        lda #$34                ; all RAM while copying under BASIC
        sta $01
        lda #<bmpdat            ; the bitmap, matrix and sprites in place
        ldx #>bmpdat
        ldy #>BMP
        jsr setcp
        ldx #32
        jsr copy
        lda #<matdat
        ldx #>matdat
        ldy #>MAT
        jsr setcp
        ldx #4
        jsr copy
        lda #<sprdat
        ldx #>sprdat
        ldy #>SPRD
        jsr setcp
        ldx #9
        jsr copy
        lda #$35                ; I/O back, ROMs out
        sta $01
        lda #$ff                ; CIA timer A: counting down at 1 MHz,
        sta $dc04               ; round and round
        sta $dc05
        lda #$11
        sta $dc0e
        lda $dd02               ; VIC bank 2 ($8000-$bfff)
        ora #3
        sta $dd02
        lda $dd00
        and #$fc
        ora #1
        sta $dd00
        lda #$08                ; matrix $8000, bitmap $a000
        sta $d018
        lda #$3b                ; hires bitmap, 25 rows
        sta $d011
        lda #$08
        sta $d016
        lda #0
        sta $d020
        sta $d021
        lda #6                  ; papers: blue (MC0), red (MC1), green
        sta $d025
        lda #2
        sta $d026
        ldx #NSPR - 1
-       lda #5
        sta $d027, x
        dex
        bpl -
        ldx #0                  ; x: 24 + 48 s (the 7th past 255)
        ldy #0
-       lda sprx, x
        sta $d000, y
        iny
        iny
        inx
        cpx #NSPR
        bne -
        lda #$60                ; (sprites 5 and 6: x past 255)
        sta $d010
        lda #$7f
        sta $d01c               ; multicolor
        sta $d01d               ; wide
        sta $d017               ; tall
        sta $d01b               ; behind the bitmap's ink
        sta $d015
        sta spron
        lda $d031               ; the turbo, if there is one
        cmp #$ff
        beq +
        sta oldt
        lda #$8f
        sta $d031
        lda #1
        sta turbo
+       jsr tbord

; ------------------------------------------------------------------ the frame
frame   lda #20                 ; top border: band 0
        jsr waitl
        lda #FIRST - 1 + YOFF
        jsr sety
        ldx #0
        jsr setp
        !for b, 1, 4 {
        lda #FIRST + b * SP - 3 ; band b starts on FIRST + b * SP
        jsr waitl
        lda #FIRST + b * SP - 1 + YOFF
        jsr sety
        lda #FIRST + b * SP - 1
        jsr waitl
        ldx #b
        jsr setp
        }
        lda #252                ; the keys, below the picture
        jsr waitl
        jsr keys
        jmp frame

; waitl: till raster line A (under 256) starts
waitl   bit $d011
        bmi waitl
-       cmp $d012
        bne -
        rts

; sety: every sprite's y = A
sety    sta $d001
        sta $d003
        sta $d005
        sta $d007
        sta $d009
        sta $d00b
        sta $d00d
        rts

; setp: the pointers for band X (unrolled: one raster line at 1 MHz)
setp    lda turbo               ; with the turbo running: wait till the
        beq +                   ; line's sprite 3-7 fetches (cycles 1-10)
        lda $d031               ; are over, by CIA timer A (1 MHz even
        and #$0f                ; under the turbo), then switch. Earlier,
        beq +                   ; sprites 3-6 show the new band one line
        lda $dc04               ; early.
        sta tstart
-       lda tstart
        sec
        sbc $dc04
        cmp #DELAY
        bcc -
+       clc
        lda pbase, x
        sta PTR
        adc #1
        sta PTR + 1
        adc #1
        sta PTR + 2
        adc #1
        sta PTR + 3
        adc #1
        sta PTR + 4
        adc #1
        sta PTR + 5
        adc #1
        sta PTR + 6
        rts
pbase   !byte 16, 23, 30, 37, 44
tstart  !byte 0

; keys: S and T, once a press
keys    lda #$fd                ; row 1: S is column 5
        sta $dc00
        lda $dc01
        and #$20
        tax
        cmp lasts
        beq +
        stx lasts
        cpx #0
        bne +
        lda spron
        eor #$7f
        sta spron
        sta $d015
+       lda #$fb                ; row 2: T is column 6
        sta $dc00
        lda $dc01
        and #$40
        tax
        cmp lastt
        beq +
        stx lastt
        cpx #0
        bne +
        lda turbo
        beq +
        lda $d031
        eor #$8f                ; ($8f <-> 0)
        sta $d031
        jsr tbord
+       lda #$ff
        sta $dc00
        rts

; tbord: the border shows the turbo: green on, red off, grey none (the
; turbo registers aren't switched on: run with bgtest.cfg beside it)
tbord   ldx #11
        lda turbo
        beq +
        ldx #5
        lda $d031
        and #$0f
        bne +
        ldx #2
+       stx $d020
        rts

; copy: X pages from (zs) to (zd)
setcp   sta zs
        stx zs + 1
        sty zd + 1
        lda #0
        sta zd
        rts
copy    ldy #0
-       lda (zs), y
        sta (zd), y
        iny
        bne -
        inc zs + 1
        inc zd + 1
        dex
        bne -
        rts

sprx    !byte 24, 72, 120, 168, 216, 8, 56   ; 264, 312 for the last two
spron   !byte 0
turbo   !byte 0
oldt    !byte 0
lasts   !byte $20
lastt   !byte $40

        !align 255, 0
bmpdat  !binary "bgbmp.bin"
        !fill 192, 0
matdat  !binary "bgmat.bin"
sprdat  !binary "bgspr.bin"
        !fill 64, 0
