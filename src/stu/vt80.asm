; StrikeTerm Ultimate - the VT area's code for C64 80 boards (st-ultimate
; .ovl's part 8, at VTKEEP while one is called): the same entries as
; vt102.asm's (VT_*), only C64 80's, the reset and the clock used
; by Chris Kewl

        rts                     ; VT_ESC .. VT_GFX: not used here
        nop
        nop
        rts
        nop
        nop
        rts
        nop
        nop
        rts
        nop
        nop
        rts
        nop
        nop
        jmp v8reset             ; VT_RESET: a new session
        rts                     ; VT_AKEY: not used (keys go as PETSCII)
        nop
        nop
        jmp vpet                ; VT_PET: byte A from a C64 80 board
        jmp svpclk              ; VT_CLK: the Clock saver's box
        rts                     ; VT_Y: not used
        nop
        nop
        rts                     ; VT_AED, VT_AEL: not used
        nop
        nop
        rts
        nop
        nop

v8reset lda #1                  ; lowercase, as C64 boards start
        sta c8case
        lda #0
        sta c8esc
        sta vgfx
        sta vyp
        lda #<v8rti             ; (RESTORE while the KERNAL is out: back)
        sta $fffa
        lda #>v8rti
        sta $fffb
        rts
v8rti   rti

!source "c64x80.asm"
!source "vtchars.asm"
!source "svclock.asm"
