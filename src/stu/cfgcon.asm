; StrikeTerm Ultimate - Connect With without an Ultimate: no Network to pick.
; After Config's words (at CFTXT while it's open); cfgpage.asm calls it
; by Chris Kewl

        ; (at cwend: cfgtab.asm checks where it ends)
        jmp cgpick_
        jmp cgless_
; (CF_CON, 0: Connect With)
; cgpick: field X's box: gpick, its value in, the picked one out
cgpick_ lda cfset, x
        ldy ok_uci
        bne +
        cpx #0
        bne +
        inc gpo                 ; (from the second name on)
        inc gpo
        dec gpn
        sec
        sbc #1
        jsr gpick
        bcs ++
        adc #1
++      rts
+       jmp gpick
; cgless: the value before A, for field X: Z set: there's none
cgless_ sec
        sbc #1
        bne +
        cpx #0
        bne +
        ldy ok_uci
+       rts
        !if <co_con > 253 { !error "co_con: inc gpo crosses a page" }
