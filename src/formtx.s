* AWGS Convert - formulas as they are typed: read into Excel's tokens (fb,
* formula.s), written from them. For the sheets of the later years, and for
* VisiCalc and Mouse Calc, that have no precedence: from left to right.
* (C) 2026 Michele Di Paola - MIT License
FXMAX    = 1000                 ; characters in a formula, at most

* the C string in fxin -> fb. fxmode: 0 Excel's, 1 OpenDocument's, 2
* VisiCalc's. C set: it cannot be kept
fxparse  jsr xfinit
         stz fxp
         stz fxdep
         tsc
         sta fxs
         lda #0
         jsr fxexpr
         jsr fxch               ; all of it
         cmp #0
         bne fxno
         lda xfbad
         bne fxno
         lda fbn
         cmp #1
         bne fxno
         clc
         rts
fxno     lda fxs                ; (from wherever it is)
         tcs
         sec
         rts
* the character at fxp, after the spaces; X: where
fxinc    inc fxp
fxch     ldx fxp
:l       lda fxin,x
         and #$00FF
         beq :r
         cmp #' '+1
         bcs :r
         inx
         bra :l
:r       stx fxp
         rts
* operators not weaker than A
fxexpr   pha
         inc fxdep
         lda fxdep
         cmp #24
         bcs fxno
         jsr fxun
:l       jsr fxop
         bcs :x
         lda fxmode
         cmp #2
         bne :n
         lda 1,s                ; left to right: only the first one has them
         bne :x
         jsr fxlast             ; weaker, and it goes first: parentheses
         lda fxlvs,x
         cmp fxlv
         bcs :n
         jsr xfpar
:n       lda fxlv
         cmp 1,s
         bcc :x
         lda fxp
         clc
         adc fxln
         sta fxp
         lda fxtk
         pha
         lda fxlv
         pha
         inc
         jsr fxexpr
         ply
         pla
         phy
         jsr xfbin
         jsr fxlast
         pla
         sta fxlvs,x
         bra :l
:x       pla
         dec fxdep
         rts
* X: the last operand * 2
fxlast   lda fbn
         bne *+5
         jmp fxno
         dec
         asl
         tax
         rts
* an operator? C clear: fxtk its token, fxlv how strong, fxln how long
fxop     jsr fxch
         ldy #0
:l       lda fxops,y
         and #$00FF
         beq :no
         eor fxin,x
         and #$00FF
         beq :y
         iny
         iny
         iny
         bra :l
:y       lda fxops+1,y
         and #$00FF
         sta fxtk
         lda fxops+2,y
         and #$00FF
         sta fxlv
         ldy #1
         lda fxin+1,x
         and #$00FF
         tax
         lda fxtk
         cmp #$09               ; < <= <>
         bne :1
         cpx #'='
         bne :a
         lda #$0A
         bra :two
:a       cpx #'>'
         bne :r
         lda #$0E
         bra :two
:1       cmp #$0D               ; > >=
         bne :r
         cpx #'='
         bne :r
         lda #$0C
:two     sta fxtk
         iny
:r       sty fxln
         clc
         rts
:no      sec
         rts
fxops    dfb '+',3,3,'-',4,3,'*',5,4,'/',6,4,'^',7,5,'&',8,2,'<',9,1,'=',11,1,'>',13,1,0
* an operand with its signs and %
fxun     jsr fxch
         cmp #'+'
         beq :p
         cmp #'-'
         bne :1
         inc fxdep
         lda fxdep
         cmp #24
         bcs fxno1
         inc fxp
         jsr fxun
         dec fxdep
         jsr xfneg
         bra :9
:p       inc fxp
         bra fxun
:1       jsr fxprim
:2       jsr fxch
         cmp #'%'
         bne :9
         inc fxp
         lda #$14
         jsr xfb
         lda #1
         jsr xfkind
         bra :2
:9       jsr fxlast
         lda #9
         sta fxlvs,x
         rts
fxno1    jmp fxno
fxprim   jsr fxch
         cmp #'('
         bne :1
         inc fxp
         lda #0
         jsr fxexpr
         jsr fxch
         cmp #')'
         bne fxno1
         inc fxp
         jmp xfpar
:1       cmp #'"'
         beq fxstr
         cmp #'.'
         bne *+5
         jmp fxnumb
         cmp #'0'
         bcc :2
         cmp #'9'+1
         bcs *+5
         jmp fxnumb
:2       cmp #'['
         bne *+5
         jmp fxodf
         cmp #'#'
         beq :na
         cmp #'@'
         bne :3
         lda fxmode
         cmp #2
         bne fxno1
         inc fxp
:3       jmp fxname
:na      lda fxin+1,x           ; #N/A
         cmp #$2F4E
         bne fxno1
         txa
         clc
         adc #4
         sta fxp
         lda #$2A
fxerr    pha
         lda #9
         jsr xfopen
         lda #$1C
         jsr xfb
         pla
         jmp xfb
fxstr    lda #9
         jsr xfopen
         lda #$17
         jsr xfb
         lda fbl
         sta fbz
         lda #0
         jsr xfw
:l       inc fxp
         ldx fxp
         lda fxin,x
         and #$00FF
         bne *+5
         jmp fxno1
         cmp #'"'
         bne :p
         lda fxin+1,x
         and #$00FF
         cmp #'"'
         bne :e
         inc fxp
:p       jsr xfch
         bra :l
:e       inc fxp
         jmp xflen
fxnumb   txa                    ; an integer?
         clc
         adc #fxin
         tax
         phx
         jsr xint
         cmp #$FFFF
         beq :d
         pha
         lda: 0,x
         and #$00FF
         cmp #'.'
         beq :d0
         and #$00DF
         cmp #'E'
         beq :d0
         pla
         ply
         jsr :at
         jmp xfint
:d0      pla
:d       plx
         jsr xnum
         bcs fxno2
         jsr :at
         ldx #6
:c       lda nbval,x
         sta nbtmp,x
         dex
         dex
         bpl :c
         jmp xfnum
:at      pha
         txa
         sec
         sbc #fxin
         sta fxp
         pla
         rts
fxno2    jmp fxno
* [.A1] or [.A1:.B2]
fxodf    lda fxmode
         cmp #1
         bne fxno2
         jsr :one
         jsr fxkref
         jsr fxch
         cmp #':'
         bne :e
         jsr :one
         jsr xfrng
         jsr fxch
         bra :e2
:e       jsr xfref
         jsr fxch
:e2      cmp #']'
         bne fxno2
         inc fxp
         rts
:one     jsr fxinc
         cmp #'.'
         bne fxno2
         inc fxp
         jsr fxref
         bcs fxno2
         rts
fxkref   lda xfr
         sta xfr1
         lda xfc
         sta xfc1
         rts
* a name: a function, a cell, TRUE
fxname   ldx fxp
         ldy #0
:l       lda fxin,x
         and #$00FF
         jsr fxid
         bcc :e
         jsr upc
         cpy #15
         bcs :l1
         sep #$20
         sta fxnm,y
         rep #$20
         iny
:l1      inx
         bra :l
:e       pha
         lda #0
         sta fxnm,y
         stx fxe
         pla
         cmp #'('
         bne :ref
         inx
         stx fxp
         jsr fxfind
         bcc *+5
         jmp fxno2
         jmp fxfun
:ref     jsr fxref
         bcs :word
         lda fxmode
         cmp #2
         beq :v
         jsr fxkref
         jsr fxch
         cmp #':'
         bne :one
         jsr fxinc
         jsr fxref
         bcc *+5
         jmp fxno3
         jmp xfrng
:one     jmp xfref
:v       jsr fxkref             ; A1...B2
         jsr fxch
         cmp #'.'
         bne :one
:v1      jsr fxinc
         cmp #'.'
         beq :v1
         jsr fxref
         bcc *+5
         jmp fxno3
         jmp xfrng
:word    lda fxe
         sta fxp
         ldy #0
         lda fxnm
         cmp #$5254
         beq :bool
         cmp #$4146
         beq :bool
         lda fxmode
         cmp #2
         bne fxno3
         lda fxnm
         cmp #$5245
         bne :w
         lda #$0F
         jmp fxerr
:w       jsr fxfind
         bcs fxno3
         lda #0
         ldx fbn
         stx fxbase
         jmp fxemit
:bool    ldx #0                 ; TRUE, FALSE and nothing else
:b1      lda xltrue,y
         and #$00FF
         beq :by
         eor fxnm,x
         and #$00FF
         bne :bn
         inx
         iny
         bra :b1
:bn      cpy #5
         bcs fxno3
         ldy #5                 ; (xlfals comes after it)
         bra :bool
:by      lda fxnm,x
         and #$00FF
         bne fxno3
         phy
         lda #9
         jsr xfopen
         lda #$1D
         jsr xfb
         pla
         cmp #5
         lda #0
         bcs :b9
         inc
:b9      jmp xfb
fxno3    jmp fxno
* a character of a name? C set: yes. A is kept
fxid     cmp #'.'
         beq :y
         cmp #'_'
         beq :y
         cmp #'0'
         bcc :n
         cmp #'9'+1
         bcc :y
         cmp #'A'
         bcc :n
         cmp #'Z'+1
         bcc :y
         cmp #'a'
         bcc :n
         cmp #'z'+1
         bcs :n
:y       sec
         rts
:n       clc
         rts
* the cell at fxp -> xfr, xfc (with the bits of the relative ones); C set:
* it is not one
fxref    lda fxp
         clc
         adc #fxin
         tax
         jsr fxcell
         bcs :r
         txa
         sec
         sbc #fxin
         sta fxp
         clc
:r       rts
* the same at X
fxcell   lda #$4000
         sta fxrl
         stz xfc
         jsr :dol
         ldy #0
:c       jsr upc
         cmp #'A'
         bcc :ce
         cmp #'Z'+1
         bcs :ce
         sbc #'A'-2             ; (C is clear: 1 to 26)
         pha
         lda xfc
         asl
         sta xfc                ; * 26
         asl
         asl
         sta fxt
         asl
         adc fxt
         adc xfc
         adc 1,s
         sta xfc
         pla
         inx
         iny
         cpy #4
         bcs :no
         lda: 0,x
         and #$00FF
         bra :c
:ce      cpy #0
         beq :no
         lda xfc
         dec
         cmp #256
         bcs :no
         ora fxrl
         sta xfc
         lda #$8000
         sta fxrl
         jsr :dol
         phx
         jsr xint
         sta xfr
         stx fxt
         pla
         cmp fxt
         beq :no
         lda xfr
         beq :no
         cmp #$FFFF
         beq :no
         dec xfr
         lda fxrl
         tsb xfc
         clc
         rts
:no      sec
         rts
:dol     lda: 0,x
         and #$00FF
         cmp #'$'
         bne :r
         stz fxrl
         inx
         lda: 0,x
         and #$00FF
:r       rts
* the function fxnm in fntab -> fxf (its number is there); C set: not there
fxfind   ldx #fntab
:l       lda: 0,x
         and #$00FF
         beq :no
         ldy #0
:c       eor fxnm,y
         and #$00FF
         bne :n
         lda fxnm,y
         and #$00FF
         beq :y
         inx
         iny
         lda: 0,x
         bra :c
:n       lda: 0,x
         inx
         and #$00FF
         bne :n
         inx
         inx
         inx
         inx
         bra :l
:y       inx
         stx fxf
         clc
         rts
:no      sec
         rts
fxno4    jmp fxno
* its arguments, fxp is after the (
fxfun    lda fxf
         pha
         lda #0                 ; how many
         pha
         lda fbn
         pha
         jsr fxch
         cmp #')'
         beq :done
:a       jsr fxch
         jsr :sep
         beq :miss
         cmp #')'
         beq :miss
         lda #0
         jsr fxexpr
         lda 5,s                ; does it want a cell, not its value?
         tax
         lda: 3,x
         and #$00FF
         sta fxt
         lda 3,s
         beq :m0
         cmp #7
         bcc :m1
         lda #7
:m1      tay
:m       lsr fxt
         dey
         bne :m
:m0      lsr fxt
         bcc :cnt
         ldx fbn
         lda fbp-1,x
         and #$00FF
         cmp #8
         bne :cnt
         lda fbs-1,x
         and #$00FF
         tax
         sep #$20
         lda #$24
         sta fb,x
         rep #$20
         bra :cnt
:miss    lda #9
         jsr xfopen
         lda #$16
         jsr xfb
:cnt     lda 3,s
         inc
         sta 3,s
         jsr fxch
         jsr :sep
         bne :end
         inc fxp
         bra :a
:end     cmp #')'
         beq *+5
         jmp fxno4
:done    inc fxp
         pla
         sta fxbase
         ply
         pla
         sta fxf
         tya
         clc
         adc fxbase
         cmp fbn
         beq *+5
         jmp fxno4
         tya
         bra fxemit
:sep     ldy fxmode             ; is A what parts the arguments? Z set: yes
         beq :s0
         cmp #$3B
         beq :sr
         cpy #2
         bne :sr
:s0      cmp #$2C
:sr      rts
* the function fxf with A arguments, the operands from fxbase on
fxemit   sta fxn
         ldx fxf
         lda: 0,x
         sta fxnr
         lda: 2,x
         and #$00FF
         sta fxt
         lda fxmode
         cmp #2
         beq *+5
         jmp :go
         lda fxnr
         cmp #25                ; VisiCalc's INT: towards zero
         bne :1
         lda #197
         sta fxnr
         brl :v
:1       ldy fxn
         cpy #2
         bne :go
         cmp #28                ; LOOKUP(x, column): gives the next column
         beq :look
         cmp #100               ; CHOOSE(i, range)
         bne :go
         jsr :isrng
         bcs :v
         lda fxbase
         sta fbe
         jsr xfrot
         lda #29                ; INDEX(range, i)
         sta fxnr
         bra :v
:look    jsr :isrng
         bcc *+5
         jmp fxno4
         ldy #0                 ; (its cells, moved)
:lc      lda fb+1,x
         sta fxrg,y             ; (row, row, column, column)
         inx
         inx
         iny
         iny
         cpy #8
         bcc :lc
         lda fxrg+4             ; one column, or one row?
         eor fxrg+6
         and #$00FF
         bne :lr
         inc fxrg+4
         inc fxrg+6
         bra :l3
:lr      inc fxrg
         inc fxrg+2
:l3      ldx fxrg
         lda fxrg+2
         sta xfr
         lda fxrg+6
         sta xfc
         lda fxrg+4
         stx xfr1
         sta xfc1
         jsr xfrng
         inc fxn
         bra :v
:go      lda fxt
         cmp #$00FF
         beq :v
         cmp fxn                ; always as many
         bne fxno5
         jsr :open
         lda #$41
         jsr xfb
         bra :nr
:v       jsr :open
         lda #$42
         jsr xfb
         lda fxn
         jsr xfb
:nr      lda fxnr
         jsr xfw
         lda #9
         jmp xfkind
:open    lda fxn                ; one operand in place of them
         bne :o1
         lda #9
         jmp xfopen
:o1      lda fxbase
         inc
         sta fbn
         rts
* is the last operand a range? C clear: X where
:isrng   ldx fbn
         lda fbs-1,x
         and #$00FF
         tax
         lda fb,x
         and #$00FF
         cmp #$25
         bne :in
         clc
         rts
:in      sec
         rts
fxno5    jmp fxno

* the C string at X -> nbval, X after it; C set: not a number. The digits
* after the 18th do not matter
xnum     stz dcsgn
         stz dcexp
         stz dcn
         stz nbpt
         stz nbdig
         lda: 0,x
         and #$00FF
         cmp #'+'
         beq :s
         cmp #'-'
         bne :l
         inc dcsgn
:s       inx
:l       lda: 0,x
         and #$00FF
         cmp #'.'
         beq :pt
         sec
         sbc #'0'
         bcc :e
         cmp #10
         bcs :e
         inc nbdig
         ldy dcn
         bne :st
         cmp #0
         beq :z                 ; (no zeros in front)
:st      cpy #18
         bcs :more
         ora #'0'
         sep #$20
         sta dcsig,y
         rep #$20
         inc dcn
:z       lda nbpt
         beq :n
         dec dcexp
:n       inx
         bra :l
:more    lda nbpt
         bne :n
         inc dcexp
         bra :n
:pt      lda nbpt
         bne :e
         inc nbpt
         bra :n
:e       lda nbdig
         bne :e1
         sec
         rts
:e1      lda: 0,x
         and #$00DF
         cmp #'E'
         bne :cv
         stz nbes
         lda: 1,x
         and #$00FF
         cmp #'+'
         beq :e2
         cmp #'-'
         bne :e3
         inc nbes
:e2      inx
:e3      inx
         jsr xint
         ldy nbes
         beq :e4
         eor #$FFFF
         inc
:e4      clc
         adc dcexp
         sta dcexp
:cv      lda dcn
         bne :c1
         lda #'0'
         sta dcsig
         inc dcn
         stz dcexp
:c1      phx
         sep #$20
         lda dcn
         sta dclen
         rep #$20
         lda pbank
         pha
         pea dcrec
         lda pbank
         pha
         pea nbval
         pea $0109              ; FDEC2D
         TOOL $090A
         plx
         clc
         rts

* ---------------- tokens -> text ----------------
* The tokens in fb, fbl long -> fo, fol long. fxmode: 0 Excel, 1 OpenDocument,
* 3 Mouse Calc (its own tokens). fos: where each operand on the stack starts,
* fok: 0 a simple one, 1 with an operator, 2 with a sign first. C set: no
fxprt    tsc
         sta fxs
         stz fol
         stz fon
         stz fxp
:l       ldx fxp
         cpx fbl
         bcs :e
         lda fb,x
         and #$00FF
         cmp #$40
         bcc :k
         and #$001F             ; (the class does not matter)
         ora #$0020
:k       sta fxtk
         tay
         lda xltkl,y
         and #$00FF
         bne *+5
         jmp fxno5
         pha
         lda fxtk
         asl
         tay
         lda :jt,y
         bne *+5
         jmp fxno5
         sta :go+1
:go      jsr $FFFF
         pla
         clc
         adc fxp
         sta fxp
         bra :l
:e       lda fon
         cmp #1
         beq *+5
         jmp fxno5
         clc
         rts
:jt      dw 0,0,0,fpbin,fpbin,fpbin,fpbin,fpbin,fpbin,fpbin,fpbin,fpbin,fpbin
         dw fpbin,fpbin,0
         dw 0,0,fpnop,fpneg,fppc,fppar,fpmis,fpstr,0,fpatt,0,0,fperr,fpbool
         dw fpint,fpnum
         dw 0,fpfix,fpvar,0,fpref,fparea,0,0,0,0,0,0,0,0,0,0
         ds 64
fpno     jmp fxno
fpnop    rts
fpatt    lda fb+1,x             ; SUM of one thing; what only makes it faster
         and #$0010
         bne :s
         lda fb+1,x
         and #$0004
         bne fpno               ; (CHOOSE's list)
         rts
:s       lda #1
         sta fxn
         lda #4
         sta fxnr
         jmp fpfun
fpmis    lda fxmode
         cmp #3
         beq fpno
* a new operand
fpopen   lda fon
         cmp #30
         bcs fpno
         asl
         tay
         lda fol
         sta fos,y
         lda #0
         sta fok,y
         inc fon
         rts
* the last operand * 2 -> Y
fplast   lda fon
         beq fpno
         dec
         asl
         tay
         rts
* the byte A at the end
foput    phx
         ldx fol
         cpx #FXMAX
         bcs fpno
         sep #$20
         sta fo,x
         rep #$20
         inc fol
         plx
         rts
* A bytes of room at X
fogap    sta fxgn
         stx fxgx
         clc
         adc fol
         cmp #FXMAX
         bcs fpno1
         tay
         ldx fol
         sta fol
         sep #$20
:l       cpx fxgx
         beq :e
         dex
         dey
         lda fo,x
         sta fo,y
         bra :l
:e       rep #$20
         rts
fpno1    jmp fxno
* the byte A at X
foins    pha
         phx
         lda #1
         jsr fogap
         plx
         pla
         sep #$20
         sta fo,x
         rep #$20
         rts
* parentheses around the operand at Y
fpwrap   lda fos,y
         tax
         phy
         lda #'('
         ldy fxmode
         cpy #3
         bne :1
         lda #$ED
:1       jsr foins
         lda #')'
         ldy fxmode
         cpy #3
         bne :2
         lda #$EE
:2       jsr foput
         ply
         lda #0
         sta fok,y
         rts
fppar    jsr fplast
         bra fpwrap
fpneg    jsr fplast
         lda fxmode
         cmp #3
         bne :1
         lda fok,y
         beq :2
         jsr fpwrap
:2       lda #$E1
         bra :3
:1       lda #'-'
:3       ldx fos,y
         phy
         jsr foins
         ply
         lda #2
         sta fok,y
         rts
fppc     jsr fplast
         lda fxmode
         cmp #3
         beq :m
         lda #'%'
         jmp foput
:m       lda #1                 ; / 100
         sta fok,y
         lda #$E3
         jsr foput
         lda #$21
         jsr foput
         lda #$01
         jmp foput
fpbin    lda fon
         cmp #2
         bcs *+5
         jmp fpno1
         jsr fplast
         lda fxmode
         cmp #3
         bne :t
         lda fok,y
         beq :m1
         jsr fpwrap
:m1      ldx fxtk
         lda fpmops-3,x
         and #$00FF
         bne *+5
         jmp fpno1
         ldx fos,y
         jsr foins
         bra :done
:t       lda fxtk
         sec
         sbc #3
         asl
         tax
         lda fptops,x
         ldx fos,y
         pha
         and #$FF00
         beq :t1
         lda 1,s                ; the second one first
         xba
         and #$00FF
         phx
         jsr foins
         plx
:t1      pla
         and #$00FF
         jsr foins
:done    dec fon
         jsr fplast
         lda #1
         sta fok,y
         rts
fptops   asc '+',00,'-',00,'*',00,'/',00,'^',00,'&',00,'<',00,'<=','=',00,'>='
         asc '>',00,'<>'
fpmops   dfb $E0,$E1,$E2,$E3,$EA,0,$E4,$E7,$E5,$E8,$E6,$E9
fpno2    jmp fxno
fpstr    lda fxmode
         cmp #3
         beq fpno2
         phx
         jsr fpopen
         plx
         lda fb+2,x             ; (two bytes for each: no)
         and #$00FF
         bne fpno2
         lda fb+1,x
         and #$00FF
         sta fxn
         clc                    ; (it is longer than its token says)
         adc 3,s
         sta 3,s
         lda #'"'
         jsr foput
         ldy fxn
         beq :e
:l       lda fb+3,x
         and #$00FF
         cmp #'"'
         bne :1
         jsr foput
:1       jsr foput
         inx
         dey
         bne :l
:e       lda #'"'
         jmp foput
fperr    lda fb+1,x
         and #$00FF
         pha
         jsr fpopen
         pla
         ldy fxmode
         cpy #3
         bne :t
         ldx #$D8
         cmp #$2A
         bne :1
         inx
:1       txa
         jmp foput
:t       jsr xerrtx
fpcs     lda: 0,x               ; the C string at X
         and #$00FF
         beq :r
         jsr foput
         inx
         bra fpcs
:r       rts
fpbool   lda fb+1,x
         and #$00FF
         pha
         jsr fpopen
         pla
         ldx fxmode
         cpx #3
         bne :t
         eor #1
         clc
         adc #$DA
         jmp foput
:t       ldx #xltrue
         cmp #0
         bne fpcs
         ldx #xlfals
         bra fpcs
fpint    lda fb+1,x
         pha
         jsr fpopen
         pla
         jsr i2du
         bra fpn
fpnum    phx
         jsr fpopen
         plx
         ldy #0
:l       lda fb+1,x
         sta nbval,y
         inx
         inx
         iny
         iny
         cpy #8
         bcc :l
fpn      lda fxmode
         cmp #3
         beq :m
         jsr numout
         ldx txn
         stz txt,x
         ldx #txt
         bra fpcs
:m       lda nbval+6            ; (a sign in front would be an operator)
         bmi fpno3
         jmp fpbcd
fpno3    jmp fxno
* the number in nbval as Mouse Calc has it: 100's exponent, two digits a byte
fpbcd    lda #12
:n       sta fpform+2
         lda pbank
         pha
         pea fpform
         lda pbank
         pha
         pea nbval
         lda pbank
         pha
         pea dcrec
         pea $010B              ; FD2DEC
         TOOL $090A
         lda dclen
         and #$00FF
         sta dcn
         lda dcsig
         and #$00FF
         cmp #'0'
         bne :1
         lda #0
         jmp foput
:1       cmp #':'
         bcs fpno3
         lda dcn                ; at most 12 digits, with that zero
         clc
         adc dcexp
         lsr
         bcc :2
         lda dcn
         cmp #12
         bcc :2
         dec
         bra :n
:2       ldx dcn                ; no zeros at the end
         dex
         beq :20
         lda dcsig,x
         and #$00FF
         cmp #'0'
         bne :20
         dec dcn
         inc dcexp
         bra :2
:20      lda dcn
         clc
         adc dcexp
         inc
         pha
         and #1
         eor #1
         sta fxt                ; 1: a zero goes first
         pla
         clc
         adc #$1F*2
         bmi :z
         lsr
         cmp #$40
         bcc *+5
         jmp fpno3
         pha
         lda dcsgn
         and #$00FF
         cmp #1
         pla
         bcc :3
         ora #$0040
:3       jsr foput
         stz fxn
         lda fxt
         bne :odd
:4       jsr :dig
         asl
         asl
         asl
         asl
         bra :5
:odd     lda #0
:5       pha
         jsr :dig
         ora 1,s
         ply
         jsr foput
         lda fxn
         cmp dcn
         bcc :4
         rts
:z       lda #0
         jmp foput
:dig     ldx fxn
         cpx dcn
         bcs :d0
         inc fxn
         lda dcsig,x
         and #$000F
         rts
:d0      lda #0
         rts
* cells
fpref    phx
         jsr fpopen
         plx
         lda fb+1,x
         sta xfr
         lda fb+3,x
         sta xfc
         lda fxmode
         cmp #1
         bne :r
         lda #'['
         jsr foput
         jsr fpcell
         lda #']'
         jmp foput
:r       jmp fpcell
fparea   phx
         jsr fpopen
         plx
         lda fb+1,x
         sta xfr
         lda fb+5,x
         sta xfc
         lda fxmode
         cmp #1
         bne :1
         lda #'['
         jsr foput
:1       phx
         jsr fpcell
         plx
         lda #':'
         ldy fxmode
         cpy #3
         bne :2
         lda #$EC
:2       jsr foput
         lda fb+3,x
         sta xfr
         lda fb+7,x
         sta xfc
         jsr fpcell
         lda fxmode
         cmp #1
         bne :r
         lda #']'
         jmp foput
:r       rts
fpcell   lda fxmode
         beq :t
         cmp #3
         beq :m
         lda #'.'
         jsr foput
:t       bit xfc
         bvs :c
         lda #'$'
         jsr foput
:c       lda xfc
         jsr fpcol
         bit xfc
         bmi :r
         lda #'$'
         jsr foput
:r       lda xfr
         jsr i2d1
         bra fpcs1
:m       lda xfc
         and #$00FF
         cmp #62
         bcs fpno4
         ora #$0080
         inc
         jsr foput
         lda xfr
         cmp #254
         bcs fpno4
         inc
         jmp foput
fpno4    jmp fxno
fpcs1    jmp fpcs
* the letters of column A
fpcol    and #$00FF
         ldx #0
:l       cmp #26
         bcc :1
         sbc #26
         inx
         bra :l
:1       pha
         txa
         beq :2
         clc
         adc #'A'-1
         jsr foput
:2       pla
         clc
         adc #'A'
         jmp foput
* A + 1 in decimal, a C string -> X
i2d1     ldx #0
         ldy #0                 ; (Y: digits so far)
         sec
         adc #0
         bcs :big
         sta fxt
:d       lda #0
         pha
:s       lda fxt
         sec
         sbc zten,x
         bcc :o
         sta fxt
         lda 1,s
         inc
         sta 1,s
         bra :s
:o       pla
         bne :p
         cpy #0
         beq :n
:p       ora #'0'
         sta i2dbuf,y
         iny
:n       inx
         inx
         cpx #10
         bcc :d
         lda #0
         sta i2dbuf,y
         ldx #i2dbuf
         rts
:big     ldx #:b6
         rts
:b6   asc '65536',00
i2dbuf   ds 8
* functions
fpfix    lda fb+1,x
         sta fxnr
         jsr fpfnd
         lda: 2,x
         and #$00FF
         cmp #$00FF
         bne *+5
         jmp fpno4
         sta fxn
         bra fpfun
fpvar    lda fb+1,x
         and #$007F
         sta fxn
         lda fb+2,x
         sta fxnr
fpfun    lda fon                ; the first argument
         sec
         sbc fxn
         bcs *+5
         jmp fpno4
         sta fxbase
         lda fxmode
         cmp #3
         bne *+5
         jmp fpmou
         jsr fpfnd
         lda fxn
         bne :s
         jsr fpopen
:s       lda fxn                ; what parts them, from the last one on
         beq :nm
         dec
         beq :nm
         clc
         adc fxbase
         asl
         tay
         ldx fos,y
         lda #$2C
         ldy fxmode
         beq :s1
         lda #$3B
:s1      jsr foins
         dec fxn
         bra :s
:nm      ldy #0                 ; its name
         ldx fxf
:nl      lda: 0,x
         and #$00FF
         beq :ne
         inx
         iny
         bra :nl
:ne      iny
         tya
         pha
         lda fxbase
         asl
         tay
         ldx fos,y
         phx
         lda 3,s
         jsr fogap
         plx
         pla
         ldy fxf
         sep #$20
:c       lda: 0,y
         beq :ce
         sta fo,x
         inx
         iny
         bra :c
:ce      lda #'('
         sta fo,x
         rep #$20
         lda #')'
fpfend   jsr foput
fpfen1   lda fxbase
         inc
         sta fon
         jsr fplast
         lda #0
         sta fok,y
         rts
* the function fxnr -> fxf its name, X what is after it
fpfnd    ldx #fntab
:l       stx fxf
         lda: 0,x
         and #$00FF
         beq :no
:c       lda: 0,x
         inx
         and #$00FF
         bne :c
         lda: 0,x
         cmp fxnr
         beq :y
         inx
         inx
         inx
         inx
         bra :l
:y       rts
:no      jmp fxno
* Mouse Calc's
fpmou    ldx #0
:l       lda fpmfn,x
         beq :no
         and #$FF00
         xba
         cmp fxnr
         beq :y
         inx
         inx
         inx
         bra :l
:no      jmp fxno
:y       lda fpmfn,x
         and #$00FF
         sta fxtk
         lda fpmfn+2,x          ; how many arguments: 9 any number
         and #$00FF
         cmp #9
         bne :y1
         lda fxn
         beq :no
         bra :arg
:y1      cmp fxn
         beq :y2
         cmp #3                 ; IF without the last one
         bne :no
         lda fxn
         cmp #2
         bne :no
         lda fon
         pha
         jsr fpopen
         lda #$DB
         jsr foput
         pla
         inc fxn
:y2      lda fxn
         bne :arg
         jsr fpopen
         lda fxtk
         brl fpfend
:arg     lda fxn                ; ; between them
         dec
         beq :nm
         clc
         adc fxbase
         asl
         tay
         ldx fos,y
         lda #$EB
         jsr foins
         dec fxn
         bra :arg
:nm      lda fxbase
         asl
         tay
         ldx fos,y
         phx
         lda #2
         jsr fogap
         plx
         sep #$20
         lda fxtk
         sta fo,x
         lda #$ED
         sta fo+1,x
         rep #$20
         lda #$EE
         brl fpfend
fpmfn    dfb $C1,4,9,$C2,6,9,$C3,7,9,$C4,0,9,$C5,5,9,$C6,24,1,$C7,197,1
         dfb $CC,38,1,$CD,36,9,$CE,37,9,$CF,1,3,$D0,20,1,$D1,21,1,$D2,23,1
         dfb $D3,22,1,$D5,27,2,$D6,8,0,$D7,9,0,$D9,10,0,$DA,34,0,$DB,35,0,0,0,0
* the error A -> X its name
xerrtx   ldx #0
:l       cmp :e,x
         beq :y
         inx
         inx
         inx
         inx
         cpx #24
         bcc :l
:y       lda :e+2,x
         tax
         rts
:e       dw $2A,:na,$07,:di,$17,:re,$1D,:nm,$24,:nu,$00,:nl,$0F,:va
:na      asc '#N/A',00
:di      asc '#DIV/0!',00
:re      asc '#REF!',00
:nm      asc '#NAME?',00
:nu      asc '#NUM!',00
:nl      asc '#NULL!',00
:va      asc '#VALUE!',00

* ---- data ----
fxmode   dw 0
fpform   dw 0,12
fxp      dw 0
fxs      dw 0
fxdep    dw 0
fxtk     dw 0
fxlv     dw 0
fxln     dw 0
fxe      dw 0
fxt      dw 0
fxrl     dw 0
fxf      dw 0
fxbase   dw 0
fxn      dw 0
fxnr     dw 0
fxgn     dw 0
fxgx     dw 0
fxrg     ds 8
fol      dw 0
fon      dw 0
fxnm     ds 18
fxlvs    ds 48
fos      ds 64
fok      ds 64
fxin     ds FXMAX+4
fo       ds FXMAX+4
