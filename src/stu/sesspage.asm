; StrikeTerm Ultimate - the session page (C= F1), as drawn: stu.ovl's part
; 11, run at OVL. Its keys and what they do stay in stu.asm (session)
; by Chris Kewl

sespag_ jsr cls
        jsr header
        lda #<t_sess
        sta dp
        lda #>t_sess
        sta dp + 1
        ldx #1
        lda #WHITE
        jsr bar
        lda #3                  ; the box: rows 3-13
        sta prow
        lda #0
        sta pcolm
        lda #40
        sta bw
        lda #11
        sta bh
        lda #MGREY
        sta pcl
        jsr box
        +put 4, 2, MGREY, t_board
        +put 4, 13, LGREY, bname
        +put 5, 2, MGREY, t_host
        +put 5, 13, LGREY, bhost
        +put 6, 2, MGREY, t_port
        lda #6
        sta prow
        lda #13
        sta pcolm
        lda port
        sta num
        lda port + 1
        sta num + 1
        lda #0
        sta num + 2
        jsr printnum
        +put 7, 2, MGREY, t_screen
        lda #7                  ; the screen this build gives it
        sta prow
        lda #13
        sta pcolm
        lda #LGREY
        sta pcl
        ldx bcols
        lda btype
        beq +
        cmp #2                  ; (kind: 1 ANSI, 2 ANSI UTF-8, 3 VT102,
        bcc ++                  ; 4 VT52)
        adc #0
        bne +
++      adc bcset
+       jsr kindline
        +put 9, 2, MGREY, t_recv
        lda #9
        sta prow
        lda #13
        sta pcolm
        lda rxcount
        sta num
        lda rxcount + 1
        sta num + 1
        lda rxcount + 2
        sta num + 2
        jsr printnum
        +put 10, 2, MGREY, t_sent
        lda #10
        sta prow
        lda #13
        sta pcolm
        lda txcount
        sta num
        lda txcount + 1
        sta num + 1
        lda txcount + 2
        sta num + 2
        jsr printnum
        +put 8, 2, MGREY, t_time
        lda #<t_online          ; the call's state, on the keys' bar:
        sta dp                  ; green online, red offline
        lda #>t_online
        sta dp + 1
        lda #GREEN
        ldx online
        bne +
        lda #<t_offline
        sta dp
        lda #>t_offline
        sta dp + 1
        lda #LRED
+       ldx #22
        jsr bar
        +fkey 23, 0, t_f1, t_board2, 1   ; columns 0, 15, 32: F1 F3 F5 on 23,
        lda online                       ; F6 F7 F8 on 24
        beq +
        +fkey 24, 0, t_f6, t_hangup, 1
        jmp ++
+       +fkey 24, 0, t_f6, t_hangup, 0   ; (offline: nothing to hang up)
++      lda online              ; F3: transfers, while online with the parts
        beq +
        lda xok
        beq +
        +fkey 23, 15, t_f3, t_xfer, 1
        jmp ++
+       +fkey 23, 15, t_f3, t_xfer, 0
++      +fkey 24, 32, t_f8, t_list, 1
        +fkey 23, 32, t_f5, t_bsave, 1   ; (F7 Capture: capline)
        jsr buflin_
        jsr sessnk              ; (notes and hotkeys: notes.asm)
        jmp caplin_             ; (capture: capture.asm)

; sesstime: time online, hh:mm:ss, row 3 (only while online)
sestim_ lda #8                  ; the time online (the status clock:
        sta prow                ; stopped when the call ended)
        lda #13
        sta pcolm
        lda #LGREY
        sta pcl
        lda shr
        jsr two
        lda #':'
        jsr asc2scr
        jsr putc
        lda smin
        jsr two
        lda #':'
        jsr asc2scr
        jsr putc
        lda ssec
        jmp two

; sessnk (sesspage): the notes (rows 15-17, 36 a line) and the hotkeys
; (18-20, two a row: row 21 is the band's)
sessnk  jsr bxget
        bcs +
        lda BXNOTE
        bne ++
+       +put 15, 2, MGREY, t_snotes
        +put 16, 2, DGREY, t_snone
        jsr bxget
        bcc snkeys
        rts                     ; (no record: no hotkeys either)
++      +put 15, 2, MGREY, t_snotes
        lda BXNOTE + 36         ; (the first line, then the rest)
        pha
        lda #0
        sta BXNOTE + 36
        +put 16, 2, LGREY, BXNOTE
        pla
        sta BXNOTE + 36
        beq snkeys
        +put 17, 2, LGREY, BXNOTE + 36
snkeys  +put 18, 2, MGREY, t_skeys
        +put 18, 13, DGREY, t_skhint
        +fkey 19, 2, t_hk1, BXKEYS, 1
        +fkey 19, 21, t_hk2, BXKEYS + 16, 1
        +fkey 20, 2, t_hk3, BXKEYS + 32, 1
        +fkey 20, 21, t_hk4, BXKEYS + 48, 1
        rts


; capline (the session page): row 12, the capture's state; F3 on row 23
caplin_ +put 11, 2, MGREY, t_capt
        lda #11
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
        +fkey 24, 15, t_f7, t_capk, 1
        rts


; bufline (the session page): row 12, what's kept
buflin_ +put 12, 2, MGREY, t_buf
        lda #12
        sta prow
        lda #13
        sta pcolm
        lda #LGREY
        sta pcl
        lda rbn
        bne +
        lda #<t_bufnone         ; (no REU)
        sta dp
        lda #>t_bufnone
        sta dp + 1
        jmp prints
+       lda rawn
        sta num
        lda rawn + 1
        sta num + 1
        lda rawn + 2
        sta num + 2
        lda rfull
        beq +
        lda #0                  ; full: the half's size
        sta num
        sta num + 1
        lda rbn
        sta num + 2
+       jsr printnum
        lda pcolm
        clc
        adc plen
        sta pcolm
        lda #<t_bytes2
        sta dp
        lda #>t_bytes2
        sta dp + 1
        jmp prints


t_board !raw "Board", 0
t_host  !raw "Host", 0
t_port  !raw "Port", 0
t_screen !raw "Screen", 0
t_recv  !raw "Received", 0
t_sent  !raw "Sent", 0
t_time  !raw "Time", 0
t_online !raw " Online ", 0
t_offline !raw " Offline ", 0
t_hangup !raw "Hang Up", 0
t_xfer  !raw "Transfer", 0
t_list  !raw "List", 0
t_board2 !raw "Board", 0
t_sess  !raw "Session", 0
t_snotes !raw "Notes", 0
t_snone !raw "None: F2 on the board list adds them.", 0
t_skeys !raw "Hotkeys", 0
t_skhint !raw "1-4 sends one, with RETURN.", 0
t_hk1   !raw "1", 0
t_hk2   !raw "2", 0
t_hk3   !raw "3", 0
t_hk4   !raw "4", 0
t_capt  !raw "Capture", 0
t_capon !raw "On: downloads/capture.ans", 0
t_capoff !raw "Off", 0
t_capno !raw "Couldn't open capture.ans", 0
t_capk  !raw "Capture", 0
t_buf   !raw "Buffer", 0
t_bufnone !raw "No REU", 0
t_bytes2 !raw " bytes", 0
