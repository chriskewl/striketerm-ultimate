; StrikeTerm Ultimate - modules at start-up (part of the start-up screen's
; code, boot.asm): the .stm files in modules/ (src/modules/stmapi.asm says
; what's in one), each kept whole in the REU's bank 1 (4K each, from
; MODREU), a line each on the start-up screen, modules/modules.ini read
; for On / Off and their settings, and the slot module (the first one On
; with a slot image) brought to MSLOT and started. The list of them stays
; in the REU too (MODTAB), for CONFIG's Modules page.
; by Chris Kewl

MAXMOD  = 5                     ; modules at most (4K each, $b000-$ffff)
MODBANK = 1                     ; the REU bank: the transfers' up to $9fff
MODTAB  = $a000                 ; the list (MODEL bytes each), and the count
MODCNT  = MODTAB + $f0          ; at its $f0
MODREU  = $b0                   ; module n's file at (MODREU + n * $10) page
MODEL   = 32                    ; a module in the list:
M_NAME  = 0                     ;   its file's name without .stm (12 at most)
M_ON    = 16                    ;   1 On, 0 Off
M_FLAGS = 17                    ;   its header's flags
M_SET   = 18                    ;   its 8 settings
M_PAGE  = 26                    ;   its file's page in the REU
M_OK    = 27                    ;   1: it can run (its API is ours)
MBTAB   = $9000                 ; the list while start-up builds it (the
MBINI   = $9100                 ; board screen's keep, unused till later),
MBLINE  = $9200                 ; modules.ini, a line's text
MBFILE  = XPROT                 ; a module's file, 4K (as xpre does)

; modpre: the modules in, their lines (after the transfers' line)
modpre  lda #0
        sta mbn
        ldx #0
-       sta MBTAB, x
        inx
        bne -
        jsr cdhome
        bcs mbnone
        lda #<s_mods
        sta zs
        lda #>s_mods
        sta zs + 1
        jsr cdstr
        bcs mbnone
        jsr mbdir               ; the .stm names into the list
        lda mbn
        beq mbnone
        lda #0
        sta mbi
-       jsr mbload              ; each one: into the REU, its line
        inc mbi
        lda mbi
        cmp mbn
        bne -
        jsr mbreadini           ; On / Off and settings
        jsr mbslot              ; the slot module started
        jsr mbsave              ; the list to the REU
        lda #$ff                ; (OVL no longer holds a part)
        sta ovcur
        jsr bgall
        jmp cdhome
mbnone  lda #0                  ; none: a grey line
        sta mbn
        jsr mbsave
        lda #<t_mbnone
        ldy #>t_mbnone
        ldx #2
        jmp bline

; mbdir: modules/'s files ending in .stm (any case; 12 before it at most)
; into the list, MAXMOD at most
mbdir   lda #$13                ; OPEN_DIR
        jsr dos
        jsr dosok
        bcc +
        rts
+       lda #$14                ; READ_DIR: one packet a name
        jsr dos
        jsr ucmd
mbdnext lda #<entry
        sta dp
        lda #>entry
        sta dp + 1
        lda #0
        sta cnt
        sta cnt + 1
        jsr uread
        lda entry               ; a file (not a folder)
        and #$10
        bne mbdskip
        lda cnt                 ; attribute, name (2-12), ".stm"
        cmp #7
        bcc mbdskip
        cmp #18
        bcs mbdskip
        tax
        lda entry - 4, x        ; the dot
        cmp #'.'
        bne mbdskip
        ldy #0
-       lda entry - 3, x
        ora #$20
        cmp s_stm, y
        bne mbdskip
        inx
        iny
        cpy #3
        bne -
        lda mbn
        cmp #MAXMOD
        bcs mbdskip
        jsr mbptr               ; zs: list entry mbn
        ldy #0                  ; its name, without .stm
        ldx #1
-       lda entry, x
        sta (zs), y
        inx
        iny
        txa
        clc
        adc #4
        cmp cnt
        bne -
        lda #0
        sta (zs), y
        inc mbn
mbdskip jsr uack
        cmp #$30
        bne +
        jsr unext
        jmp mbdnext
+       rts

; mbptr: zs = list entry mbn; mbptri: entry mbi
mbptr   lda mbn
        jmp +
mbptri  lda mbi
+       asl
        asl
        asl
        asl
        asl
        sta zs
        lda #>MBTAB
        sta zs + 1
        rts

; mbload: module mbi's file (modules/<name>.stm) through MBFILE into the
; REU, and its line: OK (name, version, file), or WARN
mbload  jsr mbptri
        lda #$02                ; OPEN_FILE, to read
        jsr dos
        lda #$01
        jsr addch
        jsr addstr              ; the name, then .stm
        lda #<s_dstm
        sta zs
        lda #>s_dstm
        sta zs + 1
        jsr addstr
        jsr dosok
        bcc *+5
        jmp mbbad
        lda #<MBFILE            ; 4K at most, a page at a time
        sta dp
        lda #>MBFILE
        sta dp + 1
        lda #16
        sta mbpg
-       lda #$04                ; READ_DATA, 256
        jsr dos
        lda #0
        jsr addch
        lda #1
        jsr addch
        jsr udodp
        lda cnt
        ora cnt + 1
        beq +
        dec mbpg
        bne -
+       jsr fclose
        lda MBFILE              ; "STM"?
        cmp #'S'
        bne mbbad
        lda MBFILE + 1
        cmp #'T'
        bne mbbad
        lda MBFILE + 2
        cmp #'M'
        bne mbbad
        lda MBFILE + 3          ; its API ours or older?
        beq mbbad
        cmp #STMAPI + 1
        bcs mbnew
        jsr mbptri              ; the list: flags, settings, page, OK
        ldy #M_FLAGS
        lda MBFILE + 4
        sta (zs), y
        ldx #0
        ldy #M_SET
-       lda MBFILE + 65, x
        sta (zs), y
        iny
        inx
        cpx #8
        bne -
        lda mbi                 ; its REU page: MODREU + mbi * $10
        asl
        asl
        asl
        asl
        clc
        adc #MODREU
        ldy #M_PAGE
        sta (zs), y
        lda #1
        ldy #M_ON               ; (On unless modules.ini says Off)
        sta (zs), y
        ldy #M_OK
        sta (zs), y
        ldy #M_PAGE
        lda (zs), y
        tay
        lda #$10                ; the 4K to the REU
        sta mbdlen
        lda #<MBFILE
        ldx #>MBFILE
        jsr mbdma90
        jsr mbline0             ; "Name 1.0 (file.stm)"
        lda #<MBLINE
        ldy #>MBLINE
        ldx #0
        jmp bline
mbnew   lda #<t_mbnew           ; "file.stm: needs a newer STU"
        ldx #>t_mbnew
        bne +
mbbad   lda #<t_mbbad           ; "file.stm: not a module"
        ldx #>t_mbbad
+       sta mbtx
        stx mbtx + 1
        jsr mbline1
        lda mbtx
        ldx mbtx + 1
        jsr mbcat
        lda #<MBLINE
        ldy #>MBLINE
        ldx #1
        jmp bline

; mbline0: MBLINE = the header's name, its version, (file.stm)
mbline0 ldx #0
        ldy #0
-       lda MBFILE + 7, y
        beq +
        sta MBLINE, x
        inx
        iny
        cpy #16
        bne -
+       lda #' '
        sta MBLINE, x
        inx
        lda MBFILE + 5          ; major.minor
        jsr mbdig
        lda #'.'
        sta MBLINE, x
        inx
        lda MBFILE + 6
        jsr mbdig
        lda #' '
        sta MBLINE, x
        inx
        lda #'('
        sta MBLINE, x
        inx
        jsr mbfile
        lda #')'
        sta MBLINE, x
        inx
        lda #0
        sta MBLINE, x
        rts
; mbline1: MBLINE = file.stm (then mbcat adds the reason)
mbline1 ldx #0
        jsr mbfile
        lda #0
        sta MBLINE, x
        rts
; mbfile: list entry mbi's name and ".stm" at MBLINE, x on
mbfile  jsr mbptri
        ldy #0
-       lda (zs), y
        beq +
        sta MBLINE, x
        inx
        iny
        bne -
+       ldy #0
-       lda s_dstm, y
        beq +
        sta MBLINE, x
        inx
        iny
        bne -
+       rts
; mbcat: the text at A (low) / X (high) after MBLINE's
mbcat   sta zs
        stx zs + 1
        ldx #0
-       lda MBLINE, x
        beq +
        inx
        bne -
+       ldy #0
-       lda (zs), y
        sta MBLINE, x
        beq +
        inx
        iny
        bne -
+       rts
; mbdig: A (0-99) as digits at MBLINE, x on
mbdig   ldy #'0' - 1
        sec
-       iny
        sbc #10
        bcs -
        adc #10
        cpy #'0'
        beq +
        pha
        tya
        sta MBLINE, x
        inx
        pla
+       ora #'0'
        sta MBLINE, x
        inx
        rts

; mbdma90 / mbdma91: mbdlen pages between A (low) / X (high) and REU page
; Y of bank MODBANK, keep ($90) or fetch ($91)
mbdma90 pha
        lda #$90
        bne +
mbdma91 pha
        lda #$91
+       sta mbcmd
        pla
        sta REUC64
        stx REUC64 + 1
        lda #0
        sta REUADR
        sta REULEN
        sta REUCTL
        sty REUADR + 1
        lda #MODBANK
        sta REUADR + 2
        lda mbdlen
        sta REULEN + 1
        lda mbcmd
        ora #$20                ; (the registers keep what they say)
        sta REUCMD
        cmp #$b0                ; (kept: there? W1)
        bne +
-       lda #$b3
        sta REUCMD
        lda $df00
        and #$20
        beq +
        lda #$b0
        sta REUCMD
        bne -
+       rts

; mbreadini: modules/modules.ini, lines name=on or name=off, then up to 8
; settings (,n each, 0-255): into the list
mbreadini
        lda #$02                ; OPEN_FILE, to read
        jsr dos
        lda #$01
        jsr addch
        lda #<s_mini
        sta zs
        lda #>s_mini
        sta zs + 1
        jsr addstr
        jsr dosok
        bcc +
        rts                     ; (none: all On, their own settings)
+       lda #<MBINI
        sta dp
        lda #>MBINI
        sta dp + 1
        lda #$04                ; READ_DATA, 255 (a 0 after it)
        jsr dos
        lda #$ff
        jsr addch
        lda #0
        jsr addch
        jsr udodp
        lda cnt                 ; (fclose's answer resets cnt)
        pha
        jsr fclose
        pla
        tax
        lda #0
        sta MBINI, x
        ldx #0                  ; a line at a time
mbiline stx mbx
        lda MBINI, x
        bne +
        rts
+       cmp #';'
        beq mbiskip
        lda #0                  ; which module? (its name, then =)
        sta mbi
-       lda mbi
        cmp mbn
        beq mbiskip
        jsr mbptri
        ldx mbx
        ldy #0
--      lda (zs), y
        beq +
        eor MBINI, x
        and #$df                ; (any case)
        bne ++
        inx
        iny
        bne --
+       lda MBINI, x
        cmp #'='
        beq mbifound
++      inc mbi
        bne -
mbiskip ldx mbx                 ; to the next line
-       lda MBINI, x
        beq +
        inx
        cmp #$0a
        bne -
+       jmp mbiline
mbifound
        lda MBINI + 2, x        ; o(n) / o(f)f
        and #$df
        ldy #1
        cmp #'N'
        beq +
        dey
+       tya
        ldy #M_ON
        sta (zs), y
        lda #M_SET              ; the settings, as there are
        sta mby
-       lda MBINI, x            ; to the next , (or the line's end)
        beq mbiskip
        cmp #$0a
        beq mbiskip
        cmp #$0d
        beq mbiskip
        inx
        cmp #','
        bne -
        lda #0                  ; a number
        sta mbv
--      lda MBINI, x
        sec
        sbc #'0'
        cmp #10
        bcs +
        sta mbd
        lda mbv                 ; mbv * 10 + the digit
        asl
        asl
        clc
        adc mbv
        asl
        clc
        adc mbd
        sta mbv
        inx
        bne --
+       lda mbv
        ldy mby
        sta (zs), y
        inc mby
        lda mby
        cmp #M_SET + 8
        bcc -
        jmp mbiskip

; mbslot: the first module On with a slot image: to MSLOT, its settings to
; STMSET, started; a second one: a line saying the slot is taken
mbslot  lda #0
        sta mbi
mbsl    lda mbi
        cmp mbn
        bne +
        rts
+       jsr mbptri
        ldy #M_OK
        lda (zs), y
        beq ++
        ldy #M_ON
        lda (zs), y
        beq ++
        ldy #M_FLAGS
        lda (zs), y
        and #1
        beq ++
        lda mres
        beq +
        jsr mbline1             ; "file.stm: the slot is taken"
        lda #<t_mbtaken
        ldx #>t_mbtaken
        jsr mbcat
        lda #<MBLINE
        ldy #>MBLINE
        ldx #1
        jsr bline
        jmp ++
+       jsr mbptri              ; its file back to MBFILE
        ldy #M_PAGE
        lda (zs), y
        tay
        lda #$10
        sta mbdlen
        lda #<MBFILE
        ldx #>MBFILE
        jsr mbdma91
        ldx #0                  ; its slot image (at 128) to MSLOT
-       lda MBFILE + 128, x
        sta MSLOT, x
        lda MBFILE + 128 + $100, x
        sta MSLOT + $100, x
        lda MBFILE + 128 + $200, x
        sta MSLOT + $200, x
        lda MBFILE + 128 + $300, x
        sta MSLOT + $300, x
        inx
        bne -
        jsr mbptri              ; its settings
        ldy #M_SET
        ldx #0
-       lda (zs), y
        sta STMSET, x
        iny
        inx
        cpx #8
        bne -
        lda #1
        sta mres
        jsr MS_INIT
++      inc mbi
        jmp mbsl

; mbsave: the list and its count to the REU (MODTAB)
mbsave  lda mbn
        sta MBTAB + $f0
        lda #1
        sta mbdlen
        ldy #>MODTAB
        lda #<MBTAB
        ldx #>MBTAB
        jmp mbdma90

mbn     !byte 0
mbi     !byte 0
mbx     !byte 0
mby     !byte 0
mbv     !byte 0
mbd     !byte 0
mbpg    !byte 0
mbtx    !word 0
mbcmd   !byte 0
mbdlen  !byte 0
s_mods  !raw "modules", 0
s_stm   !raw "stm"
s_dstm  !raw ".stm", 0
s_mini  !raw "modules.ini", 0
t_mbnone !raw "No modules (modules/)", 0
t_mbbad !raw ": not a module", 0
t_mbnew !raw ": needs a newer STU", 0
t_mbtaken !raw ": slot taken", 0
entry   !fill 72, 0             ; (a folder's entry: its attributes, the name)
