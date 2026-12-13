; StrikeTerm Ultimate - ANSI music on the SID
; by Chris Kewl
;
; ESC[N, ESC[| or ESC[M (no number), then a tune in GW-BASIC's PLAY
; language, then Ctrl-N ($0e). Played on SID voice 1 in the background,
; a step each frame from the raster interrupt (mtick).
;   A-G (# + sharp, - flat), then a length and dots    a note
;   N n    note 0-84 (0: a rest)                        O n  octave 0-6
;   < >    octave down / up                             L n  length 1-64
;   T n    tempo 32-255 (quarter notes a minute)        P n, R n  a rest
;   MN ML MS  normal, legato, staccato (MF MB: taken, nothing changes)
; Anything else in a tune (a CR, an ESC) means it wasn't one: StrikeTerm
; drops it and goes on with the text.

MBUF    = $8f00                 ; the tune, 255 bytes at most (bank 2,
                                ; after the background sprites)

; mstart (acsi): a tune begins
mstart  jsr mstop
        lda #5
        sta astate
        lda #0
        sta mlen
        rts

; mcollect (aesc, astate 5): the tune's bytes, till Ctrl-N
mcollect
        cmp #$0e
        beq mgo
        cmp #$20                ; a control character: no tune after all
        bcc mnot
        cmp #$7f
        bcs mnot
        ldx mlen
        cpx #255
        beq +
        sta MBUF, x
        inc mlen
+       rts
mnot    ldx #0
        stx astate
        jmp anorm               ; (the byte as text)
mgo     lda #0
        sta astate
        sta mpos
        sta mtime
        sta mdots
        lda #120
        sta mtempo
        lda #4
        sta mlenv
        sta moct
        lda #8                  ; normal: the note sounds 7/8 of its time
        sta mart
        lda #$0f                ; the SID: full volume, voice 1 a pulse
        sta $d418
        lda #$00
        sta $d402
        lda #$08
        sta $d403
        lda #$09
        sta $d405
        lda #$a0
        sta $d406
        lda #1
        sta mplay
        rts

; mstop: no more tune
mstop   lda #0
        sta mplay
        lda #$40
        sta $d404
        rts

; mtick (the raster interrupt, once a frame)
mtick   lda mplay
        beq ++
        lda mtime
        beq mnext
        dec mtime
        lda mtime
        cmp moff
        bne ++
        lda #$40                ; the note's sounding part over: gate off
        sta $d404
++      rts

; mnext: the tune's next note or rest
mnext   ldx mpos
        cpx mlen
        bcc +
        jmp mstop               ; the end
+       lda MBUF, x
        inc mpos
        jsr mupper
        cmp #'A'
        bcc mnext2
        cmp #'H'
        bcs mnext2
        sec                     ; A-G: the note in the octave
        sbc #'A'
        tax
        lda mstep, x
        sta mnote
        jsr mpeek               ; # + -
        cmp #'#'
        beq +
        cmp #'+'
        bne ++
+       inc mpos
        inc mnote
        jmp +++
++      cmp #'-'
        bne +++
        inc mpos
        dec mnote
+++     lda moct                ; + octave * 12
        asl
        asl
        sta mtmp
        asl
        clc
        adc mtmp
        clc
        adc mnote
        bpl +
        lda #0                  ; (C- in octave 0)
+       cmp #84
        bcc +
        lda #83
+       sta mnote
        jsr mlength
        jmp mplayn

mnext2  cmp #'N'                ; N n: a note by number (0 a rest)
        bne +
        jsr mnum
        lda mval
        beq mrest0
        sec
        sbc #1
        cmp #84
        bcc ++
        lda #83
++      sta mnote
        lda mlenv
        sta mlcur
        lda #0
        sta mdots
        jsr mdur
        jmp mplayn
mrest0  lda mlenv
        sta mlcur
        lda #0
        sta mdots
        jsr mdur
        jmp mrestn
+       cmp #'P'                ; P n, R n: a rest
        beq +
        cmp #'R'
        bne ++
+       jsr mlength
        jmp mrestn
++      cmp #'O'
        bne +
        jsr mnum
        lda mval
        cmp #7
        bcs mloop
        sta moct
        jmp mnext
+       cmp #'>'
        bne +
        lda moct
        cmp #6
        bcs mloop
        inc moct
        jmp mnext
+       cmp #'<'
        bne +
        lda moct
        beq mloop
        dec moct
        jmp mnext
+       cmp #'L'
        bne +
        jsr mnum
        lda mval
        beq mloop
        cmp #65
        bcs mloop
        sta mlenv
        jmp mnext
+       cmp #'T'
        bne +
        jsr mnum
        lda mval
        cmp #32
        bcc mloop
        sta mtempo
        jmp mnext
+       cmp #'M'                ; MN ML MS (MF MB: nothing)
        bne mloop
        jsr mpeek
        jsr mupper
        inc mpos
        ldx #8
        cmp #'N'
        beq +
        ldx #0
        cmp #'L'
        beq +
        ldx #4
        cmp #'S'
        bne mloop
+       stx mart
mloop   jmp mnext               ; (spaces and the rest: skipped)

; mplayn: mnote sounding for mtime frames
mplayn  ldx mnote
        lda $02a6
        beq +
        lda mfpallo, x
        sta $d400
        lda mfpalhi, x
        sta $d401
        jmp ++
+       lda mfntsclo, x
        sta $d400
        lda mfntschi, x
        sta $d401
++      lda #$40                ; (a fresh attack each note)
        sta $d404
        lda #$41
        sta $d404
        jmp mgate
; mrestn: silence for mtime frames
mrestn  lda #$40
        sta $d404
mgate   lda mart                ; gate off with mtime / mart frames left
        beq +                   ; (legato: 0, never)
        lda mtime
        lsr
        lsr
        lsr
        ldx mart
        cpx #8
        beq ++
        asl                     ; (staccato: a quarter)
++      sta moff
        rts
+       lda #0
        sta moff
        rts

; mlength: an optional length (else L's) and dots, then mdur
mlength jsr mpeek
        cmp #'0'
        bcc +
        cmp #'9' + 1
        bcs +
        jsr mnum
        lda mval
        beq +
        cmp #65
        bcc ++
+       lda mlenv
++      sta mlcur
        lda #0
        sta mdots
-       jsr mpeek
        cmp #'.'
        bne mdur
        inc mpos
        inc mdots
        bne -

; mdur: mtime = frames for a 1/mlcur note at mtempo, dots added:
; 240 seconds / (length * tempo), times 50 or 60 frames
mdur    lda #0                  ; divisor: mlcur * mtempo
        sta mdiv
        sta mdiv + 1
        ldx mlcur
-       lda mdiv
        clc
        adc mtempo
        sta mdiv
        bcc +
        inc mdiv + 1
+       dex
        bne -
        lda #<12000             ; PAL: 240 * 50
        ldx #>12000
        ldy $02a6
        bne +
        lda #<14400             ; NTSC: 240 * 60
        ldx #>14400
+       sta mnum16
        stx mnum16 + 1
        lda #0                  ; mnum16 / mdiv (16 / 16 bits)
        sta mrem
        sta mrem + 1
        ldx #16
-       asl mnum16
        rol mnum16 + 1
        rol mrem
        rol mrem + 1
        lda mrem
        sec
        sbc mdiv
        tay
        lda mrem + 1
        sbc mdiv + 1
        bcc +
        sta mrem + 1
        sty mrem
        inc mnum16
+       dex
        bne -
        lda mnum16 + 1          ; (5 seconds at most)
        beq +
        lda #255
        sta mnum16
+       lda mnum16
        bne +
        lda #1
+       ldx mdots               ; each dot: half as long again
        beq +
-       sta mtmp
        lsr
        clc
        adc mtmp
        bcc ++
        lda #255
++      dex
        bne -
+       sta mtime
        rts

; mnum: the number at mpos -> mval (255 at most)
mnum    lda #0
        sta mval
-       jsr mpeek
        cmp #'0'
        bcc +
        cmp #'9' + 1
        bcs +
        inc mpos
        sbc #'0' - 1            ; (carry clear)
        sta mtmp
        lda mval
        cmp #26
        bcs ++
        asl
        sta mtmp + 1
        asl
        asl
        clc
        adc mtmp + 1
        adc mtmp
        bcc +++
++      lda #255
+++     sta mval
        jmp -
+       rts

; mpeek: the byte at mpos (0 past the end), mpos stays
mpeek   ldx mpos
        cpx mlen
        bcs +
        lda MBUF, x
        rts
+       lda #0
        rts

; mupper: a-z as A-Z
mupper  cmp #'a'
        bcc +
        cmp #'z' + 1
        bcs +
        and #$df
+       rts

mstep   !byte 9, 11, 0, 2, 4, 5, 7  ; A B C D E F G: semitones from C

mplay   !byte 0
mlen    !byte 0
mpos    !byte 0
mtime   !byte 0
moff    !byte 0
mnote   !byte 0
moct    !byte 4
mlenv   !byte 4
mlcur   !byte 4
mtempo  !byte 120
mart    !byte 8
mdots   !byte 0
mval    !byte 0
mtmp    !byte 0, 0
mdiv    !word 0
mnum16  !word 0
mrem    !word 0

!source "musictab.asm"
