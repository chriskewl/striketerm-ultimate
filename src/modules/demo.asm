; StrikeTerm Ultimate - Demo, a module (demo.stm): an example for module
; writers. No slot image (it doesn't run during calls), just a settings
; page: the Settings button on its row in Config opens it. It shows how a page
; draws with StrikeTerm's services, reads keys, and keeps its settings
; (STMSET: CONFIG saves them in modules/modules.ini with F1).
; by Chris Kewl

!source "stmapi.asm"
MSCR    = $c000                 ; the screen (its colors at $d800)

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
; the page: the greeting (a checkbox), how many times it's said; RETURN,
; SPACE or CRSR right / left changes the one the cursor's on, F5 or <- goes
; back (S_KEY gives <- for F5)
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
        lda #<t_greet           ; Greeting  [v]
        ldx #>t_greet
        jsr txt
        ldx #5
        ldy #3
        lda #15
        jsr S_TEXT
        lda #<t_box
        ldx #>t_box
        ldy #5
        jsr val
        lda STMSET              ; (the check mark: S_TEXT can't write it)
        beq +
        lda #$7a
        ora hili
        sta MSCR + 5 * 40 + 21
        lda hili                ; (light green, or the cursor's color)
        bne +
        lda #13
        sta $d800 + 5 * 40 + 21
+       lda #<t_times           ; Times  [n  v]
        ldx #>t_times
        jsr txt
        ldx #6
        ldy #3
        lda #15
        jsr S_TEXT
        lda STMSET + 1
        ora #'0'
        sta t_drop + 1
        lda #<t_drop
        ldx #>t_drop
        ldy #6
        jsr val
        lda #$60                ; (and its arrow)
        ora hili
        sta MSCR + 6 * 40 + 37
        lda STMSET              ; the greeting itself, if it's On
        beq +
        ldx STMSET + 1
        stx dcnt
        lda #8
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
+       cmp #$5f                ; <- (and F5): back to Config
        beq done
        cmp #$0d                ; RETURN / SPACE / CRSR right: the next
        beq next                ; value, CRSR left: the one before
        cmp #$20
        beq next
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
; val: the field A (low) / X (high) at row Y, column 20, its brackets gray;
; the one the cursor's on (row 5: field 0, 6: field 1) reversed cyan, and
; hili $80
val     jsr txt
        sty drow
        tya
        sec
        sbc #5
        cmp dfld
        bne +
        lda #$80
        sta hili
        ldx drow
        ldy #20
        lda #3
        jmp S_REV
+       lda #0
        sta hili
        ldx drow
        ldy #20
        lda #15
        jsr S_TEXT
        lda #12                 ; (the brackets' gray)
        ldx dfld
        bne +                   ; (field 1's on: this is the checkbox)
        sta $d800 + 6 * 40 + 20
        sta $d800 + 6 * 40 + 38
        lda #11                 ; (its arrow: dark gray)
        sta $d800 + 6 * 40 + 37
        rts
+       sta $d800 + 5 * 40 + 20
        sta $d800 + 5 * 40 + 22
        rts

dfld    !byte 0
drow    !byte 0
dcnt    !byte 0
hili    !byte 0
t_title !raw "Demo", 0
t_greet !raw "Greeting", 0
t_times !raw "Times", 0
t_box   !raw "[ ]", 0
t_drop  !raw "[1                ]", 0
t_hello !raw "Hello from a module!", 0
t_tip0  !raw "Say hello on this page, or not.", 0
t_tip1  !raw "How many times it's said: 1 to 9.", 0
        }
pageend
        !if pageend - page > $800 { !error "the demo's page is over 2K" }
