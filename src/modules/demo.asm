; StrikeTerm Ultimate - Demo, a module (demo.stm): an example for module
; writers. No slot image (it doesn't run during calls), just a settings
; page: CONFIG's Modules page opens it with [Config]. It shows how a page
; draws with StrikeTerm's services, reads keys, and keeps its settings
; (STMSET: CONFIG saves them in modules/modules.ini with F1).
; by Chris Kewl

!source "stmapi.asm"

        * = 0
        !text "STM"
        !byte STMAPI
        !byte 2                 ; a page image (no slot image)
        !byte 1, 0              ; version 1.0
        !text "Demo"
        !fill 16 - 4, 0
        !text "An example module, for writers."
        !fill 38 - 31, 0
        !word 0
        !word pageend - page
        !byte 1                 ; its settings: 0 the greeting (1 On),
        !byte 3                 ; 1 how many times (1-9)
        !fill 6, 0
        !fill 128 - *, 0

page
        !pseudopc STMPAGE {
; the page: the greeting On / Off, how many times it's said; RETURN or
; CRSR right / left changes the one the cursor's on, F8 or <- goes back
        lda #0
        sta dfld
draw    jsr S_CLEAR
        lda #<t_title
        ldx #>t_title
        jsr txt
        ldx #3
        ldy #1
        lda #1                  ; white
        jsr S_TEXT
        lda #<t_greet           ; Greeting  On / Off
        ldx #>t_greet
        jsr txt
        ldx #4
        ldy #3
        lda #15
        jsr S_TEXT
        ldx STMSET              ; its value
        lda onlo, x
        ldy onhi, x
        ldx #4
        jsr val
        lda #<t_times           ; Times  n
        ldx #>t_times
        jsr txt
        ldx #5
        ldy #3
        lda #15
        jsr S_TEXT
        lda STMSET + 1
        ora #'0'
        sta t_n
        lda #<t_n
        ldy #>t_n
        ldx #5
        jsr val
        lda STMSET              ; the greeting itself, if it's On
        beq +
        ldx STMSET + 1
        stx dcnt
        lda #7
        sta drow
-       lda #<t_hello
        ldx #>t_hello
        jsr txt
        ldx drow
        ldy #3
        lda #13                 ; light green
        jsr S_TEXT
        inc drow
        dec dcnt
        bne -
+       lda #<t_tip0            ; the tooltip for the one on
        ldx #>t_tip0
        ldy dfld
        beq +
        lda #<t_tip1
        ldx #>t_tip1
+       jsr txt
        jsr S_TIP
keys    jsr S_KEY
        cmp #$11                ; CRSR down / up
        bne +
        lda #1
        sta dfld
        jmp draw
+       cmp #$91
        bne +
        lda #0
        sta dfld
        jmp draw
+       cmp #$8c                ; F8 / <-: back to the Modules page
        beq done
        cmp #$5f
        beq done
        cmp #$0d                ; RETURN / CRSR right: the next value,
        beq next                ; CRSR left: the one before
        cmp #$1d
        beq next
        cmp #$9d
        bne keys
        ldx dfld                ; (one before)
        bne +
        lda STMSET
        eor #1
        sta STMSET
        jmp draw
+       dec STMSET + 1
        bne +
        lda #9
        sta STMSET + 1
+       jmp draw
next    ldx dfld
        bne +
        lda STMSET
        eor #1
        sta STMSET
        jmp draw
+       inc STMSET + 1
        lda STMSET + 1
        cmp #10
        bcc +
        lda #1
        sta STMSET + 1
+       jmp draw
done    rts

; txt: ($fb) = A (low) / X (high)
txt     sta $fb
        stx $fc
        rts
; val: the value A/Y at row X, column 16: <value> reversed pink when the
; cursor's on that row (row 4: field 0, 5: field 1)
val     sta $fb
        sty $fc
        stx drow
        txa
        sec
        sbc #4
        cmp dfld
        bne +
        ldx drow                ; the one on: reversed pink
        ldy #16
        lda #10
        jsr S_REV
        rts
+       ldx drow
        ldy #16
        lda #1
        jmp S_TEXT

dfld    !byte 0
drow    !byte 0
dcnt    !byte 0
onlo    !byte <t_off, <t_on
onhi    !byte >t_off, >t_on
t_title !raw "Demo", 0
t_greet !raw "Greeting", 0
t_times !raw "Times", 0
t_on    !raw "On", 0
t_off   !raw "Off", 0
t_n     !raw "0", 0
t_hello !raw "Hello from a module!", 0
t_tip0  !raw "Say hello on this page, or not.", 0
t_tip1  !raw "How many times it's said: 1 to 9.", 0
        }
pageend
        !if pageend - page > $800 { !error "the demo's page is over 2K" }
