; StrikeTerm Ultimate - the Ultimate's command interface (stu.prg, the
; loader, and the program both have it)
; by Chris Kewl

; ucmd: send cmdlen bytes of CMDBUF, push, wait for the answer
ucmd    lda $a1                 ; (the answer's deadline: from now)
        sta ut0
        lda UCTL
        and #$08
        beq +
        lda #$08                ; clear an old error
        sta UCTL
+       lda UCTL
        and #$30
        beq +
        lda #$04                ; not idle: abort what was going on
        sta UCTL
-       lda UCTL
        and #$34                ; until idle and the abort handled (ABORT_P):
        bne -                   ; one handled later ends the next command
+       ldx #0
-       lda CMDBUF, x
        sta UCMD
        inx
        cpx cmdlen
        bne -
        lda #$01                ; push
        sta UCTL
uwait   lda UCTL
        and #$01                ; command still pending
        beq unext
        jsr ulate
        bcc uwait
        rts
unext   lda UCTL
        bmi +                   ; data available
        and #$30
        beq +                   ; idle: the answer was dropped, none to come
        cmp #$20                ; Data Last (nothing more)
        beq +
        jsr ulate
        bcc unext
+       rts
; ulate: carry set: nothing from the Ultimate for ~34 seconds (8 x 4.3): given
; up on, so a firmware that never answers can't hang STU (the next command
; aborts this one)
ulate   lda $a1
        sec
        sbc ut0
        cmp #8
        rts
ut0     !byte 0

; uread: this answer's data to (dp), status text to STAT; cnt += bytes
uread   ldy #0
-       lda UCTL
        bpl +
        lda UDAT
        sta (dp), y
        inc dp
        bne ++
        inc dp + 1
++      inc cnt
        bne -
        inc cnt + 1
        jmp -
+       ldx #0
-       bit UCTL
        bvc +
        lda USTA
        cpx #62
        bcs -
        sta STAT, x
        inx
        bne -
+       lda #0
        sta STAT, x
        rts

uack    lda $a1                 ; (a packet came: a new deadline)
        sta ut0
        lda UCTL
        and #$30
        pha
        lda #$02
        sta UCTL
-       lda UCTL                ; (until it has seen that: one that comes late
        and #$02                ; ends the next packet, and the Ultimate waits
        beq +                   ; for good: WORKAROUND W10, #1278)
        jsr ulate
        bcc -
+       pla
        rts

; udo: send the command, read every packet of the answer to RXBUF
udo     lda #<RXBUF
        sta dp
        lda #>RXBUF
        sta dp + 1
; udodp: the same, the answer to (dp)
udodp   lda #0
        sta cnt
        sta cnt + 1
        jsr ucmd
--      jsr uread
        jsr uack
        cmp #$30
        bne +
        jsr unext
        jmp --
+       rts

; statcode: A = the status's first two digits as a number (0 = OK)
statcode
        lda STAT
        sec
        sbc #$30
        asl
        sta cp
        asl
        asl
        clc
        adc cp                  ; * 10
        sta cp
        lda STAT + 1
        sec
        sbc #$30
        clc
        adc cp
        rts

cmd3    sta CMDBUF + 1          ; start a command: target X, command A
        stx CMDBUF
        lda #2
        sta cmdlen
        rts

addch   ldx cmdlen
        sta CMDBUF, x
        inc cmdlen
        rts

cnt     !word 0
cmdlen  !byte 0

