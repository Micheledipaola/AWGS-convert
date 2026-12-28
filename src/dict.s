* AWGS Convert - a dictionary: a word for each name of a style, in 64 KB of
* memory. The names are not kept, only 32 bits made from them (xhash).
* (C) 2026 Michele Di Paola - MIT License
OSD      = $94                  ; dp: where it is

* a new one; C set: cverr
odinit   lda #0
         jsr stget
         bcs :r
         lda STN
         sta OSD
         lda STN+2
         sta OSD+2
         stz odn
         stz ohc
         stz ohc+2
:r       rts
* the name at X of the family A (a letter) -> its number
ohash    pha
         jsr xhash
         pla
         xba
         eor xh+2
         sta xh+2
         rts
* the word A for that name
odadd    ldy odn
         cpy #$FFF0
         bcs :r
         pha
         lda xh
         sta [OSD],y
         iny
         iny
         lda xh+2
         sta [OSD],y
         iny
         iny
         pla
         sta [OSD],y
         iny
         iny
         iny
         iny
         sty odn
         lda #0                 ; (what was found last is not sure any more)
         sta ohc
         sta ohc+2
:r       rts
* the word of that name -> A; C set: there is none
odget    lda xh
         cmp ohc
         bne :s
         lda xh+2
         cmp ohc+2
         bne :s
         lda ohcv
         clc
         rts
:s       ldy odn
:l       tya
         sec
         sbc #8
         bcc :no
         tay
         lda [OSD],y
         cmp xh
         bne :l
         iny
         iny
         lda [OSD],y
         dey
         dey
         cmp xh+2
         bne :l
         iny
         iny
         iny
         iny
         lda [OSD],y
         sta ohcv
         lda xh
         sta ohc
         lda xh+2
         sta ohc+2
         lda ohcv
         clc
         rts
:no      sec
         rts
* the name in the attribute X, of the family A -> its word; C set: none
odatt    pha
         jsr xattr
         bcs :no
         pla
         jsr ohash
         jmp odget
:no      pla
         rts

* ---- data ----
odn      dw 0                   ; how much of it is used
ohc      ds 4                   ; the last one that was looked for
ohcv     dw 0
