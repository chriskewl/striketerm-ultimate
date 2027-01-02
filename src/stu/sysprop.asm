; StrikeTerm Ultimate - System Properties (About's System button), to the GUI
; Standard: in part 19 of stu.ovl, after Save Whole Call (About's own is full)
; by Chris Kewl
        !source "date.asm"      ; (the build: tools/build.sh)
asys    lda #0
        sta sysf
        jsr cls
        jsr header
        lda #<t_asys
        ldy #>t_asys
        jsr atitle
        lda #<t_asyst
        ldy #>t_asyst
        jsr astat
        lda #<gt_asys
        ldy #>gt_asys
        jsr gtext
        ldx #9                  ; where the settings are
        jsr aval
        lda #<t_aflash
        ldy #>t_aflash
        ldx ok_uci
        bne +
        lda #<t_anone
        ldy #>t_anone
+       jsr aprint
        ldx #13                 ; the computer
        jsr aval
        lda #<hwname
        ldy #>hwname
        ldx ok_uci
        bne +
        ldx ok_turbo
        bne +
        lda #<t_ac64
        ldy #>t_ac64
+       jsr aprint
        ldx #14                 ; its speed, measured
        jsr aval
        lda ok_turbo
        beq aslow
        jsr aspeed
        cpy #20
        bcc aslow
        lda #<t_a64
        cpy #165
        ldy #>t_a64
        bcs +
        lda #<t_a48
        ldy #>t_a48
        bne +
aslow   lda #<t_a1
        ldy #>t_a1
+       jsr aprint
        ldx #15                 ; the REU: rph, half its 64K banks
        jsr aval
        ldx #0
        lda rph
-       beq +
        inx
        lsr
        jmp -
+       lda arlo, x
        ldy arhi, x
        jsr aprint
        lda #16                 ; the SIDs, the network, the picture: as many
        sta arw                 ; rows as it takes
        jsr sfind
        lda #0
        sta six
srow    lda #<t_sid             ; "SID 1" (or "SID 1, 2", over four of them)
        ldy #>t_sid
        jsr alab
        jsr snum
        ldx arw
        jsr aval
        jsr sadr
        ldx sidn
        cpx #5
        bcs +
        ldx sixp                ; its chip, if it said
        lda schip, x
        beq ++
        tax
        lda t_chl - 2, x
        ldy t_chh - 2, x
        jsr aprint
        jmp ++
+       lda six                 ; (the other one)
        cmp sidn
        bcs ++
        lda #<t_sep
        ldy #>t_sep
        jsr aprint
        jsr sadr
++      inc arw
        lda six
        cmp sidn
        bcc srow
        lda #<syt_net
        ldy #>syt_net
        jsr alab
        ldx arw                 ; its address (past "Network: ")
        jsr aval
        lda #<t_none
        ldy #>t_none
        ldx ok_net
        beq +
        jsr ipstr
        lda #<(ipbuf + 9)
        ldy #>(ipbuf + 9)
+       jsr aprint
        inc arw
        lda #<t_vid
        ldy #>t_vid
        jsr alab
        ldx arw
        jsr aval
        lda #<t_apal
        ldy #>t_apal
        ldx $02a6
        bne +
        lda #<t_antsc
        ldy #>t_antsc
+       jsr aprint
-       jsr GETIN
        beq -
        cmp #$5f
        beq +
        cmp #$03
        beq +
        cmp #$8b
        bne -
+       jmp about

atitle  ldx #1                  ; the title, or the status bar's words
        !byte $2c
astat   ldx #22
        sta dp
        sty dp + 1
        lda #WHITE
        cpx #1
        beq *+4
        lda #LBLUE
        jmp bar
; alab: the label A/Y on row arw
alab    pha
        lda arw
        sta prow
        lda #3
        sta pcolm
        lda #LGREY
        sta pcl
        pla
        jmp aprint
; snum: " 1", or " 1, 2"; sixp = six
snum    lda six
        sta sixp
        clc
        adc #'1'
        sta t_num
        ldx sidn
        cpx #5
        ldy #0
        bcc +
        ldx sixp
        inx
        cpx sidn
        bcs +
        adc #1
        sta t_num + 3
        ldy #','
+       sty t_num + 1
        lda #<t_num
        ldy #>t_num
        jmp aprint
; sadr: SID six's address, and the next one's turn
sadr    jsr sadr0
        jmp aprint
sadr0   ldx six
        lda sidh, x
        jsr shex
        sta t_adr + 1
        sty t_adr + 2
        ldx six
        lda sidl, x
        jsr shex
        sta t_adr + 3
        sty t_adr + 4
        inc six
        lda #<t_adr
        ldy #>t_adr
        rts
; bsids: the start-up screen's lines, one a SID (boot.asm, which is there
; then): "SID 1 AT $D400, 8580"
bsids   jsr sfind
        lda #0
        sta six
-       lda six
        sta sixp
        clc
        adc #'1'
        sta t_bsn
        ldx #0
        lda #<t_bsid
        ldy #>t_bsid
        jsr bline
        jsr sadr0
        jsr bprint
        ldx sixp
        lda schip, x
        beq +
        tax
        lda t_chl - 2, x
        ldy t_chh - 2, x
        jsr bprint
+       lda six
        cmp sidn
        bcc -
        rts
t_bsid  !raw "SID "
t_bsn   !raw "1 AT ", 0
shex    pha
        and #15
        jsr +
        tay
        pla
        lsr
        lsr
        lsr
        lsr
+       ora #'0'
        cmp #'9' + 1
        bcc +
        adc #6
+       rts
arw     !byte 0
six     !byte 0
sixp    !byte 0
t_sid   !raw "SID ", 0
t_num   !raw "1, 2", 0
t_adr   !raw "$D400", 0
t_sep   !raw ", ", 0
syt_net   !raw "Network", 0
t_vid   !raw "Video", 0
t_none  !raw "None", 0
t_chl   !byte <t_8580, <t_6581
t_chh   !byte >t_8580, >t_6581
t_6581  !raw ", 6581", 0
t_8580  !raw ", 8580", 0

; ------------------------------------------------------------------ the SIDs
; sfind: every SID, up to 8: sidn, where (sidl, sidh), and its chip (schip: 0
; it won't say, 2 an 8580, 3 a 6581). As GUI Demo does it: a SID's oscillator
; 3 reads 0 (an ARMSID's $FF: WORKAROUND W9) while its test bit is on, and
; counts up when it runs; an empty address does neither; a copy of a SID found
; before moves that one too. At 1 MHz. Not in a call (the sound, and a modem's
; bytes can't wait): the first one, then
sfind   lda #1
        sta sidn
        lda #$d4
        sta sidh
        lda #0
        sta sidl
        sta schip
        lda online
        bne sfx
        lda $d031
        sta stbo
        cmp #$ff
        beq +
        lda #0
        sta $d031
+       lda #$20                ; $D420 on
        sta zs
        lda #$d4
        sta zs + 1
sfnext  jsr sissid
        bcs +
        ldx sidn
        lda zs
        sta sidl, x
        lda zs + 1
        sta sidh, x
        inc sidn
+       lda zs
        clc
        adc #32
        sta zs
        bcc +
        inc zs + 1
+       lda zs + 1
        cmp #$d8
        bne +
        lda cfcon               ; $DE00: not with a SwiftLink there
        cmp #1
        beq sfch
        cmp #2
        beq sfch
        lda #$de
        sta zs + 1
+       cmp #$df                ; ($DF00: the REU's)
        bcs sfch
        lda sidn
        cmp #8
        bcc sfnext
sfch    ldx #0                  ; their chips
-       lda sidl, x
        sta zs
        lda sidh, x
        sta zs + 1
        jsr schp
        sta schip, x
        inx
        cpx sidn
        bne -
        lda #$0f                ; (a module's music: its volume)
        sta $d418
        lda stbo
        cmp #$ff
        beq sfx
        sta $d031
sfx     rts
stbo    !byte 0
sidn    !byte 0
sidl    !fill 8, 0
sidh    !fill 8, 0
schip   !fill 8, 0

; sset: register Y of the SID at (zs) = A
; sissid: carry clear: a SID at (zs), not one of those before
sissid  lda #$28                ; those before: held still
        jsr sall
        ldy #24                 ; this one: silent, and held
        lda #$80
        sta (zs), y
        lda #0
        ldy #4
        sta (zs), y
        ldy #11
        sta (zs), y
        ldy #14
        sta (zs), y
        iny
        lda #1
        sta (zs), y
        ldy #18
        lda #$28
        sta (zs), y
        jsr squiet
        bcs snot
        ldy #18
        lda #$20
        sta (zs), y
        jsr sclimb
        bcs snot
        lda zs                  ; the others: still still?
        pha
        lda zs + 1
        pha
        ldx #0
-       lda sidl, x
        sta zs
        lda sidh, x
        sta zs + 1
        jsr squiet
        bcs +
        inx
        cpx sidn
        bne -
        clc
+       pla
        sta zs + 1
        pla
        sta zs
        bcs snot
        ldy #18
        lda #$28
        sta (zs), y
        jsr squiet
        !byte $24               ; (the carry as it is)
snot    sec
        php
        lda #0
        ldy #18
        sta (zs), y
        ldy #14
        sta (zs), y
        iny
        sta (zs), y
        ldy #24
        sta (zs), y
        jsr sall
        plp
        rts
; sall: A to the voice 3 control of those found
sall    sta salv
        lda zs
        pha
        lda zs + 1
        pha
        ldx #0
        ldy #18
-       lda sidl, x
        sta zs
        lda sidh, x
        sta zs + 1
        lda salv
        sta (zs), y
        inx
        cpx sidn
        bne -
        pla
        sta zs + 1
        pla
        sta zs
        rts
salv    !byte 0
; squiet: carry clear: oscillator 3 of (zs) reads 0, or $FF, 24 times
squiet  ldy #27
        lda (zs), y
        beq +
        cmp #$ff
        bne sqn
+       sta salv
        lda #24
        sta sqc
-       lda (zs), y
        cmp salv
        bne sqn
        dec sqc
        bne -
        clc
        rts
sqn     sec
        rts
sqc     !byte 0
; sclimb: carry clear: it counts up from 0, a step every 256 cycles, never
; back, never far at once (an interrupt takes a few)
sclimb  lda #0
        sta salv
        sta sqc
        tax
        ldy #27
scl     lda (zs), y
        cmp #$ff
        bne +
        cpx #0                  ; (an ARMSID before its first step)
        beq scn
+       stx salv
        cmp salv
        bcc sqn
        tax
        sec
        sbc salv
        cmp #16
        bcs sqn
        cpx #64
        bcs scy
scn     lda $d012               ; (two times down the screen at most)
        cmp #$60
        bne scl
-       cmp $d012
        beq -
        inc sqc
        lda sqc
        cmp #3
        bne scl
        sec
        rts
scy     clc
        rts
; schp: which chip: how far its oscillator gets in the same few cycles. X kept
schp    sei
-       lda $d012               ; (no bad line near, and the bar's sprites
        cmp #$f9                ; not yet)
        bne -
        lda #$ff
        ldy #18
        sta (zs), y
        ldy #14
        sta (zs), y
        iny
        sta (zs), y
        lda zs
        clc
        adc #18
        sta scs + 1
        adc #9
        sta scr + 1
        lda zs + 1
        sta scs + 2
        sta scr + 2
        lda #$20
scs     sta $d412
scr     lda $d41b
        cli
        pha
        lda #0
        ldy #18
        sta (zs), y
        ldy #14
        sta (zs), y
        iny
        sta (zs), y
        pla
        cmp #2
        beq +
        cmp #3
        beq +
        lda #0
+       rts

; aval: row X, where the values go, white
aval    stx prow
        lda #20
        sta pcolm
        lda #WHITE
        sta pcl
        rts
; aprint: the text at A/Y, and pcolm past it
aprint  sta dp
        sty dp + 1
        jsr prints
        lda pcolm
        clc
        adc plen
        sta pcolm
        rts
; aspeed: Y = loops of 1280 cycles while the beam goes 64 lines down (as
; boot.asm's bspeed)
aspeed  sei
        ldy #0
        lda #$40
-       cmp $d012
        bne -
--      ldx #0
-       dex
        bne -
        iny
        lda $d012
        cmp #$80
        bcc --
        cli
        rts

arlo    !byte <t_r0, <t_r1, <t_r2, <t_r3, <t_r4, <t_r5, <t_r6, <t_r7, <t_r8
arhi    !byte >t_r0, >t_r1, >t_r2, >t_r3, >t_r4, >t_r5, >t_r6, >t_r7, >t_r8
t_r0    !raw "64 KB", 0
t_r1    !raw "128 KB", 0
t_r2    !raw "256 KB", 0
t_r3    !raw "512 KB", 0
t_r4    !raw "1 MB", 0
t_r5    !raw "2 MB", 0
t_r6    !raw "4 MB", 0
t_r7    !raw "8 MB", 0
t_r8    !raw "16 MB", 0
t_asys  !raw "System Properties", 0
t_asyst !raw "System", 0
t_aflash !raw "/Flash/saves", 0
t_ac64  !raw "Commodore 64", 0
t_a1    !raw "1 MHz", 0
t_a48   !raw "48 MHz Turbo", 0
t_a64   !raw "64 MHz Turbo", 0
t_anone !raw "This Disk", 0
t_apal  !raw "PAL", 0
t_antsc !raw "NTSC", 0
gt_asys !raw 3, 1, WHITE, "This Program", 0
        !raw 5, 3, LGREY, "Program", 0
        !raw 5, 20, WHITE, "StrikeTerm Ultimate", 0
        !raw 6, 3, LGREY, "Version", 0
        !raw 6, 20, WHITE
        +vernum
        !raw 0
        !raw 7, 3, LGREY, "Build Number", 0
        !raw 7, 20, WHITE
        +buildnum
        !raw 0
        !raw 8, 3, LGREY, "Build Date", 0
        !raw 8, 20, WHITE
        +builddate
        !raw 0
        !raw 9, 3, LGREY, "Settings", 0
        !raw 11, 1, WHITE, "This Computer", 0
        !raw 13, 3, LGREY, "Computer", 0
        !raw 14, 3, LGREY, "CPU", 0
        !raw 15, 3, LGREY, "REU", 0
        !raw 23, 33, CYAN + $80, "_", 0
        !raw 23, 35, WHITE, "Back", 0
        !byte $ff
