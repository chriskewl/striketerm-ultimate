; ov2.asm: overlay 2 (the Dial page: any address): run
; at OVL, kept under the KERNAL (ovload brings it out)
; ------------------------------------------------------------------ F5: any address
address_ jsr askhang             ; (a call open: hang it up? Yes / No)
        bcc +
        jmp boardlist
+       jsr cls
        jsr header
        lda #<t_addrt
        sta dp
        lda #>t_addrt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +put 5, 2, LGREY, t_addr1
        +put 6, 2, DGREY, t_addr2
        +put 9, 2, MGREY, t_addrp
        lda #<t_addrb
        sta dp
        lda #>t_addrb
        sta dp + 1
        ldx #23
        lda #LBLUE
        jsr bar
        +fkeyw 24, 0, t_return, t_dial, 1, 7
        +fkey 24, 33, t_f8, t_backw, 1
        lda #0
        sta ilen
--      jsr showinput
-       jsr GETIN
        beq -
        cmp #$0d
        beq adone
        cmp #$8c                ; F8 (or <-): back
        beq ++
        cmp #$5f
        bne +
++
        jmp boardlist
+       cmp #$14                ; DEL
        bne +
        lda ilen
        beq --
        dec ilen
        jmp --
+       jsr pet2asc
        beq --
        ldx ilen
        cpx #36
        bcs --
        sta ibuf, x
        inc ilen
        jmp --
adone   lda ilen
        beq --
        lda #0                  ; a C64 board, 40 columns
        sta bcset
        sta btype
        lda #40
        sta bcols
        ldx ilen                ; host[:port]
        lda #0
        sta ibuf, x
        lda #23                 ; telnet's port unless one is given
        sta port
        lda #0
        sta port + 1
        ldx #0
-       lda ibuf, x
        beq ++
        cmp #':'
        beq +
        inx
        bne -
+       lda #0
        sta ibuf, x             ; host ends here
        sta port
        sta port + 1
        inx
-       lda ibuf, x             ; decimal port
        beq ++
        sec
        sbc #$30
        cmp #10
        bcs ++
        pha
        lda port                ; port = port * 10 + digit
        sta tmp
        lda port + 1
        sta tmp + 1
        asl port
        rol port + 1
        asl port
        rol port + 1
        lda port
        clc
        adc tmp
        sta port
        lda port + 1
        adc tmp + 1
        sta port + 1
        asl port
        rol port + 1
        pla
        clc
        adc port
        sta port
        bcc +
        inc port + 1
+       inx
        bne -
++      ldx #0
-       lda ibuf, x
        sta bhost, x
        sta bname, x
        beq +
        inx
        cpx #31
        bcc -
        lda #0
        sta bname + 31
-       lda ibuf, x
        sta bhost, x
        beq +
        inx
        bne -
+       jmp connect

showinput
        lda #10
        sta prow
        lda #2
        sta pcolm
        lda #WHITE
        sta pcl
        lda #32
        ldx #37
        jsr fillrow
        ldx ilen
        lda #0
        sta ibuf, x
        +put 10, 2, WHITE, ibuf
        lda #2
        clc
        adc ilen
        sta pcolm
        lda #$a0                ; cursor
        jmp putc

; pet2asc: the key in A as ASCII for a host name (0: not allowed)
pet2asc cmp #$41
        bcc +
        cmp #$5b
        bcs +
        ora #$20                ; letters, typed unshifted: lowercase
        rts
+       cmp #$c1
        bcc +
        cmp #$db
        bcs +
        and #$7f                ; shifted letters: capitals
        rts
+       cmp #$20
        bcc +
        cmp #$40
        bcs +
        rts                     ; digits and . : - /
+       lda #0
        rts

ilen    !byte 0
ibuf    !fill 40, 0

; its texts
t_addrt !raw "Quick Connect", 0
t_addr1 !raw "Type the board's address and port,", 0
t_addr2 !raw "like bbs.example.com:6400", 0
t_addrp !raw "Address:", 0
t_addrb !raw "Port 23 if none is given", 0
t_dial  !raw "Connect", 0
