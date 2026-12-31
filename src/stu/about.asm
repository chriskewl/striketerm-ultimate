; StrikeTerm Ultimate - About (F6), to the GUI Standard: part 22 of stu.ovl,
; at OVL. Page 1: the QR code, the program and the System button (System
; Properties); the StrikeTerm family; Thanks
; by Chris Kewl

APAGES  = 3
        !source "date.asm"      ; (the build: tools/build.sh)
about_  lda #0
        sta apg
adraw   jsr cls
        jsr header
        ldx apg
        lda aptlo, x
        ldy apthi, x
        jsr atitle
        ldx apg
        bne +
        jsr aqr
        inc quip                ; (another each time)
        ldx quip
        cpx #QUIPS + 1
        bcc *+7
        ldx #1
        stx quip
        lda aqlo - 1, x
        ldy aqhi - 1, x
        jsr gtext
+       ldx apg
        cpx #1
        bne +
        jsr afamily
+       ldx apg
        lda aplo, x
        ldy aphi, x
        jsr gtext
        lda apg                 ; "Page 1/3" on the status bar
        clc
        adc #'1'
        sta t_apage + 5
        lda #<t_apage
        ldy #>t_apage
        jsr astat
        lda #<k_aback           ; the keys: one with nowhere to go is dark
        ldy #>k_aback
        jsr gkeys
        ldx #0
        lda apg
        bne +
        inx
+       lda akplo, x
        ldy akphi, x
        jsr gkeys
        ldx #0
        lda apg
        cmp #APAGES - 1
        bne +
        inx
+       lda aknlo, x
        ldy aknhi, x
        jsr gkeys
ab_akey    jsr GETIN
        beq ab_akey
        cmp #'+'
        beq anext
        cmp #$1d
        beq anext
        cmp #'-'
        beq aprev
        cmp #$9d
        beq aprev
        cmp #$0d                ; RETURN: System
        beq aret
        cmp #$8b                ; F6, <-, RUN/STOP: back
        beq +
        cmp #$5f
        beq +
        cmp #$03
        bne ab_akey
+       jmp helpbk
anext   lda apg
        cmp #APAGES - 1
        bcs ab_akey
        inc apg
        jmp adraw
aprev   lda apg
        beq ab_akey
        dec apg
        jmp adraw
aret    lda apg
        bne ab_akey

; asys: System Properties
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
        ldx #9                  ; its folder: its last 19, if it's longer
        jsr aval
        ldy #$ff
-       iny
        lda inidir, y
        bne -
        tya
        sec
        sbc #19
        bcc ++
        beq ++
        clc
        adc #3
        pha
        lda #<t_adots
        ldy #>t_adots
        jsr aprint
        pla
        !byte $2c
++      lda #0
        clc
        adc #<inidir
        ldy #>inidir
        bcc +
        iny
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
        ldx #16                 ; its address (past "Network: ")
        jsr aval
        lda #<t_anone
        ldy #>t_anone
        ldx ok_net
        beq +
        jsr ipstr
        lda #<(ipbuf + 9)
        ldy #>(ipbuf + 9)
+       jsr aprint
        ldx #17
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
        beq +
        cmp #$0d
        bne -
+       jmp adraw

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

; aqr: the QR code, 15 x 15 from row 3, column 1: 2 x 2 dots a character
aqr     jsr fblock              ; (the font's quarter blocks)
        lda #0
        sta aqi
        lda #3
        sta prow
        lda #WHITE
        sta pcl
--      lda #1
        sta pcolm
-       lda aqi
        lsr
        tax
        lda qrdots, x
        bcc +
        lsr
        lsr
        lsr
        lsr
+       and #$0f
        tax
        lda aqch, x
        jsr putc
        inc aqi
        lda pcolm
        cmp #16
        bne -
        inc prow
        lda prow
        cmp #18
        bne --
        rts
aqi     !byte 0
; (dots 1 upper left, 2 upper right, 4 lower left, 8 lower right)
aqch    !byte $20, $7e, $7c, $e2, $7b, $61, $ff, $ec, $6c, $7f, $e1, $fb, $62, $fc, $fe, $a0
qrdots  !byte $CC, $CC, $CC, $CC, $CC, $CC, $CC, $F4, $33, $B3, $FB, $BF, $3B, $33, $5B, $AF, $B3, $0A, $6E
        !byte $F7, $3A, $AB, $F5, $0A, $AA, $DB, $9C, $AA, $A0, $5A, $2F, $33, $9A, $8B, $BB, $32, $A3, $F5
        !byte $7B, $33, $D1, $19, $F6, $3B, $5B, $9F, $D4, $E1, $43, $34, $45, $BC, $F5, $05, $1E, $86, $6F
        !byte $29, $CD, $5A, $2F, $23, $BB, $6F, $C0, $2B, $B1, $F5, $3A, $36, $75, $9A, $12, $29, $5E, $3F
        !byte $33, $8B, $39, $AB, $AB, $BC, $F5, $3A, $AB, $4A, $45, $32, $5A, $5A, $AF, $A0, $EA, $47, $54
        !byte $3E, $A1, $F5, $32, $A3, $5B, $D0, $99, $C6, $5A, $FF, $FF, $FF, $FF, $FF, $FF, $FF, $05

; afamily: three round boxes, a line from each to the next
afamily ldx #2
-       stx apx
        lda abrow, x
        sta prow
        lda #0
        sta pcolm
        lda #5
        sta bh
        lda #40
        sta bw
        lda abcol, x
        sta pcl
        jsr box
        ldx apx
        beq +
        lda abrow, x            ; the line above it
        sec
        sbc #1
        sta prow
        lda #20
        sta pcolm
        lda #MGREY
        sta pcl
        lda #G_V
        jsr putc
        ldx apx
+       dex
        bpl -
        rts
apx     !byte 0
abrow   !byte 3, 9, 15
abcol   !byte MGREY, MGREY, LGREY

apg     !byte 0
aptlo   !byte <t_apt1, <t_apt2, <t_apt3
apthi   !byte >t_apt1, >t_apt2, >t_apt3
aplo    !byte <gt_ab1, <gt_ab2, <gt_ab3
aphi    !byte >gt_ab1, >gt_ab2, >gt_ab3
akplo   !byte <k_aprev, <k_aprev0
akphi   !byte >k_aprev, >k_aprev0
aknlo   !byte <k_anext, <k_anext0
aknhi   !byte >k_anext, >k_anext0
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
t_apt1  !raw "About", 0
t_apt2  !raw "About: The StrikeTerm Family", 0
t_apt3  !raw "About: Thanks", 0
t_asys  !raw "System Properties", 0
t_asyst !raw "System", 0
t_apage !raw "Page 1/", '0' + APAGES, 0
t_adots !raw "...", 0
t_ac64  !raw "Commodore 64", 0
t_a1    !raw "1 MHz", 0
t_a48   !raw "48 MHz Turbo", 0
t_a64   !raw "64 MHz Turbo", 0
t_anone !raw "None", 0
t_apal  !raw "PAL", 0
t_antsc !raw "NTSC", 0
k_aprev !raw 1, "-Prev", 0, 0
k_aprev0 !raw 1 + $40, "-Prev", 0, 0
k_anext !raw 11, "+Next", 0, 0
k_anext0 !raw 11 + $40, "+Next", 0, 0
k_aback !raw 31, "6Back", 0, 0

; the light red words: one after another, each time page 1 shows
QUIPS   = 5
aqlo    !byte <gt_q1, <gt_q2, <gt_q3, <gt_q4, <gt_q5
aqhi    !byte >gt_q1, >gt_q2, >gt_q3, >gt_q4, >gt_q5
gt_q1   !raw 19, 17, LRED, "Please hang up", 0
        !raw 20, 17, LRED, "and try again.", 0, $ff
gt_q2   !raw 18, 17, LRED, "Modem: *LINE NOISE*", 0
        !raw 19, 17, LRED, "*CRACKLE* NO CARRIER", 0
        !raw 20, 17, LRED, "Me: MOM!", 0, $ff
gt_q3   !raw 18, 17, LRED, "Baud? Where we're", 0
        !raw 19, 17, LRED, "going we don't need", 0
        !raw 20, 17, LRED, "baud!", 0, $ff
gt_q4   !raw 19, 17, LRED, "Get off the phone!", 0
        !raw 20, 17, LRED, "I'm downloading!", 0, $ff
gt_q5   !raw 19, 17, LRED, "99% done", 0
        !raw 20, 17, LRED, "Then the phone rang.", 0, $ff

; the pages' words: row, column, color, text, 0
gt_ab1  !raw 3, 17, WHITE, "StrikeTerm", 0
        !raw 4, 17, YELLOW, "Ultimate", 0
        !raw 4, 26, LGREY
        +vertextl
        !raw 0
        !raw 5, 17, LBLUE, "A Terminal for the C64", 0
        !raw 6, 17, LGREY, "by Chris Kewl", 0
        !raw 7, 17, DGREY, "Build "
        +buildnum
        !raw 0
        !raw 8, 17, DGREY
        +builddate
        !raw 0
        !raw 10, 17, DGREY, "Free Software:", 0
        !raw 11, 17, LGREY, "GPL-3.0", 0
        !raw 13, 17, CYAN + $80, "   System    ", 0
        !raw 16, 17, LGREY, "Info and Updates:", 0
        !raw 17, 17, CYAN, "chriskewl.com", 0
        !raw 19, 1, DGREY, "Scan with your", 0
        !raw 20, 2, DGREY, "phone camera", 0
        !byte $ff
gt_ab2  !raw 4, 2, WHITE, "Novaterm", 0
        !raw 4, 29, MGREY, "1989-2001", 0
        !raw 5, 2, LGREY, "Nick Rossi (and Errol Smith)", 0
        !raw 6, 2, DGREY, "The C64 terminal to beat", 0
        !raw 10, 2, WHITE, "Striketerm 2013 & 2014", 0
        !raw 10, 29, MGREY, "2012-2014", 0
        !raw 11, 2, LGREY, "Alwyz", 0
        !raw 12, 2, DGREY, "A streamlined Novaterm 9.6c", 0
        !raw 16, 2, YELLOW, "StrikeTerm Ultimate", 0
        !raw 16, 34, MGREY, "2026", 0
        !raw 17, 2, YELLOW, "Chris Kewl", 0
        !raw 18, 2, LGREY, "New code to speed up all C64s", 0
        !byte $ff
gt_ab3  !raw 3, 3, WHITE, "Nick Rossi", 0
        !raw 4, 3, LGREY, "Novaterm, where it all started,", 0
        !raw 5, 3, LGREY, "and for making it free;", 0
        !raw 6, 3, LGREY, "software assets used with", 0
        !raw 7, 3, LGREY, "permission", 0
        !raw 9, 3, WHITE, "Errol Smith", 0
        !raw 10, 3, LGREY, "Finishing Novaterm 10", 0
        !raw 12, 3, WHITE, "Alwyz", 0
        !raw 13, 3, LGREY, "Striketerm 2013 and 2014", 0
        !raw 15, 3, WHITE, "Gideon Zweijtzer", 0
        !raw 16, 3, LGREY, "The Ultimate 64, the C64U and", 0
        !raw 17, 3, LGREY, "the command interface", 0
        !raw 19, 3, YELLOW, "...and you, for calling!", 0
        !byte $ff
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
        !raw 16, 3, LGREY, "Network", 0
        !raw 17, 3, LGREY, "Video", 0
        !raw 23, 33, CYAN + $80, "_", 0
        !raw 23, 35, WHITE, "Back", 0
        !byte $ff
