; made by tools/utf8tab.py - UTF-8 to CP437

u8lat   ; U+00A0-U+00FF
        !byte $ff, $ad, $9b, $9c, $00, $9d, $00, $15, $00, $00, $a6, $ae, $aa, $00, $00, $00
        !byte $f8, $f1, $fd, $00, $00, $e6, $14, $fa, $00, $00, $a7, $af, $ac, $ab, $00, $a8
        !byte $41, $41, $41, $41, $8e, $8f, $92, $80, $45, $90, $45, $45, $49, $49, $49, $49
        !byte $00, $a5, $4f, $4f, $4f, $4f, $99, $00, $00, $55, $55, $55, $9a, $59, $00, $e1
        !byte $85, $a0, $83, $61, $84, $86, $91, $87, $8a, $82, $88, $89, $8d, $a1, $8c, $8b
        !byte $00, $a4, $95, $a2, $93, $6f, $94, $f6, $00, $97, $a3, $96, $81, $79, $00, $98
u8box   ; U+2500-U+259F
        !byte $c4, $c4, $b3, $b3, $c4, $c4, $b3, $b3, $c4, $c4, $b3, $b3, $da, $da, $da, $da
        !byte $bf, $bf, $bf, $bf, $c0, $c0, $c0, $c0, $d9, $d9, $d9, $d9, $c3, $c3, $c3, $c3
        !byte $c3, $c3, $c3, $c3, $b4, $b4, $b4, $b4, $b4, $b4, $b4, $b4, $c2, $c2, $c2, $c2
        !byte $c2, $c2, $c2, $c2, $c1, $c1, $c1, $c1, $c1, $c1, $c1, $c1, $c5, $c5, $c5, $c5
        !byte $c5, $c5, $c5, $c5, $c5, $c5, $c5, $c5, $c5, $c5, $c5, $c5, $c4, $c4, $b3, $b3
        !byte $cd, $ba, $d5, $d6, $c9, $b8, $b7, $bb, $d4, $d3, $c8, $be, $bd, $bc, $c6, $c7
        !byte $cc, $b5, $b6, $b9, $d1, $d2, $cb, $cf, $d0, $ca, $d8, $d7, $ce, $da, $bf, $d9
        !byte $c0, $2f, $5c, $58, $c4, $b3, $c4, $b3, $c4, $b3, $c4, $b3, $c4, $b3, $c4, $b3
        !byte $df, $dc, $dc, $dc, $dc, $dc, $dc, $dc, $db, $db, $db, $dd, $dd, $dd, $dd, $dd
        !byte $de, $b0, $b1, $b2, $df, $de, $dc, $dc, $df, $db, $b1, $db, $db, $df, $b1, $db
; the rest: code point (word), CP437 byte; $0000 ends it
u8more
        !word $00a7
        !byte $15
        !word $00b6
        !byte $14
        !word $0192
        !byte $9f
        !word $0393
        !byte $e2
        !word $0398
        !byte $e9
        !word $03a3
        !byte $e4
        !word $03a6
        !byte $e8
        !word $03a9
        !byte $ea
        !word $03b1
        !byte $e0
        !word $03b4
        !byte $eb
        !word $03b5
        !byte $ee
        !word $03c0
        !byte $e3
        !word $03c3
        !byte $e5
        !word $03c4
        !byte $e7
        !word $03c6
        !byte $ed
        !word $2022
        !byte $07
        !word $203c
        !byte $13
        !word $207f
        !byte $fc
        !word $20a7
        !byte $9e
        !word $2190
        !byte $1b
        !word $2191
        !byte $18
        !word $2192
        !byte $1a
        !word $2193
        !byte $19
        !word $2194
        !byte $1d
        !word $2195
        !byte $12
        !word $21a8
        !byte $17
        !word $2219
        !byte $f9
        !word $221a
        !byte $fb
        !word $221e
        !byte $ec
        !word $221f
        !byte $1c
        !word $2229
        !byte $ef
        !word $2248
        !byte $f7
        !word $2261
        !byte $f0
        !word $2264
        !byte $f3
        !word $2265
        !byte $f2
        !word $2302
        !byte $7f
        !word $2310
        !byte $a9
        !word $2320
        !byte $f4
        !word $2321
        !byte $f5
        !word $25a0
        !byte $fe
        !word $25ac
        !byte $16
        !word $25b2
        !byte $1e
        !word $25ba
        !byte $10
        !word $25bc
        !byte $1f
        !word $25c4
        !byte $11
        !word $25cb
        !byte $09
        !word $25d8
        !byte $08
        !word $25d9
        !byte $0a
        !word $263a
        !byte $01
        !word $263b
        !byte $02
        !word $263c
        !byte $0f
        !word $2640
        !byte $0c
        !word $2642
        !byte $0b
        !word $2660
        !byte $06
        !word $2663
        !byte $05
        !word $2665
        !byte $03
        !word $2666
        !byte $04
        !word $266a
        !byte $0d
        !word $266b
        !byte $0e
        !word 0
