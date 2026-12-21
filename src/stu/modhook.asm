; StrikeTerm Ultimate - the slot module's calls: one module (from modules/,
; loaded at start-up: boot.asm) keeps running during calls, at MSLOT (its
; entries: src/modules/stmapi.asm). With no module in the slot, an ANSI
; tune's text is dropped, till Ctrl-N.
; by Chris Kewl

mres    !byte 0                 ; 1: a module in the slot

mstop   lda mres
        beq +
        jmp MS_STOP
+       rts
mtick   lda mres
        beq +
        jmp MS_TICK
+       rts
; mstart (acsi): a tune begins
mstart  lda #5
        sta astate
        lda mres
        beq +
        jmp MS_TUNE
+       rts
; mcollect (aesc, astate 5): the tune's bytes, till Ctrl-N; a control
; character means it wasn't a tune: that byte as text, the rest dropped
mcollect
        cmp #$0e
        beq mend
        cmp #$20
        bcc mnot
        cmp #$7f
        bcs mnot
        ldx mres
        beq +
        jmp MS_BYTE
+       rts
mnot    ldx #0
        stx astate
        jmp anorm
mend    ldx #0
        stx astate
        ldx mres
        beq +
        jmp MS_BYTE
+       rts
