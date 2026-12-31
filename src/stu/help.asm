; StrikeTerm Ultimate - Help (F7), to the GUI Standard: part 21 of stu.ovl,
; at OVL. Four pages; it opens at the one for where it was opened (hlpto).
; Key names yellow (column 3), what they do light grey (column 20)
; by Chris Kewl

HPAGES  = 4
help_   ldx hlpto               ; the list, Config, Session, -, the Status
        lda hpfrom, x           ; Bar Editor (from Config, from a board)
        sta hpg
        jsr cls
        jsr header
        lda #<t_htitle
        sta dp
        lda #>t_htitle
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
hdraw   ldx hpg
        lda hplo, x
        sta hp
        lda hphi, x
        sta hp + 1
        lda #3
        sta hrow
hrowlp  ldx hrow                ; a row, out of sight till it's whole
        jsr shclr
        jsr hget
        beq hrowdn              ; (the end: the rows left blank)
        cmp #2
        beq hskip               ; a blank row
        cmp #1
        bne +
        jsr hskip1              ; a heading, and a blank row under it
        lda #1
        ldx #WHITE
        jsr htext
        jsr shend
        inc hrow
        ldx hrow
        jsr shclr
        jmp hrowdn
+       lda #3                  ; a key, and what it does
        ldx #YELLOW
        jsr htext
        lda #20
        ldx #LGREY
        jsr htext
        jmp hrowdn
hskip   jsr hskip1
hrowdn  jsr shend
        inc hrow
        lda hrow
        cmp #22
        bne hrowlp
        lda hpg                 ; "Page 1/4" on the status bar
        clc
        adc #'1'
        sta t_hpage + 5
        lda #<t_hpage
        sta dp
        lda #>t_hpage
        sta dp + 1
        ldx #22
        lda #LBLUE
        jsr bar
        ldx #<k_hprev           ; the keys: one with nowhere to go is dark
        ldy #>k_hprev
        lda hpg
        bne +
        ldx #<k_hprev0
        ldy #>k_hprev0
+       txa
        jsr gkeys
        ldx #<k_hnext
        ldy #>k_hnext
        lda hpg
        cmp #HPAGES - 1
        bne +
        ldx #<k_hnext0
        ldy #>k_hnext0
+       txa
        jsr gkeys
hkey    jsr GETIN
        beq hkey
        cmp #'+'
        beq hnext
        cmp #$1d
        beq hnext
        cmp #'-'
        beq hprev
        cmp #$9d
        beq hprev
        cmp #$88                ; F7, <-, RUN/STOP: back
        beq +
        cmp #$5f
        beq +
        cmp #$03
        bne hkey
+       jmp helpbk
hnext   lda hpg
        cmp #HPAGES - 1
        bcs hkey
        inc hpg
        jmp hdraw
hprev   lda hpg
        beq hkey
        dec hpg
        jmp hdraw

; hget: the byte at hp (Z set if 0)
hget    lda hp
        sta dp
        lda hp + 1
        sta dp + 1
        ldy #0
        lda (dp), y
        rts
hskip1  inc hp
        bne +
        inc hp + 1
+       rts
; htext: the text at hp on this row, column A, color X; hp past it
htext   sta pcolm
        stx pcl
        jsr hget
        jsr prints
        sec                     ; (its 0 too)
        lda hp
        adc plen
        sta hp
        bcc +
        inc hp + 1
+       rts

hpg     !byte 0
hrow    !byte 0
hp      !word 0
hpfrom  !byte 0, 3, 2, 0, 1, 1
hplo    !byte <hp1, <hp2, <hp3, <hp4
hphi    !byte >hp1, >hp2, >hp3, >hp4
t_htitle !raw "Help", 0
t_hpage !raw "Page 1/4", 0
k_hprev !raw 1, "-Prev", 0, 31, "7Back", 0, 0
k_hprev0 !raw 1 + $40, "-Prev", 0, 31, "7Back", 0, 0
k_hnext !raw 11, "+Next", 0, 0
k_hnext0 !raw 11 + $40, "+Next", 0, 0

; the pages: 1 a heading, 2 a blank row, else a key and what it does
hp1     !raw 1, "Board List", 0
        !raw "Cursor", 0, "Pick a Board", 0
        !raw "RETURN or F1", 0, "Dial It", 0
        !raw "Letters", 0, "Jump to a Name", 0
        !raw "*", 0, "Favorite On or Off", 0
        !raw "F2", 0, "Edit It", 0
        !raw "F3", 0, "Quick: Any Address", 0
        !raw "F4", 0, "Favorites, or All", 0
        !raw "DEL", 0, "Delete It", 0
        !raw "C= F1", 0, "Last Call's Page", 0
        !raw 2
        !raw 1, "Everywhere", 0
        !raw "F5", 0, "Config", 0
        !raw "F7", 0, "Help", 0
        !raw "_ or RUN/STOP", 0, "Back", 0
        !byte 0
hp2     !raw 1, "On a Board", 0
        !raw "C= F1", 0, "Session Page", 0
        !raw "C= F3", 0, "Send or Get Files", 0
        !raw "C= F5", 0, "Scroll Back", 0
        !raw "C= F7", 0, "Hang Up", 0
        !raw "CTRL F1 to F7", 0, "Hotkeys 1 to 4", 0
        !raw "C= SHIFT F1", 0, "Bars On or Off", 0
        !raw "C= SHIFT F3", 0, "Status Bar Editor", 0
        !raw 2
        !raw 1, "C64 Boards", 0
        !raw "F1 to F8", 0, "The Board's F-Keys", 0
        !raw 2
        !raw 1, "ANSI Boards", 0
        !raw "CTRL A to Z", 0, "Control Codes", 0
        !raw "_", 0, "ESC", 0
        !byte 0
hp3     !raw 1, "Session Page", 0
        !raw "F1", 0, "Back to the Board", 0
        !raw "F2", 0, "Board List", 0
        !raw "F3", 0, "Files", 0
        !raw "F4", 0, "Hang Up, or Redial", 0
        !raw "1 to 4", 0, "Send a Hotkey", 0
        !raw 2
        !raw 1, "Files", 0
        !raw "F1", 0, "Start, or Send", 0
        !raw "F2", 0, "Browse", 0
        !raw "RETURN", 0, "Check a File", 0
        !raw "_ or RUN/STOP", 0, "Cancel", 0
        !byte 0
hp4     !raw 1, "Scrolling Back", 0
        !raw "Cursor", 0, "One Line", 0
        !raw "F1 and F7", 0, "One Page", 0
        !raw "HOME", 0, "The Oldest", 0
        !raw "C= F5", 0, "Back to the Board", 0
        !raw 2
        !raw 1, "Config", 0
        !raw "Cursor Up/Down", 0, "Pick a Setting", 0
        !raw "Left/Right", 0, "Change It", 0
        !raw "RETURN", 0, "Change or Open It", 0
        !raw "+ and -", 0, "Next/Last Group", 0
        !raw "F1", 0, "Save Settings", 0
        !raw "F3", 0, "Undo This One", 0
        !byte 0
