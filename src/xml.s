* AWGS Convert - XML, a piece at a time from zget: tags, their attributes,
* characters (as the IIgs has them). The names are without what is before the
* colon: these files never have two that would be the same.
* (C) 2026 Michele Di Paola - MIT License
XATMAX   = 1500                 ; the attributes of a tag, at most

* begin a new file
xinit    stz xmpend
         stz xback
         stz xcdat
         rts
* the next thing: A = 1 a tag (xtag, its attributes in xat), 2 its end (xtag),
* 3 a character (xch, the IIgs's). C set: no more
xnext    lda xmpend              ; <tag/>: its end
         beq :l
         stz xmpend
         lda #2
         clc
         rts
:l       jsr xget
         bcs :r
         ldx xcdat
         bne :cd
         cmp #'<'
         beq :tag
         cmp #'&'
         bne :ch
         jsr xent
         bra :uni
:ch      cmp #$80
         bcc :as
         jsr xutf
:uni     jsr cvunic
         bcs :l                 ; (an accent alone: not kept)
:as      cmp #13                ; CR LF is a line end
         beq :l
         sta xch
         lda #3
         clc
:r       rts
:cd      cmp #']'               ; <![CDATA[ ... ]]>
         bne :ch
         jsr xget
         cmp #']'
         beq :c2
         sta xbyte
         inc xback
         lda #']'
         bra :as
:c2      jsr xget
         stz xcdat
         bra :l
:tag     jsr xget
         bcs :r
         cmp #'/'
         beq :end
         cmp #'?'
         beq :pi
         cmp #'!'
         beq :ex
         jsr xname
         sta xsep
         jsr xattrs
         bcs :r
         lda #1
         clc
         rts
:end     jsr xget
         bcs :r
         jsr xname
:e1      cmp #'>'
         beq :e2
         jsr xget
         bcc :e1
         rts
:e2      lda #2
         clc
         rts
:pi      jsr xget               ; <? ... >
         bcs :r
         cmp #'>'
         bne :pi
         brl :l
:ex      jsr xget
         bcs :r
         cmp #'['
         beq :cda
         cmp #'-'
         bne :pi
         jsr xget
:c0      ldx #0                 ; a comment, up to -->
:c1      jsr xget
         bcc *+5
         jmp :r
         cmp #'-'
         bne :c3
         inx
         bra :c1
:c3      cmp #'>'
         bne :c0
         cpx #2
         bcc :c0
         brl :l
:cda     jsr xget               ; CDATA[
         bcc *+5
         jmp :r
         cmp #'['
         bne :cda
         inc xcdat
         brl :l

* a byte; X is kept
xget     lda xback
         bne :b
         phx
         jsr zget
         plx
         rts
:b       stz xback
         lda xbyte
         clc
         rts
* the rest of a UTF-8 character that begins with A -> A (? over 65535)
xutf     cmp #$E0
         bcs :3
         and #$001F
         bra :m
:3       cmp #$F0
         bcs :4
         and #$000F
         jsr :m
:m       asl
         asl
         asl
         asl
         asl
         asl
         sta xu
         jsr xget
         and #$003F
         ora xu
         rts
:4       jsr xget
         jsr xget
         jsr xget
         lda #$FFFD
         rts
* after an &: the Unicode character in A
xent     ldx #0
:l       jsr xget
         bcs :q
         cmp #$3B
         beq :e
         cpx #10
         bcs :l
         sep #$20
         sta xeb,x
         rep #$20
         inx
         bra :l
:q       lda #'?'
         rts
:e       stz xeb,x
         lda xeb
         and #$00FF
         cmp #'#'
         beq :num
         ldx #0
:n       lda xents,x            ; two letters are enough
         beq :q
         cmp xeb
         beq :y
         inx
         inx
         inx
         inx
         bra :n
:y       lda xents+2,x
         rts
:num     stz xu
         ldx #1
         lda xeb+1
         and #$00FF
         cmp #'x'
         beq :hex
:d       lda xeb,x
         and #$00FF
         beq :ne
         sec
         sbc #'0'
         sta xsep
         lda xu
         asl
         asl
         adc xu
         asl
         adc xsep
         sta xu
         inx
         bra :d
:hex     inx
:h       lda xeb,x
         and #$00FF
         beq :ne
         cmp #'9'+1
         bcc :h1
         and #$00DF
         sbc #7
:h1      sec
         sbc #'0'
         sta xsep
         lda xu
         asl
         asl
         asl
         asl
         ora xsep
         sta xu
         inx
         bra :h
:ne      lda xu
         rts
xents    asc 'am'
         dw '&'
         asc 'lt'
         dw '<'
         asc 'gt'
         dw '>'
         asc 'qu'
         dw '"'
         asc 'ap'
         dw $27
         dw 0

* the name of a tag that begins with A -> xtag; A: what is after it
xname    ldx #0
:l       cmp #':'
         beq :c
         cmp #' '+1
         bcc :e
         cmp #'>'
         beq :e
         cmp #'/'
         beq :e
         cpx #30
         bcs :n
         sep #$20
         sta xtag,x
         rep #$20
         inx
:n       jsr xget
         bcc :l
         lda #'>'
:e       stz xtag,x             ; (two zeros)
         rts
:c       ldx #0
         bra :n
* the attributes, up to the >: name, 0, value, 0 ... 0; xsep is what came
* after the name of the tag. C set: the end
xattrs   lda cvloss             ; (what is not shown is not counted)
         pha
         stz xat
         stz xap
         stz xfull
         lda xsep
:l       cmp #'>'
         beq :e
         cmp #'/'
         beq :sl
         cmp #' '+1
         bcs :n
         jsr xget
         bcc :l
:x       pla
         sec
         rts
:sl      inc xmpend
         jsr xget
         bcc :l
         bra :x
:e       ldx xap
         stz xat,x
         pla
         sta cvloss
         clc
         rts
:n       ldx xap                ; a name
         stx xas
:n1      cmp #':'
         beq :nc
         cmp #'='
         beq :v
         cmp #' '+1
         bcc :n2
         jsr :put
:n2      jsr xget
         bcc :n1
         bra :x
:nc      ldx xas
         stx xap
         bra :n2
:v       lda #0
         jsr :put
:v0      jsr xget               ; its value, in " or '
         bcs :x
         cmp #'"'
         beq :v1
         cmp #$27
         bne :v0
:v1      sta xsep2
:v2      jsr xget
         bcs :x
         cmp xsep2
         beq :v9
         cmp #'&'
         bne :v3
         jsr xent
         bra :v4
:v3      cmp #$80
         bcc :v5
         jsr xutf
:v4      jsr cvunic
         bcs :v2
:v5      jsr :put
         bra :v2
:v9      lda #0
         ldx xfull              ; one that is too long: as if it was not there
         beq :v8
         ldx xas
         stx xap
         stz xfull
         bra :va
:v8      jsr :put
:va      jsr xget
         bcc *+5
         jmp :x
         brl :l
:put     ldx xap
         cpx #XATMAX
         bcs :full
         sep #$20
         sta xat,x
         rep #$20
         inx
         stx xap
         rts
:full    inc xfull
         inc xlong
         rts

* the attribute with the name at X (a C string): X its value; C set: none
xattr    stx xan
         ldy #0
:l       lda xat,y
         and #$00FF
         beq :no
         ldx xan
:c       lda: 0,x
         eor xat,y
         and #$00FF
         bne :n
         lda xat,y
         and #$00FF
         beq :y
         inx
         iny
         bra :c
:y       iny
         tya
         clc
         adc #xat
         tax
         clc
         rts
:n       jsr :skip              ; the rest of the name, the value
         jsr :skip
         bra :l
:skip    lda xat,y
         iny
         and #$00FF
         bne :skip
         rts
:no      sec
         rts
* what goes with xtag in the list at X: a routine and a name for each, 0 at
* the end. It is called; C set: xtag is not there (else as it comes back)
xdisp    stx xan
:l       ldx xan
         lda: 0,x
         beq :no
         sta xgo
         ldy #0
:c       lda: 2,x
         eor xtag,y
         and #$00FF
         bne :n
         lda xtag,y
         and #$00FF
         beq :y
         inx
         iny
         bra :c
:n       lda: 2,x               ; to the next one
         inx
         and #$00FF
         bne :n
         inx
         inx
         stx xan
         bra :l
:y       ldx #0                 ; (the pointer is in this bank)
         jmp (xgo,x)
:no      sec
         rts
* is xtag the C string at X? C clear: yes
xis      ldy #0
:c       lda: 0,x
         eor xtag,y
         and #$00FF
         bne :no
         lda xtag,y
         and #$00FF
         beq :y
         inx
         iny
         bra :c
:y       clc
         rts
:no      sec
         rts
* do the C strings at X and Y begin the same (up to the end of Y's)? C clear
xsame    lda: 0,y
         and #$00FF
         beq :y
         eor: 0,x
         and #$00FF
         bne :no
         inx
         iny
         bra xsame
:y       clc
         rts
:no      sec
         rts
* pass over what is in this tag, up to its end; C set: the end of the file
xskip    lda #1
         sta xdep2
:l       jsr xnext
         bcs :r
         cmp #1
         bne :1
         inc xdep2
         bra :l
:1       cmp #2
         bne :l
         dec xdep2
         bne :l
         clc
:r       rts
* a number for the C string at X (names of styles): 32 bits in xh, xh+2
xhash    lda #5381
         sta xh
         lda #1
         sta xh+2
:l       lda: 0,x
         and #$00FF
         beq :r
         sta xu
         lda xh                 ; * 33 + the character
         asl
         asl
         asl
         asl
         asl
         clc
         adc xh
         clc
         adc xu
         sta xh
         lda xh+2               ; * 5, and it
         asl
         asl
         clc
         adc xh+2
         eor xu
         sta xh+2
         inx
         bra :l
:r       rts
* the C string at X, digits -> A; X: after them
xint     lda #0
         sta xu
:l       lda: 0,x
         and #$00FF
         sec
         sbc #'0'
         bcc :e
         cmp #10
         bcs :e
         pha
         lda xu
         cmp #6553
         bcs :big
         asl
         asl
         adc xu
         asl
         adc 1,s
         sta xu
:nx      pla
         inx
         bra :l
:big     lda #$FFFF
         sta xu
         bra :nx
:e       lda xu
         rts

* ---- data ----
xmpend    dw 0                   ; the end of <tag/> is to come
xback    dw 0
xbyte    dw 0
xcdat    dw 0
xch      dw 0
xu       dw 0
xsep     dw 0
xsep2    dw 0
xan      dw 0
xap      dw 0
xas      dw 0
xfull    dw 0
xlong    dw 0
xgo      dw 0
xdep2    dw 0
xh       ds 4
xeb      ds 12
xtag     ds 34
xat      ds XATMAX+4
