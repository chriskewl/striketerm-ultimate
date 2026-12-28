; StrikeTerm Ultimate - the loader (stu.prg)
; by Chris Kewl - https://chriskewl.com
;
; What you start: a small program that finds StrikeTerm's folder, picks the
; main program that fits the machine, loads it and starts it. It moves itself
; to $c000 first: the main program goes to $0801-$97ff, over where it was.
; What only start-up needs is here, not in the main program's memory.
;
; The main programs (one for now):
;   stu.reu   the whole of StrikeTerm (needs the REU; its own start-up screen
;             says so if it's off)
; Next: stu.mem, for an Ultimate with its REU off.
;
; To the main program: the folder's path at HAND + 1, 'S' at HAND.
;
; Assemble: acme -f cbm -DSTAMP=<end_of_program of the main program> loader.asm
; (tools/build.sh does)

        !cpu 6502
        !source "hw.asm"
        !source "macros.asm"
        !source "hint.asm"      ; (tools/build.sh: a test build's folder, STU_HOME)

RUN     = $c000                 ; (up to $cfff)
LISTS   = $a000                 ; the folder search's: 4 x $400
OVL     = $8600                 ; (fbpath: 96)
MAIN    = $080d                 ; the main program: its start, and its build
MAINID  = $0810
MAINTOP = $98                   ; (it ends below $9800: the buffers)
SCR     = $0400
COL     = $d800
WHITE   = 1
YELLOW  = 7
LGREY   = 15
S_OVLLEN = 7                    ; ("stu.ovl")

        * = $0801
        !byte $0b, $08, $0a, $00, $9e, $32, $30, $36, $31, $00, $00, $00
        * = $080d
        lda #$36                ; BASIC out: RAM at $a000 (the lists)
        sta $01
        ldx #0                  ; to RUN
-       !for i, 0, 15 {
        lda code + i * 256, x
        sta RUN + i * 256, x
        }
        inx
        bne -
        jmp go

code
        !pseudopc RUN {
go      cld
        lda #0
        sta $d020
        sta $d021
        lda #$17                ; the C64's own mixed-case letters
        sta $d018
        lda #$80                ; (C= SHIFT locked)
        sta $0291
        jsr $e544
        lda $d031               ; full speed while it loads, if there's a
        sta oldspd              ; turbo (put back for the main program, which
        cmp #$ff                ; sees to its own)
        beq again
        lda #$8f
        sta $d031
again   jsr $e544
        ldx #WHITE
        jsr say
        !byte 10, 10
        !raw "StrikeTerm ", 0
        ldx #YELLOW
        jsr say
        !byte 10, 21
        !raw "Ultimate", 0
        lda UCMD                ; the command interface: reads $c9
        cmp #$c9
        beq +
        ldx #YELLOW
        jsr say
        !byte 13, 4
        !raw "The Command Interface is off.", 0
        ldx #LGREY
        jsr say
        !byte 15, 4
        !raw "Turn it on in the Ultimate menu", 0
        ldx #LGREY
        jsr say
        !byte 16, 4
        !raw "(F2), then press a key here.", 0
        jmp retry
+       ldx #LGREY
        jsr say
        !byte 12, 15
        !raw "Loading...", 0
        lda #0
        sta fhloc
        jsr findhome            ; the folder: at inidir
        lda #<inidir
        sta zs
        lda #>inidir
        sta zs + 1
        jsr cdstr
        lda #<s_main            ; the main program
        ldx #>s_main
        jsr openf
        bcs nomain
        jsr mload
        php
        jsr fclose
        plp
        bcs badmain
        lda MAINID              ; this build's?
        cmp #<STAMP
        bne badmain
        lda MAINID + 1
        cmp #>STAMP
        bne badmain
        lda oldspd
        cmp #$ff
        beq +
        sta $d031
+       lda #'S'
        sta HAND
        jmp MAIN

nomain  ldx #YELLOW
        jsr say
        !byte 13, 4
        !raw "stu.reu isn't there.", 0
        jmp files
badmain ldx #YELLOW
        jsr say
        !byte 13, 4
        !raw "stu.reu is another version's.", 0
files   ldx #LGREY
        jsr say
        !byte 15, 4
        !raw "Copy all of StrikeTerm's files to", 0
        ldx #LGREY
        jsr say
        !byte 16, 4
        !raw "one folder, then press a key here.", 0
retry   jsr clrload
-       jsr GETIN_
        beq -
        jmp again
oldspd  !byte 0
GETIN_  = $ffe4

; clrload: "Loading..." (or the search) blank again
clrload
wclear  ldx #39
        lda #' '
-       sta SCR + 12 * 40, x
        dex
        bpl -
        rts

; mload: the open file to where it says it goes ($0801): 512 at a time;
; carry set if it isn't a whole one (nothing, or past MAINTOP)
mload   lda #2                  ; its load address
        ldx #0
        jsr rdata
        lda cnt
        cmp #2
        bne mlbad
        lda RXBUF
        cmp #$01
        bne mlbad
        lda RXBUF + 1
        cmp #$08
        bne mlbad
        lda #<$0801
        sta mlp
        lda #>$0801
        sta mlp + 1
-       lda #0                  ; ($200)
        ldx #2
        jsr rcmd
        lda mlp
        sta dp
        lda mlp + 1
        sta dp + 1
        jsr udodp
        lda dp                  ; (dp: past what came)
        sta mlp
        lda dp + 1
        sta mlp + 1
        cmp #MAINTOP
        bcs mlbad
        lda cnt
        ora cnt + 1
        bne -
        lda mlp + 1             ; (something, at least)
        cmp #>$0900
        bcc mlbad
        clc
        rts
mlbad   sec
        rts
mlp     !word 0
; rdata: READ_DATA, A/X bytes, to RXBUF; rcmd: only the command made
rdata   jsr rcmd
        jmp udo
rcmd    sta rn
        stx rn + 1
        lda #$04
        jsr dos
        lda rn
        jsr addch
        lda rn + 1
        jmp addch
rn      !word 0

; say: the text after the jsr (row, column, ASCII, 0) in color X
say     stx scol
        pla
        sta zs
        pla
        sta zs + 1
        jsr snext
        tax                     ; the row
        lda #<SCR
        sta zd
        lda #>SCR
        sta zd + 1
-       dex
        bmi +
        lda zd
        clc
        adc #40
        sta zd
        bcc -
        inc zd + 1
        bne -
+       jsr snext               ; the column
        clc
        adc zd
        sta zd
        bcc +
        inc zd + 1
+
-       jsr snext
        beq +
        jsr putzd
        jmp -
+       lda zs + 1              ; (back after the 0)
        pha
        lda zs
        pha
        rts
snext   inc zs
        bne +
        inc zs + 1
+       ldy #0
        lda (zs), y
        rts
; putzd: the ASCII character A at zd, color scol; zd + 1
putzd   cmp #$60                ; a-z: 1-26
        bcc +
        and #$1f
+       ldy #0
        sta (zd), y
        lda zd + 1
        pha
        clc
        adc #>(COL - SCR)
        sta zd + 1
        lda scol
        sta (zd), y
        pla
        sta zd + 1
        inc zd
        bne +
        inc zd + 1
+       rts
scol    !byte 0

; wshow: "Searching: <the folder>" while the drives are looked through
wshow   lda zs
        pha
        lda zs + 1
        pha
        jsr wclear
        ldx #LGREY
        jsr say
        !byte 12, 9
        !raw "Searching: ", 0
        ldy depth
        beq ++
        dey
        tya
        jsr stkname             ; zd = the deepest name
        ldy #0
-       lda (zd), y
        beq ++
        cmp #$60
        bcc +
        and #$1f
+       sta SCR + 12 * 40 + 20, y
        lda #LGREY
        sta COL + 12 * 40 + 20, y
        iny
        cpy #19
        bne -
++      pla
        sta zs + 1
        pla
        sta zs
        rts

; openf: OPEN_FILE the name at A/X here, to read; carry clear if it opened
openf   sta zs
        stx zs + 1
        lda #$02
        jsr dos
        lda #$01
        jsr addch
        jsr addstr
        jmp dosok
; iniopen: is stu.ini here? (left open)
iniopen lda #<s_ini
        ldx #>s_ini
        bne openf
s_main  !raw "stu.reu", 0
s_ini   !raw "stu.ini", 0
s_ovl   !raw "stu.ovl", 0
s_folder !raw "stu", 0
s_root  !raw "/", 0
inidir  = HAND + 1

!source "uci.asm"
!source "dosfn.asm"
!source "home.asm"
        }
codeend
        !if codeend - code > $1000 { !error "the loader is over 4K" }
