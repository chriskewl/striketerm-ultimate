; ov2.asm: overlay 2 (setup needed, About, the Ultimate's name): run
; at OVL, kept under the KERNAL (ovload brings it out)
; hwident: the Ultimate's name (CONTROL GET_HWINFO 0, firmware 3.15 on),
; or a name from what was found: hwname, ASCII, 0-terminated
hwident ldx #4
        lda #$28                ; GET_HWINFO
        jsr cmd3
        lda #0
        jsr addch
        jsr udo
        jsr statcode
        bne hwguess
        ldx cnt                 ; the answer: cnt bytes in RXBUF
        beq hwguess
        cpx #23
        bcc +
        ldx #23
+       lda #0
        sta hwname, x
-       dex
        bmi +
        lda RXBUF, x
        cmp #$20                ; (control characters: spaces)
        bcs ++
        lda #$20
++      sta hwname, x
        jmp -
+       rts
hwguess ldy #0                  ; older firmware: turbo means a U64 or C64U
        lda ok_turbo
        beq +
        ldy #t_hwu64 - t_hwcart
+       ldx #0
-       lda t_hwcart, y
        sta hwname, x
        beq +
        iny
        inx
        bne -
+       rts
hwname  !fill 24, 0
t_hwcart !raw "Ultimate cartridge", 0
t_hwu64 !raw "Ultimate 64 or C64U", 0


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

; ------------------------------------------------------------------ about (F6)
about_  jsr cls
        jsr header
        lda #<t_aboutt
        sta dp
        lda #>t_aboutt
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        +put 3, 2, WHITE, t_name1
        +put 3, 13, YELLOW, t_name2
        +put 3, 22, LGREY, t_ver
        +put 4, 2, LGREY, t_by
        +put 6, 2, LGREY, t_ab1
        +put 7, 2, LGREY, t_ab2
        +put 8, 2, LGREY, t_ab3
        +put 10, 2, LGREY, t_ab4
        +put 11, 2, CYAN, t_site
        +put 13, 2, MGREY, t_fam1
        +put 14, 2, MGREY, t_fam2
        +put 15, 2, MGREY, t_fam3
        +put 17, 2, DGREY, t_test
        lda hwname              ; the machine (asked the first time About
        bne +                   ; opens, never at start-up), the view, the
        lda ok_uci              ; network
        beq +
        jsr hwident
+       +put 18, 2, DGREY, hwname
        lda cview
        beq +
        +put 19, 2, DGREY, t_viewc
        jmp ++
+       +put 19, 2, DGREY, t_views
++      jsr ipstr
        +put 20, 2, DGREY, ipbuf
        lda #<t_page
        sta dp
        lda #>t_page
        sta dp + 1
        ldx #22
        lda #LGREY
        jsr bar
        +fkey 24, 33, t_larr, t_backw, 1
-       jsr GETIN
        beq -
        cmp #$5f
        bne -
        jmp boardlist

