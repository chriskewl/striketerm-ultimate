; StrikeTerm Ultimate - the macros: used by the program and by the module
; file's parts (ovlparts.asm), which are assembled on their own
; by Chris Kewl

; put: text .txt at row .r, column .c, color .col
!macro put .r, .c, .col, .txt {
        lda #.r
        sta prow
        lda #.c
        sta pcolm
        lda #.col
        sta pcl
        lda #<.txt
        sta dp
        lda #>.txt
        sta dp + 1
        jsr prints
}
!macro rev .on {
        lda #.on
        sta prev
}


; fkey: key cap at dp (reversed cyan), then the word at dp2, prow/pcolm
; (used through the macro)
!macro fkey .r, .c, .cap, .word, .on {
        +fkeyw .r, .c, .cap, .word, .on, 3
}
; fkeyw: a key with a longer cap (CRSR, RETURN): the word .w columns in
!macro fkeyw .r, .c, .cap, .word, .on, .w {
        lda #.r
        sta prow
        lda #.c
        sta pcolm
        lda #CYAN
        !if .on = 0 { lda #DGREY }
        sta pcl
        +rev $80
        lda #<.cap
        sta dp
        lda #>.cap
        sta dp + 1
        jsr prints
        +rev 0
        lda #.c + .w
        sta pcolm
        lda #WHITE
        !if .on = 0 { lda #DGREY }
        sta pcl
        lda #<.word
        sta dp
        lda #>.word
        sta dp + 1
        jsr prints
}

; the settings as STU comes (config.asm's cfset, the same order; for Load Backup)
!macro cfdefs { !byte 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 0, 1, 0, 0, 1 }
