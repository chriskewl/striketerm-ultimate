; ov2.asm: overlay 2 (setup needed, the Dial page: any address): run
; at OVL, kept under the KERNAL (ovload brings it out)
; ------------------------------------------------------------------ setup needed
setupscr_
        jsr cls
        jsr header
        lda #<t_setup
        sta dp
        lda #>t_setup
        sta dp + 1
        ldx #1
        lda #YELLOW
        jsr bar
        +put 4, 4, LGREY, t_needs1
        +put 5, 4, WHITE, t_needs2
        lda #8
        sta prow
        lda #4
        sta pcolm
        lda #32
        sta bw
        lda #9
        sta bh
        lda #MGREY
        sta pcl
        jsr box
        +put 10, 7, LGREY, t_c_ult
        +put 11, 7, LGREY, t_c_turbo
        +put 12, 7, LGREY, t_c_reu
        +put 13, 7, LGREY, t_c_uci
        +put 14, 7, LGREY, t_c_net
        lda ok_uci
        ldx #10
        jsr okmiss
        lda ok_turbo
        ldx #11
        jsr okopt
        lda ok_reu
        ldx #12
        jsr okopt
        lda ok_uci
        ldx #13
        jsr okmiss
        lda ok_net
        ldx #14
        jsr okmiss
        +put 19, 3, LGREY, t_turnon1
        +put 20, 3, WHITE, t_turnon2
        +put 22, 5, DGREY, t_orcfg
        lda #<t_again
        sta dp
        lda #>t_again
        sta dp + 1
        ldx #24
        lda #LBLUE
        jmp bar

; okopt: OK, or (not needed) "OPTIONAL" in grey
okopt   cmp #0
        bne okmiss
        stx prow
        lda #26
        sta pcolm
        lda #DGREY
        sta pcl
        lda #<t_optional
        sta dp
        lda #>t_optional
        sta dp + 1
        jmp prints

okmiss  stx prow
        cmp #0
        beq +
        lda #31
        sta pcolm
        lda #GREEN
        sta pcl
        lda #<t_ok
        sta dp
        lda #>t_ok
        sta dp + 1
        jmp prints
+       lda #26
        sta pcolm
        lda #YELLOW
        sta pcl
        lda #<t_missing
        sta dp
        lda #>t_missing
        sta dp + 1
        jmp prints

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
t_setup !raw "SETUP NEEDED", 0
t_needs1 !raw "StrikeTerm Ultimate needs a C64U,", 0
t_needs2 !raw "an Ultimate 64 or an Ultimate II+", 0
t_c_ult  !raw "An Ultimate", 0
t_optional !raw "OPTIONAL", 0
t_c_turbo !raw "Turbo registers", 0
t_c_reu  !raw "REU enabled", 0
t_c_uci  !raw "Command interface", 0
t_c_net  !raw "Network", 0
t_ok    !raw "OK", 0
t_missing !raw "MISSING", 0
t_turnon1 !raw "Turn on in the Ultimate menu (F2),", 0
t_turnon2 !raw "or run it from its own folder", 0
t_orcfg !raw "(st-ultimate.cfg)", 0
t_again !raw "Press any key to check again", 0
t_addrt !raw "Quick Connect", 0
t_addr1 !raw "Type the board's address and port,", 0
t_addr2 !raw "like bbs.example.com:6400", 0
t_addrp !raw "Address:", 0
t_addrb !raw "Port 23 if none is given", 0
t_dial  !raw "Connect", 0
