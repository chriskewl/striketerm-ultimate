; StrikeTerm Ultimate - capture: what a board sends, saved as it came
; by Chris Kewl
;
; F3 on the session page (C= F1) turns it on and off. The bytes go, raw
; (telnet's included), to capture.ans in the downloads folder beside
; st-ultimate.ini (in that folder itself when there is none). A
; new capture starts the file again. Hanging up or the line going ends it.
; (High code: runs at $c600.)

; captoggle: on, or off
captoggle
        inc idirty              ; (REC on the info line)
        lda capt
        beq +
        jmp capoff
+       jsr cdhome              ; StrikeTerm's folder, then downloads/
        lda #<s_dl
        sta zs
        lda #>s_dl
        sta zs + 1
        jsr cdstr
        lda #$02                ; OPEN_FILE: write, create always
        jsr dos
        lda #$0a
        jsr addch
        lda #<s_capf
        sta zs
        lda #>s_capf
        sta zs + 1
        jsr addstr
        jsr dosok
        bcs +
        lda #1
        sta capt
        lda #0
        sta capfail
        rts
+       lda #1                  ; (didn't open: the page says so)
        sta capfail
        rts

; capoff: the file closed (nothing if there's no capture)
capoff  inc idirty
        lda capt
        beq +
        lda #0
        sta capt
        jsr fclose
+       rts

; capwrite (netread): the bytes just read (RXBUF + 2, rxlen) to the file
capwrite
        lda capt
        beq ++
        lda rxlen
        beq ++
        lda #$05                ; WRITE_DATA
        jsr dos
        lda #0
        jsr addch
        jsr addch
        ldx #0
-       stx capx
        lda RXBUF + 2, x
        jsr addch
        ldx capx
        inx
        cpx rxlen
        bne -
        jsr dosok
        bcc ++
        jmp capoff              ; (a write failed: the capture ends)
++      rts

; capline (the session page): row 12, the capture's state; F3 on row 23
capline +put 12, 2, MGREY, t_capt
        lda #12
        sta prow
        lda #13
        sta pcolm
        lda #GREEN
        sta pcl
        lda #<t_capon
        sta dp
        lda #>t_capon
        sta dp + 1
        lda capt
        bne +
        lda #LGREY
        sta pcl
        lda #<t_capoff
        sta dp
        lda #>t_capoff
        sta dp + 1
        lda capfail
        beq +
        lda #LRED
        sta pcl
        lda #<t_capno
        sta dp
        lda #>t_capno
        sta dp + 1
+       jsr prints
        +fkey 23, 20, t_f3, t_capk, 1
        rts

capt    !byte 0                 ; 1: capturing
capfail !byte 0
capx    !byte 0
s_dl    !raw "downloads", 0
s_capf  !raw "capture.ans", 0
t_capt  !raw "Capture", 0
t_capon !raw "On: downloads/capture.ans", 0
t_capoff !raw "Off", 0
t_capno !raw "Couldn't open capture.ans", 0
t_capk  !raw "Capture", 0

